//// W0.3 (weave M0): the kill-gate property - `render(parse(text)) == text`
//// byte for byte. Every leaf of the CST slices the original text by span,
//// so equality proves the leaves tile the input exactly: no byte lost
//// (gaps), no byte duplicated (overlaps), no byte re-encoded from a decoded
//// payload (the W0.1 escape hole).

import eyg/parser/cst
import gleam/result
import gleeunit/should

fn roundtrip(text: String) -> Nil {
  text
  |> cst.parse
  |> should.be_ok
  |> cst.render
  |> should.equal(text)
}

pub fn roundtrip_simple_test() {
  roundtrip("let x = 1")
}

pub fn roundtrip_let_chain_test() {
  roundtrip("let x = 1\nlet y = 2\n!int_add(x, y)")
}

pub fn roundtrip_leading_comment_test() {
  roundtrip("// the program\nlet x = 1")
}

pub fn roundtrip_trailing_comment_test() {
  roundtrip("let x = 1 // trailing\n")
}

pub fn roundtrip_comment_at_eof_test() {
  // 25 of 30 corpus files end with a comment and no newline.
  roundtrip("let x = 1\nlet y = 2 // done")
}

pub fn roundtrip_comment_between_tokens_test() {
  roundtrip("let x // about x\n=\n1 // about 1\n")
}

pub fn roundtrip_crlf_test() {
  roundtrip("let x = 1\r\nlet y = 2\r\n")
}

pub fn roundtrip_escaped_string_test() {
  // The W0.1 hole: the payload decodes `\n` to a real newline, so rendering
  // from payloads would lose bytes. Slicing the original span does not.
  roundtrip("let log = \"info: started\\nwarn: slow\"")
}

pub fn roundtrip_non_ascii_test() {
  roundtrip("let name = \"héllo wörld → 日本\"")
}

pub fn roundtrip_record_test() {
  roundtrip("let person = { name: \"Alice\", age: 30 }")
}

pub fn roundtrip_empty_record_test() {
  roundtrip("let empty = {}")
}

pub fn roundtrip_list_test() {
  roundtrip("let xs = [1, 2, 3]")
}

pub fn roundtrip_lambda_test() {
  roundtrip("let double = (x) -> { !int_add(x, x) }")
}

pub fn roundtrip_todo_test() {
  roundtrip("let pending = todo")
}

pub fn roundtrip_perform_test() {
  roundtrip("perform Log(\"hi\")")
}

pub fn roundtrip_destructure_test() {
  roundtrip("let {name, age} = person\n{name}")
}

pub fn roundtrip_extern_test() {
  roundtrip("extern clock : (Unit) -> String\nclock(\"\")")
}

pub fn roundtrip_match_test() {
  roundtrip(
    "match !int_compare(5, 3) {\n  Lt(_) -> { -1 }\n  Eq(_) -> { 0 }\n  | (other) -> { 1 }\n}",
  )
}

pub fn roundtrip_infix_chain_test() {
  roundtrip("let infixl 6 add = (x, y) -> { !int_add(x, y) }\n10 add 3 add 2")
}

pub fn roundtrip_deeply_nested_test() {
  roundtrip("let a = { x: { y: { z: 1 } } }\na")
}

pub fn invalid_escape_is_not_a_roundtrip_input_test() {
  // The W0.1 second hole: an invalid escape truncates the token stream, so
  // the parse fails and no CST exists. Malformed strings are diagnostics
  // (M1), never round-trip inputs.
  "let s = \"a\\q\""
  |> cst.parse
  |> result.is_error
  |> should.equal(True)
}
