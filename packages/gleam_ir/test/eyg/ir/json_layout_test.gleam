//// The bytes of every value in a JSON document.
////
//// A span here is a byte offset into the text as written, half open. Every
//// expectation below is built from the bytes of the text that comes before the
//// value it points at, so the arithmetic is the document's own rather than a
//// number counted by hand.

import eyg/ir/json_layout
import gleam/bit_array
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should

/// The layout of text that is a document.
fn layout(document: String) -> json_layout.Value {
  json_layout.read(document) |> should.be_ok
}

/// The members of the top object, as written.
fn members_of(document: String) -> List(#(String, json_layout.Value)) {
  case layout(document).kind {
    json_layout.Object(fields) -> fields
    _ -> []
  }
}

/// The span of the value written under a path of member names. A member that is
/// not there reads as `#(-1, -1)`, which fails whatever was asserting about it.
fn span_of(document: String, path: List(String)) -> #(Int, Int) {
  let found =
    list.fold(path, Ok(layout(document)), fn(found, name) {
      use value <- result.try(found)
      json_layout.member(value, name)
    })
  case found {
    Ok(value) -> value.span
    Error(_) -> #(-1, -1)
  }
}

/// The bytes a span covers: cut out of the document, this is the value.
fn covered(document: String, span: #(Int, Int)) -> String {
  let #(from, to) = span
  document
  |> bit_array.from_string
  |> bit_array.slice(at: from, take: to - from)
  |> result.try(bit_array.to_string)
  |> result.unwrap("")
}

pub fn object_spans_test() {
  let func = "{\"0\":\"p\",\"l\":\"Log\"}"
  let argument = "{\"0\":\"s\",\"v\":\"x\"}"
  let text = "{\"0\":\"a\",\"f\":" <> func <> ",\"a\":" <> argument <> "}"
  let func_at = string.byte_size("{\"0\":\"a\",\"f\":")
  let argument_at =
    func_at + string.byte_size(func) + string.byte_size(",\"a\":")

  should.equal(span_of(text, []), #(0, string.byte_size(text)))
  should.equal(span_of(text, ["f"]), #(
    func_at,
    func_at + string.byte_size(func),
  ))
  should.equal(span_of(text, ["a"]), #(
    argument_at,
    argument_at + string.byte_size(argument),
  ))
  should.equal(covered(text, span_of(text, ["f"])), func)
  should.equal(covered(text, span_of(text, ["a", "v"])), "\"x\"")
  // The tag member is a value too: blame lands on the object, not on a name.
  should.equal(covered(text, span_of(text, ["0"])), "\"a\"")
}

pub fn members_pair_by_name_test() {
  // The same term with its members written in the other order. The codec sorts
  // members when it writes, so a reader that counts positions instead of looking
  // names up would blame the wrong node.
  let func = "{\"0\":\"p\",\"l\":\"Log\"}"
  let argument = "{\"0\":\"s\",\"v\":\"x\"}"
  let text = "{\"0\":\"a\",\"a\":" <> argument <> ",\"f\":" <> func <> "}"
  let argument_at = string.byte_size("{\"0\":\"a\",\"a\":")
  let func_at =
    argument_at + string.byte_size(argument) + string.byte_size(",\"f\":")

  should.equal(span_of(text, ["f"]), #(
    func_at,
    func_at + string.byte_size(func),
  ))
  should.equal(span_of(text, ["a"]), #(
    argument_at,
    argument_at + string.byte_size(argument),
  ))
  should.equal(covered(text, span_of(text, ["f"])), func)
  should.equal(covered(text, span_of(text, ["a"])), argument)
}

