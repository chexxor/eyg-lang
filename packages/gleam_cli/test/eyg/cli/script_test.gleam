import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/script
import gleam/string
import loam/sandbox
import touch_grass/source

pub fn print_error_in_import_test() {
  let assert #(sandbox.Returned(return), _) =
    script.execute(
      source.Code(
        "{script: (args) -> { !list_fold(args, 0, (_,i) -> {!int_add(i, 1)}) }}",
      ),
      ["a", "b"],
      helpers.config,
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  let assert Ok(2) = return
}

pub fn missing_script_field_error_anchors_to_source_test() {
  let assert #(sandbox.Returned(return), sandbox) =
    script.execute(source.Code("{a: 1}"), [], helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  let assert Ok(1) = return
  let assert [error] = sandbox.stderr
  let assert True = string.contains(error, "record {a: 1} has no field: script")
  let assert True = string.contains(error, "{a: 1}")
}
