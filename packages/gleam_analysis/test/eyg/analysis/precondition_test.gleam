import eyg/analysis/precondition
import eyg/ir/tree as ir
import gleam/list
import gleeunit/should

// A builtin call as the parser builds it: curried, so two Apply nodes.
fn exp(node: ir.Node(Nil)) -> ir.Expression(Nil) {
  node.0
}

fn call(builtin: String, left: ir.Node(Nil), right: ir.Node(Nil)) -> ir.Node(Nil) {
  ir.apply(ir.apply(ir.builtin(builtin), left), right)
}

pub fn literal_arguments_discharge_the_guard_test() {
  let assert Ok(discharge) =
    call("int_multiply", ir.integer(6), ir.integer(7))
    |> exp
    |> precondition.discharged_call
  should.equal(discharge.builtin, "int_multiply")
  should.equal(discharge.operator, "*")
  should.equal(discharge.arguments, [6, 7])
}

pub fn the_boundary_is_inclusive_test() {
  // 2^53 - 1 is the largest integer the target holds exactly, so the guard would
  // not have fired and the checker may discharge it.
  let assert Ok(discharge) =
    call("int_multiply", ir.integer(9007199254740991), ir.integer(1))
    |> exp
    |> precondition.discharged_call
  should.equal(discharge.arguments, [9007199254740991, 1])
}

pub fn a_product_outside_the_range_is_not_discharged_test() {
  // 2^53 is the first integer the target cannot hold, on either side of zero.
  should.be_error(
    call("int_multiply", ir.integer(4503599627370496), ir.integer(2))
    |> exp
    |> precondition.discharged_call
  )
  should.be_error(
    call("int_multiply", ir.integer(-4503599627370496), ir.integer(2))
    |> exp
    |> precondition.discharged_call
  )
}

pub fn a_argument_that_is_not_a_literal_is_not_discharged_test() {
  should.be_error(
    call("int_multiply", ir.integer(6), ir.variable("x"))
    |> exp
    |> precondition.discharged_call
  )
  should.be_error(
    call("int_multiply", ir.string("6"), ir.integer(7))
    |> exp
    |> precondition.discharged_call
  )
}

pub fn a_partial_application_keeps_the_guard_test() {
  should.be_error(
    ir.builtin("int_multiply")
    |> exp
    |> precondition.discharged_call
  )
  should.be_error(
    ir.apply(ir.builtin("int_multiply"), ir.integer(6))
    |> exp
    |> precondition.discharged_call
  )
}

pub fn only_builtin_with_a_rule_can_be_discharged_test() {
  // int_add has the same precondition, but the pilot ships one builtin.
  should.be_error(
    call("int_add", ir.integer(1), ir.integer(2))
    |> exp
    |> precondition.discharged_call
  )
}

pub fn discharged_calls_lists_every_call_site_test() {
  let term =
    ir.let_(
      "a",
      call("int_multiply", ir.integer(3), ir.integer(4)),
      call("int_multiply", ir.integer(4503599627370496), ir.integer(2)),
    )
  let found = precondition.discharged_calls(term)
  should.equal(list.length(found), 1)
  let assert [first] = found
  should.equal(first.arguments, [3, 4])
}

pub fn a_definition_is_emitted_while_any_call_needs_it_test() {
  let discharged_only = call("int_multiply", ir.integer(6), ir.integer(7))
  should.equal(precondition.needs_definition(discharged_only, "int_multiply"), False)

  let guarded = call("int_multiply", ir.integer(4503599627370496), ir.integer(2))
  should.equal(precondition.needs_definition(guarded, "int_multiply"), True)

  let both =
    ir.let_(
      "a",
      call("int_multiply", ir.integer(6), ir.integer(7)),
      guarded,
    )
  should.equal(precondition.needs_definition(both, "int_multiply"), True)

  // A builtin used as a value, never applied: no proof is possible.
  let passed_as_a_function =
    ir.apply(ir.builtin("list_fold"), ir.builtin("int_multiply"))
  should.equal(precondition.needs_definition(passed_as_a_function, "int_multiply"), True)
}

pub fn an_unrelated_builtin_is_never_dropped_test() {
  // The discharge rule touches only the builtins in its table. A builtin that
  // appears at all keeps its definition, and one that never appears has none.
  let added = call("int_add", ir.integer(1), ir.integer(2))
  should.equal(precondition.needs_definition(added, "int_add"), True)
  should.equal(precondition.needs_definition(added, "int_multiply"), False)
  let multiplied = call("int_multiply", ir.integer(6), ir.integer(7))
  should.equal(precondition.needs_definition(multiplied, "int_add"), False)
  should.equal(list.length(precondition.discharged_calls(multiplied)), 1)
}
