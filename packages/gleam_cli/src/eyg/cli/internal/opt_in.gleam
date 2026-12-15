//// The opt-in switch, kept in one place.
////
//// `--classes <table>` is the only way to turn the two experiments on: the
//// class-dictionary pass that rewrites a class name into the dictionary chosen for
//// it, and the `"""` string blocks the lexer reads only while the pass is on. A
//// program that does not name the flag is lexed, parsed, checked and run exactly as
//// it was before the flag existed.
////
//// The pass used here is the pass `eyg elaborate` runs, so the command that prints a
//// rewrite and the commands that act on one read the same code. When the pass fails,
//// the command prints the same `error:`/`hint:` pairs `elaborate` prints and exits 1
//// without running anything: a half-rewritten program is not a program.

import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate
import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/cli/internal/class_table
import eyg/cli/internal/config
import eyg/hub/cache
import eyg/ir/tree as ir
import eyg/parser/location
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import loam/execute
import loam/platform/computer
import loam/source as source_io
import loam/system
import multiformats/cid/v1
import touch_grass/interface
import touch_grass/source

/// The lexer accepts `"""` string blocks only under the flag.
pub fn blocks(opt_in: config.OptIn) -> Bool {
  opt_in.classes != None
}

/// The class pass, as the commands compose it: the program arrives already parsed -
/// the diagnostic channel owns the parse step, so a syntax error is a positioned
/// diagnostic and not words from here - and the rest of the command runs on the
/// rewritten tree when a class table was given, on the tree as it stands when it was
/// not.
///
/// A table the command cannot read is plain words, the same the caller sends on the
/// channel for any boundary failure. A pass that cannot fill every hole prints the
/// same `error:`/`hint:` pairs `elaborate` prints and the command exits 1 without
/// running anything: a half-rewritten program is not a program.
pub fn with_classes(
  tree: ir.Node(source.Location),
  cwd: String,
  config: config.Config,
  then: fn(ir.Node(source.Location)) -> system.Effect(Result(Int, String)),
) -> system.Effect(Result(Int, String)) {
  case config.opt_in.classes {
    None -> then(tree)
    Some(table) -> {
      use decoded <- system.then(read_table(table, cwd))
      case decoded {
        Error(message) -> system.Done(Error(message))
        Ok(#(classes, instances)) -> {
          use pass <- system.then(elaborate_tree(
            classes,
            instances,
            config,
            tree,
          ))
          case pass {
            Ok(#(rewritten, _)) -> then(rewritten)
            Error(failures) -> {
              use Nil <- system.then(
                list.map(failures, fn(failure) { failure_lines(failure) })
                |> list.flatten
                |> list.map(system.stdout)
                |> system.each(),
              )
              system.Done(Error(""))
            }
          }
        }
      }
    }
  }
}

/// Read the class table the caller named: the classes it declares and the canonical
/// instances it points at. A table the command cannot read is a plain string error, the
/// same words `elaborate` prints for a bad table.
pub fn read_table(
  table: source.Input,
  cwd: String,
) -> system.Effect(
  Result(#(List(canonical.Class), List(elaborate.External)), String),
) {
  use table <- system.try(source.normalize_input(cwd, table))
  use table_code <- system.then(source_io.read_input(table))
  use table_code <- system.try(table_code)
  use classes <- system.try(class_table.decode_table(table_code))
  use instances <- system.try(class_table.decode_instances(table_code))
  system.Done(Ok(#(classes, instances)))
}

/// Elaborate with the table already decoded, looking up the type of every published
/// instance the table names. The result is the rewritten program and the dictionary
/// chosen for each hole, or the reasons the program could not be rewritten.
pub fn elaborate_tree(
  classes: List(canonical.Class),
  instances: List(elaborate.External),
  config: config.Config,
  tree: ir.Node(source.Location),
) -> system.Effect(
  Result(
    #(ir.Node(source.Location), List(elaborate.Selection)),
    List(elaborate.Failure(source.Location)),
  ),
) {
  let context =
    infer.pure() |> infer.with_effects(interface.types(computer.effects()))
  let state = execute.State(config.client.origin, cache.empty())
  use references <- system.then(instance_types(instances, state, dict.new()))
  system.Done(elaborate.elaborate(tree, classes, context, references, instances))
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

/// The dictionary chosen for one hole: the class, the head of the type the program pins
/// at the hole, and the instance that fills it - a binding of the program, or the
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
/// inference wrote the error at, so it renders with a code span; every other failure is
/// about a class entry or a selection, which inference never located, so it renders bare.
pub fn failure_lines(
  failure: elaborate.Failure(source.Location),
) -> List(String) {
  case failure {
    elaborate.Unresolved(errors:) -> list.map(errors, render_inference_error)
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

fn render_inference_error(error: #(source.Location, error.Reason)) -> String {
  // The same rendering `check` gives an inference error, so a class hole that the pass
  // cannot fill reads like any other type error in the source. The parser no longer
  // carries a general error renderer - the diagnostic channel owns those - so the
  // error, the hint and the source context are assembled here from the same walk the
  // renderer used to call.
  let #(at, reason) = error
  let lines = [
    "error: " <> debug.render_reason(reason),
    "hint: " <> debug.hint(reason),
  ]
  let code = source.code(at)
  let span = source.span(at)
  let context = case span {
    #(0, 0) -> []
    _ -> ["", ..location.source_context(code, span)]
  }
  string.join(list.append(lines, context), "\n")
}
