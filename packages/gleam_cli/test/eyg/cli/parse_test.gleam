import eyg/cli/helpers
import eyg/cli/parse
import eyg/cli/report
import gleam/string
import loam/sandbox
import touch_grass/source

pub fn parse_simple_expression_test() {
  let input = source.Code("3")
  let assert #(sandbox.Returned(output), sandbox) =
    parse.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  assert ["{\"0\":\"i\",\"v\":3}"] == sandbox.stdout
}

pub fn parse_fails_test() {
  let input = source.Code(":")
  let assert #(sandbox.Returned(output), sandbox) =
    parse.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  // A syntax error is on the diagnostic channel and the command reports the
  // failure: the file it came from is named, the caret is drawn, stdout stays
  // empty.
  assert Ok(1) == output
  assert [] == sandbox.stdout
  let assert [error] = sandbox.stderr
  assert string.contains(error, "unexpected `:`")
  assert string.contains(error, "→ in <inline>:1")
}
