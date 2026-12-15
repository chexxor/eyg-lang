//// The weave M1 LSP server's pure protocol core (docs/plan/structured-
//// editors/weave.md W1.1).
////
//// Everything here is a pure function: message framing, JSON-RPC decoding,
//// dispatch, diagnostics conversion, response encoding. The stdio shell
//// (`lsp_stdio.gleam`) owns the event loop and the byte writes; nothing in
//// this module touches a stream. That split is what makes the protocol
//// testable without a host (test/eyg/cli/lsp_test.gleam) and keeps the
//// server's logic host-agnostic - the same core can serve any transport.
////
//// Diagnostics: parse failures, plus - when the program parses - type
//// failures from the same checker the `eyg check` command runs
//// (`diagnostics.from_analysis` over `infer.check`'s reports), so an LSP
//// editor sees what the CLI would say, positioned by the byte spans the
//// parser and the checker blame. W1.2 depth: the checker here is the pure
//// state machine - a document whose imports the pure context cannot resolve
//// stops at `Lookup` and keeps parse diagnostics only (the boundary is
//// recorded in weave.md). Inlay hints (W1.3) land on top of this core.
////
//// Known boundary, recorded: LSP positions are declared utf-16, but columns
//// are computed with `location.position_at`, which counts graphemes. For the
//// ASCII corpus the two agree exactly; an emoji-heavy source can shift a
//// column by the surrogate width. The fix is a utf16-code-unit walk; it is
//// not needed at prototype depth.

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding.{type Mono}
import eyg/analysis/type_/binding/debug as type_debug
import eyg/cli/check
import eyg/cli/diagnostics
import eyg/ir/tree as ir
import eyg/parser/cst.{type Cst}
import eyg/parser/diagnostic as eyg_diagnostic
import eyg/parser/location
import eyg/parser/selection
import eyg/parser/transform
import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/int
import gleam/json.{type Json}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import loam/platform/computer
import touch_grass/interface
import touch_grass/source

pub type State {
  /// Every open document, by uri.
  State(documents: Dict(String, String))
}

pub fn initial() -> State {
  State(documents: dict.new())
}

pub type Message {
  Message(method: String, id: Option(Dynamic), params: Option(Dynamic))
}

/// Pull every complete Content-Length framed message out of the buffer.
/// Returns the message bodies (raw JSON text, earliest first) plus whatever
/// remains for the next chunk.
///
/// Two recorded choices. Headers are ASCII by the LSP spec, so `split_once`
/// on the separator cuts headers from body safely and the header text can be
/// parsed as text; the body is then sliced by bytes, because Content-Length
/// counts bytes and the body may be any UTF-8. A buffer that cannot hold a
/// complete message returns what it has and keeps the rest - the shell feeds
/// it the next chunk. A header that claims no Content-Length is a broken
/// client: `Error`.
pub fn frame_all(buffer: String) -> Result(#(List(String), String), String) {
  frame_loop(buffer, [])
}

