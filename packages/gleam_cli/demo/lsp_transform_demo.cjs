// End-to-end W2.3 demo (weave, docs/plan/structured-editors/weave.md):
// the adapter's OWN modules - LspClient, offsets, SelectionController -
// driving the real `eyg lsp` server over stdio through a full
// select -> wrap -> re-select -> abstract cycle on a corpus program,
// exactly as extension.js does at runtime.
//
// The program is editors/corpus/small/14_numeric_record.eyg. The flow:
//   1. select the `3` of `{x: 3, y: 4}` (position computed, not hardcoded);
//   2. wrap it in a lambda named `n`  -> {x: (n) -> { 3 }, y: 4};
//   3. re-select on the transformed document and abstract it to `z`
//      -> let z = 3 / let point = {x: (n) -> { z }, y: 4};
//   4. a refusal: wrapping with the reserved name `handle` says why and
//      changes nothing (principle 5).
// Every didChange the controller triggers is sent to the server as the
// extension's change listener would (full sync), and the diagnostics the
// server publishes on each change prove the transformed document still
// parses. Every check prints one PASS/FAIL line; the script exits 0 only
// when all pass. Record the output in the weave.md Review as W2.3 evidence.
//
// Run from packages/gleam_cli:
//   node demo/lsp_transform_demo.cjs

"use strict";

const { spawn } = require("node:child_process");
const { readFileSync } = require("node:fs");
const { dirname, join } = require("node:path");

const here = __dirname;
const pkgRoot = join(here, "..");
const repoRoot = join(pkgRoot, "..", "..");
const corpusProgram = join(
  repoRoot,
  "editors",
  "corpus",
  "small",
  "14_numeric_record.eyg",
);

const { LspClient } = require("../../vscode-eyg/src/client");
const { offsetAt } = require("../../vscode-eyg/src/offsets");
const { SelectionController } = require("../../vscode-eyg/src/selection");

function serverCommand() {
  const appModule = join(
    pkgRoot,
    "build",
    "dev",
    "javascript",
    "eyg_cli",
    "eyg_cli.mjs",
  );
  try {
    readFileSync(appModule);
    return [process.execPath, [join(here, "lsp_server_entry.mjs"), "lsp"]];
  } catch {
    // fall through to gleam run
  }
  return ["gleam", ["run", "--target", "javascript", "--runtime", "bun", "--", "lsp"]];
}

const [command, args] = serverCommand();
const server = spawn(command, args, { stdio: ["pipe", "pipe", "inherit"] });

let failures = 0;
function check(name, ok, detail) {
  const line = `${ok ? "PASS" : "FAIL"}  ${name}`;
  console.log(line);
  if (!ok) {
    failures += 1;
    if (detail) console.log(`      ${detail}`);
  }
}

const uri = `file://${corpusProgram}`;
const originalText = readFileSync(corpusProgram, "utf8");

// The expected texts, derived from the transform module's surgery (the
// selected node's span is replaced; abstract inserts the let at the line
// start). Hardcoded here so the demo asserts exact output, not just shape.
const expected_after_wrap =
  "// small 14: numeric record fields - constant lens targets (L2.2).\n" +
  "let point = {x: (n) -> { 3 }, y: 4}\n" +
  "point";
const expected_after_abstract =
  "// small 14: numeric record fields - constant lens targets (L2.2).\n" +
  "let z = 3\n" +
  "let point = {x: (n) -> { z }, y: 4}\n" +
  "point";

// Diagnostics the server publishes, as the extension collects them: one
// per didOpen/didChange, in order. The waiters all wake on every
// notification; waitForDiagnostics(n) resolves once n have arrived.
const diagnostics = [];
const diagWaiters = [];
const client = new LspClient({
  input: server.stdout,
  output: server.stdin,
  onNotification: (method, params) => {
    if (method === "textDocument/publishDiagnostics" && params.uri === uri) {
      diagnostics.push(params.diagnostics);
      for (const wake of diagWaiters.splice(0)) wake();
    }
  },
});

function waitForDiagnostics(count) {
  if (diagnostics.length >= count) return Promise.resolve();
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(
      () => reject(new Error("timeout waiting for diagnostics")),
      15000,
    );
    diagWaiters.push(() => {
      clearTimeout(timeout);
      resolve();
    });
  });
}

// The (line, character) of the `tail`-th character after `needle` in
// `text`. The corpus is ASCII, so character and byte arithmetic agree; the
// positions still go through offsets.offsetAt on the way to the server.
function position_of(text, needle, tail) {
  const idx = text.indexOf(needle);
  if (idx < 0) throw new Error(`needle not found: ${needle}`);
  const before = text.slice(0, idx);
  const line = before.split("\n").length - 1;
  const lineStart = before.lastIndexOf("\n") + 1;
  return { line, character: idx - lineStart + tail };
}

// The editor surface the controller needs, stateful: a transformation
// replaces the document, exactly as the vscode wiring's edit does (the
// didChange that follows is sent below, as the extension's listener would).
function makeEditor(text) {
  const state = {
    doc: { uri, text },
    cursor: { line: 0, character: 0 },
    selection: null,
    selections: [],
    replacements: [],
    errors: [],
  };
  return {
    state,
    activeDocument: () => state.doc,
    cursor: () => state.cursor,
    selection: () => state.selection,
    setSelection: (start, end) => state.selections.push({ start, end }),
    replaceDocumentText: (text) => {
      state.replacements.push(text);
      state.doc = { uri, text };
      state.selection = { start: { line: 0, character: 0 }, end: { line: 0, character: 0 } };
    },
    reportError: (message) => state.errors.push(message),
  };
}

