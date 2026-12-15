//// The weave W1.1 gate, headless: a client that speaks the protocol to
//// `lsp.handle` directly - framing, initialize, didOpen/didChange/didClose,
//// publishDiagnostics, exit. The stdio shell adds no logic, so what is proven
//// here is what the server does; the demo harness (demo/lsp_client.cjs)
//// proves the same protocol over real stdio.

import eyg/cli/lsp
import eyg/parser/cst
import eyg/parser/selection
import eyg/parser/transform as eyg_transform
import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json
import gleam/list
import gleam/option.{Some}
import gleam/string

const clean_program = "let x = 5\nx"

const broken_program = "let x = "

const type_error_program = "let x = 5\nlet y = !int_add(x, \"2\")\ny"

const hint_program = "let x = 5\nlet y = !int_add(x, 3)\ny"

const imported_program =
  "let {list} = import \"../../../eyg_packages/standard/index.eyg.json\"\nlist"

// Weave W2.1 mirror programs: the corpus constructs the command-level
// property needs, hermetic per navigation-spec.md §4. `shared_program` is
// the 13_shared_list shape - one let-bound value feeding two positions, the
// anchor where the naive edit is ambiguous (lever L2.3).
const shared_program =
  "let items = [1, 2, 3]\nlet pair = {first: items, second: items}\npair"

const record_select_program =
  "let person = {name: \"Alice\", age: 30}\nlet name = person.name\n{name}"

fn frame(text: String) -> String {
  "Content-Length: "
  <> int.to_string(string.byte_size(text))
  <> "\r\n\r\n"
  <> text
}

fn did_open(uri: String, text: String) -> String {
  "{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didOpen\",\"params\":{\"textDocument\":{\"uri\":\""
  <> uri
  <> "\",\"languageId\":\"eyg\",\"version\":1,\"text\":\""
  <> text
  <> "\"}}}"
}

fn escaped(text: String) -> String {
  text
  |> string.replace("\\", "\\\\")
  |> string.replace("\n", "\\n")
  |> string.replace("\r", "\\r")
  |> string.replace("\"", "\\\"")
}

fn did_open_escaped(uri: String, text: String) -> String {
  did_open(uri, escaped(text))
}

fn did_change(uri: String, text: String) -> String {
  "{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didChange\",\"params\":{\"textDocument\":{\"uri\":\""
  <> uri
  <> "\",\"version\":2},\"contentChanges\":[{\"text\":\""
  <> escaped(text)
  <> "\"}]}}"
}

