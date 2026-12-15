//// Common utilities for sourcing code from a file system.

import eyg/ir/dag_json
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/diagnostic
import eyg/parser/location
import filepath
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import multiformats/cid/v1
import touch_grass/file_system

/// Input defines how can be supplied when starting the program.
pub type Input {
  File(path: String)
  Code(code: String)
  Stdin
}

/// Where source code originated from.
/// 
/// - `Inline` code was provided as input, either on stdin or as a code argument.
/// - `Content` and `Release` where pulled from the hub on demand.
/// - `Host` from input provided as a path or a relative reference.
pub type Origin {
  Inline
  Content(cid: v1.Cid)
  Release(package: String, version: Int, cid: v1.Cid)
  Host(path: String)
}

pub type Location {
  Location(origin: Origin, source: Source)
}

/// A span carrying its source-of-truth.
pub type Source {
  Text(code: String, span: location.Span)
  Json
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

/// The same parse, with the surface dialect chosen by the caller. `blocks` turns
/// on the `"""` string blocks - the opt-in switch the CLI carries under
/// `--classes` - and the default (`False`) is the language as it has always
/// read.
pub fn parse_with(
  code: String,
  origin: Origin,
  blocks: Bool,
) -> Result(ir.Node(Location), String) {
  // The effect surface encodes a String, so this is the rendered text. A tool
  // that reports failures reports `parse_diagnostic` instead.
  parse_checked_with(code, origin, blocks)
  |> result.map_error(fn(diagnostic) { diagnostic.render([diagnostic]) })
}

/// Parse code for input, reporting a failure as a diagnostic.
///
/// `parse` reports its failure as text because that is what a running program
/// sees when `!parse(...)` fails. This is the form a *tool* reports: the
/// stage's words, the bytes the parser blamed, and the name of the text it
/// read, so a syntax error carries the same shape as a check failure or a
/// runtime failure and can be printed as text or as the machine form.
pub fn parse_diagnostic(
  code: String,
  input: Input,
  cwd: String,
) -> Result(ir.Node(Location), diagnostic.Diagnostic) {
  parse_diagnostic_with(code, input, cwd, False)
}

/// The same diagnostic parse, with the `"""` string blocks turned on or off by
/// the caller: the tool channel carries the failure, the dialect is the caller's
/// to choose.
pub fn parse_diagnostic_with(
  code: String,
  input: Input,
  cwd: String,
  blocks: Bool,
) -> Result(ir.Node(Location), diagnostic.Diagnostic) {
  let origin = input_origin(input)
  parse_checked_with(code, origin, blocks)
  |> result.map_error(fn(failure) {
    diagnostic.with_label(failure, origin_label(origin, cwd))
  })
}

/// Text or the IR JSON envelope the text may already be; otherwise the parse
/// failure, unlabeled - a parse failure knows offsets, the reader of the file
/// gives it a name.
///
/// A `.eyg.json` document is text the reader can open, so a node read from it is
/// blamed at the bytes it was written with: the spans are recovered from the
/// document, which carries none. A document whose shape is not the shape of the
/// term it decodes to is still read, and keeps no position - it is not the bytes
/// of the node, so no byte of it is a fair thing to point at.
fn parse_checked_with(
  code: String,
  origin: Origin,
  blocks: Bool,
) -> Result(ir.Node(Location), diagnostic.Diagnostic) {
  let code = strip_shebang(code)
  case
    dag_json.decode_spanned(code, fn(span) {
      Location(origin, Text(code, span))
    })
  {
    Ok(source) -> Ok(source)
    Error(_) ->
      case json.parse(code, dag_json.decoder(Location(origin, Json))) {
        Ok(source) -> Ok(source)
        Error(decode_error) ->
          case parser.all_from_string_with(code, blocks) {
            Ok(source) -> {
              let source =
                ir.map_annotation(source, fn(span) {
                  Location(origin, Text(code, span))
                })
              Ok(source)
            }
            Error(reason) ->
              Error(with_ir_reading(
                parser.from_reason(reason, code),
                decode_error,
              ))
          }
      }
  }
}

/// Say so when the input also reads as a JSON document: the tool tries the IR
/// JSON decoder before the text parser, and a silent fallback used to report
/// the text syntax error as if the IR reading had never happened (corpus A10).
/// The sentence goes on the hint, after the hint the failure already has -
/// the text error keeps its message and its caret, because it is the reading
/// the position belongs to.
fn with_ir_reading(
  failure: diagnostic.Diagnostic,
  decode_error: json.DecodeError,
) -> diagnostic.Diagnostic {
  case ir_reading(decode_error), failure.hint {
    Some(sentence), Some(hint) ->
      diagnostic.Diagnostic(
        ..failure,
        hint: Some(
          hint <> "; this input also reads as IR JSON, but " <> sentence,
        ),
      )
    _, _ -> failure
  }
}

/// Why the IR JSON reading failed, in the author's vocabulary. Only a document
/// that *is* valid JSON has an IR reading to fail: the other decode errors are
/// the JSON syntax failing, and there the text error is the whole story.
fn ir_reading(decode_error: json.DecodeError) -> Option(String) {
  case decode_error {
    json.UnableToDecode([first, ..]) -> Some(ir_term_failure(first))
    json.UnableToDecode([]) -> None
    json.UnexpectedEndOfInput
    | json.UnexpectedByte(_)
    | json.UnexpectedSequence(_) -> None
  }
}

/// The first decode error, as the author reads it. A missing field names the
/// field the document is written without, along its path; the decoder's own
/// expected/found words for anything else are internal vocabulary, so the
/// shape of the document is all that is claimed.
fn ir_term_failure(error: decode.DecodeError) -> String {
  case error {
    decode.DecodeError("Field", "Nothing", path) if path != [] ->
      "it has no `" <> string.join(path, ".") <> "` field"
    _ -> "it is not the shape of an IR term"
  }
}

pub fn parse_input(code: String, input: Input) {
  let origin = input_origin(input)
  parse(code, origin)
}

/// The same parse of an input, with the `"""` string blocks turned on or off by
/// the caller.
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
    File(path:) -> Host(path:)
    Code(code: _) | Stdin -> Inline
  }
}

