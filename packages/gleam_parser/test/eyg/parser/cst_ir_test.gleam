//// W0.4 (weave M0): the `cst -> ir` direction agrees with the parser. The
//// CST is built from `parser.block`'s IR, so `to_ir` recovers it exactly.
//// This pins that recovery on the pure subset. The `ir -> cst` direction is
//// the surgical-edit path (it must preserve the original trivia, which bare
//// IR cannot), so it lands with M1.

import eyg/ir/dag_json
import eyg/parser/cst
import eyg/parser/lexer
import eyg/parser/parser
import eyg/parser/token as t
import gleam/option.{Some}
import gleeunit/should

fn assert_agrees(text: String) -> Nil {
  let tokens =
    text
    |> lexer.lex()
    |> t.drop_whitespace()
    |> t.drop_comments()
  let expected = case parser.block(tokens, []) {
    Ok(#(node, [])) -> node
    Ok(_) -> panic as "test: parser left trailing tokens"
    Error(_) -> panic as "test: parser.block failed on valid input"
  }
  let actual = case cst.parse(text) {
    Ok(parsed) -> parsed
    Error(_) -> panic as "test: cst.parse failed on valid input"
  }
  let assert Some(actual_node) = cst.to_ir(actual)
  dag_json.to_string(actual_node)
  |> should.equal(dag_json.to_string(expected))
}

pub fn to_ir_agrees_simple_test() {
  assert_agrees("let x = 1")
}

pub fn to_ir_agrees_let_chain_test() {
  assert_agrees("let x = 1\nlet y = !int_add(x, 2)\ny")
}

pub fn to_ir_agrees_record_test() {
  assert_agrees("let person = {name: \"Alice\", age: 30}\nperson.name")
}

pub fn to_ir_agrees_match_test() {
  assert_agrees(
    "match !int_compare(5, 3) {\n  Lt(_) -> { -1 }\n  | (other) -> { 1 }\n}",
  )
}

pub fn to_ir_agrees_destructure_test() {
  assert_agrees("let {name, age} = person\n{name}")
}
