//// The weave W1.1 gate, headless: a client that speaks the protocol to
//// `lsp.handle` directly - framing, initialize, didOpen/didChange/didClose,
//// publishDiagnostics, exit. The stdio shell adds no logic, so what is proven
//// here is what the server does; the demo harness (demo/lsp_client.cjs)
//// proves the same protocol over real stdio.

import eyg/cli/lsp
import eyg/parser/cst
import eyg/parser/selection
import gleam/int
import gleam/list
import gleam/option.{Some}
import gleam/string

const clean_program = "let x = 5\nx"

const broken_program = "let x = "

const type_error_program = "let x = 5\nlet y = !int_add(x, \"2\")\ny"

const hint_program = "let x = 5\nlet y = !int_add(x, 3)\ny"

const imported_program =
  "let {list} = import \"../../../eyg_packages/standard/index.eyg.json\"\nlist"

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

fn result_unwrap_or(value: Result(String, Nil), fallback: String) -> String {
  case value {
    Ok(inner) -> inner
    Error(_) -> fallback
  }
}
