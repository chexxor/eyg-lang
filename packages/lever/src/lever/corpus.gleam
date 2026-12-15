import gleam/int
import gleam/javascript/promise
import gleam/list
import gleam/string
import lever/http

/// One row of `editors/corpus/manifest.tsv`:
/// `id <tab> class <tab> ir_objects <tab> features`.
pub type Program {
  Program(id: String, class: String, ir_objects: Int, features: List(String))
}

pub fn fetch_manifest() -> promise.Promise(Result(List(Program), String)) {
  fetch_text("corpus/manifest.tsv")
  |> promise.map(parse_manifest)
  |> promise.rescue(fn(_) { Error("fetch failed") })
}

pub fn fetch_program(
  program: Program,
) -> promise.Promise(Result(String, String)) {
  fetch_text("corpus/" <> program.class <> "/" <> program.id <> ".eyg")
  |> promise.map(Ok)
  |> promise.rescue(fn(_) { Error("fetch failed") })
}

/// Parse manifest rows. A row with the wrong number of fields or a
/// non-integer object count fails the whole parse: the manifest is
/// benchmark data, and a malformed row is a data bug to surface, not to
/// silently drop.
pub fn parse_manifest(text: String) -> Result(List(Program), String) {
  text
  |> string.trim
  |> string.split("\n")
  |> list.filter(fn(line) { string.trim(line) != "" })
  |> list.try_map(parse_row)
}

fn parse_row(line: String) -> Result(Program, String) {
  case line |> string.split("\t") {
    [id, class, objects, features] -> {
      case int.parse(objects) {
        Ok(count) ->
          Ok(Program(
            id:,
            class:,
            ir_objects: count,
            features: features
              |> string.split(",")
              |> list.map(string.trim),
          ))
        Error(_) -> Error("bad ir_objects on row " <> id)
      }
    }
    _ -> Error("bad manifest row: " <> line)
  }
}

fn fetch_text(url: String) -> promise.Promise(String) {
  http.fetch_text(url)
}
