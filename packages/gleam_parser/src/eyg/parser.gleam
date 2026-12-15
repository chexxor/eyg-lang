import eyg/ir/tree as ir
import eyg/parser/debug
import eyg/parser/diagnostic
import eyg/parser/lexer
import eyg/parser/location
import eyg/parser/nearby
import eyg/parser/parser
import eyg/parser/token
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result

pub fn from_string(src) {
  from_string_with(src, False)
}

/// `blocks` turns on the `"""` multi-line string syntax. With it off the parser
/// is exactly the parser that ran before the syntax existed.
pub fn from_string_with(src: String, blocks: Bool) {
  src
  |> lexer.lex_with(blocks)
  |> token.drop_whitespace()
  |> token.drop_comments()
  |> parser.expression([], 0)
}

pub fn all_from_string(src) {
  all_from_string_with(src, False)
}

pub fn all_from_string_with(src: String, blocks: Bool) {
  use #(source, remaining) <- result.try(from_string_with(src, blocks))
  case remaining {
    [] -> Ok(source)
    [#(tok, at), ..] ->
      case unbound_import(source, tok) {
        Some(reason) -> Error(reason)
        None ->
          case mistyped_keyword(source) {
            Some(reason) -> Error(reason)
            None -> Error(parser.TrailingTokens(tok, at))
          }
      }
  }
}

/// When a bare `import` completes the block and `let` follows, the import was
/// never bound: the leftover is not the mistake, the unbound import is. The
/// caret goes on the import, because the fix is `let lib = import "..."` -
/// binding it chains the lets that follow into one expression.
fn unbound_import(source, leftover) -> Option(parser.Reason) {
  case leftover {
    token.Let ->
      case source {
        #(ir.Reference(ir.Relative(path)), span) ->
          Some(parser.UnboundImport(path:, span:))
        _ -> None
      }
    _ -> None
  }
}

/// When the whole input is one bare name that is one edit away from a keyword,
/// the leftover tokens are noise and the name is the mistake: `perfom log`
/// blames `perfom` and offers `perform`, instead of blaming `log` for leftovers
/// it never meant to write. Below the edit-distance bar there is no candidate
/// and the ordinary trailing-token error stands.
fn mistyped_keyword(source) -> Option(parser.Reason) {
  let #(exp, span) = source
  case exp {
    ir.Variable(name) ->
      case location.is_empty(span) {
        True -> None
        False ->
          case nearby.nearby(name, token.keywords(), 3) {
            [] -> None
            candidates ->
              Some(parser.MistypedKeyword(name:, candidates:, span:))
          }
      }
    _ -> None
  }
}

pub fn block_from_string(src) {
  block_from_string_with(src, False)
}

pub fn block_from_string_with(src: String, blocks: Bool) {
  let parsed =
    src
    |> lexer.lex_with(blocks)
    |> token.drop_whitespace()
    |> token.drop_comments()
    |> parser.block([])
  case parsed {
    Ok(#(exp, left)) -> Ok(#(do_gather(exp, []), left))
    Error(reason) -> Error(reason)
  }
}

/// Like `block_from_string`, but also returns the `extern` declarations the
/// source contains, in source order.
pub fn block_with_declarations_from_string(src) {
  let parsed =
    src
    |> lexer.lex()
    |> token.drop_whitespace()
    |> token.drop_comments()
    |> parser.block_with_declarations([])
  case parsed {
    Ok(#(exp, left, declarations)) ->
      Ok(#(do_gather(exp, []), declarations, left))
    Error(reason) -> Error(reason)
  }
}

/// The declaration table of a block's `extern` declarations, as the IR data a
/// loader reads: a list of `{name, type}` records (PROPOSAL.md §2). Built from
/// existing IR nodes only; synthesized data carries no source positions.
pub fn declaration_table(declarations: List(parser.Declaration)) {
  let items =
    list.map(declarations, fn(declaration) {
      ir.record([
        #("name", ir.string(declaration.name)),
        #("type", ir.string(declaration.type_)),
      ])
    })
  ir.list(items)
}

fn do_gather(exp, acc) {
  let #(exp, span) = exp
  case exp {
    ir.Let(label, value, then) ->
      do_gather(then, [#(label, value, span), ..acc])
    ir.Vacant -> #(acc, None)
    _ -> #(acc, Some(#(exp, span)))
  }
}

/// A parse failure in the shared shape: the stage's words and the bytes the
/// reason carries.
///
/// The site carries no label. A parse failure is raised by the parser, which
/// knows offsets and nothing about where the text came from; the label belongs
/// to whoever read the file.
pub fn from_reason(
  reason: parser.Reason,
  code: String,
) -> diagnostic.Diagnostic {
  let #(description, hint, span) = debug.report(reason)
  diagnostic.Diagnostic(
    stage: diagnostic.Parse,
    severity: diagnostic.Error,
    message: description,
    cause: None,
    hint: Some(hint),
    sites: [
      diagnostic.Site(
        role: diagnostic.Primary,
        label: "",
        code: code,
        span: span,
        mapping: case location.is_empty(span) {
          True -> diagnostic.NoPosition
          False -> diagnostic.Text
        },
        detail: None,
      ),
    ],
  )
}

/// The failure itself, with the stack of open constructs peeled off: the
/// innermost reason the parse stopped at. A caller that branches on the
/// failure - the shell asks whether input is merely incomplete - peels the
/// framing off first.
pub fn innermost(reason: parser.Reason) -> parser.Reason {
  case reason {
    parser.InsideOpen(open: _, inside: inner) -> innermost(inner)
    other -> other
  }
}

/// Format a parse error as the text a user sees.
pub fn format_error(reason: parser.Reason, source: String) -> String {
  diagnostic.render([from_reason(reason, source)])
}
