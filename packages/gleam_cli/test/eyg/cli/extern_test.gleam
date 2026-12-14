import eyg/cli/helpers
import eyg/cli/parse
import eyg/cli/report
import eyg/cli/run
import gleam/string
import loam/sandbox
import touch_grass/source

// Change A of the module-as-lambda proposal: `extern <name> : <type>` is
// parser-only syntax that desugars to a typed Vacant binding
// (spike/module-as-lambda/PROPOSAL.md §2). These tests pin the CLI surface:
// the well-formed declaration parses and prints the desugared Vacant, the
// malformed ones are blamed with their dedicated diagnostics, and a module
// whose externs are unfilled fails at evaluation with the existing Vacant
// condition - no evaluator changes.

/// A well-formed extern declaration parses; `parse` prints the desugared
/// source as content-addressed JSON, where the extern binding is the Vacant
/// node (`"z"`) and the name is bound for the rest of the block.
pub fn parse_well_formed_extern_test() {
  let input = source.Code("extern http : (Unit) -> String\n{http}")
  let assert #(sandbox.Returned(output), sandbox) =
    parse.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  let assert [printed] = sandbox.stdout
  assert "{\"0\":\"l\",\"l\":\"http\",\"t\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"http\"},\"f\":{\"0\":\"e\",\"l\":\"http\"}}},\"v\":{\"0\":\"z\"}}"
    == printed
}

/// A declaration missing its colon is blamed where the type belongs.
pub fn parse_extern_without_a_colon_test() {
  let input = source.Code("extern http Int")
  let assert #(sandbox.Returned(output), sandbox) =
    parse.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  assert [] == sandbox.stdout
  let assert [error] = sandbox.stderr
  assert string.contains(error, "expected a `:` after the extern name")
}

/// A declaration the minimal ascription grammar cannot read is blamed with
/// the dedicated extern diagnostic.
pub fn parse_malformed_extern_test() {
  let input = source.Code("extern : Int")
  let assert #(sandbox.Returned(output), sandbox) =
    parse.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  assert [] == sandbox.stdout
  let assert [error] = sandbox.stderr
  assert string.contains(error, "invalid extern declaration")
  assert string.contains(
    error,
    "extern declarations use the form `extern name : type`",
  )
}

/// A module whose extern is never filled evaluates its Vacant binding and
/// hits the existing undefined-symbol condition: exit 1, "tried to run a
/// todo", the caret on the declaration. No evaluator changes.
pub fn unfilled_extern_module_fails_test() {
  let module =
    "extern http : (Unit) -> String

let fetch = (name) -> { !string_append(http({}), name) }

fetch(\"world\")
"
  let assert #(sandbox.Returned(output), sandbox) =
    run.execute(source.Code(module), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  assert [] == sandbox.stdout
  let assert [error] = sandbox.stderr
  assert string.contains(error, "tried to run a todo")
  assert string.contains(error, "extern http : (Unit) -> String")
}
