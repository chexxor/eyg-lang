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