pub fn frame_single_message_test() {
  let buffer = frame("{\"a\":1}")
  let assert Ok(#(messages, rest)) = lsp.frame_all(buffer)
  assert messages == ["{\"a\":1}"]
  assert rest == ""
}

pub fn frame_two_messages_one_chunk_test() {
  let buffer = frame("{\"a\":1}") <> frame("{\"b\":2}")
  let assert Ok(#(messages, rest)) = lsp.frame_all(buffer)
  assert messages == ["{\"a\":1}", "{\"b\":2}"]
  assert rest == ""
}

pub fn frame_partial_headers_test() {
  let buffer = "Content-Length: 7"
  let assert Ok(#(messages, rest)) = lsp.frame_all(buffer)
  assert messages == []
  assert rest == buffer
}

pub fn frame_partial_body_test() {
  let buffer = "Content-Length: 20\r\n\r\n{\"a\":1}"
  let assert Ok(#(messages, rest)) = lsp.frame_all(buffer)
  assert messages == []
  assert rest == buffer
}

pub fn frame_missing_content_length_test() {
  let assert Error(_) = lsp.frame_all("GET / HTTP/1.1\r\n\r\n")
}

pub fn initialize_test() {
  let message =
    "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}"
  let #(_state, responses, stop) = lsp.handle(lsp.initial(), message)
  assert stop == False
  assert list.length(responses) == 1
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"id\":1")
  assert string.contains(response, "\"textDocumentSync\":1")
  assert string.contains(response, "\"positionEncoding\":\"utf-16\"")
  assert string.contains(response, "inlayHintProvider")
}

pub fn did_open_clean_program_test() {
  let uri = "file:///tmp/clean.eyg"
  let message = did_open_escaped(uri, clean_program)
  let #(_state, responses, stop) = lsp.handle(lsp.initial(), message)
  assert stop == False
  assert list.length(responses) == 1
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "textDocument/publishDiagnostics")
  assert string.contains(response, uri)
  // A clean program publishes an empty diagnostics list, not silence.
  assert string.contains(response, "\"diagnostics\":[]")
}

pub fn did_open_broken_program_test() {
  let uri = "file:///tmp/broken.eyg"
  let message = did_open_escaped(uri, broken_program)
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"severity\":1")
  assert string.contains(response, "\"source\":\"eyg\"")
  // The parse failure is positioned, and the range starts at line 0.
  assert string.contains(response, "\"line\":0")
  assert string.contains(response, "\"diagnostics\":[]") == False
}

pub fn did_change_replaces_diagnostics_test() {
  let uri = "file:///tmp/changing.eyg"
  let #(state_after_open, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let #(_, responses, _) =
    lsp.handle(state_after_open, did_change(uri, broken_program))
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"severity\":1")
}

pub fn did_close_clears_test() {
  let uri = "file:///tmp/closing.eyg"
  let open = did_open_escaped(uri, broken_program)
  let #(state_after_open, _, _) = lsp.handle(lsp.initial(), open)
  let close =
    "{\"jsonrpc\":\"2.0\",\"method\":\"textDocument/didClose\",\"params\":{\"textDocument\":{\"uri\":\""
  let close = close <> uri <> "\"}}}"
  let #(_, responses, _) = lsp.handle(state_after_open, close)
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"diagnostics\":[]")
}

pub fn unknown_method_test() {
  let message = "{\"jsonrpc\":\"2.0\",\"id\":7,\"method\":\"eyg/nope\"}"
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"code\":-32601")
}

pub fn shutdown_returns_null_test() {
  let message = "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"shutdown\"}"
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"result\":null")
}

pub fn did_open_type_error_test() {
  let uri = "file:///tmp/typed.eyg"
  let message = did_open_escaped(uri, type_error_program)
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = list.first(responses) |> result_unwrap_or("")
  // The checker's own words, in the LSP shape: a positioned severity-1
  // diagnostic whose message is the type mismatch.
  assert string.contains(response, "\"severity\":1")
  assert string.contains(response, "type mismatch")
  assert string.contains(response, "\"source\":\"eyg\"")
}

pub fn imported_program_keeps_parse_diagnostics_test() {
  // The recorded Lookup boundary: an import the pure context cannot resolve
  // stops the checker, and the document keeps parse diagnostics only - no
  // type errors are invented, and the document is not refused.
  let uri = "file:///tmp/imported.eyg"
  let message = did_open_escaped(uri, imported_program)
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = list.first(responses) |> result_unwrap_or("")
  assert string.contains(response, "\"diagnostics\":[]")
}

pub fn exit_stops_test() {
  let message = "{\"jsonrpc\":\"2.0\",\"method\":\"exit\"}"
  let #(_, responses, stop) = lsp.handle(lsp.initial(), message)
  assert stop == True
  assert responses == []
}

// Weave W1.4: the structural-selection custom requests. Each response is
// cross-checked against the pure algebra the server computes over - the wire
// and the module cannot disagree without a test failing.

pub fn select_node_returns_the_innermost_node_test() {
  let uri = "file:///tmp/select.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let message = request(11, "eyg/selectNode", doc_params(uri, "\"offset\":8"))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  let assert Ok(parsed) = cst.parse(clean_program)
  let assert Some(expected) = selection.select_at(parsed, 8)
  let assert Some(#(start, end)) = selection.span_at(parsed, expected)
  assert string.contains(response, "\"path\":" <> path_json(expected))
  assert string.contains(response, "\"span\":" <> span_json(start, end))
}

