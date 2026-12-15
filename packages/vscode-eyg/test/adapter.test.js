// The headless adapter test (weave W1.5, docs/plan/structured-editors/
// weave.md): VS Code/VSCodium is not installed on this host, so the adapter
// is demonstrated where it can be proven without one - its logic, against
// the same protocol the server speaks.
//
// What is proven here:
// - framing: encode/decode round trips, partial chunks, byte-exact bodies;
// - offsets: (line, character) <-> UTF-8 byte offsets, including a
//   surrogate-pair case where the UTF-16 and UTF-8 counts diverge;
// - client: request/response correlation, notifications, error rejection;
// - selection: the four structural commands send the requests the server
//   defines, carry the right params, and apply the returned span as the
//   editor selection - with a fake client and a fake editor, no vscode.
// - transformations (W2.3): wrap and abstract send eyg/wrap and
//   eyg/abstract with the remembered path, replace the document with the
//   returned text, and clear the stale path; without a selection they say
//   so instead of guessing.
//
// Run: node --test test/  (from packages/vscode-eyg)

"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const { EventEmitter } = require("node:events");

const { encodeMessage, createParser } = require("../src/framing");
const { offsetAt, positionAt } = require("../src/offsets");
const { LspClient } = require("../src/client");
const { SelectionController } = require("../src/selection");

test("framing: a message round-trips through encode and parse", () => {
  const body = { jsonrpc: "2.0", id: 1, method: "eyg/selectNode", params: {} };
  const parser_messages = [];
  const parser = createParser((message) => parser_messages.push(message));
  parser.feed(encodeMessage(body));
  assert.deepEqual(parser_messages, [body]);
});

test("framing: a partial chunk is held until the rest arrives", () => {
  const body = { jsonrpc: "2.0", method: "textDocument/publishDiagnostics" };
  const wire = encodeMessage(body);
  const seen = [];
  const parser = createParser((message) => seen.push(message));
  parser.feed(wire.subarray(0, wire.length - 3));
  assert.deepEqual(seen, []);
  parser.feed(wire.subarray(wire.length - 3));
  assert.deepEqual(seen, [body]);
});

test("framing: two bodies in one chunk come out earliest first", () => {
  const first = { jsonrpc: "2.0", id: 1, result: "a" };
  const second = { jsonrpc: "2.0", method: "window/logMessage" };
  const seen = [];
  const parser = createParser((message) => seen.push(message));
  parser.feed(Buffer.concat([encodeMessage(first), encodeMessage(second)]));
  assert.deepEqual(seen, [first, second]);
});

test("framing: a body with multi-byte utf8 keeps byte-exact lengths", () => {
  const body = { jsonrpc: "2.0", result: "label: \u{1F331} \u00e9" };
  const seen = [];
  const parser = createParser((message) => seen.push(message));
  parser.feed(encodeMessage(body));
  assert.deepEqual(seen, [body]);
});

const text = "let x = 5\nlet y = \"a\u{1F331}b\"\ny";

test("offsets: ascii positions convert both ways", () => {
  assert.equal(offsetAt(text, 0, 8), 8); // the `5` on line 0
  // Byte 9 is the newline itself: positionAt snaps to the character that
  // starts there, which is still on line 0.
  assert.deepEqual(positionAt(text, 9), { line: 0, character: 9 });
  // A character past a line's end clamps to the line end: line 2 holds a
  // single `y` at byte 27, so character 4 clamps to byte 28, the position
  // just after it.
  assert.equal(offsetAt(text, 2, 4), 28);
  assert.deepEqual(positionAt(text, offsetAt(text, 2, 4)), {
    line: 2,
    character: 1,
  });
});

test("offsets: utf-8 byte counts survive a surrogate pair", () => {
  // Line 1 holds a\u{1F331}b: the emoji is 4 utf-8 bytes, 2 code units.
  // Line 1 characters: l e t ' ' y ' ' = ' ' " a <emoji 2 units> b " -
  // so `b` is character 12, at byte 24 (line start 10 + 10 + 4).
  const byte_of_b = offsetAt(text, 1, 12);
  assert.equal(byte_of_b, 10 + 10 + 4);
  assert.deepEqual(positionAt(text, byte_of_b), { line: 1, character: 12 });
  // A byte offset inside the emoji (bytes 20-23) snaps to the emoji's
  // start, not a cut.
  assert.deepEqual(positionAt(text, 21), { line: 1, character: 10 });
});

