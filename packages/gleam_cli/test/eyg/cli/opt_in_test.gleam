//// The opt-in flag, tested at the two places it reaches.
////
//// `--classes <table>` is one switch for two experiments: the class-dictionary pass
//// and the `"""` string blocks. These tests pin the argument parsing, and then run the
//// same program twice - once with the flag, once without - to show the flag is what
//// changes the meaning. `guides/class_dictionaries.md` claims exactly this, and
//// `class_holes_test.gleam` pins the behaviour of a program that does not name the
//// flag.

import eyg/cli/args
import eyg/cli/check
import eyg/cli/elaborate
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/internal/config
import eyg/cli/parse
import eyg/cli/report
import gleam/option.{None, Some}
import gleam/string
import loam/sandbox
import touch_grass/source

const monoid_table: String =
  "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": ["
  <> "[\"empty\", [\"var\", 1]],"
  <> "[\"append\", [\"fun\", [\"var\", 1], \"empty\", [\"fun\", [\"var\", 1], \"empty\", [\"var\", 1]]]]"
  <> "]}]"

const call_with_hole: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

const call_with_int_instance: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\n"
  <> "let monoid_int = {empty: 0, append: (a, b) -> { a }}\n"
  <> "sum_pair(monoid, 1, 2)"

/// A block string, in the spelling the guide uses: the opening delimiter is followed by
/// a newline, the closing one sets the indent that is stripped.
const block_program: String = "\"\"\"\n  select 1\n  from t\n  \"\"\""

fn opted_in(table: String) -> config.Config {
  config.with_classes(helpers.config, Some(source.Code(table)))
}

fn command(arguments: List(String)) -> args.Args {
  let #(parsed, _format) = args.parse(arguments)
  parsed
}

// ---------------------------------------------------------------- the flag itself

pub fn the_classes_flag_names_a_table_test() {
  let assert args.Run(
    input: source.Code("1"),
    policy: None,
    answers: [],
    classes: Some(source.File("classes.json")),
  ) = command(["run", "-c", "1", "--classes", "classes.json"])
  let assert args.Run(
    input: source.Code("1"),
    policy: None,
    answers: [],
    classes: Some(source.Stdin),
  ) = command(["run", "--classes", "-", "-c", "1"])
}

pub fn the_flag_can_sit_before_the_program_test() {
  let assert args.Check(
    input: source.File("main.eyg"),
    classes: Some(source.File("classes.json")),
  ) = command(["check", "--classes", "classes.json", "main.eyg"])
  let assert args.Script(
    input: source.File("main.eyg"),
    arguments: ["a", "b"],
    policy: None,
    classes: Some(source.File("classes.json")),
  ) = command(["script", "main.eyg", "--classes", "classes.json", "a", "b"])
}

pub fn without_the_flag_there_is_no_table_test() {
  assert args.Run(source.Code("1"), None, [], None)
    == command(["run", "-c", "1"])
}

pub fn the_flag_needs_a_table_test() {
  let assert args.InvalidArguments(message) =
    command(["run", "-c", "1", "--classes"])
  assert message
    == "--classes needs a class table: --classes <file> or --classes -"
}

/// `elaborate` already names its table, so the flag is just the other spelling of it.
pub fn elaborate_reads_classes_as_table_test() {
  assert command(["elaborate", "-c", "1", "--classes", "classes.json"])
    == args.Elaborate(source.Code("1"), source.File("classes.json"))
  assert command(["elaborate", "-c", "1", "--classes", "-"])
    == args.Elaborate(source.Code("1"), source.Stdin)
}

pub fn the_help_text_names_the_flag_test() {
  assert string.contains(args.help_text, "--classes <file>")
  assert string.contains(
    args.elaborate_usage,
    "--classes is a synonym of --table",
  )
}

// ---------------------------------------------------- the class pass, on and off

/// Without the flag a class name is an ordinary undefined variable - the language the
/// program was written in.
pub fn without_the_flag_a_class_name_is_an_undefined_variable_test() {
  let assert #(sandbox.Returned(output), run) =
    check.execute(source.Code(call_with_hole), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = run.stderr
  assert string.contains(message, "missing variable 'monoid'")
}

/// With the flag the same program is read by the pass: the class name is a hole, and
/// the failure is the pass' own words.
pub fn with_the_flag_a_class_name_is_a_hole_the_pass_fills_test() {
  let assert #(sandbox.Returned(output), run) =
    check.execute(
      source.Code(call_with_hole),
      opted_in(monoid_table),
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Error("") == output
  let assert [report] = run.stdout
  assert string.contains(report, "missing dictionary 'monoid_int'")
}

/// With the flag and an instance in scope the program runs: the dictionary the pass
/// picks is the binding the author named.
pub fn with_the_flag_the_program_the_pass_rewrites_is_the_one_that_runs_test() {
  let assert #(sandbox.Returned(output), run) =
    eval.execute(
      source.Code(call_with_int_instance),
      opted_in(monoid_table),
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  let assert [printed] = run.stdout
  assert string.contains(printed, "1")
}

/// The same program, without the flag: the pass never runs, so the class name is still
/// an undefined variable and nothing is printed.
pub fn the_same_program_without_the_flag_does_not_run_test() {
  let assert #(sandbox.Returned(output), run) =
    eval.execute(
      source.Code(call_with_int_instance),
      helpers.config,
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = run.stderr
  assert string.contains(message, "variable undefined: monoid")
  assert [] == run.stdout
}

/// The pass a command runs is the pass `elaborate` prints, so `run` and `elaborate`
/// disagree on nothing: the table is read the same way by both.
pub fn the_flag_and_the_elaborate_command_agree_on_the_table_test() {
  let assert #(sandbox.Returned(a), _) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code(monoid_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  let assert #(sandbox.Returned(b), _) =
    check.execute(
      source.Code(call_with_hole),
      opted_in(monoid_table),
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Error("") == a
  assert Error("") == b
}

// ---------------------------------------------------- the string blocks, on and off

/// Without the flag the block spelling is not a string at all: the lexer reads `""`
/// then a bare newline and `a` then `""`, and the parser stops.
pub fn without_the_flag_a_block_string_is_a_syntax_error_test() {
  let assert #(sandbox.Returned(output), run) =
    parse.execute(source.Code(block_program), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = run.stderr
  assert string.contains(message, "leftover tokens")
  assert [] == run.stdout
}

/// With the flag and an empty table the same text is one string, and evaluating it
/// prints the string with the line breaks in it.
pub fn with_the_flag_a_block_string_is_one_string_test() {
  let assert #(sandbox.Returned(Ok(0)), run) =
    eval.execute(source.Code(block_program), opted_in("[]"), report.Text)
    |> sandbox.run(sandbox.sandbox())
  let assert [printed] = run.stdout
  assert string.contains(printed, "select 1\\nfrom t")
  assert string.contains(printed, "  select") == False
}

/// An empty table is the honest way to opt in to the syntax alone: there is no class to
/// fill, so the pass is a no-op and only the lexer changes.
pub fn an_empty_table_turns_on_the_syntax_without_any_classes_test() {
  let assert #(sandbox.Returned(Ok(0)), run) =
    parse.execute(source.Code(block_program), opted_in("[]"), report.Text)
    |> sandbox.run(sandbox.sandbox())
  let assert [json] = run.stdout
  assert string.contains(json, "\"v\":\"select 1\\nfrom t\"")
}
