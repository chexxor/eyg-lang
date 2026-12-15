//// What is wrong with a `"""` block. This is deliberately not `parser.Reason`:
//// the parser turns these into its own reasons, and a module returning `Reason`
//// would have to import the parser, which imports this module.
////
//// The rules come from docs/world/proposed/multiline-strings.md and their order
//// matters:
////
////   1. CR and CRLF become LF, so the value does not depend on the platform the
////      source came from;
////   2. the line break after the opening delimiter is dropped;
////   3. the closing delimiter's own indentation is the baseline, and every
////      non-blank content line must start with it;
////   4. escapes are interpreted last, so `\n` and `\t` can build layout without
////      being counted as layout.

import gleam/list
import gleam/result
import gleam/string

pub type BlockProblem {
  MissingNewline
  UnderIndented(line: String, offset: Int)
  BadEscape(char: String, offset: Int)
  Unterminated
}

/// `raw` is the text between the delimiters, as the lexer captured it.
pub fn value(raw: String) -> Result(String, BlockProblem) {
  let source =
    raw
    |> string.replace("\r\n", "\n")
    |> string.replace("\r", "\n")
  case string.slice(source, 0, 1) {
    "\n" -> layout(source)
    _ -> Error(MissingNewline)
  }
}

/// Each line with the byte offset of its first character, so an indentation
/// error can point at the line rather than at the block.
fn numbered(lines: List(String)) -> List(#(String, Int)) {
  let #(_, reversed) =
    list.fold(lines, #(0, []), fn(acc, line) {
      let #(offset, acc) = acc
      #(offset + string.byte_size(line) + 1, [#(line, offset), ..acc])
    })
  list.reverse(reversed)
}

fn layout(source: String) -> Result(String, BlockProblem) {
  let lines = numbered(string.split(source, "\n"))
  let baseline = case list.last(lines) {
    Ok(#(line, _)) -> leading_whitespace(line)
    Error(Nil) -> ""
  }
  // Line 0 holds the opening delimiter. The last line holds the closing one; if
  // it is nothing but its own indentation it is not content and is dropped.
  let body = list.drop(lines, 1)
  let content = case list.last(lines) {
    Ok(#(line, _)) if line == baseline -> list.take(body, list.length(body) - 1)
    _ -> body
  }
  use stripped <- result.try(
    list.try_map(content, fn(entry) {
      let #(line, offset) = entry
      case strip_baseline(line, baseline, offset) {
        Ok(text) -> Ok(#(text, offset + string.byte_size(baseline)))
        Error(problem) -> Error(problem)
      }
    }),
  )
  use interpreted <- result.try(
    list.try_map(stripped, fn(entry) {
      let #(line, offset) = entry
      interpret_escapes(line, offset)
    }),
  )
  Ok(string.join(interpreted, "\n"))
}

fn strip_baseline(
  line: String,
  baseline: String,
  offset: Int,
) -> Result(String, BlockProblem) {
  case is_whitespace(line), string.starts_with(line, baseline) {
    True, _ -> Ok("")
    False, True ->
      Ok(string.slice(line, string.length(baseline), string.length(line)))
    False, False -> Error(UnderIndented(line, offset))
  }
}

fn leading_whitespace(line: String) -> String {
  line
  |> string.to_graphemes
  |> list.take_while(fn(grapheme) { grapheme == " " || grapheme == "\t" })
  |> string.join("")
}

fn is_whitespace(line: String) -> Bool {
  line
  |> string.to_graphemes
  |> list.all(fn(grapheme) { grapheme == " " || grapheme == "\t" })
}

fn interpret_escapes(
  text: String,
  offset: Int,
) -> Result(String, BlockProblem) {
  escape_loop(string.to_graphemes(text), offset, "")
}

fn escape_loop(
  graphemes: List(String),
  offset: Int,
  acc: String,
) -> Result(String, BlockProblem) {
  case graphemes {
    [] -> Ok(acc)
    ["\\", ..rest] ->
      case rest {
        ["n", ..r] -> escape_loop(r, offset + 2, acc <> "\n")
        ["t", ..r] -> escape_loop(r, offset + 2, acc <> "\t")
        ["r", ..r] -> escape_loop(r, offset + 2, acc <> "\r")
        ["\"", ..r] -> escape_loop(r, offset + 2, acc <> "\"")
        ["\\", ..r] -> escape_loop(r, offset + 2, acc <> "\\")
        [other, ..] -> Error(BadEscape(other, offset))
        [] -> Error(Unterminated)
      }
    [grapheme, ..rest] ->
      escape_loop(rest, offset + string.byte_size(grapheme), acc <> grapheme)
  }
}