fn frame_loop(
  buffer: String,
  messages: List(String),
) -> Result(#(List(String), String), String) {
  case string.split_once(buffer, "\r\n\r\n") {
    Error(Nil) -> Ok(#(list.reverse(messages), buffer))
    Ok(#(headers, _after)) ->
      case content_length(headers) {
        Error(reason) -> Error(reason)
        Ok(length) -> {
          let bits = bit_array.from_string(buffer)
          let body_start = string.byte_size(headers) + 4
          case string.byte_size(buffer) >= body_start + length {
            False -> Ok(#(list.reverse(messages), buffer))
            True ->
              case bit_array.slice(bits, body_start, length) {
                Error(Nil) -> Error("message body ran past the buffer")
                Ok(body_bits) ->
                  case bit_array.to_string(body_bits) {
                    Error(Nil) -> Error("message body is not valid utf8")
                    Ok(body) ->
                      // A negative take would mean "the last N bytes"; the
                      // rest is the first (total - consumed) bytes from the
                      // body end on.
                      case
                        bit_array.slice(
                          bits,
                          body_start + length,
                          bit_array.byte_size(bits) - body_start - length,
                        )
                      {
                        Error(Nil) -> Error("rest ran past the buffer")
                        Ok(rest_bits) ->
                          case bit_array.to_string(rest_bits) {
                            Error(Nil) ->
                              Error("trailing bytes are not valid utf8")
                            Ok(rest) -> frame_loop(rest, [body, ..messages])
                          }
                      }
                  }
              }
          }
        }
      }
  }
}

fn content_length(headers: String) -> Result(Int, String) {
  case find_content_length(string.split(headers, "\r\n")) {
    Error(Nil) -> Error("message headers carry no Content-Length")
    Ok(value) ->
      case int.parse(value) {
        Error(Nil) -> Error("Content-Length is not a number: " <> value)
        Ok(length) -> Ok(length)
      }
  }
}

fn find_content_length(lines: List(String)) -> Result(String, Nil) {
  case lines {
    [] -> Error(Nil)
    [line, ..rest] -> {
      let lowered = string.lowercase(line)
      case string.starts_with(lowered, "content-length:") {
        True -> Ok(string.trim_start(string.drop_start(lowered, 15)))
        False -> find_content_length(rest)
      }
    }
  }
}

/// Handle one framed message. Returns the new state, the messages to write
/// back (raw JSON text - the shell adds the framing), and whether the server
/// should stop (`exit`).
pub fn handle(state: State, message: String) -> #(State, List(String), Bool) {
  case json.parse(message, message_decoder()) {
    Error(_) -> #(state, [error_message(None, -32_700, "invalid JSON")], False)
    Ok(decoded) -> dispatch(state, decoded)
  }
}

fn message_decoder() -> decode.Decoder(Message) {
  decode.then(decode.at(["method"], decode.string), fn(method) {
    decode.then(optional_dynamic_field("id"), fn(id) {
      decode.then(optional_dynamic_field("params"), fn(params) {
        decode.success(Message(method:, id:, params:))
      })
    })
  })
}

/// An optional JSON-RPC field: notifications carry neither `id` nor `params`,
/// so a missing field decodes to `None` rather than failing the message.
fn optional_dynamic_field(key: String) -> decode.Decoder(Option(Dynamic)) {
  decode.one_of(
    decode.map(decode.at([key], decode.dynamic), fn(value) { Some(value) }),
    or: [decode.success(None)],
  )
}

fn dispatch(state: State, message: Message) -> #(State, List(String), Bool) {
  case message.method {
    "initialize" -> #(
      state,
      [response_message(message.id, initialize_result())],
      False,
    )
    "initialized" -> #(state, [], False)
    "shutdown" -> #(state, [response_message(message.id, json.null())], False)
    "exit" -> #(state, [], True)
    "textDocument/didOpen" -> open(state, message.params)
    "textDocument/didChange" -> change(state, message.params)
    "textDocument/didClose" -> close(state, message.params)
    "textDocument/inlayHint" -> inlay_hint(state, message)
    // Weave W1.4: structural selection over the lossless CST. The requests
    // carry byte offsets, not LSP positions - the adapter converts, and on
    // the ASCII corpus the two encodings agree (the recorded boundary).
    "eyg/selectNode" -> structural_request(state, message, select_node_compute)
    "eyg/selectParent" ->
      structural_request(state, message, select_parent_compute)
    "eyg/selectChild" ->
      structural_request(state, message, select_child_compute)
    "eyg/expandSelection" ->
      structural_request(state, message, expand_selection_compute)
    // Weave W2.2: the transformation surface - the trunk command vocabulary
    // subset (commands.md: wrap, abstract; split is a recorded gap) served
    // over the CST. The response carries the transformed document text; the
    // host applies it as a didChange. A refusal (-32602) names the reason;
    // nothing malformed is ever returned - transform.gleam validates every
    // result against the M0 contract before it leaves the module.
    "eyg/wrap" -> transform_request(state, message, wrap_compute)
    "eyg/abstract" -> transform_request(state, message, abstract_compute)
    _ -> #(
      state,
      [
        error_message(
          message.id,
          -32_601,
          "method not found: " <> message.method,
        ),
      ],
      False,
    )
  }
}

