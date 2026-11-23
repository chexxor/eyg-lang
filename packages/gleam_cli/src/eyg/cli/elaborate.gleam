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
//// The instances a class table names are fetched from the hub, so the pass checks a
//// published dictionary against the type inference will give it - the two read the same
//// table. What is still not done here: a program that `import`s a module is inferred
//// with only those instances in the reference table, because the pass does not run the
//// lookup loop `eyg check` does. That is a limit of the command, not of the pass, which
//// takes the same dictionary `check` builds.

import eyg/analysis/class_/elaborate
import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/debug
import eyg/cli/check
import eyg/cli/internal/class_table
import eyg/cli/internal/config
import eyg/hub/cache
import eyg/ir/dag_json
import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/int
import gleam/json
import gleam/list
import loam/execute
import loam/platform/computer
import loam/source
import loam/system
import multiformats/cid/v1
import touch_grass/interface

pub fn execute(
  input: source.Input,
  table: source.Input,
  config: config.Config,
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
  use instances <- system.try(class_table.decode_instances(table_code))

  let context =
    infer.pure() |> infer.with_effects(interface.types(computer.effects()))
  let state = execute.State(config.client.origin, cache.empty())
  use references <- system.then(instance_types(instances, state, dict.new()))
  case elaborate.elaborate(tree, classes, context, references, instances) {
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
        list.map(selections, selection_line)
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

/// The types of the published instances, in the form the pass and inference both read:
/// the dictionary keyed by content id that `j.check_with_references` answers lookups
/// from. A reference the hub cannot answer is left out rather than guessed at, and the
/// pass then reports it as a missing reference - the same words a program hears when it
/// imports a module that is not there.
fn instance_types(
  instances: List(elaborate.External),
  state: execute.State,
  found: Dict(v1.Cid, binding.Poly),
) -> system.Effect(Dict(v1.Cid, binding.Poly)) {
  case instances {
    [] -> system.Done(found)
    [first, ..rest] ->
      case first.reference {
        ir.Content(cid) ->
          case dict.has_key(found, cid) {
            True -> instance_types(rest, state, found)
            False -> {
              use #(result, state) <- system.then(execute.lookup_reference(
                cid,
                state,
              ))
              let found = case result {
                Ok(module) -> dict.insert(found, cid, module.type_)
                Error(_) -> found
              }
              instance_types(rest, state, found)
            }
          }
        // The decoder only produces content references, so this branch is the pass'
        // API reached from another caller, not a table the command wrote.
        _ -> instance_types(rest, state, found)
      }
  }
}

/// The dictionary chosen for one hole: the class, the head of the type the program
/// pins at the hole, and the instance that fills it - a binding of the program, or the
/// published module it was rewritten to reference.
pub fn selection_line(selection: elaborate.Selection) -> String {
  selection.class
  <> " "
  <> selection.head
  <> " -> "
  <> selection.instance
  <> case selection.origin {
    elaborate.InScope -> ""
    elaborate.Published(reference) -> " " <> reference_text(reference)
  }
}

/// The same spelling of a reference `debug` uses in an error message, so a selection
/// line and a report name the same module the same way.
fn reference_text(reference: ir.Reference) -> String {
  case reference {
    ir.Content(cid) -> "#" <> v1.to_string(cid)
    ir.Package(package) -> "@" <> package
    ir.Version(package, version) ->
      "@" <> package <> ":" <> int.to_string(version)
    ir.Pinned(release) ->
      "@"
      <> release.package
      <> ":"
      <> int.to_string(release.version)
      <> ":"
      <> v1.to_string(release.module)
    ir.Relative(location) -> location
  }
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