// The client with a spy: the demo asserts on the exact params the
// controller sent, not just on what came back.
function spyClient(inner, sent) {
  return {
    sendRequest: async (method, params) => {
      sent.push({ method, params });
      return inner.sendRequest(method, params);
    },
  };
}

async function main() {
  await client.initialize();
  client.notify("textDocument/didOpen", {
    textDocument: { uri, languageId: "eyg", version: 1, text: originalText },
  });
  await waitForDiagnostics(1);
  check(
    "clean corpus program publishes an empty diagnostics list",
    diagnostics[0].length === 0,
    JSON.stringify(diagnostics[0]),
  );

  const sent = [];
  const editor = makeEditor(originalText);
  const controller = new SelectionController({
    client: spyClient(client, sent),
    editor,
  });

  // 1. select the `3` of `{x: 3, y: 4}` - position computed from the text.
  const cursor_on_three = position_of(originalText, "{x: 3", 4);
  const byte_of_three = offsetAt(
    originalText,
    cursor_on_three.line,
    cursor_on_three.character,
  );
  check(
    "the cursor computed for `3` really sits on `3`",
    originalText[byte_of_three] === "3",
    `byte ${byte_of_three} is ${JSON.stringify(originalText[byte_of_three])}`,
  );
  editor.state.cursor = cursor_on_three;
  await controller.selectNode();
  const nodePath = controller.paths.get(uri);
  const nodeSpan = await client.sendRequest("eyg/selectParent", {
    textDocument: { uri },
    path: nodePath,
  });
  check(
    "selectNode lands on the node whose span covers the `3` byte",
    sent[0].method === "eyg/selectNode" &&
      sent[0].params.offset === byte_of_three &&
      nodeSpan.span[0] <= byte_of_three &&
      byte_of_three <= nodeSpan.span[1],
    JSON.stringify({ sent: sent[0], nodeSpan }),
  );

  // 2. wrap it in a lambda named `n`.
  await controller.wrap("lambda", "n");
  check(
    "wrap sends the remembered path, the kind and the label",
    sent[1].method === "eyg/wrap" &&
      sent[1].params.path.length > 0 &&
      sent[1].params.kind === "lambda" &&
      sent[1].params.label === "n",
    JSON.stringify(sent[1]),
  );
  check(
    "wrap replaces the document with {x: (n) -> { 3 }, y: 4}",
    editor.state.doc.text === expected_after_wrap &&
      editor.state.replacements.length === 1,
    JSON.stringify(editor.state.doc.text),
  );
  check(
    "wrap clears the stale path",
    !controller.paths.has(uri),
    JSON.stringify(nodePath),
  );

  // The extension's change listener sends this automatically; the demo
  // sends it by hand, and the server's diagnostics prove the result parses.
  client.notify("textDocument/didChange", {
    textDocument: { uri, version: 2 },
    contentChanges: [{ text: expected_after_wrap }],
  });
  await waitForDiagnostics(2);
  check(
    "the wrapped document publishes empty diagnostics (it parses)",
    diagnostics[1].length === 0,
    JSON.stringify(diagnostics[1]),
  );

  // 3. re-select on the transformed document, then abstract to `z`.
  const cursor_inside_lambda = position_of(expected_after_wrap, "(n) -> { 3", 9);
  const byte_inside_lambda = offsetAt(
    expected_after_wrap,
    cursor_inside_lambda.line,
    cursor_inside_lambda.character,
  );
  check(
    "the re-select cursor sits on the `3` inside the lambda body",
    expected_after_wrap[byte_inside_lambda] === "3",
    `byte ${byte_inside_lambda}`,
  );
  editor.state.cursor = cursor_inside_lambda;
  await controller.selectNode();
  await controller.abstract("z");
  check(
    "abstract carries the remembered path and the name",
    sent[2].method === "eyg/selectNode" &&
      sent[3].method === "eyg/abstract" &&
      sent[3].params.name === "z",
    JSON.stringify(sent.slice(2)),
  );
  check(
    "abstract extracts let z = 3 and leaves z in its place",
    editor.state.doc.text === expected_after_abstract &&
      editor.state.replacements.length === 2,
    JSON.stringify(editor.state.doc.text),
  );
  check("abstract clears the stale path", !controller.paths.has(uri));

  client.notify("textDocument/didChange", {
    textDocument: { uri, version: 3 },
    contentChanges: [{ text: expected_after_abstract }],
  });
  await waitForDiagnostics(3);
  check(
    "the abstracted document publishes empty diagnostics (it parses)",
    diagnostics[2].length === 0,
    JSON.stringify(diagnostics[2]),
  );

  // 4. a refusal: the reserved-word trap (navigation-spec F4). Wrap the
  // `3` of `let z = 3` with the reserved name `handle`: the server says
  // why, nothing changes, and the selection stays usable.
  const cursor_on_three_again = position_of(expected_after_abstract, "let z = 3", 8);
  editor.state.cursor = cursor_on_three_again;
  await controller.selectNode();
  await controller.wrap("lambda", "handle");
  check(
    "a reserved label is refused with the reason, not guessed",
    editor.state.replacements.length === 2 &&
      editor.state.errors.length === 1 &&
      /reserved/.test(editor.state.errors[0]),
    JSON.stringify(editor.state.errors),
  );
  check(
    "the refusal leaves the selection usable",
    controller.paths.has(uri),
  );

  await client.shutdown();
  client.notify("exit", null);
  const code = await new Promise((resolve) => server.on("close", resolve));
  check("server exits after shutdown and exit", code === 0, `exit code ${code}`);

  console.log(
    failures === 0
      ? "weave W2.3 transform demo: PASS"
      : `weave W2.3 transform demo: FAIL (${failures})`,
  );
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((error) => {
  console.log(`FAIL  ${error.message}`);
  server.kill();
  process.exit(1);
});