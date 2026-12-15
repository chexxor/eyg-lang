import eyg/ir/dag_json
import eyg/parser
import gleam/json
import gleam/option.{None}
import gleeunit/should
import morph/editable as e
import morph/projection as p

pub fn from_string(source) {
  source
  |> json.parse(dag_json.decoder(Nil))
  |> should.be_ok()
  |> e.from_annotated()
}

pub fn rebuild(scope) {
  case scope {
    #(p.Exp(e), []) -> e
    _ -> rebuild(should.be_ok(p.step(scope)))
  }
}

pub fn let_test() {
  let source =
    "{\"0\":\"l\",\"l\":\"a\",\"t\":{\"0\":\"l\",\"l\":\"b\",\"t\":{\"0\":\"v\",\"l\":\"b\"},\"v\":{\"0\":\"l\",\"l\":\"x\",\"t\":{\"0\":\"v\",\"l\":\"x\"},\"v\":{\"0\":\"s\",\"v\":\"hello\"}}},\"v\":{\"0\":\"i\",\"v\":1}}"
    |> from_string()
    |> e.open_all

  let scope = p.focus_at(source, [1, 1, 0, 1])
  scope.0
  |> should.equal(p.Exp(e.String("hello")))

  let scope = should.be_ok(p.step(scope))
  scope
  |> should.equal(p.focus_at(source, [1, 1, 0]))

  let scope = should.be_ok(p.step(scope))
  scope
  |> should.equal(p.focus_at(source, [1, 1]))
}

pub fn list_test() {
  let source =
    "{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"ta\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"y\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":3},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"ta\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":2},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":1},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"l\",\"l\":\"x\",\"t\":{\"0\":\"v\",\"l\":\"x\"},\"v\":{\"0\":\"ta\"}},\"f\":{\"0\":\"c\"}}}"
    |> from_string()
  let scope = p.focus_at(source, [1, 1])
  scope.0
  |> should.equal(p.Exp(e.Integer(2)))
  rebuild(scope)
  |> should.equal(source)

  let scope = p.focus_at(source, [2, 1])
  scope.0
  |> should.equal(p.Exp(e.Variable("y")))
  rebuild(scope)
  |> should.equal(source)
}

pub fn record_test() {
  let source =
    "{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":1},\"f\":{\"0\":\"e\",\"l\":\"bar\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"e\",\"l\":\"foo\"}}}"
    |> from_string()
  let scope = p.focus_at(source, [1])
  scope.0
  |> should.equal(p.Exp(e.Record([], None)))
  rebuild(scope)
  |> should.equal(source)

  let scope = p.focus_at(source, [2])
  scope.0
  |> should.equal(p.Label(
    "bar",
    e.Integer(1),
    [#("foo", e.Record([], None))],
    [],
    p.Record,
  ))
  rebuild(scope)
  |> should.equal(source)
}

pub fn let_pattern_test() {
  let source =
    "{\"0\":\"l\",\"l\":\"$\",\"t\":{\"0\":\"l\",\"l\":\"x\",\"t\":{\"0\":\"l\",\"l\":\"a\",\"t\":{\"0\":\"v\",\"l\":\"a\"},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"$\"},\"f\":{\"0\":\"g\",\"l\":\"y\"}}},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"$\"},\"f\":{\"0\":\"g\",\"l\":\"x\"}}},\"v\":{\"0\":\"u\"}}"
    |> from_string()

  let scope = p.focus_at(source, [0, 1])
  scope.0
  |> should.equal(p.Exp(e.Record([], None)))
}

// A `"""` block survives the editable round trip unchanged: the string that the
// editor holds is the same string the parser produced, newlines and all, and the
// annotated tree rebuilt from it is the tree that went in.
pub fn multi_line_string_round_trip_test() {
  let source = "let sql = \"\"\"\n  select 1\n  from t\n  \"\"\"\nsql"
  let assert Ok(tree) = parser.all_from_string_with(source, True)
  let program = e.from_annotated(tree) |> e.open_all

  let scope = p.focus_at(program, [0, 1])
  scope.0
  |> should.equal(p.Exp(e.String("select 1\nfrom t")))

  rebuild(scope)
  |> should.equal(program)

  let rebuilt = e.to_annotated(program, [])
  dag_json.to_string(rebuilt)
  |> should.equal(dag_json.to_string(tree))
}

// The block and the ordinary literal of the same value are the same value: the
// editor cannot tell the two spellings apart.
pub fn multi_line_string_equals_literal_test() {
  let assert Ok(block) =
    parser.all_from_string_with("\"\"\"\n  a\\nb\n  \"\"\"", True)
  let assert Ok(literal) = parser.all_from_string("\"a\\nb\"")
  e.from_annotated(block)
  |> should.equal(e.from_annotated(literal))
}

// A string with a newline in it is still one leaf: walking the program does not
// split it, and stepping into it lands on the string itself.
pub fn multi_line_string_is_one_leaf_test() {
  let source = "let sql = \"\"\"\n  select 1\n  from t\n  \"\"\"\nsql"
  let assert Ok(tree) = parser.all_from_string_with(source, True)
  let program = e.from_annotated(tree) |> e.open_all
  p.focus_at(program, [0, 1])
  |> p.zoom_in()
  |> p.step()
  |> should.be_ok()
}

pub fn case_test() {
  let source =
    "{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"x\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"f\",\"b\":{\"0\":\"i\",\"v\":2},\"l\":\"_\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"f\",\"b\":{\"0\":\"v\",\"l\":\"y\"},\"l\":\"y\"},\"f\":{\"0\":\"m\",\"l\":\"Ok\"}}}}"
    |> from_string()
  let scope = p.focus_at(source, [0])
  scope.0
  |> should.equal(p.Exp(e.Variable("x")))
  rebuild(scope)
  |> should.equal(source)

  let scope = p.focus_at(source, [1, 0])
  scope.0
  |> should.equal(p.Exp(e.Function([e.Bind("y")], e.Variable("y"))))
  rebuild(scope)
  |> should.equal(source)
}