fn initialize_result() -> Json {
  json.object([
    #(
      "capabilities",
      json.object([
        // Full sync: every change carries the whole document, which is what
        // the diagnostics pipeline consumes (parse over text).
        #("textDocumentSync", json.int(1)),
        #("positionEncoding", json.string("utf-16")),
        // Weave W1.5: expected types at the positions that carry them - let
        // definitions and call arguments. The hints ride the standard
        // inlayHint channel; the host renders and toggles them.
        #(
          "inlayHintProvider",
          json.object([#("resolveProvider", json.bool(False))]),
        ),
      ]),
    ),
  ])
}

fn open(state: State, params: Option(Dynamic)) -> #(State, List(String), Bool) {
  case params {
    None -> #(state, [], False)
    Some(params) ->
      case uri_of(params), text_of(params) {
        Some(uri), Some(text) -> {
          let state = State(dict.insert(state.documents, uri, text))
          #(state, [diagnostics_message(uri, text)], False)
        }
        _, _ -> #(state, [], False)
      }
  }
}

fn change(
  state: State,
  params: Option(Dynamic),
) -> #(State, List(String), Bool) {
  case params {
    None -> #(state, [], False)
    Some(params) ->
      case uri_of(params), changed_text_of(params) {
        Some(uri), Some(text) -> {
          let state = State(dict.insert(state.documents, uri, text))
          #(state, [diagnostics_message(uri, text)], False)
        }
        _, _ -> #(state, [], False)
      }
  }
}

fn close(
  state: State,
  params: Option(Dynamic),
) -> #(State, List(String), Bool) {
  case params {
    None -> #(state, [], False)
    Some(params) ->
      case uri_of(params) {
        Some(uri) -> {
          let state = State(dict.delete(state.documents, uri))
          #(state, [publish(uri, [])], False)
        }
        None -> #(state, [], False)
      }
  }
}

/// The shared shape of the four structural-selection requests (weave W1.4):
/// open document -> parse the CST -> hand it to the request's compute with
/// the raw params. The request is pure over the document the server already
/// holds; nothing here touches a stream. Errors: -32602 for params the
/// request cannot use (no uri, unknown document, out-of-range offset, missing
/// path), -32603 when the document does not parse - selection needs a CST,
/// and a broken document has none.
fn structural_request(
  state: State,
  message: Message,
  compute: fn(Cst, Dynamic) -> Result(Json, String),
) -> #(State, List(String), Bool) {
  case message.params {
    None -> #(
      state,
      [error_message(message.id, -32_602, "the request takes params")],
      False,
    )
    Some(params) ->
      case uri_of(params) {
        None -> #(
          state,
          [
            error_message(
              message.id,
              -32_602,
              "params carry no textDocument.uri",
            ),
          ],
          False,
        )
        Some(uri) ->
          case dict.get(state.documents, uri) {
            Error(Nil) -> #(
              state,
              [
                error_message(
                  message.id,
                  -32_602,
                  "document is not open: " <> uri,
                ),
              ],
              False,
            )
            Ok(text) ->
              case cst.parse(text) {
                Error(_) -> #(
                  state,
                  [
                    error_message(
                      message.id,
                      -32_603,
                      "document does not parse; structural selection needs a CST",
                    ),
                  ],
                  False,
                )
                Ok(parsed) ->
                  case compute(parsed, params) {
                    Error(reason) -> #(
                      state,
                      [error_message(message.id, -32_602, reason)],
                      False,
                    )
                    Ok(result) -> #(
                      state,
                      [response_message(message.id, result)],
                      False,
                    )
                  }
              }
          }
      }
  }
}

/// The innermost node under the cursor: the entry point every adapter uses
/// to turn a position into a selection the server can grow and shrink.
fn select_node_compute(parsed: Cst, params: Dynamic) -> Result(Json, String) {
  case int_field(params, "offset") {
    Error(_) -> Error("selectNode takes an offset")
    Ok(offset) ->
      case selection.select_at(parsed, offset) {
        None ->
          Error(
            "offset " <> int.to_string(offset) <> " is outside the document",
          )
        Some(path) -> Ok(selection_json(parsed, path))
      }
  }
}

