//// EYG source inputs, origins, parsing, and effectful source loading.

import eyg/ir/dag_json
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/location
import filepath
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import loam/system
import multiformats/cid/v1

pub type Input {
  File(path: String)
  Code(code: String)
  Stdin
}

/// Where a piece of IR ultimately came from.
pub type Origin {
  Disk(path: String)
  Pipe
  Inline
  Repl
  Content(cid: v1.Cid)
  Release(package: String, version: Int, cid: v1.Cid)
}

pub type Location {
  Location(origin: Origin, source: Source)
}

/// A span carrying its source-of-truth.
pub type Source {
  Text(code: String, span: location.Span)
  Json
}

/// Read the source a command was given, from a file, standard input, or the
/// command line.
pub fn read_input(input: Input) -> system.Effect(Result(String, String)) {
  case input {
    File(path:) -> system.read_file(path)
    Code(code:) -> system.Done(Ok(code))
    Stdin -> system.stdin()
  }
}

pub fn strip_shebang(code: String) -> String {
  case string.starts_with(code, "#!") {
    True ->
      case string.split_once(code, "\n") {
        Ok(#(_, rest)) -> rest
        Error(Nil) -> ""
      }
    False -> code
  }
}

/// parse the code adding it's span to an origin identifier
pub fn parse(
  code: String,
  origin: Origin,
) -> Result(ir.Node(Location), String) {
  parse_with(code, origin, False)
}

/// The same parse, with the surface dialect chosen by the caller. `blocks` turns on
/// the `"""` string blocks; it is the opt-in switch the CLI carries, and the default
/// (`False` in `parse`) is the language as it has always read.
pub fn parse_with(
  code: String,
  origin: Origin,
  blocks: Bool,
) -> Result(ir.Node(Location), String) {
  let code = strip_shebang(code)
  case json.parse(code, dag_json.decoder(Location(origin, Json))) {
    Ok(source) -> Ok(source)
    Error(_) ->
      case parser.all_from_string_with(code, blocks) {
        Ok(source) -> {
          let source =
            ir.map_annotation(source, fn(span) {
              Location(origin, Text(code, span))
            })
          Ok(source)
        }
        Error(reason) -> Error(parser.format_error(reason, code))
      }
  }
}

pub fn parse_input(code: String, input: Input) {
  let origin = input_origin(input)
  parse(code, origin)
}

pub fn parse_input_with(
  code: String,
  input: Input,
  blocks: Bool,
) -> Result(ir.Node(Location), String) {
  let origin = input_origin(input)
  parse_with(code, origin, blocks)
}

/// Input is valid input this doesn't include release or module, the origin type does.
pub fn input_origin(input) {
  case input {
    File(path:) -> Disk(path:)
    Code(code: _) -> Inline
    Stdin -> Pipe
  }
}

/// Normalize a file input against an explicit working directory.
pub fn normalize_input(working_directory: String, input: Input) {
  case input {
    File(path:) -> {
      use path <- result.map(
        system.resolve_relative(working_directory, path)
        |> result.replace_error("invalid relative path outside filesystem"),
      )
      File(path)
    }
    Code(_) | Stdin -> Ok(input)
  }
}

/// Resolve a source-relative path, requesting CWD only for interactive origins.
pub fn resolve_filepath(
  from: Origin,
  path: String,
) -> system.Effect(Result(String, String)) {
  case filepath.is_absolute(path), from {
    True, _ -> resolved_path("", path)
    False, Disk(source_path) ->
      resolved_path(filepath.directory_name(source_path), path)
    False, Inline | False, Pipe | False, Repl -> {
      use cwd <- system.then(system.cwd())
      use cwd <- system.try(cwd)
      resolved_path(cwd, path)
    }
    False, _ ->
      system.Done(Error(
        "relative path \""
        <> path
        <> "\" requires a disk-backed source; use CWD or an absolute path",
      ))
  }
}

fn resolved_path(root, path) {
  system.resolve_relative(root, path)
  |> result.replace_error("invalid relative path outside filesystem")
  |> system.Done
}

pub fn block_expression(code) {
  use #(#(assignments, tail), _) <- result.map(parser.block_from_string(code))
  let tail = option.unwrap(tail, #(ir.Vacant, #(0, 0)))

  list.fold_right(assignments, tail, fn(acc, assignment) {
    let #(label, value, at) = assignment
    #(ir.Let(label, value, acc), at)
  })
}

pub fn code(location: Location) {
  let Location(_origin, source) = location
  case source {
    Text(code:, span: _) -> code
    Json -> ""
  }
}

pub fn span(location: Location) {
  let Location(_origin, source) = location
  case source {
    Text(code: _, span:) -> span
    Json -> #(0, 0)
  }
}
