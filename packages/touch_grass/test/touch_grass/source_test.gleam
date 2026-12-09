import eyg/parser/diagnostic
import gleam/json
import gleam/option.{Some}
import gleam/string
import touch_grass/source

// A span is a byte range, a line is a text idea. `line_at` walks the bytes so
// the frame header `file:line` agrees with the excerpt the parser prints under
// it. Multi-byte text before the failure must not push the number up.

pub fn line_at_counts_bytes_not_characters_test() {
  // `let x = "ééééé"` is 20 bytes of line 1, then `let y = 1`, then `u` at
  // byte 31 - the third line, whatever the characters cost.
  let code = "let x = \"ééééé\"\nlet y = 1\nu"
  assert string.byte_size(code) == 32
  assert source.line_at(code, 31) == 3
}

pub fn line_at_with_four_byte_characters_test() {
  // `let x = "😀"` is 14 bytes (the emoji costs four), so `u` on line 2 starts
  // at byte 15.
  let code = "let x = \"😀\"\nu"
  assert string.byte_size(code) == 16
  assert source.line_at(code, 15) == 2
  assert source.line_at(code, 14) == 1
}

pub fn line_at_first_line_and_zero_offset_test() {
  let code = "let x = \"ééééé\"\nu"
  assert source.line_at(code, 0) == 1
  assert source.line_at(code, 9) == 1
  // The byte just past the closing quote is the line ending itself.
  assert source.line_at(code, 20) == 1
  assert source.line_at(code, 21) == 2
}

pub fn line_at_empty_source_is_zero_test() {
  assert source.line_at("", 0) == 0
  assert source.line_at("", 5) == 0
}

pub fn line_at_offset_past_the_end_is_the_last_line_test() {
  let code = "a\nb"
  assert source.line_at(code, 2) == 2
  assert source.line_at(code, 99) == 2
}

pub fn line_at_crlf_is_one_line_ending_of_two_bytes_test() {
  // `a\r\nb`: the `\r` is byte 1, the `\n` byte 2, `b` byte 3. Counting the
  // `\r\n` as one break is what keeps the header on the same line as the
  // excerpt rendered from the same bytes.
  let code = "a\r\nb"
  assert source.line_at(code, 1) == 1
  assert source.line_at(code, 2) == 1
  assert source.line_at(code, 3) == 2
}

pub fn line_at_lone_carriage_return_is_a_line_ending_test() {
  // `location.source_context` treats a lone `\r` as a line ending too. Slicing
  // by characters only agreed with it when the source was pure ASCII.
  let code = "é\rb"
  assert source.line_at(code, 2) == 1
  assert source.line_at(code, 3) == 2
}

/// A syntax error read from a file names the file and the bytes, in the same
/// container a check failure or a runtime failure uses.
pub fn parse_diagnostic_names_the_file_it_read_test() {
  let assert Error(failure) =
    source.parse_diagnostic("let x 5", source.File("/work/a.eyg"), "/work")
  assert failure.stage == diagnostic.Parse
  let assert Some(site) = diagnostic.primary(failure)
  // The label is the path as the reader writes it, the way every other stage's
  // label is built.
  assert site.label == "a.eyg"
  assert site.span == #(6, 7)
  assert site.code == "let x 5"
  // One row naming the file, then the excerpt the parser can draw.
  assert diagnostic.render([failure])
    == "error: expected `=` after let binding name at position 6\nhint: let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`\n\n→ in a.eyg:1\n 1 | let x 5\n           ^"
}

/// The machine form of the same failure: a tool gets the file, the byte span and
/// the line and column of a syntax error, not only a rendered string.
pub fn parse_diagnostic_encodes_as_json_test() {
  let assert Error(failure) =
    source.parse_diagnostic("let x 5", source.File("/work/a.eyg"), "/work")
  json.to_string(diagnostic.to_json([failure]))
  == "[{\"stage\":\"parse\",\"message\":\"expected `=` after let binding name at position 6\",\"hint\":\"let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`\",\"sites\":[{\"role\":\"primary\",\"label\":\"a.eyg\",\"span\":[6,7],\"mapping\":\"text\",\"detail\":null,\"line\":1,\"column\":7}]}]"
}

/// Inline source has a name too, the same one every other stage gives it.
pub fn parse_diagnostic_labels_inline_source_test() {
  let assert Error(failure) =
    source.parse_diagnostic("[1, 2", source.Code("[1, 2"), "/work")
  let assert Some(site) = diagnostic.primary(failure)
  assert site.label == "<inline>"
}

/// A running program's `!parse(...)` failure keeps the text it had: the effect
/// surface encodes a String, and naming a file there would be a different
/// report from the one the tool prints.
pub fn parse_failure_text_for_effects_is_unchanged_test() {
  let assert Error(text) = source.parse("let x 5", source.Inline)
  assert string.contains(text, "error: expected `=` after let binding name")
  assert string.contains(text, " 1 | let x 5")
  // No file row: the effect surface has no file to name.
  assert !string.contains(text, "→ in")
}