/// Grow the selection one step up: the parent of the given path. The root
/// is its own parent (the fixed point), so the request never dead-ends.
fn select_parent_compute(parsed: Cst, params: Dynamic) -> Result(Json, String) {
  case int_list_field(params, "path") {
    Error(_) -> Error("selectParent takes a path")
    Ok(path) ->
      case selection.span_at(parsed, path) {
        None -> Error("the path does not exist in the document")
        Some(_) -> Ok(selection_json(parsed, selection.expand(path)))
      }
  }
}

/// Shrink the selection one step down: the child of the given path under
/// the anchor offset. At a leaf, or with no child under the anchor, the
/// selection is unchanged - the fixed point, no dead end.
fn select_child_compute(parsed: Cst, params: Dynamic) -> Result(Json, String) {
  case int_list_field(params, "path"), int_field(params, "offset") {
    Ok(path), Ok(offset) ->
      case selection.span_at(parsed, path) {
        None -> Error("the path does not exist in the document")
        Some(_) ->
          Ok(selection_json(parsed, selection.shrink(parsed, path, offset)))
      }
    _, _ -> Error("selectChild takes a path and an offset")
  }
}

/// Grow a text range to the node that encloses it whole: the smallest node
/// whose span contains start..end. A range no child contains whole stops at
/// the deepest ancestor that does (the fixed point).
fn expand_selection_compute(
  parsed: Cst,
  params: Dynamic,
) -> Result(Json, String) {
  case int_field(params, "start"), int_field(params, "end") {
    Ok(start), Ok(end) ->
      case end >= start {
        False -> Error("the end offset is before the start offset")
        True ->
          case selection.enclosing(parsed, start, end) {
            None -> Error("the range is outside the document")
            Some(path) -> Ok(selection_json(parsed, path))
          }
      }
    _, _ -> Error("expandSelection takes a start and an end offset")
  }
}

/// The shared shape of the two transformation requests (weave W2.2): open
/// document -> parse the CST -> hand text and parsed tree to the compute.
/// Same error discipline as the structural requests: -32602 for params the
/// request cannot use or a transformation the module refuses, -32603 when
/// the document does not parse - a transformation needs a CST like selection
/// does.
fn transform_request(
  state: State,
  message: Message,
  compute: fn(String, Cst, Dynamic) -> Result(Json, String),
) -> #(State, List(String), Bool) {
  case message.params {
    None -> #(
      state,
      [error_message(message.id, -32_602, "the request takes params")],
      False,
    )
    Some(params) ->
      case uri_of(params) {
        None -> #(
          state,
          [
            error_message(
              message.id,
              -32_602,
              "params carry no textDocument.uri",
            ),
          ],
          False,
        )
        Some(uri) ->
          case dict.get(state.documents, uri) {
            Error(Nil) -> #(
              state,
              [
                error_message(
                  message.id,
                  -32_602,
                  "document is not open: " <> uri,
                ),
              ],
              False,
            )
            Ok(text) ->
              case cst.parse(text) {
                Error(_) -> #(
                  state,
                  [
                    error_message(
                      message.id,
                      -32_603,
                      "document does not parse; transformations need a CST",
                    ),
                  ],
                  False,
                )
                Ok(parsed) ->
                  case compute(text, parsed, params) {
                    Error(reason) -> #(
                      state,
                      [error_message(message.id, -32_602, reason)],
                      False,
                    )
                    Ok(result) -> #(
                      state,
                      [response_message(message.id, result)],
                      False,
                    )
                  }
              }
          }
      }
  }
}