test("client: requests correlate by id, notifications dispatch", async () => {
  const input = new EventEmitter();
  const written = [];
  const output = { write: (chunk) => written.push(chunk) };
  const notifications = [];
  const client = new LspClient({
    input,
    output,
    onNotification: (method, params) => notifications.push([method, params]),
  });

  const pending = client.sendRequest("eyg/selectNode", { offset: 8 });
  // The server answers out of band: feed a framed response.
  const request = JSON.parse(
    Buffer.concat(written)
      .toString("utf8")
      .split("\r\n\r\n")[1],
  );
  input.emit(
    "data",
    encodeMessage({ jsonrpc: "2.0", id: request.id, result: { path: [0], span: [8, 9] } }),
  );
  assert.deepEqual(await pending, { path: [0], span: [8, 9] });

  input.emit(
    "data",
    encodeMessage({
      jsonrpc: "2.0",
      method: "textDocument/publishDiagnostics",
      params: { uri: "file:///tmp/x.eyg", diagnostics: [] },
    }),
  );
  assert.equal(notifications.length, 1);
  assert.equal(notifications[0][0], "textDocument/publishDiagnostics");
});

test("client: an error response rejects the request", async () => {
  const input = new EventEmitter();
  const written = [];
  const client = new LspClient({
    input,
    output: { write: (chunk) => written.push(chunk) },
  });
  const pending = client.sendRequest("eyg/selectNode", {});
  const request = JSON.parse(
    Buffer.concat(written)
      .toString("utf8")
      .split("\r\n\r\n")[1],
  );
  input.emit(
    "data",
    encodeMessage({
      jsonrpc: "2.0",
      id: request.id,
      error: { code: -32603, message: "document does not parse" },
    }),
  );
  await assert.rejects(pending, /document does not parse/);
});

// A fake editor with the same shape the vscode wiring provides.
function fakeEditor(initial) {
  const state = {
    doc: initial.doc,
    cursor: initial.cursor || { line: 0, character: 0 },
    selection: initial.selection || null,
    set_selections: [],
    replacements: [],
    errors: [],
  };
  return {
    state,
    activeDocument: () => state.doc,
    cursor: () => state.cursor,
    selection: () => state.selection,
    setSelection: (start, end) => state.set_selections.push({ start, end }),
    replaceDocumentText: (text) => {
      state.replacements.push(text);
      state.doc = { ...state.doc, text };
      state.selection = { start: { line: 0, character: 0 }, end: { line: 0, character: 0 } };
    },
    reportError: (message) => state.errors.push(message),
  };
}

function fakeClient(responses) {
  const state = { requests: [] };
  return {
    state,
    sendRequest: async (method, params) => {
      state.requests.push({ method, params });
      const response = responses[method];
      if (response instanceof Error) throw response;
      return response;
    },
  };
}

const doc = { uri: "file:///tmp/sel.eyg", text };

test("selection: selectNode sends the cursor offset and applies the span", async () => {
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3, 0], span: [8, 9] },
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  assert.deepEqual(client.state.requests, [
    {
      method: "eyg/selectNode",
      params: { textDocument: { uri: doc.uri }, offset: 8 },
    },
  ]);
  assert.deepEqual(editor.state.set_selections, [
    { start: { line: 0, character: 8 }, end: { line: 0, character: 9 } },
  ]);
});

test("selection: selectParent grows from the remembered path", async () => {
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3, 0], span: [8, 9] },
    "eyg/selectParent": { path: [3], span: [4, 9] },
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  await controller.selectParent();
  assert.deepEqual(client.state.requests[1].params, {
    textDocument: { uri: doc.uri },
    path: [3, 0],
  });
  assert.deepEqual(editor.state.set_selections.at(-1), {
    start: { line: 0, character: 4 },
    end: { line: 0, character: 9 },
  });
});

