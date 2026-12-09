import eyg/ir/tree as ir
import eyg/parser/debug
import eyg/parser/lexer
import eyg/parser/location
import eyg/parser/parser
import eyg/parser/token
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string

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

/// Format a parse error as a human-readable string, showing the relevant
/// source line with a pointer to the error location.
pub fn format_error(reason: parser.Reason, source: String) -> String {
  let description = debug.describe(reason)
  let hint = debug.hint(reason)
  let lines = ["error: " <> description, "hint: " <> hint]
  let context = case reason_span(reason) {
    Some(span) -> ["", ..location.source_context(source, span)]
    None -> []
  }
  string.join(list.append(lines, context), "\n")
}

pub fn render_error(description, hint, code, span) {
  let lines = ["error: " <> description, "hint: " <> hint]
  let context = case span {
    #(0, 0) -> []
    _ -> ["", ..location.source_context(code, span)]
  }
  string.join(list.append(lines, context), "\n")
}

fn reason_span(reason: parser.Reason) -> option.Option(parser.Span) {
  case reason {
    parser.UnexpectedToken(_, span) -> Some(span)
    parser.UnexpectEnd -> None
    parser.MissingEquals(span) -> Some(span)
    parser.MissingArrow(span) -> Some(span)
    parser.UnclosedFunctionBody(span) -> Some(span)
    parser.ExpectedEffectName(_, span) -> Some(span)
    parser.ExpectedBuiltinName(span) -> Some(span)
    parser.InvalidCidReference(span) -> Some(span)
    parser.InvalidReleaseVersion(span) -> Some(span)
    parser.InvalidImportPath(span) -> Some(span)
    parser.TrailingTokens(_, span) -> Some(span)
    parser.InvalidCharacter(_, span) -> Some(span)
    parser.UnterminatedStringLiteral(span) -> Some(span)
    parser.InvalidEscapeSequence(_, span) -> Some(span)
    parser.IntegerLiteralOutOfRange(_, span) -> Some(span)
    parser.UnclosedBracket(_, _, span) -> Some(span)
  }
}