/// Wrap the selected node: `path`, `kind` ("lambda", "list", "record") and
/// `label` (the parameter or field name; unused for "list"). The response
/// carries the whole transformed document.
fn wrap_compute(
  text: String,
  _parsed: Cst,
  params: Dynamic,
) -> Result(Json, String) {
  case
    int_list_field(params, "path"),
    string_field(params, "kind"),
    string_field(params, "label")
  {
    Ok(path), Ok(kind), Ok(label) ->
      case decode_wrap_kind(kind) {
        None -> Error("wrap kind must be \"lambda\", \"list\" or \"record\"")
        Some(wrap_kind) ->
          case transform.wrap(text, path, wrap_kind, label) {
            Ok(result) -> Ok(json.object([#("text", json.string(result))]))
            Error(reason) -> Error(reason)
          }
      }
    _, _, _ -> Error("wrap takes a path, a kind and a label")
  }
}

/// Extract let (commands.md `abstract`): bind the selected node to `name`.
/// The response carries the whole transformed document.
fn abstract_compute(
  text: String,
  _parsed: Cst,
  params: Dynamic,
) -> Result(Json, String) {
  case int_list_field(params, "path"), string_field(params, "name") {
    Ok(path), Ok(name) ->
      case transform.abstract(text, path, name) {
        Ok(result) -> Ok(json.object([#("text", json.string(result))]))
        Error(reason) -> Error(reason)
      }
    _, _ -> Error("abstract takes a path and a name")
  }
}

fn decode_wrap_kind(kind: String) -> Option(transform.WrapKind) {
  case kind {
    "lambda" -> Some(transform.WrapLambda)
    "list" -> Some(transform.WrapList)
    "record" -> Some(transform.WrapRecord)
    _ -> None
  }
}

/// The shape every structural request returns: the path - which the adapter
/// holds for the next request - and the byte span the adapter maps onto its
/// text range. Spans are UTF-8 byte offsets into the document; on the ASCII
/// corpus they equal UTF-16 offsets, the same recorded boundary the LSP
/// positions carry.
fn selection_json(parsed: Cst, path: selection.Path) -> Json {
  case selection.span_at(parsed, path) {
    Some(#(start, end)) ->
      json.object([
        #("path", json.preprocessed_array(list.map(path, json.int))),
        #("span", json.preprocessed_array([json.int(start), json.int(end)])),
      ])
    None -> json.null()
  }
}

fn int_field(
  params: Dynamic,
  key: String,
) -> Result(Int, List(decode.DecodeError)) {
  decode.run(params, decode.at([key], decode.int))
}

fn string_field(
  params: Dynamic,
  key: String,
) -> Result(String, List(decode.DecodeError)) {
  decode.run(params, decode.at([key], decode.string))
}

fn int_list_field(
  params: Dynamic,
  key: String,
) -> Result(List(Int), List(decode.DecodeError)) {
  decode.run(params, decode.at([key], decode.list(decode.int)))
}

/// Weave W1.5: `textDocument/inlayHint`. The expected types at the positions
/// that carry them - every `let` definition and every call argument - from
/// the same checker the diagnostics run. Rules, recorded:
///
/// - A node whose checker status is an error gets no hint: the diagnostic
///   already blames it, and a best-effort type there would contradict it.
/// - A node with no position (the synthesized `#(0, 0)` spans of the M0
///   finding) gets no hint.
/// - The request's `range` is ignored at prototype depth: the whole document
///   is hinted, and the host filters what it shows.
/// - An unparseable document answers with no hints (the diagnostics channel
///   carries the failure); a document whose imports stop at `Lookup` keeps
///   the same boundary as type diagnostics - no types, no invented hints.
fn inlay_hint(state: State, message: Message) -> #(State, List(String), Bool) {
  case message.params {
    None -> #(
      state,
      [error_message(message.id, -32_602, "the request takes params")],
      False,
    )
    Some(params) ->
      case uri_of(params) {
        None -> #(
          state,
          [
            error_message(
              message.id,
              -32_602,
              "params carry no textDocument.uri",
            ),
          ],
          False,
        )
        Some(uri) ->
          case dict.get(state.documents, uri) {
            Error(Nil) -> #(
              state,
              [
                error_message(
                  message.id,
                  -32_602,
                  "document is not open: " <> uri,
                ),
              ],
              False,
            )
            Ok(text) -> #(
              state,
              [response_message(message.id, inlay_hints_json(text))],
              False,
            )
          }
      }
  }
}

fn inlay_hints_json(text: String) -> Json {
  let hints = case source.parse_diagnostic(text, source.Code(text), "") {
    Error(_) -> []
    Ok(parsed) -> type_inlay_hints(text, parsed)
  }
  json.preprocessed_array(hints)
}

/// The hints for a parsed document, over one inference run - the same
/// context the type diagnostics build. `Lookup` (an import the pure context
/// cannot resolve) stops the analysis: the document keeps its parse
/// diagnostics and gets no hints, the W1.2 boundary again.
fn type_inlay_hints(
  text: String,
  parsed: ir.Node(source.Location),
) -> List(Json) {
  let context =
    infer.pure()
    |> infer.with_effects(interface.types(computer.effects()))
    |> infer.with_declarations(check.extern_declarations(text))
  case infer.check(context, parsed) {
    infer.Done(analysis) -> collect_hints(text, analysis, parsed, [])
    infer.Lookup(reference: _, resume: _) -> []
  }
}

/// Pre-order walk: the interesting children of every node (a `let`
/// definition, an `Apply` argument), then the node's own children. The root
/// gets no hint: the whole program is not a position that expects a type.
fn collect_hints(
  text: String,
  analysis: infer.Analysis(source.Location),
  node: ir.Node(source.Location),
  hints: List(Json),
) -> List(Json) {
  let #(exp, _meta) = node
  let interesting = case exp {
    ir.Let(label: _, definition:, body: _) -> [definition]
    ir.Apply(func: _, argument:) -> [argument]
    _ -> []
  }
  let hints =
    list.fold(interesting, hints, fn(acc, child) {
      case hint_for(text, analysis, child) {
        Some(hint) -> [hint, ..acc]
        None -> acc
      }
    })
  list.fold(ir.children(node), hints, fn(acc, child) {
    collect_hints(text, analysis, child, acc)
  })
}

fn hint_for(
  text: String,
  analysis: infer.Analysis(source.Location),
  child: ir.Node(source.Location),
) -> Option(Json) {
  let #(_, meta) = child
  case meta {
    source.Location(origin: _, source: source.Text(code: _, span: span)) ->
      case location.is_empty(span) {
        True -> None
        False ->
          case infer.info_at(analysis, meta) {
            Ok(info) ->
              case info.status {
                Ok(_) -> Some(inlay_hint_json(text, span, info.type_))
                Error(_) -> None
              }
            Error(Nil) -> None
          }
      }
    source.Location(origin: _, source: source.Json) -> None
  }
}

fn inlay_hint_json(text: String, span: location.Span, type_: Mono) -> Json {
  json.object([
    // The hint trails the expression: `let x = 5: Integer`,
    // `!int_add(x: Integer, 3: Integer)`.
    #("position", position_json(lsp_position(text, span.1))),
    #("label", json.string(": " <> type_debug.mono(type_))),
    #("paddingLeft", json.bool(False)),
  ])
}

fn uri_of(params: Dynamic) -> Option(String) {
  run_to_option(decode.run(
    params,
    decode.at(["textDocument", "uri"], decode.string),
  ))
}

fn text_of(params: Dynamic) -> Option(String) {
  run_to_option(decode.run(
    params,
    decode.at(["textDocument", "text"], decode.string),
  ))
}

fn change_text_decoder() -> decode.Decoder(String) {
  use text <- decode.field("text", decode.string)
  decode.success(text)
}

fn changed_text_of(params: Dynamic) -> Option(String) {
  // Full sync (textDocumentSync 1): contentChanges carries exactly one
  // element, the whole document; the first is the document.
  let decoder = {
    use changes <- decode.field(
      "contentChanges",
      decode.list(change_text_decoder()),
    )
    decode.success(changes)
  }
  case decode.run(params, decoder) {
    Ok([first, ..]) -> Some(first)
    Ok([]) -> None
    Error(_) -> None
  }
}

fn run_to_option(value: Result(a, List(decode.DecodeError))) -> Option(a) {
  case value {
    Ok(inner) -> Some(inner)
    Error(_) -> None
  }
}

fn diagnostics_message(uri: String, text: String) -> String {
  publish(uri, parse_diagnostics(text))
}

fn publish(uri: String, diagnostics: List(Json)) -> String {
  json.to_string(
    json.object([
      #("jsonrpc", json.string("2.0")),
      #("method", json.string("textDocument/publishDiagnostics")),
      #(
        "params",
        json.object([
          #("uri", json.string(uri)),
          #("diagnostics", json.preprocessed_array(diagnostics)),
        ]),
      ),
    ]),
  )
}

/// The document's failures, in LSP shape: parse failures, or - when the
/// program parses - type failures from the same checker the `eyg check`
/// command runs. What an editor shows is what the CLI would say.
fn parse_diagnostics(text: String) -> List(Json) {
  case source.parse_diagnostic(text, source.Code(text), "") {
    Error(failure) -> [to_lsp_diagnostic(failure, text)]
    Ok(parsed) -> type_diagnostics(parsed, text)
  }
}

/// Type failures through `infer.check`, which is a pure state machine:
/// reports exist only when the analysis completes.
///
/// Boundary (recorded, weave W1.2): a program that imports something the
/// pure context cannot resolve stops at `Lookup` - the hub and file
/// resolution behind it are effects, and this core is pure. Such a document
/// keeps its parse diagnostics and loses type errors until a shell resolves
/// imports. The pure subset - most of the small and medium corpus - is fully
/// covered; the boundary is a feature of the split, not a silent gap.
fn type_diagnostics(
  parsed: ir.Node(source.Location),
  text: String,
) -> List(Json) {
  let context =
    infer.pure()
    |> infer.with_effects(interface.types(computer.effects()))
    |> infer.with_declarations(check.extern_declarations(text))
  case infer.check(context, parsed) {
    infer.Done(analysis) ->
      list.map(
        diagnostics.from_analysis(infer.all_reports(analysis), ""),
        fn(failure) { to_lsp_diagnostic(failure, text) },
      )
    infer.Lookup(reference: _, resume: _) -> []
  }
}

fn to_lsp_diagnostic(failure: eyg_diagnostic.Diagnostic, text: String) -> Json {
  let span = primary_span(failure)
  json.object([
    #(
      "range",
      json.object([
        #("start", position_json(lsp_position(text, span.0))),
        #("end", position_json(lsp_position(text, span.1))),
      ]),
    ),
    #("severity", json.int(severity_code(failure.severity))),
    #("source", json.string("eyg")),
    #("message", json.string(failure.message)),
  ])
}

