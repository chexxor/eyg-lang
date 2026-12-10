import eyg/ir/tree as ir
import eyg/parser/diagnostic
import gleam/json
import gleam/list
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

/// When the input also reads as a JSON document, the report says so and why
/// the IR reading failed: the tool tries the IR JSON decoder before the text
/// parser, and a silent fallback used to report the text syntax error as if
/// the IR reading had never happened (corpus A10). The text error keeps its
/// message and its caret; the IR reading goes on the hint.
pub fn near_ir_input_says_it_read_as_ir_json_test() {
  let assert Error(failure) =
    source.parse_diagnostic("{\"a\": 1}", source.Code("{\"a\": 1}"), "/work")
  let assert Some(
    "view the syntax guide at https://eyg.run/guides/eyg-syntax-guide; this input also reads as IR JSON, but it has no `0` field",
  ) = failure.hint
}

/// A document that is one field short of IR names the field it is written
/// without, along its path.
pub fn near_ir_input_names_the_field_it_is_written_without_test() {
  let assert Error(failure) =
    source.parse_diagnostic(
      "{\"0\": \"v\"}",
      source.Code("{\"0\": \"v\"}"),
      "/work",
    )
  let assert Some(hint) = failure.hint
  assert string.contains(hint, "it has no `l` field")
}

/// Input that is JSON but not in the shape of a term at all gets the shape
/// claim, not the decoder's own expected/found words.
pub fn json_input_that_is_not_ir_says_the_shape_test() {
  let assert Error(failure) =
    source.parse_diagnostic(
      "{\"0\": \"q\"}",
      source.Code("{\"0\": \"q\"}"),
      "/work",
    )
  let assert Some(hint) = failure.hint
  assert string.contains(hint, "it is not the shape of an IR term")
}

/// Input that is not valid JSON has no IR reading to fail: the text error is
/// the whole story and the hint is the parser's own.
pub fn input_that_is_not_json_keeps_its_own_hint_test() {
  let assert Error(failure) =
    source.parse_diagnostic("{\"a\": 1", source.Code("{\"a\": 1"), "/work")
  let assert Some(
    "view the syntax guide at https://eyg.run/guides/eyg-syntax-guide",
  ) = failure.hint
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

/// The source each node of a parsed document carries, in the order a reader meets
/// the term: the node, then its children as the term has them.
fn node_sources(node: ir.Node(source.Location)) -> List(source.Source) {
  let #(expression, meta) = node
  case expression {
    ir.Lambda(_, body) -> [meta.source, ..node_sources(body)]
    ir.Apply(function, argument) -> [
      meta.source,
      ..list.append(node_sources(function), node_sources(argument))
    ]
    ir.Let(_, value, then) -> [
      meta.source,
      ..list.append(node_sources(value), node_sources(then))
    ]
    _ -> [meta.source]
  }
}

/// A `.eyg.json` document is text a reader can open, so a node read from it is
/// blamed at the bytes it was written with. The document carries no position: the
/// tool recovers it from the document it read.
pub fn a_json_document_blames_each_node_where_it_was_written_test() {
  let text =
    "{\"0\":\"a\",\"f\":{\"0\":\"p\",\"l\":\"Log\"},\"a\":{\"0\":\"s\",\"v\":\"x\"}}"
  let assert Ok(tree) =
    source.parse(text, source.Host("D1.bad_effect.eyg.json"))
  let func_at = 13
  let argument_at = 37
  assert node_sources(tree)
    == [
      source.Text(text, #(0, string.byte_size(text))),
      source.Text(text, #(func_at, 32)),
      source.Text(text, #(argument_at, 54)),
    ]
}

/// A document written over several lines: the line the frame header prints is the
/// line the blamed node is actually on.
pub fn a_multiline_document_blames_the_line_its_node_is_on_test() {
  let text =
    "{\n  \"0\": \"a\",\n  \"f\": {\"0\": \"p\", \"l\": \"Log\"},\n  \"a\": {\"0\": \"s\", \"v\": \"x\"}\n}"
  let assert Ok(tree) = source.parse(text, source.Host("D1.pretty.eyg.json"))
  // Term, then the effect, then the string argument: the argument is what a check
  // failure blames, and it sits on the fourth line of this file.
  let assert [_, _, source.Text(code, span)] = node_sources(tree)
  assert code == text
  assert source.line_at(text, span.0) == 4
}

/// A document whose shape is not the shape of the term it decodes to is still
/// read, and keeps no position: its bytes are not the bytes of the term, so no
/// byte of it is a fair thing to point at.
pub fn a_document_that_is_not_the_term_keeps_no_position_test() {
  let text = "{\"0\":\"u\",\"zzz\":1}"
  let assert Ok(tree) = source.parse(text, source.Host("extra_member.eyg.json"))
  assert node_sources(tree) == [source.Json]
}

/// Text that is not a document is still a syntax error named by the file, which
/// is what it was before any span was recovered.
pub fn text_that_is_not_a_document_is_still_a_parse_failure_test() {
  // An envelope with a brace left off: not JSON, not EYG text.
  let text = "{\"0\":\"a\",\"f\":{\"0\":\"p\",\"l\":\"Log\"}"
  let assert Error(failure) =
    source.parse_diagnostic(text, source.File("/work/broken.eyg.json"), "/work")
  assert failure.stage == diagnostic.Parse
  let assert Some(site) = diagnostic.primary(failure)
  assert site.label == "broken.eyg.json"
}
