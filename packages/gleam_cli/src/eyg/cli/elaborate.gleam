//// Run the class-dictionary elaboration pass over a program and print what it did.
////
//// This is the only place the pass is reachable from the CLI. It takes the class
//// table as data (`eyg/cli/internal/class_table`) because the language has no
//// surface syntax for declaring a class, and prints the rewritten program as the
//// same IR JSON `eyg parse` prints, because that is the format the rewrite works
//// in and the only one this package can emit without inventing a printer.
////
//// What is printed, in order:
////
//// - one line per hole, in the order the pass walks the program:
////   `<class> <head> -> <instance>`;
//// - the rewritten program as IR JSON, one line, exactly what `dag_json` writes for
////   the tree the pass returned;
//// - on failure, one `error:`/`hint:` pair per class hole that could not be filled,
////   and no rewrite: the pass refuses to insert a partial selection set, and so does
////   this command, which exits 1.
////
//// Reports carry no source position except for the inference errors of the pass'
//// second check (`Unresolved`), which carry the location inference wrote them at, so
//// those render with the code span like any other analysis error.
////
//// A program that references another module (`import`) is checked with an empty
//// reference table here, so a `Reference` node has no type to select against yet;
//// `eyg check` resolves those through the hub. This is a limit of the command, not
//// of the pass, which takes the same dictionary `check` builds.

import eyg/analysis/class_/elaborate
import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding/debug
import eyg/cli/check
import eyg/cli/internal/class_table
import eyg/cli/internal/config
import eyg/ir/dag_json
import gleam/dict
import gleam/json
import gleam/list
import loam/platform/computer
import loam/source
import loam/system
import touch_grass/interface

pub fn execute(
  input: source.Input,
  table: source.Input,
  _config: config.Config,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use input <- system.try(source.normalize_input(cwd, input))
  use table <- system.try(source.normalize_input(cwd, table))
  use code <- system.then(source.read_input(input))
  use code <- system.try(code)
  use tree <- system.try(source.parse_input(code, input))
  use table_code <- system.then(source.read_input(table))
  use table_code <- system.try(table_code)
  use classes <- system.try(class_table.decode_table(table_code))

  let context =
    infer.pure() |> infer.with_effects(interface.types(computer.effects()))
  case elaborate.elaborate(tree, classes, context, dict.new()) {
    Error(failures) -> {
      use Nil <- system.then(
        list.map(failures, print_failure)
        |> list.flatten
        |> list.map(system.stdout)
        |> system.each(),
      )
      Error("") |> system.Done()
    }
    Ok(#(rewritten, selections)) -> {
      use Nil <- system.then(
        list.map(selections, print_selection)
        |> list.map(system.stdout)
        |> system.each(),
      )
      use Nil <- system.then(
        system.stdout(json.to_string(dag_json.to_data_model(rewritten))),
      )
      Ok(0) |> system.Done()
    }
  }
}

/// The dictionary chosen for one hole: the class, the head of the type the program
/// pins at the hole, and the in-scope binding the hole was rewritten to.
fn print_selection(selection: elaborate.Selection) -> String {
  selection.class <> " " <> selection.head <> " -> " <> selection.instance
}

/// One pass failure as the lines a caller reads. `Unresolved` carries the location
/// inference wrote the error at, so it renders with a code span; every other failure
/// is about a class entry or a selection, which inference never located, so it
/// renders bare.
fn print_failure(failure: elaborate.Failure(source.Location)) -> List(String) {
  case failure {
    elaborate.Unresolved(errors:) -> list.map(errors, check.render_error)
    _ ->
      list.map(elaborate.to_reason(failure), fn(reason) {
        "error: "
        <> debug.render_reason(reason)
        <> "\n"
        <> "hint: "
        <> debug.hint(reason)
      })
  }
}
