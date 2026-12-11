//// Render source-line context with carets under a span.
////
//// The same renderer is used for parse errors (single position widened into
//// a one-character span) and runtime errors (whole-expression spans). The
//// interpreter does not depend on this module — the CLI calls it after
//// composing the interpreter's description and hint.

import gleam/bit_array
import gleam/int
import gleam/list
import gleam/string

/// A byte-offset range, inclusive of `start` and exclusive of `end`.
/// `#(0, 0)` is treated as "no location" by callers.
pub type Span =
  #(Int, Int)

/// Returns true when a span carries no location information.
pub fn is_empty(span: Span) -> Bool {
  span == #(0, 0)
}

/// 1-based line number for a byte offset into `source`. 0 when `source` is
/// empty.
///
/// The offset is walked in bytes because spans are byte ranges, and a `\r\n`
/// counts as one line ending of two bytes - the same walk `source_context` cuts
/// this source into rows with, so a header naming this line and the excerpt
/// printed under it cannot disagree.
pub fn line_at(source: String, offset: Int) -> Int {
  position_at(source, offset).0
}

/// Where a byte offset sits in the text: 1-based line and 1-based character
/// column. `#(0, 0)` when `source` is empty.
///
/// One walk answers both, because the row a header names and the column a caret
/// sits at must be counted the same way: bytes to count line endings (a `\r\n`
/// is one ending of two bytes), graphemes to count columns (an emoji or a
/// combining mark counts once, which is what the reader sees).
pub fn position_at(source: String, offset: Int) -> #(Int, Int) {
  case source {
    "" -> #(0, 0)
    _ -> walk_position(string.to_graphemes(source), offset, 1, 1)
  }
}

/// 1-based character column of the byte at `offset`. 0 when `source` is empty.
/// A machine reading a diagnostic gets the column the caret is drawn at.
pub fn column_at(source: String, offset: Int) -> Int {
  position_at(source, offset).1
}

fn walk_position(
  graphemes: List(String),
  remaining: Int,
  line: Int,
  column: Int,
) -> #(Int, Int) {
  case graphemes, remaining {
    _, budget if budget <= 0 -> #(line, column)
    ["\r\n", ..rest], budget ->
      case budget {
        _ if budget >= 2 -> walk_position(rest, budget - 2, line + 1, 1)
        // An offset between the `\r` and the `\n` sits on the line the pair
        // ends, in the free column after that line's last character.
        _ -> walk_position(rest, budget - 1, line, column)
      }
    ["\r", ..rest], budget -> walk_position(rest, budget - 1, line + 1, 1)
    ["\n", ..rest], budget -> walk_position(rest, budget - 1, line + 1, 1)
    [grapheme, ..rest], budget ->
      walk_position(rest, budget - string.byte_size(grapheme), line, column + 1)
    [], _ -> #(line, column)
  }
}

/// Render the source line(s) containing `span` with carets underneath.
///
/// - A zero-width span (`#(p, p)`) renders a single `^` at column `p`.
/// - A single-line span renders `^` characters spanning the range.
/// - A multi-line span underlines from the start column to the end of the
///   first line, then renders subsequent lines (up to and including the line
///   containing `span.1`) with a row of `^`s underneath each.
pub fn source_context(source: String, span: Span) -> List(String) {
  let #(start, end) = span
  let end = int.max(end, start)
  let bytes = bit_array.from_string(source)
  let lines = split_lines(bytes, bytes, 0, 0, [])
  do_render(lines, start, end, 1, 0, [])
}

// Keep the original byte widths: CRLF is one line ending but two bytes.
// Normalizing source first would invalidate spans after a CRLF.
fn split_lines(source, remaining, start, offset, acc) {
  case remaining {
    <<"\r\n", rest:bits>> ->
      split_lines(source, rest, offset + 2, offset + 2, [
        #(source_line(source, start, offset), 2),
        ..acc
      ])
    <<"\r", rest:bits>> | <<"\n", rest:bits>> ->
      split_lines(source, rest, offset + 1, offset + 1, [
        #(source_line(source, start, offset), 1),
        ..acc
      ])
    <<_, rest:bits>> -> split_lines(source, rest, start, offset + 1, acc)
    _ -> list.reverse([#(source_line(source, start, offset), 0), ..acc])
  }
}

fn source_line(source, start, end) {
  let assert Ok(bytes) = bit_array.slice(source, start, end - start)
  let assert Ok(line) = bit_array.to_string(bytes)
  line
}

fn do_render(
  lines: List(#(String, Int)),
  start: Int,
  end: Int,
  line_num: Int,
  offset: Int,
  acc: List(String),
) -> List(String) {
  case lines {
    [] -> list.reverse(acc)
    [#(line, ending_width), ..rest] -> {
      let line_len = string.byte_size(line)
      let line_end = offset + line_len
      let next_offset = line_end + ending_width
      // Spans and lines are both half open. A span that stops exactly where a
      // line starts does not touch that line, so an unterminated literal at
      // the end of a line is underlined once, not again on the empty line
      // after it. A zero width point belongs to the line it falls on.
      let touches = case start == end, rest {
        True, [] -> start >= offset
        True, _ -> start >= offset && start < next_offset
        False, _ -> start < next_offset && end > offset
      }
      case touches {
        True -> {
          let caret_start = int.max(0, start - offset)
          let caret_end = int.min(line_len, end - offset)
          // Spans are byte ranges, the caret is printed under characters. One
          // conversion, here, at print time: a multi-byte prefix pads with as
          // many spaces as there are characters before the span, and a span of
          // multi-byte text gets one caret per character.
          let col = character_column(line, caret_start)
          let width = case start == end {
            // For a zero-width span at the very start of the range, draw a
            // single caret rather than a zero-width underline.
            True -> 1
            False -> int.max(1, character_column(line, caret_end) - col)
          }
          let rendered = render_line(line_num, line, col, width)
          do_render(rest, start, end, line_num + 1, next_offset, [
            rendered,
            ..acc
          ])
        }
        // A line at or past the end of the span cannot be underlined, and
        // neither can any line after it.
        False ->
          case offset >= end {
            True -> list.reverse(acc)
            False -> do_render(rest, start, end, line_num + 1, next_offset, acc)
          }
      }
    }
  }
}

/// Characters of `line` before the byte at `offset` - the column to pad out
/// before drawing a caret. Walks graphemes and subtracts their byte widths, so
/// any offset is safe (no slicing a codepoint in half) and a combining mark or
/// a joined emoji counts once, which is what the reader sees.
fn character_column(line: String, at: Int) -> Int {
  characters_before(string.to_graphemes(line), at, 0)
}

fn characters_before(graphemes: List(String), budget: Int, count: Int) -> Int {
  case graphemes, budget {
    _, remaining if remaining <= 0 -> count
    [grapheme, ..rest], remaining ->
      characters_before(rest, remaining - string.byte_size(grapheme), count + 1)
    [], _ -> count
  }
}

fn render_line(line_num: Int, line: String, col: Int, width: Int) -> String {
  let num_str = int.to_string(line_num)
  let gutter = " " <> num_str <> " | "
  let blank_gutter = string.repeat(" ", string.length(gutter))
  gutter
  <> line
  <> "\n"
  <> blank_gutter
  <> string.repeat(" ", col)
  <> string.repeat("^", width)
}
