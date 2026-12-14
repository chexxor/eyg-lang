import eyg/interpreter/expression
import eyg/interpreter/value as v
import eyg/ir/link as failure
import gleam/string
import loam/link
import touch_grass/source

// Change B of the module-as-lambda proposal (PROPOSAL.md §3) at the EYG
// level: the subject is a real EYG module that declares externs, and the
// loader's verdicts are coverage, shape, and fill. A refusal happens before
// any module code runs; a linked module runs to completion.

/// A service module in the v5 shape: two externs, used by the tail.
const service =
  "extern http : (Unit) -> String
extern clock : (Unit) -> Int

!string_append(!int_to_string(clock({})), http({}))"

const http_answer = "(unit) -> { \"Welcome, \" }"

const clock_answer = "(unit) -> { 9000 }"

pub fn a_linked_module_runs_test() {
  let assert Ok(filled) =
    link.plan(service, source.Inline, [
      #("http", http_answer),
      #("clock", clock_answer),
    ])
  let assert Ok(value) = expression.execute(filled, [])
  assert value == v.String("9000Welcome, ")
}

pub fn a_missing_answer_refuses_the_load_before_any_code_runs_test() {
  // Coverage first (§3): clock has no answer, so the load fails with the
  // linker's undefined-symbol wording. `plan` is pure — nothing evaluated.
  let assert Error(link.Refused(failure)) =
    link.plan(service, source.Inline, [#("http", http_answer)])
  assert failure == failure.UndefinedSymbol("clock")
}

pub fn a_wrong_shaped_answer_refuses_the_load_test() {
  // The v5 failing-shape case: clock is ascribed (Unit) -> Int and answered
  // with a String. The load fails before any module code runs.
  let assert Error(link.Refused(failure)) =
    link.plan(service, source.Inline, [
      #("http", http_answer),
      #("clock", "\"noon\""),
    ])
  assert failure == failure.ShapeMismatch("clock", "(Unit) -> Int", "a string")
}

pub fn an_unreadable_answer_is_named_test() {
  let assert Error(link.Unreadable(message)) =
    link.plan(service, source.Inline, [
      #("http", "(unit) -> {"),
      #("clock", clock_answer),
    ])
  assert string.contains(message, "the answer for `http`")
}