fn primary_span(failure: eyg_diagnostic.Diagnostic) -> #(Int, Int) {
  case
    list.find(failure.sites, fn(site) { site.role == eyg_diagnostic.Primary })
  {
    Ok(site) -> site.span
    Error(_) -> #(0, 0)
  }
}

fn lsp_position(text: String, offset: Int) -> #(Int, Int) {
  case location.position_at(text, offset) {
    #(0, 0) -> #(0, 0)
    #(line, column) -> #(line - 1, column - 1)
  }
}

fn position_json(position: #(Int, Int)) -> Json {
  json.object([
    #("line", json.int(position.0)),
    #("character", json.int(position.1)),
  ])
}

fn severity_code(severity: eyg_diagnostic.Severity) -> Int {
  case severity {
    eyg_diagnostic.Error -> 1
    eyg_diagnostic.Warning -> 2
    eyg_diagnostic.Info -> 3
  }
}

fn response_message(id: Option(Dynamic), result: Json) -> String {
  json.to_string(
    json.object([
      #("jsonrpc", json.string("2.0")),
      #("id", id_json(id)),
      #("result", result),
    ]),
  )
}

fn error_message(id: Option(Dynamic), code: Int, message: String) -> String {
  json.to_string(
    json.object([
      #("jsonrpc", json.string("2.0")),
      #("id", id_json(id)),
      #(
        "error",
        json.object([
          #("code", json.int(code)),
          #("message", json.string(message)),
        ]),
      ),
    ]),
  )
}

fn id_json(id: Option(Dynamic)) -> Json {
  case id {
    None -> json.null()
    Some(value) ->
      case decode.run(value, decode.int) {
        Ok(number) -> json.int(number)
        Error(_) ->
          case decode.run(value, decode.string) {
            Ok(text) -> json.string(text)
            Error(_) -> json.null()
          }
      }
  }
}
