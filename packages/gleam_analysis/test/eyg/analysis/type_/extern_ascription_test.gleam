import eyg/analysis/type_/extern_ascription
import eyg/analysis/type_/isomorphic as t
import gleeunit/should

pub fn unit_to_string_test() {
  extern_ascription.parse("(Unit) -> String")
  |> should.be_ok()
  |> should.equal(t.Fun(t.unit, t.Empty, t.String))
}

pub fn bare_string_test() {
  extern_ascription.parse("String")
  |> should.be_ok()
  |> should.equal(t.String)
}

pub fn int_maps_to_integer_test() {
  extern_ascription.parse("Int")
  |> should.be_ok()
  |> should.equal(t.Integer)
  extern_ascription.parse("Integer")
  |> should.be_ok()
  |> should.equal(t.Integer)
}

pub fn arrow_chain_is_right_associative_test() {
  // `A -> B -> C` is `A -> (B -> C)`.
  extern_ascription.parse("Unit -> String -> Integer")
  |> should.be_ok()
  |> should.equal(t.Fun(t.unit, t.Empty, t.Fun(t.String, t.Empty, t.Integer)))
}

pub fn unknown_name_is_a_fault_test() {
  extern_ascription.parse("Widget")
  |> should.be_error()
  |> should.equal(extern_ascription.UnknownType(name: "Widget"))
}

pub fn empty_group_is_unit_test() {
  extern_ascription.parse("()")
  |> should.be_ok()
  |> should.equal(t.unit)
}

pub fn missing_name_is_unexpected_test() {
  extern_ascription.parse("")
  |> should.be_error()
  |> should.equal(extern_ascription.Unexpected(text: ""))
}
