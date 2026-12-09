import eyg/parser/parser
import eyg/parser/token as t
import gleam/int
import gleam/string

pub fn describe(reason) {
  case reason {
    parser.UnexpectedToken(token:, span:) ->
      "unexpected `"
      <> t.to_string(token)
      <> "` at position "
      <> int.to_string(span.0)
    parser.UnexpectEnd -> "unexpected end of input"
    parser.InvalidCharacter(char:, span:) ->
      "invalid character '" <> char <> "' at position " <> int.to_string(span.0)
    parser.UnterminatedStringLiteral(span:) ->
      "unterminated string literal at position " <> int.to_string(span.0)
    parser.InvalidEscapeSequence(escape_char:, span:) ->
      "invalid escape sequence `\\"
      <> escape_char
      <> "` in string at position "
      <> int.to_string(span.0)
    parser.IntegerLiteralOutOfRange(raw:, span:) ->
      "integer literal `"
      <> raw
      <> "` is out of range at position "
      <> int.to_string(span.0)
    parser.MissingEquals(span:) ->
      "expected `=` after let binding name at position "
      <> int.to_string(span.0)
    parser.MissingArrow(span:) ->
      "expected `->` followed by `{` in function definition at position "
      <> int.to_string(span.0)
    parser.UnclosedFunctionBody(open_at:) ->
      "unclosed function body — expected `}` to close the `{` opened at position "
      <> int.to_string(open_at.0)
    parser.ExpectedEffectName(keyword:, span:) ->
      "expected an uppercase effect name after `"
      <> keyword
      <> "` at position "
      <> int.to_string(span.0)
    parser.ExpectedBuiltinName(span:) ->
      "expected a builtin identifier after `!` at position "
      <> int.to_string(span.0)
    parser.InvalidCidReference(span:) ->
      "invalid content identifier (CID) at position " <> int.to_string(span.0)
    parser.InvalidReleaseVersion(span:) ->
      "expected an integer release version after `:` at position "
      <> int.to_string(span.0)
    parser.InvalidImportPath(span:) ->
      "expected a string path after `import` at position "
      <> int.to_string(span.0)
    parser.UnclosedBracket(kind:, opener:, span:) ->
      "unclosed "
      <> kind
      <> " — expected `"
      <> closer(opener)
      <> "` to close the `"
      <> opener
      <> "` opened at position "
      <> int.to_string(span.0)
    parser.TrailingTokens(token:, span:) -> {
      let token_str = case token {
        t.UnexpectedGrapheme(raw) -> string.slice(raw, 0, 1)
        _ -> t.to_string(token)
      }
      "unexpected `"
      <> token_str
      <> "` at position "
      <> int.to_string(span.0)
      <> " — the expression is complete but there are leftover tokens"
    }
  }
}

fn closer(opener) {
  case opener {
    "[" -> "]"
    "(" -> ")"
    _ -> "}"
  }
}

pub fn hint(reason) {
  case reason {
    parser.UnexpectedToken(..) -> "view the syntax guide"
    parser.UnexpectEnd -> "program must end with valid expression"
    parser.InvalidCharacter(..) ->
      "remove or replace this character — EYG does not use it"
    parser.UnterminatedStringLiteral(..) ->
      "close the string with a double-quote `\"`"
    parser.InvalidEscapeSequence(..) ->
      "valid escapes are \\n (newline), \\t (tab), \\r (carriage return), \\\" (quote), \\\\ (backslash)"
    parser.IntegerLiteralOutOfRange(..) ->
      "on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)"
    parser.MissingEquals(..) ->
      "let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`"
    parser.MissingArrow(..) -> "functions are written as `(arg) -> { body }`"
    parser.UnclosedFunctionBody(..) ->
      "every `{` in a function body must be closed with `}`"
    parser.ExpectedEffectName(keyword:, ..) ->
      "effect names must start with an uppercase letter, e.g. `"
      <> keyword
      <> " Log`"
    parser.ExpectedBuiltinName(..) ->
      "builtins use lowercase names, e.g. `!int_add`"
    parser.InvalidCidReference(..) ->
      "CID references use a valid base32-encoded CID, e.g. `#bafyreig...`"
    parser.InvalidReleaseVersion(..) ->
      "pin a release with `@package:N` (e.g. `@tandard:3`) or omit `:` to track the latest"
    parser.InvalidImportPath(..) ->
      "import paths must be string literals, e.g. `import \"./module.eyg.json\"`"
    parser.UnclosedBracket(opener:, ..) ->
      "every `"
      <> opener
      <> "` must be closed with a `"
      <> closer(opener)
      <> "`"
    parser.TrailingTokens(token:, ..) -> {
      case token {
        t.Let ->
          "the previous expression already completed the block. If you meant the block to continue, bind that expression to `let _ = ...` first."
        _ ->
          "EYG uses function calls for operations (e.g. !int_add(a, b)), not infix operators"
      }
    }
  }
}
