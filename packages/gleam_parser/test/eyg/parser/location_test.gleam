import eyg/parser/location

// Spans are byte ranges and the renderer walks bytes to find them, but the
// caret is printed under characters. These tests are the geometry rule: the
// number of carets is the number of characters the span covers, and the padding
// is the number of characters before it - not their byte counts. The gutter is
// `" N | "`, so a caret at character column 0 sits at index 5 of the caret row.

pub fn single_line_span_underlines_its_characters_test() {
  let source = "let n = 1"
  assert location.source_context(source, #(4, 5))
    == [" 1 | let n = 1\n         ^"]
}

pub fn zero_width_span_gets_one_caret_test() {
  let source = "let x 5"
  assert location.source_context(source, #(6, 6))
    == [" 1 | let x 5\n           ^"]
}

pub fn multibyte_prefix_pads_with_characters_not_bytes_test() {
  // `é` costs two bytes each, so `u` is byte 21 while it is the first character
  // of its line: the caret sits under it, not five columns to the right.
  let source = "let x = \"ééééé\"\nu"
  assert location.source_context(source, #(21, 22)) == [" 2 | u\n     ^"]
}

pub fn four_byte_prefix_pads_with_one_character_test() {
  let source = "let x = \"😀\"\nlet y = u"
  assert location.source_context(source, #(23, 24))
    == [" 2 | let y = u\n             ^"]
}

pub fn span_over_multibyte_text_gets_one_caret_per_character_test() {
  // Bytes 9..13 are the first two `é` of the string literal: two characters, so
  // two carets, not four.
  let source = "let x = \"ééééé\""
  assert location.source_context(source, #(9, 13))
    == [" 1 | let x = \"ééééé\"\n              ^^"]
}

pub fn multiline_span_underlines_to_the_end_of_the_first_line_test() {
  // The documented multi-line rule: from the start column to the end of the
  // first line, then carets under each further line the span reaches.
  let source = "let x = 1\nlet y = 2"
  assert location.source_context(source, #(8, 14))
    == [
      " 1 | let x = 1\n             ^",
      " 2 | let y = 2\n     ^^^^",
    ]
}

pub fn combining_mark_counts_as_one_character_test() {
  // `e` + U+0301 is one grapheme and three bytes: one caret, under the rendered
  // character rather than after its second codepoint.
  let source = "let e\u{0301} = 1"
  assert location.source_context(source, #(4, 7))
    == [" 1 | let e\u{0301} = 1\n         ^"]
}

pub fn crlf_keeps_its_two_bytes_and_one_line_number_test() {
  // The `\r\n` is two bytes of line ending: line 2 starts at byte 3 and the
  // caret under `b` is at the first character column.
  let source = "a\r\nb"
  assert location.source_context(source, #(3, 4)) == [" 2 | b\n     ^"]
}

pub fn span_on_a_line_ending_stays_on_the_line_it_ends_test() {
  // Byte 1 is the `\r` of the line ending; the row rendered is line 1, which is
  // what `line_at` reports for the same byte.
  let source = "a\r\nb"
  assert location.source_context(source, #(1, 2)) == [" 1 | a\n      ^"]
}

pub fn empty_span_marker_is_recognised_test() {
  assert location.is_empty(#(0, 0))
  assert location.is_empty(#(1, 1)) == False
}

pub fn line_at_counts_bytes_not_characters_test() {
  // Two 4-byte emoji on line 1: `u` is byte 29 and character 0 of line 3.
  let source = "let x = \"😀😀\"\nlet y = 1\nu"
  assert location.line_at(source, 0) == 1
  assert location.line_at(source, 18) == 1
  assert location.line_at(source, 19) == 2
  assert location.line_at(source, 29) == 3
  assert location.line_at("", 0) == 0
}

pub fn line_at_numbers_the_row_it_renders_test() {
  // The frame header a diagnostic prints and the excerpt under it come from one
  // byte walk, which is why the corpus G1 case cannot name one line in the
  // header and another in the excerpt.
  let source = "let x = \"😀😀\"\nlet y = 1\nu"
  assert location.line_at(source, 29) == 3
  assert location.source_context(source, #(29, 30)) == [" 3 | u\n     ^"]
}

pub fn position_at_reports_the_line_and_the_caret_column_test() {
  // Byte 6 is where a zero-width span sits in `let x 5`, and the caret printed
  // for it is the 7th character of the row. The machine form reports this pair,
  // so a tool points at the same place the text shows.
  assert location.position_at("let x 5", 6) == #(1, 7)
  assert location.column_at("let x 5", 6) == 7
  // A 4-byte emoji costs one character: `u` is byte 21, character 1 of line 2.
  let source = "let x = \"ééééé\"\nu"
  assert location.position_at(source, 21) == #(2, 1)
  // `e` + U+0301 is one grapheme of three bytes: byte 4 is character 5.
  assert location.position_at("let e\u{0301} = 1", 4) == #(1, 5)
  assert location.position_at("", 0) == #(0, 0)
}

pub fn position_at_and_the_excerpt_agree_on_a_line_ending_test() {
  // `\r\n` is one ending of two bytes: the caret drawn for a span starting at
  // the `\r` is under the `\r`'s own column on the line that ends, and the
  // pair names the same column for both of its bytes.
  let source = "a\r\nb"
  assert location.position_at(source, 1) == #(1, 2)
  assert location.position_at(source, 2) == #(1, 2)
  assert location.position_at(source, 3) == #(2, 1)
  assert location.source_context(source, #(1, 2)) == [" 1 | a\n      ^"]
}
