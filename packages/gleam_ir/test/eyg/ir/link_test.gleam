import eyg/ir/dag_json
import eyg/ir/link
import eyg/ir/tree as ir
import gleeunit/should

// Change B of the module-as-lambda proposal (PROPOSAL.md §3): coverage,
// shape, fill — pure transforms over existing IR nodes, in the loader's
// order, with the loader's wording.

pub fn coverage_reports_the_first_undefined_extern_test() {
  let declarations = [
    #("http", "(Unit) -> String"),
    #("clock", "(Unit) -> Int"),
    #("db", "Unit"),
  ]
  should.equal(
    link.first_undefined(declarations, ["http", "clock", "db"]),
    Ok(Nil),
  )
  should.equal(link.first_undefined(declarations, ["http"]), Error("clock"))
  should.equal(
    link.first_undefined(declarations, ["clock", "db"]),
    Error("http"),
  )
  should.equal(link.first_undefined(declarations, []), Error("http"))
  should.equal(link.first_undefined([], []), Ok(Nil))
}

pub fn the_report_uses_the_loader_wording_test() {
  should.equal(
    link.report(link.UndefinedSymbol("clock")),
    "link error: undefined symbol: clock",
  )
  // Change C4: the shape refusal carries the answer's position - the
  // rendered line:column of the part that does not fit, in the answer's own
  // source. A byte offset never reaches the message.
  should.equal(
    link.report(link.ShapeMismatch("clock", "(Unit) -> Int", "a string", "1:1")),
    "link error: the answer for `clock` at 1:1 does not fit its ascription `(Unit) -> Int` (found a string)",
  )
  // No position: the wording drops the `at` clause rather than printing it empty.
  should.equal(
    link.report(link.ShapeMismatch("clock", "(Unit) -> Int", "a string", "")),
    "link error: the answer for `clock` does not fit its ascription `(Unit) -> Int` (found a string)",
  )
}

pub fn a_function_ascription_needs_a_callable_answer_test() {
  let declaration = #("clock", "(Unit) -> Int")
  should.equal(
    link.shape(declaration, ir.Lambda("unit", ir.empty()), "1:1"),
    Ok(Nil),
  )
  should.equal(
    link.shape(declaration, ir.Builtin("string_append"), "1:1"),
    Ok(Nil),
  )
  // The v5 failing-shape case: a String where (Unit) -> Int is ascribed.
  should.equal(
    link.shape(declaration, ir.String("noon"), "1:1"),
    Error(link.ShapeMismatch("clock", "(Unit) -> Int", "a string", "1:1")),
  )
}

pub fn a_non_function_ascription_rejects_a_function_test() {
  should.equal(
    link.shape(#("clock", "Int"), ir.Lambda("unit", ir.empty()), "1:1"),
    Error(link.ShapeMismatch("clock", "Int", "a function", "1:1")),
  )
  should.equal(link.shape(#("clock", "Int"), ir.Integer(9000), "1:1"), Ok(Nil))
  // An ascription this pass cannot judge structurally is not a failure;
  // checking it fully is the type checker's job (Change C).
  should.equal(link.shape(#("clock", "Int"), ir.Variable("x"), "1:1"), Ok(Nil))
}

pub fn fill_replaces_the_named_vacant_binding_test() {
  let answer = ir.lambda("unit", ir.string("Welcome, "))
  let module = ir.block([#("http", ir.vacant())], ir.variable("http"))
  let filled = link.fill([#("http", answer)], module)
  should.equal(
    dag_json.to_string(filled),
    dag_json.to_string(ir.block([#("http", answer)], ir.variable("http"))),
  )
}

pub fn an_unanswered_extern_stays_vacant_test() {
  // Fill with no answer leaves the binding untouched: the module still
  // carries the Vacant node, so evaluating it fails with the existing todo
  // condition — the loud failure Change A specified.
  let module = ir.block([#("clock", ir.vacant())], ir.variable("clock"))
  should.equal(
    dag_json.to_string(link.fill([], module)),
    "{\"0\":\"l\",\"l\":\"clock\",\"t\":{\"0\":\"v\",\"l\":\"clock\"},\"v\":{\"0\":\"z\"}}",
  )
}

pub fn fill_replaces_the_binding_a_nested_use_site_names_test() {
  // The extern's binding is filled; the use site `clock({})` names the
  // binding and stays as it is, resolving through the scope at evaluation,
  // exactly as a `let` does.
  let answer = ir.lambda("unit", ir.integer(9000))
  let use_site = ir.apply(ir.variable("clock"), ir.empty())
  let module =
    ir.block(
      [#("clock", ir.vacant())],
      ir.record([
        #("f", ir.lambda("unit", use_site)),
      ]),
    )
  let expected =
    ir.block(
      [#("clock", answer)],
      ir.record([#("f", ir.lambda("unit", use_site))]),
    )
  should.equal(
    dag_json.to_string(link.fill([#("clock", answer)], module)),
    dag_json.to_string(expected),
  )
}

pub fn fill_reaches_vacant_bindings_nested_in_lambdas_test() {
  // A Vacant binding nested inside a lambda body is filled like any other:
  // fill walks every child, and the filled answer is itself not re-walked.
  let answer = ir.string("ready")
  let nested = #(ir.Let("status", ir.vacant(), ir.variable("status")), Nil)
  let module = #(ir.Lambda("unit", nested), Nil)
  let filled = link.fill([#("status", answer)], module)
  let expected = #(
    ir.Lambda("unit", #(ir.Let("status", answer, ir.variable("status")), Nil)),
    Nil,
  )
  should.equal(dag_json.to_string(filled), dag_json.to_string(expected))
}
