import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding.{type Mono, type Poly}
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/extern_ascription
import eyg/cli/diagnostics
import eyg/cli/internal/config
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
import eyg/cli/report
import eyg/hub/cache
import eyg/ir/tree as ir
import eyg/parser
import filepath
import gleam/dict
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
  // A syntax error is a diagnostic like every other failure: it names the file
  // and the bytes, and it goes on the channel.
  use node <- report.try_parse(
    source.parse_diagnostic_with(code, input, cwd, opt_in.blocks(config.opt_in)),
    format,
  )
  opt_in.with_classes(node, cwd, config, fn(program) {
    // The two halves of the surface, both declared data: which labels the program
    // may perform, and which primitives it may name. See ADR-003.
    use grant <- system.then(contract.declare(config))
    use #(grant, _foreign) <- system.try(grant)
    let context =
      infer.pure()
      |> infer.with_effects(interface.types(computer.effects()))
      |> infer.with_declarations(extern_declarations(code))
      |> infer.with_builtins(grant)
    let state = execute.State(config.client.origin, cache.empty())

    use #(_poly, type_, errors, _) <- system.then(check_from(
      program,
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
  })
}

/// The module's extern declaration table as checker types: each ascription
/// parsed to the closed type it declares. A declaration whose ascription the
/// checker cannot read is left out, and keeps the ordinary Vacant verdict -
/// an unknown type name is not a hole of a known type. The source parsed a
/// moment ago is parsed again here, the way the loader does in `loam/link`:
/// one grammar, two readers. (The table rides the top module's context; a
/// relative-import dependency is checked with the same table, so a name
/// declared here is a declared hole there too.)
fn extern_declarations(code: String) -> dict.Dict(String, Mono) {
  case parser.block_with_declarations_from_string(code) {
    Error(_) -> dict.new()
    Ok(#(_, declarations, _)) ->
      list.fold(declarations, dict.new(), fn(table, declaration) {
        case extern_ascription.parse(declaration.type_) {
          Ok(type_) -> dict.insert(table, declaration.name, type_)
          Error(_) -> table
        }
      })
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
) -> system.Effect(#(Poly, Mono, List(infer.Report(source.Location)), _)) {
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
  errors: List(infer.Report(source.Location)),
  visited: List(String),
) -> system.Effect(#(Poly, Mono, _, _)) {
  case step {
    infer.Done(analysis) ->
      system.Done(#(
        infer.poly_type(analysis),
        infer.type_(analysis),
        list.append(errors, infer.all_reports(analysis)),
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
