import eyg/interpreter/value as v
import eyg/ir/tree as ir
import gleam/bit_array
import gleam/dict
import gleeunit/should
import lever/value

/// L0.2 tests: every one of the eight interpreter value constructors has a
/// widget, and `to_text` renders the model. These are the evidence for the
/// M0 learn-or-kill signal in lever.md.
fn closure(value: String) -> v.Value(Nil, Nil) {
  v.Closure(param: value, body: #(ir.Variable("x"), Nil), env: [])
}

pub fn integer_test() {
  v.Integer(5)
  |> value.from_value
  |> should.equal(value.Number(5))
}

pub fn string_test() {
  v.String("hi")
  |> value.from_value
  |> should.equal(value.Text("hi"))
}

pub fn binary_test() {
  let bytes = bit_array.from_string("hi")
  v.Binary(bytes)
  |> value.from_value
  |> should.equal(value.Bytes(bytes))
}

pub fn linked_list_test() {
  v.LinkedList([v.Integer(1), v.Integer(2)])
  |> value.from_value
  |> should.equal(value.Rows(items: [value.Number(1), value.Number(2)]))
}

pub fn record_fields_sort_by_name_test() {
  let record =
    v.Record(
      dict.from_list([
        #("zebra", v.Integer(1)),
        #("alpha", v.String("a")),
      ]),
    )
  value.from_value(record)
  |> should.equal(
    value.Form(fields: [
      #("alpha", value.Text("a")),
      #("zebra", value.Number(1)),
    ]),
  )
}

pub fn tagged_test() {
  v.Tagged("red", v.Integer(3))
  |> value.from_value
  |> should.equal(value.Tagged("red", value.Number(3)))
}

pub fn closure_is_inert_test() {
  closure("x")
  |> value.from_value
  |> should.equal(value.Inert("lambda(x)"))
}

pub fn partial_switch_describes_itself_test() {
  v.Partial(switch: v.Builtin("string_uppercase"), arguments: [])
  |> value.from_value
  |> should.equal(value.Inert("builtin string_uppercase"))

  v.Partial(switch: v.Select("name"), arguments: [])
  |> value.from_value
  |> should.equal(value.Inert("select .name"))
}

pub fn to_text_renders_composites_test() {
  let widget =
    v.Record(
      dict.from_list([
        #("name", v.String("eyg")),
        #("count", v.Integer(2)),
        #("tags", v.LinkedList([v.Tagged("a", v.Integer(1))])),
      ]),
    )
    |> value.from_value

  value.to_text(widget)
  |> should.equal("{count: 2, name: \"eyg\", tags: [a(1)]}")
}
