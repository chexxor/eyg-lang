//// What a parse failure says, one walk of the reason.
////
//// `report` answers all three questions at once - what to say, what to do
//// about it, and which bytes it is about - because answering them in three
//// separate walks is how a reason could answer one and not the others:
//// `UnexpectEnd` used to have a message and a hint and no position, so `A3`
//// and `A4` printed no line and no caret at all.

import eyg/parser/location
import eyg/parser/parser
import eyg/parser/token as t
import gleam/int
import gleam/list
import gleam/string

/// `#(description, hint, span)` - the words, the action, the bytes.
pub type Report =
  #(String, String, location.Span)

/// The description the reader sees, the action to take, and the span to point
/// at. A zero width `#(0, 0)` span means the stage has no position.
pub fn report(reason) -> Report {
  case reason {
    parser.UnexpectedToken(token:, span:) -> #(
      "unexpected `"
        <> t.to_string(token)
        <> "` at position "
        <> int.to_string(span.0),
      "view the syntax guide at https://eyg.run/guides/eyg-syntax-guide",
      span,
    )
    parser.Expected(expected:, found:, span:) -> #(
      "expected "
        <> expected
        <> ", found `"
        <> t.to_string(found)
        <> "` at position "
        <> int.to_string(span.0),
      "view the syntax guide at https://eyg.run/guides/eyg-syntax-guide",
      span,
    )
    parser.UnexpectEnd -> #(
      "unexpected end of input",
      "program must end with valid expression",
      #(0, 0),
    )
    parser.InvalidCharacter(char:, span:) -> #(
      "invalid character '" <> char <> "' at position " <> int.to_string(span.0),
      "remove or replace this character — EYG does not use it",
      span,
    )
    parser.UnterminatedStringLiteral(span:) -> #(
      "unterminated string literal at position " <> int.to_string(span.0),
      "close the string with a double-quote `\"`",
      span,
    )
    parser.InvalidEscapeSequence(escape_char:, span:) -> #(
      "invalid escape sequence `\\"
        <> escape_char
        <> "` in string at position "
        <> int.to_string(span.0),
      "valid escapes are \\n (newline), \\t (tab), \\r (carriage return), \\\" (quote), \\\\ (backslash)",
      span,
    )
    parser.IntegerLiteralOutOfRange(raw:, span:) -> #(
      "integer literal `"
        <> raw
        <> "` is out of range at position "
        <> int.to_string(span.0),
      "on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)",
      span,
    )
    parser.BlockMissingNewline(span:) -> #(
      "a multi-line string `\"\"\"` must be followed by a newline at position "
        <> int.to_string(span.0),
      "write the content on the line after the opening `\"\"\"`",
      span,
    )
    parser.BlockIndentation(line:, span:) -> #(
      "line `"
        <> line
        <> "` of the multi-line string is less indented than the closing `\"\"\"`"
        <> " at position "
        <> int.to_string(span.0),
      "indent every content line to at least the column the closing `\"\"\"` sits at, or move the closing `\"\"\"` to column 1 to keep the indentation as written",
      span,
    )
    parser.MissingEquals(span:) -> #(
      "expected `=` after let binding name at position "
        <> int.to_string(span.0),
      "let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`",
      span,
    )
    parser.MissingArrow(span:) -> #(
      "expected `->` followed by `{` in function definition at position "
        <> int.to_string(span.0),
      "functions are written as `(arg) -> { body }`",
      span,
    )
    parser.UnclosedFunctionBody(open_at:) -> #(
      "unclosed function body — expected `}` to close the `{` opened at position "
        <> int.to_string(open_at.0),
      "every `{` in a function body must be closed with `}`",
      open_at,
    )
    parser.ExpectedEffectName(keyword:, span:) -> #(
      "expected an uppercase effect name after `"
        <> keyword
        <> "` at position "
        <> int.to_string(span.0),
      "effect names must start with an uppercase letter, e.g. `"
        <> keyword
        <> " Log`",
      span,
    )
    parser.ExpectedBuiltinName(span:) -> #(
      "expected a builtin identifier after `!` at position "
        <> int.to_string(span.0),
      "builtins use lowercase names, e.g. `!int_add`",
      span,
    )
    parser.InvalidCidReference(span:) -> #(
      "invalid content identifier (CID) at position " <> int.to_string(span.0),
      "CID references use a valid base32-encoded CID, e.g. `#bafyreig...`",
      span,
    )
    parser.InvalidReleaseVersion(span:) -> #(
      "expected an integer release version after `:` at position "
        <> int.to_string(span.0),
      "pin a release with `@package:N` (e.g. `@tandard:3`) or omit `:` to track the latest",
      span,
    )
    parser.InvalidExternDeclaration(span:) -> #(
      "invalid extern declaration at position " <> int.to_string(span.0),
      "extern declarations use the form `extern name : type`, e.g. `extern clock : (Unit) -> Int`",
      span,
    )
    parser.InvalidImportPath(span:) -> #(
      "expected a string path after `import` at position "
        <> int.to_string(span.0),
      "import paths must be string literals, e.g. `import \"./module.eyg.json\"`",
      span,
    )
    parser.UnclosedBracket(kind:, opener:, span:) -> #(
      "unclosed "
        <> kind
        <> " — expected `"
        <> closer(opener)
        <> "` to close the `"
        <> opener
        <> "` opened at position "
        <> int.to_string(span.0),
      "every `"
        <> opener
        <> "` must be closed with a `"
        <> closer(opener)
        <> "`",
      span,
    )
    parser.InsideOpen(open:, inside:) -> {
      let #(description, hint, span) = report(inside)
      let still_open =
        list.map(open, fn(entry) {
          "the "
          <> entry.kind
          <> " opened at position "
          <> int.to_string(entry.span.0)
        })
        |> string.join(", ")
      #(description <> "; still open: " <> still_open, hint, span)
    }
    parser.UnboundImport(path:, span:) -> #(
      "the import `"
        <> path
        <> "` at position "
        <> int.to_string(span.0)
        <> " completed the block - `let` cannot follow an expression",
      "bind the import: `let lib = import \""
        <> path
        <> "\"` - the lets that follow chain into one expression",
      span,
    )
    parser.MistypedKeyword(name:, candidates:, span:) -> #(
      "`"
        <> name
        <> "` at position "
        <> int.to_string(span.0)
        <> " — did you mean "
        <> quoted_candidates(candidates)
        <> "?",
      "keywords start a call, e.g. `perform Log(\"x\")`; a bare name reads as an expression",
      span,
    )
    parser.InfixChain(op:, next_op:, precedence:, span:) -> #(
      "`"
        <> op
        <> "` is non-associative, so `"
        <> next_op
        <> "` (precedence "
        <> int.to_string(precedence)
        <> ") cannot follow it at position "
        <> int.to_string(span.0),
      "declare the two operators at different precedences, or group the expression with parentheses",
      span,
    )
    parser.TrailingTokens(token:, span:) -> {
      let token_str = case token {
        t.UnexpectedGrapheme(raw) -> string.slice(raw, 0, 1)
        _ -> t.to_string(token)
      }
      let hint = case token {
        t.Let ->
          "the previous expression already completed the block. If you meant the block to continue, bind that expression to `let _ = ...` first."
        _ ->
          "write the operation as a call (e.g. !int_add(a, b)), or declare the operator with `let infix` to write it between operands"
      }
      #(
        "unexpected `"
          <> token_str
          <> "` at position "
          <> int.to_string(span.0)
          <> " — the expression is complete but there are leftover tokens",
        hint,
        span,
      )
    }
  }
}

/// The candidates as the words of a `did you mean`: one reads `` `perform` ``,
/// two `` `perform` or `import` ``, three and more `` `a`, `b` or `c` ``.
fn quoted_candidates(candidates: List(String)) -> String {
  let quoted = list.map(candidates, fn(candidate) { "`" <> candidate <> "`" })
  case quoted {
    [] -> ""
    [one] -> one
    [first, second] -> first <> " or " <> second
    [first, second, ..rest] ->
      first <> ", " <> second <> " or " <> string.join(rest, ", ")
  }
}

/// The words on the `error:` line, for a caller that only shows the message.
pub fn describe(reason) -> String {
  let #(description, _hint, _span) = report(reason)
  description
}

/// The words on the `hint:` line, for a caller that only shows the message.
pub fn hint(reason) -> String {
  let #(_description, hint, _span) = report(reason)
  hint
}

fn closer(opener) {
  case opener {
    "[" -> "]"
    "(" -> ")"
    _ -> "}"
  }
}