pub fn select_parent_and_child_round_trip_test() {
  let uri = "file:///tmp/round.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let assert Ok(parsed) = cst.parse(clean_program)
  let assert Some(inner) = selection.select_at(parsed, 8)
  // Grow: the parent of the landing, same shape over the wire.
  let parent_message =
    request(
      12,
      "eyg/selectParent",
      doc_params(uri, "\"path\":" <> path_json(inner)),
    )
  let #(state2, responses, _) = lsp.handle(state, parent_message)
  let parent_response = result_unwrap_or(list.first(responses), "")
  let parent = selection.expand(inner)
  let assert Some(#(p_start, p_end)) = selection.span_at(parsed, parent)
  assert string.contains(parent_response, "\"path\":" <> path_json(parent))
  assert string.contains(
    parent_response,
    "\"span\":" <> span_json(p_start, p_end),
  )
  // Shrink back at the same anchor: the anchored round trip, over the wire.
  let child_message =
    request(
      13,
      "eyg/selectChild",
      doc_params(uri, "\"path\":" <> path_json(parent) <> ",\"offset\":8"),
    )
  let #(_, child_responses, _) = lsp.handle(state2, child_message)
  let child_response = result_unwrap_or(list.first(child_responses), "")
  assert string.contains(child_response, "\"path\":" <> path_json(inner))
}

pub fn expand_selection_encloses_a_range_test() {
  let uri = "file:///tmp/expand.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let assert Ok(parsed) = cst.parse(clean_program)
  let message =
    request(14, "eyg/expandSelection", doc_params(uri, "\"start\":0,\"end\":9"))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  let assert Some(enclosed) = selection.enclosing(parsed, 0, 9)
  let assert Some(#(start, end)) = selection.span_at(parsed, enclosed)
  assert start <= 0
  assert 9 <= end
  assert string.contains(response, "\"path\":" <> path_json(enclosed))
}

pub fn structural_requests_reject_bad_params_test() {
  // Unknown document.
  let message =
    request(
      15,
      "eyg/selectNode",
      doc_params("file:///tmp/nope.eyg", "\"offset\":0"),
    )
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = result_unwrap_or(list.first(responses), "")
  assert string.contains(response, "\"code\":-32602")
  // Out-of-range offset.
  let uri = "file:///tmp/oor.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let oor_message =
    request(16, "eyg/selectNode", doc_params(uri, "\"offset\":9999"))
  let #(_, oor_responses, _) = lsp.handle(state, oor_message)
  let oor_response = result_unwrap_or(list.first(oor_responses), "")
  assert string.contains(oor_response, "\"code\":-32602")
  assert string.contains(oor_response, "outside the document")
  // A path that does not exist.
  let parent_message =
    request(17, "eyg/selectParent", doc_params(uri, "\"path\":[99]"))
  let #(_, parent_responses, _) = lsp.handle(state, parent_message)
  let parent_response = result_unwrap_or(list.first(parent_responses), "")
  assert string.contains(parent_response, "\"code\":-32602")
  assert string.contains(parent_response, "does not exist")
}

pub fn structural_requests_need_a_parsable_document_test() {
  // Selection needs a CST; a broken document has none, and the refusal says
  // so instead of inventing a selection.
  let uri = "file:///tmp/broken_select.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, broken_program))
  let message = request(18, "eyg/selectNode", doc_params(uri, "\"offset\":0"))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  assert string.contains(response, "\"code\":-32603")
}

// Weave W2.1: the command-level selection property - up-then-down = identity
// and no dead ends, through the request surface adapters actually use. The
// corpus-wide algebra proof lives in gleam_parser's corpus_selection_test
// (32/32 programs); this proves the four eyg/ requests implement that
// algebra, over mirror programs covering the corpus constructs including the
// shared-anchor shape. The source's M2 signal for weave - "does expand-shrink
// satisfy up then down = identity as a property test?" - is answered YES at
// both layers.

/// The cap on iterated cycles: one full chain costs depth(p) steps; a cycle
/// that does not converge inside the cap is a failure, not a skip.
const cycle_cap = 64

pub fn up_then_down_identity_through_requests_test() {
  let mirrors = [
    #("clean", clean_program),
    #("shared", shared_program),
    #("record", record_select_program),
  ]
  let results =
    list.map(mirrors, fn(mirror) { wire_cycle_mirror(mirror.0, mirror.1) })
  let failures = list.flatten(list.map(results, fn(result) { result.0 }))
  // The vacuity guard: a mirror with too few anchors would pass without
  // exercising the cycle. Every mirror here has several statement-level
  // positions, so the floor is a real check, not a formality.
  let thin =
    list.filter(results, fn(result) { result.1 < 3 })
    |> list.map(fn(result) { "mirror too thin: " <> int.to_string(result.1) })
  let anchors =
    list.fold(results, 0, fn(acc, result) { int.add(acc, result.1) })
  io.println(
    "weave W2.1: "
    <> int.to_string(list.length(mirrors))
    <> " mirror programs, "
    <> int.to_string(anchors)
    <> " anchors, up-then-down identity and no dead ends through the four requests",
  )
  list.each(failures, fn(failure) { io.println("weave W2.1: " <> failure) })
  assert thin == []
  assert failures == []
}

fn wire_cycle_mirror(
  program_name: String,
  program: String,
) -> #(List(String), Int) {
  let uri = "file:///tmp/w21_" <> program_name <> ".eyg"
  let #(state, _, _) = lsp.handle(lsp.initial(), did_open_escaped(uri, program))
  let assert Ok(parsed) = cst.parse(program)
  // The anchors: distinct span starts of nodes that hold a byte - the same
  // anchor definition the algebra test uses, deduplicated (the cycle is a
  // function of the offset alone).
  let anchors =
    selection.all_paths(parsed)
    |> list.filter_map(fn(path) {
      case selection.span_at(parsed, path) {
        Some(#(start, end)) if start < end -> Ok(start)
        _ -> Error(Nil)
      }
    })
    |> list.unique
  let failures =
    list.flatten(
      list.map(anchors, fn(anchor) {
        wire_cycle(state, uri, parsed, program_name, anchor)
      }),
    )
  #(failures, list.length(anchors))
}

/// One anchor through the request surface: selectNode lands; selectParent
/// grows the landing to the root in exactly depth steps with no dead end and
/// the root as its own parent; selectChild back at the anchor returns the
/// same landing. Every step is cross-checked against the pure algebra - the
/// wire and the module cannot disagree without a failure here.
fn wire_cycle(
  state: lsp.State,
  uri: String,
  parsed: cst.Cst,
  program_name: String,
  anchor: Int,
) -> List(String) {
  let prefix = program_name <> " anchor(" <> int.to_string(anchor) <> ")"

  // Down: the request's landing is the algebra's landing.
  let #(state, node_response) =
    wire_request(
      state,
      uri,
      100,
      "eyg/selectNode",
      "\"offset\":" <> int.to_string(anchor),
    )
  case response_path(node_response) {
    Error(_) -> [prefix <> " selectNode returned no path"]
    Ok(reached) ->
      case selection.select_at(parsed, anchor) {
        Some(expected) if expected != reached -> [
          prefix <> " selectNode disagrees with select_at",
        ]
        _ -> wire_cycle_up(state, uri, parsed, prefix, anchor, reached)
      }
  }
}

fn wire_cycle_up(
  state: lsp.State,
  uri: String,
  parsed: cst.Cst,
  prefix: String,
  anchor: Int,
  reached: List(Int),
) -> List(String) {
  // Up: grow one step at a time to the root; the root is a fixed point.
  let grown = grow_to_root(state, uri, prefix, reached, 0)
  case grown {
    Error(failure) -> [failure]
    Ok(#(state, steps)) ->
      case steps == list.length(reached) {
        False -> [
          prefix
          <> " reached the root in "
          <> int.to_string(steps)
          <> " steps, expected "
          <> int.to_string(list.length(reached)),
        ]
        True -> {
          let #(state, root_response) =
            wire_request(state, uri, 102, "eyg/selectParent", "\"path\":[]")
          case response_path(root_response) {
            Error(_) -> [prefix <> " selectParent at the root returned no path"]
            Ok(root) if root == [] ->
              wire_cycle_down(state, uri, parsed, prefix, anchor, reached)
            Ok(other) -> [
              prefix <> " the root is not its own parent: " <> path_label(other),
            ]
          }
        }
      }
  }
}

fn grow_to_root(
  state: lsp.State,
  uri: String,
  prefix: String,
  path: List(Int),
  steps: Int,
) -> Result(#(lsp.State, Int), String) {
  case path {
    [] -> Ok(#(state, steps))
    _ if steps >= cycle_cap ->
      Error(prefix <> " did not reach the root inside the cap")
    _ -> {
      let #(state, parent_response) =
        wire_request(
          state,
          uri,
          101,
          "eyg/selectParent",
          "\"path\":" <> path_json(path),
        )
      case response_path(parent_response) {
        Error(_) -> Error(prefix <> " selectParent returned no path")
        Ok(next) ->
          case selection.expand(path) {
            expanded if next != expanded ->
              Error(prefix <> " selectParent disagrees with expand")
            _ if next == path ->
              Error(prefix <> " selectParent dead-ended below the root")
            _ -> grow_to_root(state, uri, prefix, next, steps + 1)
          }
      }
    }
  }
}

fn wire_cycle_down(
  state: lsp.State,
  uri: String,
  parsed: cst.Cst,
  prefix: String,
  anchor: Int,
  reached: List(Int),
) -> List(String) {
  // Down: from the root, shrink at the anchor until the fixed point; the
  // fixed point is the landing selectNode returned (the anchored round trip,
  // through the wire).
  let landed =
    shrink_to_fixed_point(state, uri, parsed, prefix, anchor, [], [], 0)
  case landed {
    Error(failure) -> [failure]
    Ok(#(_, final)) if final != reached -> [
      prefix
      <> " the shrink chain ended at "
      <> path_label(final)
      <> ", selectNode landed at "
      <> path_label(reached),
    ]
    Ok(_) -> []
  }
}

fn shrink_to_fixed_point(
  state: lsp.State,
  uri: String,
  parsed: cst.Cst,
  prefix: String,
  anchor: Int,
  path: List(Int),
  seen: List(List(Int)),
  steps: Int,
) -> Result(#(lsp.State, List(Int)), String) {
  case steps >= cycle_cap {
    True -> Error(prefix <> " the shrink chain did not converge inside the cap")
    False ->
      case list.contains(seen, path) {
        True -> Error(prefix <> " the shrink chain revisited a path")
        False -> {
          let fields =
            "\"path\":"
            <> path_json(path)
            <> ",\"offset\":"
            <> int.to_string(anchor)
          let #(state, child_response) =
            wire_request(state, uri, 103, "eyg/selectChild", fields)
          case response_path(child_response) {
            Error(_) -> Error(prefix <> " selectChild returned no path")
            Ok(next) ->
              case selection.shrink(parsed, path, anchor) {
                expected if next != expected ->
                  Error(prefix <> " selectChild disagrees with shrink")
                _ ->
                  case next == path {
                    True -> Ok(#(state, next))
                    False ->
                      shrink_to_fixed_point(
                        state,
                        uri,
                        parsed,
                        prefix,
                        anchor,
                        next,
                        [path, ..seen],
                        steps + 1,
                      )
                  }
              }
          }
        }
      }
  }
}

fn wire_request(
  state: lsp.State,
  uri: String,
  id: Int,
  method: String,
  fields: String,
) -> #(lsp.State, String) {
  let #(state2, responses, _) =
    lsp.handle(state, request(id, method, doc_params(uri, fields)))
  #(state2, result_unwrap_or(list.first(responses), ""))
}

// Weave W2.2: the transformation requests. Each response is cross-checked
// against the pure transform module - the wire and the module cannot
// disagree without a test failing - and a refusal names the reason.

pub fn wrap_request_transforms_the_document_test() {
  let uri = "file:///tmp/w22_wrap.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  // The landing at offset 8 is the selection the adapter would hold.
  let assert Ok(parsed) = cst.parse(clean_program)
  let assert Some(path) = selection.select_at(parsed, 8)
  let #(_, response) =
    wire_request(
      state,
      uri,
      110,
      "eyg/wrap",
      "\"path\":" <> path_json(path) <> ",\"kind\":\"lambda\",\"label\":\"p\"",
    )
  let text = result_unwrap_or(response_text(response), "")
  // The wire and the module agree.
  let assert Ok(expected) =
    eyg_transform.wrap(clean_program, path, eyg_transform.WrapLambda, "p")
  assert text == expected
  // And the result is the expected document, round-tripping.
  assert text == "let x = (p) -> { 5 }\nx"
  let assert Ok(reparsed) = cst.parse(text)
  assert cst.render(reparsed) == text
}

pub fn abstract_request_binds_the_selection_test() {
  let uri = "file:///tmp/w22_abstract.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let assert Ok(parsed) = cst.parse(clean_program)
  let assert Some(path) = selection.select_at(parsed, 8)
  let #(_, response) =
    wire_request(
      state,
      uri,
      111,
      "eyg/abstract",
      "\"path\":" <> path_json(path) <> ",\"name\":\"sum\"",
    )
  let text = result_unwrap_or(response_text(response), "")
  let assert Ok(expected) = eyg_transform.abstract(clean_program, path, "sum")
  assert text == expected
  assert text == "let sum = 5\nlet x = sum\nx"
  let assert Ok(reparsed) = cst.parse(text)
  assert cst.render(reparsed) == text
}

pub fn transform_requests_refuse_and_say_why_test() {
  let uri = "file:///tmp/w22_refuse.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, clean_program))
  let assert Ok(parsed) = cst.parse(clean_program)
  let assert Some(path) = selection.select_at(parsed, 8)
  // A path that does not exist.
  let #(state, response) =
    wire_request(
      state,
      uri,
      112,
      "eyg/wrap",
      "\"path\":[99],\"kind\":\"lambda\",\"label\":\"p\"",
    )
  assert string.contains(response, "\"code\":-32602")
  assert string.contains(response, "the path does not exist in the document")
    == True
  // An unknown wrap kind (the path is real, so the refusal is the kind).
  let #(state, response) =
    wire_request(
      state,
      uri,
      113,
      "eyg/wrap",
      "\"path\":" <> path_json(path) <> ",\"kind\":\"tuple\",\"label\":\"p\"",
    )
  assert string.contains(response, "\"code\":-32602")
  assert string.contains(response, "wrap kind must be") == True
  // A reserved name (navigation-spec.md finding F4).
  let #(state, response) =
    wire_request(
      state,
      uri,
      114,
      "eyg/abstract",
      "\"path\":" <> path_json(path) <> ",\"name\":\"handle\"",
    )
  assert string.contains(response, "\"code\":-32602")
  assert string.contains(response, "is reserved") == True
  // An unparseable document: no CST, no transformation (-32603).
  let #(state, _, _) = lsp.handle(state, did_open_escaped(uri, broken_program))
  let #(state, response) =
    wire_request(
      state,
      uri,
      115,
      "eyg/wrap",
      "\"path\":" <> path_json(path) <> ",\"kind\":\"lambda\",\"label\":\"p\"",
    )
  let _ = state
  assert string.contains(response, "\"code\":-32603")
}

fn response_text(response: String) -> Result(String, json.DecodeError) {
  json.parse(response, decode.at(["result", "text"], decode.string))
}

fn response_path(response: String) -> Result(List(Int), json.DecodeError) {
  json.parse(response, decode.at(["result", "path"], decode.list(decode.int)))
}

fn path_label(path: List(Int)) -> String {
  "/" <> string.join(list.map(path, int.to_string), with: "/")
}

fn request(id: Int, method: String, params: String) -> String {
  "{\"jsonrpc\":\"2.0\",\"id\":"
  <> int.to_string(id)
  <> ",\"method\":\""
  <> method
  <> "\",\"params\":"
  <> params
  <> "}"
}

// Weave W1.5: inlay hints - the expected types at the positions that carry
// them.

pub fn inlay_hint_lets_and_call_arguments_test() {
  let uri = "file:///tmp/hints.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, hint_program))
  let message = request(20, "textDocument/inlayHint", doc_params(uri, ""))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  // The program's positions all infer Integer: two definitions (x, y) and
  // two call arguments (x, 3) carry an expected type.
  assert string.contains(response, "\"label\":\": Integer\"")
  assert count_occurrences(response, ": Integer") >= 4
}

pub fn inlay_hint_skips_error_nodes_test() {
  let uri = "file:///tmp/hint_err.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, type_error_program))
  let message = request(21, "textDocument/inlayHint", doc_params(uri, ""))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  // The clean `x` definition still hints; the broken `"2"` argument gets no
  // hint - its diagnostic already blames it, and a best-effort type there
  // would contradict it.
  assert string.contains(response, "\"label\":\": Integer\"")
  assert string.contains(response, "\": String\"") == False
}

pub fn inlay_hint_broken_document_is_empty_test() {
  let uri = "file:///tmp/hint_broken.eyg"
  let #(state, _, _) =
    lsp.handle(lsp.initial(), did_open_escaped(uri, broken_program))
  let message = request(22, "textDocument/inlayHint", doc_params(uri, ""))
  let #(_, responses, _) = lsp.handle(state, message)
  let response = result_unwrap_or(list.first(responses), "")
  // No hints, and no error: the diagnostics channel carries the failure.
  assert string.contains(response, "\"result\":[]")
}

pub fn inlay_hint_unknown_document_test() {
  let message =
    request(
      23,
      "textDocument/inlayHint",
      doc_params("file:///tmp/nope.eyg", ""),
    )
  let #(_, responses, _) = lsp.handle(lsp.initial(), message)
  let response = result_unwrap_or(list.first(responses), "")
  assert string.contains(response, "\"code\":-32602")
}

fn count_occurrences(text: String, needle: String) -> Int {
  list.length(string.split(text, needle)) - 1
}

fn doc_params(uri: String, fields: String) -> String {
  case fields {
    "" -> "{\"textDocument\":{\"uri\":\"" <> uri <> "\"}}"
    _ -> "{\"textDocument\":{\"uri\":\"" <> uri <> "\"}," <> fields <> "}"
  }
}

fn path_json(path: List(Int)) -> String {
  "[" <> string.join(list.map(path, int.to_string), with: ",") <> "]"
}

fn span_json(start: Int, end: Int) -> String {
  "[" <> int.to_string(start) <> "," <> int.to_string(end) <> "]"
}

fn result_unwrap_or(value: Result(a, b), fallback: a) -> a {
  case value {
    Ok(inner) -> inner
    Error(_) -> fallback
  }
}
