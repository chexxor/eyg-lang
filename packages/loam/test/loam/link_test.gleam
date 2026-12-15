import eyg/interpreter/expression
import eyg/interpreter/value as v
import eyg/ir/link as failure
import gleam/string
import loam/link
import touch_grass/source

// Change B of the module-as-lambda proposal (PROPOSAL.md §3) at the EYG
// level: the subject is a real EYG module that declares externs, and the
// loader's verdicts are coverage, ascription checking, and fill. A refusal
// happens before any module code runs; a linked module runs to completion.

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
  // The refusal carries the answer's position: `"noon"` fails as a whole,
  // at its first byte - 1:1 in the answer's own source.
  assert failure
    == failure.ShapeMismatch("clock", "(Unit) -> Int", "a string", "1:1")
}

pub fn a_callable_wrong_body_answer_for_an_unused_extern_is_refused_test() {
  // Change C2, v7 caveat 3 as a failing-then-passing case: the extern is
  // never used by the module body, so no use site ever fixes its type, and
  // the old category check passed this answer - a callable answer for a
  // function ascription. The ascription-directed check reads the declaration
  // table instead: the answer's body is a string where Integer is ascribed.
  // This test failed on the branch before Change C (plan() returned Ok) and
  // passes after.
  let module_src =
    "extern scale : Integer -> Integer

42"
  let assert Error(link.Refused(failure)) =
    link.plan(module_src, source.Inline, [#("scale", "(x) -> { \"text\" }")])
  // The walk descended into the lambda body: the position names the `"text"`
  // that broke the residual Integer, at 1:10 of the answer's source.
  assert failure
    == failure.ShapeMismatch("scale", "Integer -> Integer", "a string", "1:10")
}

pub fn a_wrong_arity_answer_is_refused_naming_the_extern_and_ascription_test() {
  // Change C2: the ascription `(Unit) -> String -> String` takes two
  // parameters; the answer is a single-parameter lambda returning an
  // integer. The refusal names the extern and its ascription - the leaked
  // internal representation of the checker's arity message is not used.
  let module_src =
    "extern join : (Unit) -> String -> String

42"
  let assert Error(link.Refused(failure)) =
    link.plan(module_src, source.Inline, [#("join", "(unit) -> { 1 }")])
  assert failure
    == failure.ShapeMismatch(
      "join",
      "(Unit) -> String -> String",
      "an integer",
      "1:13",
    )
}

pub fn a_wrong_shaped_answer_names_the_answer_position_test() {
  // C4: the refusal carries the answer's position - the line and character
  // column, counted in the answer's own source, of the part that does not
  // fit (ADR-008: byte spans inside the tools, line:column at the print
  // boundary; no internal offset reaches the message). The answer `"noon"`
  // fails as a whole, at its first byte.
  let assert Error(link.Refused(f)) =
    link.plan(service, source.Inline, [
      #("http", http_answer),
      #("clock", "\"noon\""),
    ])
  assert failure.report(f)
    == "link error: the answer for `clock` at 1:1 does not fit its ascription `(Unit) -> Int` (found a string)"
}

pub fn the_position_points_at_the_part_that_does_not_fit_test() {
  // The check walks into the answer: `(unit) -> { 1 }` answers
  // `(Unit) -> String -> String`, and the part that does not fit is the
  // body's `1` - the position names the construct that broke, not the
  // lambda's head. Byte 12 of the answer is the `1`; the walk renders it
  // 1:13.
  let module_src =
    "extern join : (Unit) -> String -> String

42"
  let assert Error(link.Refused(f)) =
    link.plan(module_src, source.Inline, [#("join", "(unit) -> { 1 }")])
  assert failure.report(f)
    == "link error: the answer for `join` at 1:13 does not fit its ascription `(Unit) -> String -> String` (found an integer)"
}

pub fn an_unreadable_answer_is_named_test() {
  let assert Error(link.Unreadable(message)) =
    link.plan(service, source.Inline, [
      #("http", "(unit) -> {"),
      #("clock", clock_answer),
    ])
  assert string.contains(message, "the answer for `http`")
}