pub fn quoted_text_span_test() {
  // As written in the document: a backslash escaped quote, then a \u escape.
  // Neither ends the string and neither is a value of its own.
  let value = "\"say \\\"hi\\\" \u{5c}u00e9\""
  let text = "{\"0\":\"s\",\"v\":" <> value <> "}"
  let at = string.byte_size("{\"0\":\"s\",\"v\":")

  should.equal(span_of(text, ["v"]), #(at, at + string.byte_size(value)))
  should.equal(covered(text, span_of(text, ["v"])), value)
  should.equal(span_of(text, []), #(0, string.byte_size(text)))
}

pub fn multi_byte_characters_are_not_cut_test() {
  // A combining mark hanging off a letter, a 4 byte emoji, a 2 byte letter: the
  // cursor moves by the width of each grapheme, never by one.
  let value = "\"a\u{301} \u{1F600} \u{e9}\""
  let text = "{\"0\":\"s\",\"v\":" <> value <> "}"
  let at = string.byte_size("{\"0\":\"s\",\"v\":")

  should.equal(string.byte_size(value), 13)
  should.equal(span_of(text, ["v"]), #(at, string.byte_size(text) - 1))
  should.equal(covered(text, span_of(text, ["v"])), value)
  should.equal(covered(text, span_of(text, [])), text)
}

pub fn whitespace_advances_by_bytes_test() {
  // A file written with CRLF and a tab, and a newline after the document: the
  // offsets are absolute in the bytes of the file, and the span of a value ends
  // where the value ends, not at the end of the line.
  let text = "{\r\n\t\"0\": \"u\"\r\n}\r\n"
  let at = string.byte_size("{\r\n\t\"0\": ")

  should.equal(span_of(text, []), #(0, string.byte_size(text) - 2))
  should.equal(span_of(text, ["0"]), #(at, at + 3))
  should.equal(covered(text, span_of(text, ["0"])), "\"u\"")
  // The bytes of the object include its own interior whitespace: only what sits
  // after the closing brace is outside it.
  should.equal(covered(text, span_of(text, [])), "{\r\n\t\"0\": \"u\"\r\n}")
}

pub fn array_spans_test() {
  let text = "[1, -2.5, 0e1, true, false, null, \"x\"]"
  let elements = case layout(text).kind {
    json_layout.Array(elements) -> elements
    _ -> []
  }

  should.equal(list.length(elements), 7)
  should.equal(span_of(text, []), #(0, string.byte_size(text)))
  // The offsets, counted in the bytes of the document as it was written.
  should.equal(list.map(elements, fn(element) { element.span.0 }), [
    1, 4, 10, 15, 21, 28, 34,
  ])
  should.equal(list.map(elements, fn(element) { element.span.1 }), [
    2, 8, 13, 19, 26, 32, 37,
  ])
  should.equal(list.map(elements, fn(element) { covered(text, element.span) }), [
    "1",
    "-2.5",
    "0e1",
    "true",
    "false",
    "null",
    "\"x\"",
  ])
}

pub fn duplicate_members_are_kept_test() {
  // Both are recorded, so the shape check can refuse the document instead of
  // picking one of them and guessing which node the reader meant.
  let names =
    members_of("{\"0\":\"u\",\"0\":\"c\"}")
    |> list.map(fn(field) {
      let #(name, _value) = field
      name
    })
  should.equal(names, ["0", "0"])
}

pub fn unreadable_documents_claim_no_positions_test() {
  should.be_error(json_layout.read(""))
  should.be_error(json_layout.read("   "))
  // Two documents, or one document and some text after it: not a document.
  should.be_error(json_layout.read("{\"0\":\"u\"}{\"0\":\"c\"}"))
  should.be_error(json_layout.read("{\"0\":\"u\"} oops"))
  should.be_error(json_layout.read("\"unterminated"))
  should.be_error(json_layout.read("{\"0\":\"u\""))
  should.be_error(json_layout.read("{\"0\" \"u\"}"))
  should.be_error(json_layout.read("{}}"))
  // A comma promises another member.
  should.be_error(json_layout.read("{\"0\":\"u\",}"))
  should.be_error(json_layout.read("[1,]"))
  should.be_error(json_layout.read("[,]"))
  // A word is a word: `truxe` is not `true`.
  should.be_error(json_layout.read("{\"0\":truxe}"))
  should.be_error(json_layout.read("{\"0\":tru}x"))
}

pub fn a_name_spelled_with_an_escape_is_not_a_name_test() {
  // The layout keeps a name as it was written, so an escaped one is not the member
  // any node of this grammar is looking for.
  let text = "{\"\\\"0\":\"u\"}"
  let names =
    members_of(text)
    |> list.map(fn(field) {
      let #(name, _value) = field
      name
    })
  should.equal(names, ["\\\"0"])
  should.be_error(json_layout.member(layout(text), "0"))
}

pub fn member_lookups_that_are_not_there_test() {
  should.be_error(json_layout.member(layout("{\"0\":\"u\"}"), "b"))
  // A scalar has no members to look in.
  should.be_error(json_layout.member(layout("[1, 2]"), "0"))
  // An empty object and an empty array are layouts, not errors.
  should.equal(span_of("{}", []), #(0, 2))
  should.equal(span_of("[]", []), #(0, 2))
}
