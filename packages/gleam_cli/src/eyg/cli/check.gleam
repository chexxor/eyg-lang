import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/cli/diagnostics
import eyg/cli/internal/config
import eyg/cli/report
import eyg/hub/cache
import eyg/ir/tree as ir
import filepath
import gleam/list
import gleam/option.{Some}
import loam/execute
import loam/platform/computer
import loam/source as source_io
import loam/system
import touch_grass/file_system
import touch_grass/interface
import touch_grass/source

pub fn execute(
  input: source.Input,
  config: config.Config,
  format: report.Format,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use input <- system.try(source.normalize_input(cwd, input))
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  use source <- report.try_parse(
    source.parse_diagnostic(code, input, cwd),
    format,
  )

  let context =
    infer.pure() |> infer.with_effects(interface.types(computer.effects()))
  let state = execute.State(config.client.origin, cache.empty())

  use #(_poly, type_, errors, _) <- system.then(check_from(
    source,
    cwd,
    context,
    state,
  ))

  case errors {
    [] -> {
      let type_ = debug.render_type(type_)
      use Nil <- system.then(system.stdout(type_))
      system.Done(Ok(0))
    }
    _ -> {
      // The whole batch through the one renderer, in one write, on the
      // diagnostic channel. stdout keeps the type a successful check reports.
      use Nil <- report.write(
        report.diagnostics(diagnostics.from_analysis(errors, cwd)),
        format,
      )
      system.Done(Ok(1))
    }
  }
}

/// This type checks input within a location
///
/// Every node carries the place its own bytes were read from, so a diagnostic
/// raised here gets its position out of the tree it is reported on: text from
/// a file, and a `.eyg.json` document read from a file, both blame real bytes.
/// What the tree cannot say is where a body fetched from the hub was written -
/// those nodes keep `Json` and are reported as unmapped; that needs the source
/// bridge, not a change here.
/// TODO move this loop to touch grass
pub fn check_from(
  source: ir.Node(source.Location),
  cwd: String,
  context: infer.Context,
  state: execute.State,
) -> system.Effect(
  #(binding.Poly, binding.Mono, List(#(source.Location, error.Reason)), _),
) {
  let #(dir, path) = case source.1.origin {
    source.Host(path:) -> #(filepath.directory_name(path), path)
    // source without a file resolves imports against the working directory.
    source.Inline -> #(cwd, "")
    source.Content(..) -> #(cwd, "")
    source.Release(..) -> #(cwd, "")
  }

  let step = infer.check(context, source)
  // Imported modules evaluate in an empty scope without top-level effects.
  let dependency_context = infer.pure()
  check_loop(step, dependency_context, dir, state, [], [path])
}

/// A diagnostic is the shape; the text is the renderer's. See `eyg/cli/diagnostics`.
fn check_loop(
  step: infer.Step(infer.Analysis(source.Location)),
  context: infer.Context,
  directory: String,
  state: execute.State,
  errors: List(#(source.Location, error.Reason)),
  visited: List(String),
) -> system.Effect(#(binding.Poly, binding.Mono, _, _)) {
  case step {
    infer.Done(analysis) ->
      system.Done(#(
        infer.poly_type(analysis),
        infer.type_(analysis),
        list.append(errors, infer.all_errors(analysis)),
        analysis,
      ))
    infer.Lookup(reference:, resume:) -> {
      use #(type_, state, errors) <- system.then(case reference {
        ir.Content(cid:) ->
          execute.take_type(execute.lookup_reference(cid, state), errors)
        ir.Package(package:) ->
          execute.take_type(execute.lookup_package(package, state), errors)
        ir.Version(package:, version:) ->
          execute.take_type(
            execute.lookup_version(package, version, state),
            errors,
          )
        ir.Pinned(release:) ->
          execute.take_type(execute.lookup_pinned(release, state), errors)
        ir.Relative(location:) ->
          case file_system.resolve_path(Some(directory), location) {
            Ok(path) ->
              case cycle_check(visited, path) {
                Ok(Nil) -> {
                  use code <- system.then(system.read_file(path))
                  case code {
                    Ok(code) ->
                      case source.parse_input(code, source.File(location)) {
                        Ok(dependency) -> {
                          let check =
                            check_loop(
                              infer.check(context, dependency),
                              context,
                              filepath.directory_name(path),
                              state,
                              errors,
                              [path, ..visited],
                            )
                          use #(poly, _type_, errors, _) <- system.map(check)
                          #(Ok(poly), state, errors)
                        }
                        Error(_reason) ->
                          system.Done(#(Error(Nil), state, errors))
                      }
                    Error(_reason) -> system.Done(#(Error(Nil), state, errors))
                  }
                }
                Error(_cycle) -> system.Done(#(Error(Nil), state, errors))
              }

            Error(_reason) -> system.Done(#(Error(Nil), state, errors))
          }
      })
      type_
      |> resume()
      |> check_loop(context, directory, state, errors, visited)
    }
  }
}

pub fn cycle_check(visited, path) {
  do_cycle_check(visited, path, [])
}

fn do_cycle_check(visited, path, acc) {
  case visited {
    [] -> Ok(Nil)
    [parent, ..] if parent == path -> Error([path, ..acc])
    [parent, ..rest] -> do_cycle_check(rest, path, [parent, ..acc])
  }
}
