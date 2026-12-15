//// The weave W1.1 gate, headless: a client that speaks the protocol to
//// `lsp.handle` directly - framing, initialize, didOpen/didChange/didClose,
//// publishDiagnostics, exit. The stdio shell adds no logic, so what is proven
//// here is what the server does; the demo harness (demo/lsp_client.cjs)
//// proves the same protocol over real stdio.

import eyg/cli/lsp
import gleam/int
import gleam/list
import gleam/string

const clean_program = "let x = 5\nx"

const broken_program = "let x = "

const type_error_program = "let x = 5\nlet y = !int_add(x, \"2\")\ny"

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

fn result_unwrap_or(value: Result(String, Nil), fallback: String) -> String {
  case value {
    Ok(inner) -> inner
    Error(_) -> fallback
  }
}
