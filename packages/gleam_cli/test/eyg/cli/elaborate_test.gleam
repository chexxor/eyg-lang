import eyg/analysis/class_/elaborate as pass
import eyg/cli/elaborate
import eyg/cli/helpers
import eyg/cli/internal/opt_in
import eyg/cli/parse
import eyg/cli/report
import eyg/ir/tree as ir
import gleam/list
import gleam/string
import loam/sandbox
import multiformats/cid/v1
import multiformats/hashes
import touch_grass/source

/// The monoid class of the guide, as the JSON a caller hands the command.
const monoid_table: String =
  "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": ["
  <> "[\"empty\", [\"var\", 1]],"
  <> "[\"append\", [\"fun\", [\"var\", 1], \"empty\", [\"fun\", [\"var\", 1], \"empty\", [\"var\", 1]]]]"
  <> "]}]"

const showable_table: String =
  "[{\"label\": \"showable\", \"parameter\": 1, \"tail\": 2, \"fields\": "
  <> "[[\"show\", [\"fun\", [\"var\", 1], \"empty\", \"string\"]]]}]"

/// Example 1 of `guides/class_dictionaries.md`, with class holes.
const example_1: String =
  "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  <> "let monoid_string = {empty: \"\", append: (a, b) -> { !string_append(a, b) }}\n"
  <> "let monoid_record_text = {empty: {text: \"\"}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}\n"
  <> "let combine = (d, x, y) -> { d.append(x, y) }\n"
  <> "let n = combine(monoid, 3, 4)\n"
  <> "let title = combine(monoid, \"sum: \", \"total\")\n"
  <> "let doc = combine(monoid, {text: \"<p>\"}, {text: \"</p>\"})\n"
  <> "perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))"

/// The same program with every instance named by hand.
const example_1_by_hand: String =
  "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  <> "let monoid_string = {empty: \"\", append: (a, b) -> { !string_append(a, b) }}\n"
  <> "let monoid_record_text = {empty: {text: \"\"}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}\n"
  <> "let combine = (d, x, y) -> { d.append(x, y) }\n"
  <> "let n = combine(monoid_int, 3, 4)\n"
  <> "let title = combine(monoid_string, \"sum: \", \"total\")\n"
  <> "let doc = combine(monoid_record_text, {text: \"<p>\"}, {text: \"</p>\"})\n"
  <> "perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))"

/// Example 2: the mock is a nearer definition of the instance name.
const example_2: String =
  "let showable_int = {show: (x) -> { !int_to_string(x) }}\n"
  <> "let showable_string = {show: (x) -> { x }}\n"
  <> "let report = (d, x) -> { d.show(x) }\n"
  <> "let _ = perform StandardOut(report(showable, 42))\n"
  <> "let showable_int = {show: (x) -> { \"N/A\" }}\n"
  <> "perform StandardOut(report(showable, 42))"

const call_with_hole: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

const call_with_int_instance: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\n"
  <> "let monoid_int = {empty: 0, append: (a, b) -> { a }}\n"
  <> "sum_pair(monoid, 1, 2)"

pub fn the_guide_program_one_selects_the_dictionary_of_each_use_site_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(example_1),
      source.Code(monoid_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  let assert [one, two, three, _json] = list.reverse(run.stdout)
  assert [
      "monoid int -> monoid_int",
      "monoid string -> monoid_string",
      "monoid record_text -> monoid_record_text",
    ]
    == [one, two, three]
}

pub fn the_guide_program_two_uses_the_nearer_instance_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(example_2),
      source.Code(showable_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  let assert [one, two, _json] = list.reverse(run.stdout)
  assert ["showable int -> showable_int", "showable int -> showable_int"]
    == [one, two]
}

/// The strongest claim the command makes: the program it prints is the program the
/// author would have written by hand, node for node, because the IR JSON it prints
/// is what `eyg parse` prints for the hand-named source.
pub fn the_rewrite_is_the_program_written_by_hand_test() {
  let assert #(sandbox.Returned(Ok(0)), run) =
    elaborate.execute(
      source.Code(example_1),
      source.Code(monoid_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  let assert [_, _, _, rewritten] = list.reverse(run.stdout)
  let assert #(sandbox.Returned(Ok(0)), parsed) =
    parse.execute(source.Code(example_1_by_hand), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  let assert [by_hand] = parsed.stdout
  assert rewritten == by_hand
  // and the class name is gone from the program it prints
  assert False == string.contains(rewritten, "\"l\":\"monoid\"")
}

pub fn an_unfilled_hole_is_reported_and_nothing_is_printed_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code(monoid_table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Error("") == output
  assert [
      "error: missing dictionary 'monoid_int'\n"
      <> "hint: define 'monoid_int' in scope, or 'monoid_any' for one that fits every type",
    ]
    == run.stdout
}

/// With no class declared there is no hole: `monoid` is just an undefined variable,
/// and the report is the pass' second inference pass refusing the rewrite, with the
/// position inference recorded for it.
pub fn an_undeclared_class_name_is_still_an_undefined_variable_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code("[]"),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  assert Error("") == output
  let assert [report] = list.reverse(run.stdout)
  assert string.contains(report, "missing variable 'monoid'")
  assert string.contains(report, "sum_pair(monoid, 1, 2)")
}

/// A class entry the decoder cannot use is a CLI failure before the pass runs, and
/// it says so in the words the pass would have used.
pub fn an_unusable_class_table_is_a_command_error_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code(
        "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"var\", 2]]]}]",
      ),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  let assert Error(message) = output
  assert [] == run.stdout
  assert string.contains(
    message,
    "entry 0 'monoid' is unusable: its parameter does not occur in the row",
  )
}

pub fn a_class_table_that_is_not_json_is_a_command_error_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(call_with_hole),
      source.Code("monoid"),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  let assert Error(message) = output
  assert [] == run.stdout
  assert string.contains(message, "the class table is not valid JSON")
}

/// The class table is read the same way the program is, so `--table -` hands it over
/// on stdin.
pub fn the_class_table_can_come_from_stdin_test() {
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.Code(call_with_int_instance),
      source.Stdin,
      helpers.config,
    )
    |> sandbox.run(sandbox.with_stdin(sandbox.sandbox(), monoid_table))
  assert Ok(0) == output
  let assert [line, _json] = list.reverse(run.stdout)
  assert ["monoid int -> monoid_int"] == [line]
}

/// The program may come from a file, which is the form the guide uses.
pub fn a_program_read_from_a_file_test() {
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files([
      #("/main.eyg", call_with_hole),
      #("/monoid.json", monoid_table),
    ])
  let assert #(sandbox.Returned(output), run) =
    elaborate.execute(
      source.File("/main.eyg"),
      source.File("/monoid.json"),
      helpers.config,
    )
    |> sandbox.run(sandbox)
  assert Error("") == output
  assert [
      "error: missing dictionary 'monoid_int'\n"
      <> "hint: define 'monoid_int' in scope, or 'monoid_any' for one that fits every type",
    ]
    == run.stdout
}

/// The line the command prints names the module a published dictionary came from, and
/// says nothing extra for a binding the program has itself, so the rewrite it announces
/// is the rewrite the program gets.
pub fn a_selection_line_names_the_module_a_dictionary_came_from_test() {
  let id =
    v1.Cid(
      content_type: 297,
      content: hashes.Multihash(algorithm: hashes.Sha256, digest: <<0, 0, 0, 0>>),
    )
  assert "monoid int -> monoid_int"
    == opt_in.selection_line(pass.Selection(
      class: "monoid",
      instance: "monoid_int",
      head: "int",
      origin: pass.InScope,
    ))
  assert "monoid int -> monoid_int #" <> v1.to_string(id)
    == opt_in.selection_line(pass.Selection(
      class: "monoid",
      instance: "monoid_int",
      head: "int",
      origin: pass.Published(ir.Content(id)),
    ))
}