test("selection: selectChild carries the path and the cursor anchor", async () => {
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3], span: [4, 9] },
    "eyg/selectChild": { path: [3, 0], span: [8, 9] },
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  await controller.selectChild();
  assert.deepEqual(client.state.requests[1].params, {
    textDocument: { uri: doc.uri },
    path: [3],
    offset: 8,
  });
  assert.deepEqual(editor.state.set_selections.at(-1).start, {
    line: 0,
    character: 8,
  });
});

test("selection: expandSelection sends an inclusive byte range", async () => {
  const editor = fakeEditor({
    doc,
    selection: {
      start: { line: 0, character: 4 },
      end: { line: 0, character: 9 },
    },
  });
  const client = fakeClient({
    "eyg/expandSelection": { path: [], span: [0, text.length - 1] },
  });
  const controller = new SelectionController({ client, editor });
  await controller.expandSelection();
  // VS Code's end is exclusive; the server's is inclusive: end - 1.
  assert.deepEqual(client.state.requests[0].params, {
    textDocument: { uri: doc.uri },
    start: 4,
    end: 8,
  });
});

test("selection: without a selection, parent and child say so", async () => {
  const editor = fakeEditor({ doc });
  const client = fakeClient({});
  const controller = new SelectionController({ client, editor });
  await controller.selectParent();
  await controller.selectChild();
  assert.equal(client.state.requests.length, 0);
  assert.equal(editor.state.errors.length, 2);
  assert.match(editor.state.errors[0], /Select Node first/);
});

test("selection: a server error is reported, not thrown", async () => {
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": new Error("document does not parse"),
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  assert.equal(editor.state.set_selections.length, 0);
  assert.match(editor.state.errors[0], /document does not parse/);
});

// Transformations (W2.3): wrap and abstract over the remembered path.

test("transformations: wrap carries path, kind and label, then replaces", async () => {
  const wrapped = `${text}\nlet wrapped = 1`;
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3, 0], span: [8, 9] },
    "eyg/wrap": { text: wrapped },
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  await controller.wrap("lambda", "n");
  assert.deepEqual(client.state.requests[1].params, {
    textDocument: { uri: doc.uri },
    path: [3, 0],
    kind: "lambda",
    label: "n",
  });
  // The returned text becomes the document, through the editor.
  assert.deepEqual(editor.state.replacements, [wrapped]);
  assert.equal(editor.state.doc.text, wrapped);
  // The transformation replaced the document: the old path is stale, so
  // the next grow says "select first" instead of growing into new text.
  await controller.selectParent();
  assert.equal(client.state.requests.length, 2);
  assert.match(editor.state.errors.at(-1), /Select Node first/);
});

test("transformations: abstract carries the name and replaces", async () => {
  const extracted = `${text}\nlet z = 5`;
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3], span: [4, 9] },
    "eyg/abstract": { text: extracted },
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  await controller.abstract("z");
  assert.deepEqual(client.state.requests[1].params, {
    textDocument: { uri: doc.uri },
    path: [3],
    name: "z",
  });
  assert.deepEqual(editor.state.replacements, [extracted]);
  assert.equal(editor.state.doc.text, extracted);
  assert.equal(controller.paths.has(doc.uri), false);
});

test("transformations: without a selection, wrap and abstract say so", async () => {
  const editor = fakeEditor({ doc });
  const client = fakeClient({});
  const controller = new SelectionController({ client, editor });
  await controller.wrap("list", "");
  await controller.abstract("z");
  assert.equal(client.state.requests.length, 0);
  assert.equal(editor.state.replacements.length, 0);
  assert.equal(editor.state.errors.length, 2);
  assert.match(editor.state.errors[0], /Select Node first/);
});

test("transformations: a server refusal is reported, not applied", async () => {
  const editor = fakeEditor({ doc, cursor: { line: 0, character: 8 } });
  const client = fakeClient({
    "eyg/selectNode": { path: [3], span: [4, 9] },
    "eyg/wrap": new Error("<handle> is reserved: effect-handler vocabulary cannot be a binding name"),
  });
  const controller = new SelectionController({ client, editor });
  await controller.selectNode();
  await controller.wrap("lambda", "handle");
  assert.equal(editor.state.replacements.length, 0);
  assert.match(editor.state.errors.at(-1), /reserved/);
  // The refusal left the selection alone: the path is still usable.
  assert.deepEqual(controller.paths.get(doc.uri), [3]);
});