/// Normalize a file input against an explicit working directory.
pub fn normalize_input(working_directory: String, input: Input) {
  case input {
    File(path:) -> {
      use path <- result.map(
        file_system.resolve_path(Some(working_directory), path)
        |> result.replace_error("invalid relative path outside filesystem"),
      )
      File(path)
    }
    Code(_) | Stdin -> Ok(input)
  }
}

/// The directory for relative paths from this origin.
/// Published modules have no filesystem base.
pub fn base(origin: Origin, cwd: String) -> Option(String) {
  case origin {
    Host(path) -> Some(filepath.directory_name(path))
    Inline -> Some(cwd)
    Content(_) | Release(..) -> None
  }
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

pub fn origin_label(origin: Origin, cwd: String) -> String {
  case origin {
    Host(path:) -> string.replace(path, cwd <> "/", "")
    Inline -> "<inline>"
    Content(cid:) -> "#" <> v1.to_string(cid)
    Release(package:, version:, cid: _) ->
      "@" <> package <> ":" <> int.to_string(version)
  }
}

pub fn span(location: Location) {
  let Location(_origin, source) = location
  case source {
    Text(code: _, span:) -> span
    Json -> #(0, 0)
  }
}

/// 1-based line number for a byte offset into `code`. Returns 0 when
/// `code` is empty.
///
/// The walk lives in `eyg/parser/location` next to the caret geometry: this is
/// the same byte walk the excerpt rows are cut from, which is why a frame
/// header naming a line and the excerpt under it agree.
pub fn line_at(code: String, offset: Int) -> Int {
  location.line_at(code, offset)
}
