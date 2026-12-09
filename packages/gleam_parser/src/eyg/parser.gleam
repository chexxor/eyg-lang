import eyg/ir/tree as ir
import eyg/parser/debug
import eyg/parser/diagnostic
import eyg/parser/lexer
import eyg/parser/location
import eyg/parser/parser
import eyg/parser/token
import gleam/option.{None, Some}
import gleam/result

pub fn from_string(src) {
  src
  |> lexer.lex()
  |> token.drop_whitespace()
  |> token.drop_comments()
  |> parser.expression()
}

pub fn all_from_string(src) {
  use #(source, remaining) <- result.try(from_string(src))
  case remaining {
    [] -> Ok(source)
    [#(tok, at), ..] -> Error(parser.TrailingTokens(tok, at))
  }
}

pub fn block_from_string(src) {
  let parsed =
    src
    |> lexer.lex()
    |> token.drop_whitespace()
    |> token.drop_comments()
    |> parser.block()
  case parsed {
    Ok(#(exp, left)) -> Ok(#(do_gather(exp, []), left))
    Error(reason) -> Error(reason)
  }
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
