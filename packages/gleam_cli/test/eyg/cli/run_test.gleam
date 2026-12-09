import birdie
import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/run
import gleam/javascript/promise
import gleam/list
import gleam/string
import loam/sandbox
import loam/system
import simplifile
import touch_grass/source

/// A failure inside an imported file: the frame names the file the caret is in
/// and the caller that reached it. It runs in the sandbox (the fixture files are
/// read from disk into it) so the snapshot sees the stream the user would.
fn run_fixture(main: String, imports: List(String)) -> String {
  let files =
    list.prepend(list.map(imports, fn(path) { #(path, read_fixture(path)) }), #(
      main,
      read_fixture(main),
    ))
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
    |> sandbox.with_files(
      list.map(files, fn(file) { #("/project/" <> file.0, file.1) }),
    )
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.File("./" <> main), helpers.config, report.Text)
    |> sandbox.run(sandbox)
  // The diagnostic is on standard error and the command reports the failure.
  assert Ok(1) == return
  let assert [error] = sandbox.stderr
  assert [] == sandbox.stdout
  string.trim_end(error)
}

fn read_fixture(path: String) -> String {
  case simplifile.read("./" <> path) {
    Ok(contents) -> contents
    Error(err) -> {
      let message =
        "missing fixture " <> path <> ": " <> simplifile.describe_error(err)
      panic as message
    }
  }
}

pub fn print_error_in_import_test() {
  run_fixture("test/fixtures/bad_function_in_import.eyg", [
    "test/fixtures/invalid_function.eyg",
  ])
  |> birdie.snap(title: "error in imported function")
}

pub fn print_error_in_import_evaluation_test() {
  // A failure in the imported module's own top level is blamed where it
  // happened, not at the import that reached it: the reason keeps its own
  // position across the reference boundary.
  run_fixture("test/fixtures/main_with_failing_import.eyg", [
    "test/fixtures/failing_import.eyg",
  ])
  |> birdie.snap(title: "error during import evaluation")
}

pub fn abort_in_nested_helper_test() {
  run_fixture("test/fixtures/abort_main.eyg", ["test/fixtures/abort_helper.eyg"])
  |> birdie.snap(title: "abort in nested helper")
}

pub fn file_effects_are_source_relative_test() {
  use return <- promise.map(
    system.run(run.execute(
      source.File("./test/fixtures/source_relative/main.eyg"),
      helpers.config,
      report.Text,
    )),
  )
  let assert Ok(0) = return
}

pub fn cwd_effect_allows_inline_code_to_read_invocation_files_test() {
  use return <- promise.map(
    system.run(run.execute(
      source.Code(
        "let cwd = match perform CWD({}) {
  Ok(cwd) -> { cwd }
  Error(_) -> { !never(perform Abort(\"unspecified cwd\")) }
}
let path = !string_append(cwd, \"/test/fixtures/hello.txt\")
match perform ReadFile({path, offset: 0, limit: 100}) {
  Ok(bytes) -> {
    match !equal(bytes, !string_to_binary(\"Hello, World!\")) {
      True(_) -> { 0 }
      False(_) -> { !never(perform Abort(\"wrong contents\")) }
    }
  }
  Error(reason) -> { !never(perform Abort(reason)) }
}",
      ),
      helpers.config,
      report.Text,
    )),
  )
  let assert Ok(0) = return
}

pub fn inline_absolute_import_works_test() {
  let assert Ok(cwd) = simplifile.current_directory()
  let path = cwd <> "/test/fixtures/source_relative/value.eyg"
  let code = "let value = import \"" <> path <> "\"
match !equal(value, 5) {
  True(_) -> { 0 }
  False(_) -> { !never(perform Abort(\"wrong value\")) }
}"
  use return <- promise.map(
    system.run(run.execute(source.Code(code), helpers.config, report.Text)),
  )
  let assert Ok(0) = return
}
