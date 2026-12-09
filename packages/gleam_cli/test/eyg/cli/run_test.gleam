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
  // The True branch performs an effect: a program that performed none would
  // exit non-zero with the produced-nothing warning, and the exit code alone
  // would no longer say whether the import worked.
  let code = "let value = import \"" <> path <> "\"
match !equal(value, 5) {
  True(_) -> { perform StandardOut(\"value is 5\") }
  False(_) -> { !never(perform Abort(\"wrong value\")) }
}"
  use return <- promise.map(
    system.run(run.execute(source.Code(code), helpers.config, report.Text)),
  )
  let assert Ok(0) = return
}

pub fn a_program_that_produced_nothing_is_not_a_silent_success_test() {
  // Corpus C7: a partially applied builtin applied to a second value runs to
  // completion and shows nothing. The warning goes on the one channel, the
  // command exits non-zero so a script can notice, and standard output stays
  // empty - the program did not fail, it did nothing observable.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.Code("!int_add(1)(2)"), helpers.config, report.Text)
    |> sandbox.run(sandbox)
  let assert Ok(1) = return
  let assert [warning] = sandbox.stderr
  let assert [] = sandbox.stdout
  birdie.snap(warning |> string.trim_end, title: "program produced nothing")
}

pub fn the_same_warning_in_machine_form_test() {
  // The severity is an addition to the one-report shape: the machine form
  // carries it beside the stage, and the encoding stays one object per
  // diagnostic.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.Code("!int_add(1)(2)"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  let assert Ok(1) = return
  let assert [report] = sandbox.stderr
  let assert [] = sandbox.stdout
  birdie.snap(report |> string.trim_end, title: "program produced nothing json")
}

pub fn a_file_that_is_not_utf8_reports_its_cause_test() {
  // The platform pair: the read failure is the report's own, with a hint
  // matched to the cause - a file that exists and is readable is not told to
  // check the path and that the file exists. The failure reaches the command
  // as boundary words; the CLI writes them through the report channel.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
    |> sandbox.with_file_bits("/project/badutf.eyg", <<255, 254>>)
  let assert #(sandbox.Returned(result), sandbox) =
    run.execute(source.File("./badutf.eyg"), helpers.config, report.Text)
    |> sandbox.run(sandbox)
  let assert Error(words) = result
  let assert #(sandbox.Returned(Nil), sandbox) =
    report.write(report.words(words), report.Text, fn(_) { system.Done(Nil) })
    |> sandbox.run(sandbox)
  let assert [] = sandbox.stdout
  let assert [text] = sandbox.stderr
  assert string.contains(
    text,
    "error: could not read /project/badutf.eyg: File not UTF-8 encoded",
  )
  assert string.contains(text, "hint: the file is not valid UTF-8 text")
  birdie.snap(string.trim_end(text), title: "file not utf-8")
}

pub fn the_same_boundary_failure_in_machine_form_test() {
  // The machine form decodes the boundary's words back into the container's
  // fields: the message without the `error:` decoration, the hint in a field
  // of its own, no site because there is no position to name.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
    |> sandbox.with_file_bits("/project/badutf.eyg", <<255, 254>>)
  let assert #(sandbox.Returned(result), sandbox) =
    run.execute(source.File("./badutf.eyg"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  let assert Error(words) = result
  let assert #(sandbox.Returned(Nil), sandbox) =
    report.write(report.words(words), report.Json, fn(_) { system.Done(Nil) })
    |> sandbox.run(sandbox)
  let assert [machine] = sandbox.stderr
  birdie.snap(machine, title: "file not utf-8 json")
}

pub fn a_program_that_performed_an_effect_still_exits_zero_test() {
  // The rule is about the program's own effects, not about what reached
  // standard output: reading the clock and dropping the value did something.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(
      source.Code("perform StandardOut(\"hi\")"),
      helpers.config,
      report.Text,
    )
    |> sandbox.run(sandbox)
  let assert Ok(0) = return
  let assert [] = sandbox.stderr
  birdie.snap(
    string.join(sandbox.stdout, ""),
    title: "program with an effect exits zero",
  )
}

pub fn a_missing_field_names_the_record_that_broke_test() {
  // Causal focus: the report names the value that broke, not only the field
  // that is missing. The reader can see what the record holds and what is
  // absent from it without hunting for the binding.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(
      source.Code("let r = {name: \"x\"}  r.age"),
      helpers.config,
      report.Text,
    )
    |> sandbox.run(sandbox)
  let assert Ok(1) = return
  let assert [error] = sandbox.stderr
  assert [] == sandbox.stdout
  let assert [first, ..] = string.split(error, "\n")
  assert first == "error: record {name: \"x\"} has no field: age"
}

pub fn a_unit_effect_receiving_a_record_says_the_shape_was_wrong_test() {
  // A record passed to an effect that takes no argument is a term of the wrong
  // shape, not a record missing a field: the reason says so and names the
  // value, in the vocabulary the reader wrote the program in.
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_cwd("/project")
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.Code("perform Now({a: 1})"), helpers.config, report.Text)
    |> sandbox.run(sandbox)
  let assert Ok(1) = return
  let assert [error] = sandbox.stderr
  assert [] == sandbox.stdout
  let assert [first, ..] = string.split(error, "\n")
  assert first
    == "error: unexpected term, expected: an empty record got: {a: 1}"
}
