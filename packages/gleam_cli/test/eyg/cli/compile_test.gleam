import eyg/cli/compile
import eyg/cli/helpers
import gleam/string
import loam/sandbox
import touch_grass/source

pub fn compile_simple_expression_test() {
  let input = source.Code("3")
  let assert #(sandbox.Returned(output), sandbox) =
    compile.execute(input, helpers.config)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  assert ["3"] == sandbox.stdout
}

pub fn compile_stdin_test() {
  let sandbox = sandbox.sandbox() |> sandbox.with_stdin("45")
  let input = source.Stdin
  let assert #(sandbox.Returned(output), sandbox) =
    compile.execute(input, helpers.config)
    |> sandbox.run(sandbox)
  assert Ok(0) == output
  assert ["45"] == sandbox.stdout
}

pub fn compile_file_test() {
  let sandbox = sandbox.sandbox() |> sandbox.with_file("/main.eyg", "145")
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    compile.execute(input, helpers.config)
    |> sandbox.run(sandbox)
  assert Ok(0) == output
  assert ["145"] == sandbox.stdout
}

// An empty match used to die in the JS renderer with a Gleam panic about the
// compiler. The command now reports it, where the reader typed it, and emits
// nothing.
pub fn compile_empty_match_reports_instead_of_crashing_test() {
  let input = source.Code("match 5 {}")
  let assert #(sandbox.Returned(output), sandbox) =
    compile.execute(input, helpers.config)
    |> sandbox.run(sandbox.sandbox())
  let assert Error(message) = output
  assert string.contains(message, "error: this match has no branch")
  assert string.contains(message, "hint: add a branch")
  // The caret points at the construct: the source line is in the report.
  assert string.contains(message, "match 5 {}")
  // Nothing was emitted.
  assert [] == sandbox.stdout
}

pub fn compile_empty_match_in_a_file_reports_instead_of_crashing_test() {
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_file("/main.eyg", "match 5 {}")
  let assert #(sandbox.Returned(output), _) =
    compile.execute(source.File("/main.eyg"), helpers.config)
    |> sandbox.run(sandbox)
  let assert Error(message) = output
  assert string.contains(message, "this match has no branch")
  assert [] == sandbox.stdout
}
