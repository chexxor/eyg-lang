//// What the CLI still does with a class name today.
////
//// `guides/class_dictionaries.md` claims that a program writing a class name where
//// a dictionary belongs fails in `check`, `eval` and `run` exactly as it always
//// did, and that only the new `elaborate` command turns that name into a selection.
//// These tests keep those claims true; `eyg elaborate` is pinned in
//// `test/eyg/cli/elaborate_test.gleam`.

import eyg/cli/check
import eyg/cli/elaborate
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/run
import gleam/list
import gleam/string
import loam/sandbox
import touch_grass/source

const call_with_hole: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

const monoid_table: String =
  "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": ["
  <> "[\"empty\", [\"var\", 1]],"
  <> "[\"append\", [\"fun\", [\"var\", 1], \"empty\", [\"fun\", [\"var\", 1], \"empty\", [\"var\", 1]]]]"
  <> "]}]"

pub fn check_still_reports_a_class_name_as_an_undefined_variable_test() {
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(source.Code(call_with_hole), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable 'monoid'")
}

pub fn eval_still_reports_a_class_name_as_an_undefined_variable_test() {
  let assert #(sandbox.Returned(output), sandbox) =
    eval.execute(source.Code(call_with_hole), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "variable undefined: monoid")
}

pub fn run_still_reports_a_class_name_as_an_undefined_variable_test() {
  let assert #(sandbox.Returned(output), sandbox) =
    run.execute(source.Code(call_with_hole), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "variable undefined: monoid")
}

/// The one command that reads the class name as a hole is `elaborate`, and it only
/// does so for a class the caller declared.
pub fn only_elaborate_reads_a_class_name_as_a_hole_test() {
  let assert #(sandbox.Returned(output), sandbox) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code(monoid_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Error("") == output
  let assert [report] = list.reverse(sandbox.stdout)
  // a hole with no instance in scope, not an undefined variable
  assert string.contains(report, "missing dictionary 'monoid_int'")
}
