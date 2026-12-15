// End-to-end W1.5 demo (weave, docs/plan/structured-editors/weave.md):
// the adapter's OWN modules - framing, LspClient, offsets,
// SelectionController - driving the real `eyg lsp` server over stdio,
// exactly as extension.js does at runtime. The W1.1/W1.2 demos proved the
// diagnostics channel with an independent client; this one proves the W1.4
// selection requests and the W1.5 inlay hints through the adapter stack a
// user gets.
//
// Run from packages/gleam_cli:
//   node demo/lsp_structured_demo.cjs
//
// The server is the built CLI (same entry the W1.1 demo uses: the app
// module, not the generated private_main pointer). Every check prints one
// PASS/FAIL line; the script exits 0 only when all pass. Record the output
// in the weave.md Review as the W1.5 evidence.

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
  "01_arith.eyg",
);

const { LspClient } = require("../../vscode-eyg/src/client");
const { offsetAt, positionAt } = require("../../vscode-eyg/src/offsets");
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
const text = readFileSync(corpusProgram, "utf8");

// Diagnostics the server publishes, as the extension collects them.
const diagnostics = [];
const diagWaiters = [];
const client = new LspClient({
  input: server.stdout,
  output: server.stdin,
  onNotification: (method, params) => {
    if (method === "textDocument/publishDiagnostics" && params.uri === uri) {
      diagnostics.push(params.diagnostics);
      const wake = diagWaiters.shift();
      if (wake) wake(params.diagnostics);
    }
  },
});

function waitForDiagnostics() {
  if (diagnostics.length > 0) return Promise.resolve(diagnostics[0]);
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(
      () => reject(new Error("timeout waiting for diagnostics")),
      15000,
    );
    diagWaiters.push(() => {
      clearTimeout(timeout);
      resolve(diagnostics[0]);
    });
  });
}

// The editor surface the controller needs, backed by this file: the cursor
// sits on the `5` of `let x = 5` (line 1, character 8); the selection is
// whatever the demo sets before calling expandSelection.
function makeEditor(cursor, selection) {
  const state = { cursor, selection, selections: [], errors: [] };
  return {
    state,
    activeDocument: () => ({ uri, text }),
    cursor: () => state.cursor,
    selection: () => state.selection,
    setSelection: (start, end) => state.selections.push({ start, end }),
    reportError: (message) => state.errors.push(message),
  };
}

// The client with a spy: the demo asserts on the exact params the controller
// sent, not just on what came back.
function spyClient(inner, sent) {
  return {
    sendRequest: async (method, params) => {
      sent.push({ method, params });
      return inner.sendRequest(method, params);
    },
  };
}

async function main() {
  const init = await client.initialize();
  check(
    "initialize advertises the inlay hint provider",
    init && init.capabilities && init.capabilities.inlayHintProvider !== undefined,
    JSON.stringify(init),
  );

  client.notify("textDocument/didOpen", {
    textDocument: { uri, languageId: "eyg", version: 1, text },
  });
  const openDiagnostics = await waitForDiagnostics();
  check(
    "clean corpus program publishes an empty diagnostics list",
    Array.isArray(openDiagnostics) && openDiagnostics.length === 0,
    JSON.stringify(openDiagnostics),
  );

  // W1.5: inlay hints over the same checker as the diagnostics.
  const hints = await client.sendRequest("textDocument/inlayHint", {
    textDocument: { uri },
  });
  const hintShape =
    Array.isArray(hints) &&
    hints.length >= 3 && // the three `let` definitions alone
    hints.every(
      (hint) =>
        hint &&
        typeof hint.label === "string" &&
        hint.label.startsWith(": ") &&
        hint.position &&
        typeof hint.position.line === "number" &&
        typeof hint.position.character === "number",
    );
  check(
    `inlay hints: ${Array.isArray(hints) ? hints.length : "not an array"} hints, every one labelled ": <type>" at a position`,
    hintShape,
    JSON.stringify(hints),
  );

  // W1.4 + W1.5: the selection commands through the adapter stack.
  const sent = [];
  const editor = makeEditor({ line: 1, character: 8 }, null);
  const controller = new SelectionController({
    client: spyClient(client, sent),
    editor,
  });

  await controller.selectNode();
  const nodeResult = sent[0] && sent[0].params;
  const byteOfFive = offsetAt(text, 1, 8);
  check(
    "selectNode sends the cursor's byte offset",
    sent.length === 1 &&
      sent[0].method === "eyg/selectNode" &&
      nodeResult.textDocument.uri === uri &&
      nodeResult.offset === byteOfFive,
    JSON.stringify(sent[0]),
  );
  const nodeResponse = editor.state.selections.at(-1);
  check(
    "selectNode applies the returned span as the editor selection",
    editor.state.selections.length === 1 &&
      nodeResponse &&
      nodeResponse.start.line === 1 &&
      nodeResponse.end.line === 1,
    JSON.stringify(editor.state.selections),
  );
  // The span the server returned (via the controller's path state) must
  // cover the byte we asked about. The controller does not expose it, so
  // re-derive it from the path it remembered.
  const nodePath = controller.paths.get(uri);
  const nodeSpanResult = await client.sendRequest("eyg/selectParent", {
    textDocument: { uri },
    path: nodePath,
  });
  check(
    "the selected node's span covers the cursor byte",
    nodeSpanResult &&
      nodeSpanResult.span &&
      nodeSpanResult.span[0] <= byteOfFive &&
      byteOfFive <= nodeSpanResult.span[1],
    JSON.stringify(nodeSpanResult),
  );

  await controller.selectParent();
  check(
    "selectParent grows from the remembered path",
    sent.length === 2 &&
      sent[1].method === "eyg/selectParent" &&
      JSON.stringify(sent[1].params.path) === JSON.stringify(nodePath),
    JSON.stringify(sent[1]),
  );
  const parentSpan = editor.state.selections.at(-1);
  check(
    "the parent selection is at least as wide as the node's",
    parentSpan &&
      parentSpan.start.character <= nodeResponse.start.character &&
      parentSpan.end.character >= nodeResponse.end.character,
    JSON.stringify(editor.state.selections),
  );

  await controller.selectChild();
  check(
    "selectChild carries the path and the cursor anchor",
    sent.length === 3 &&
      sent[2].method === "eyg/selectChild" &&
      sent[2].params.path.length > 0 &&
      sent[2].params.offset === byteOfFive,
    JSON.stringify(sent[2]),
  );

  // expandSelection over a range spanning two lines: the server grows it to
  // the node that encloses it whole.
  editor.state.selection = {
    start: { line: 1, character: 4 },
    end: { line: 2, character: 11 },
  };
  await controller.expandSelection();
  const startByte = offsetAt(text, 1, 4);
  const endByte = offsetAt(text, 2, 11) - 1; // VS Code end is exclusive
  check(
    "expandSelection sends the inclusive byte range",
    sent.length === 4 &&
      sent[3].method === "eyg/expandSelection" &&
      sent[3].params.start === startByte &&
      sent[3].params.end === endByte,
    JSON.stringify(sent[3]),
  );
  const expandSpanResult = await client.sendRequest("eyg/expandSelection", {
    textDocument: { uri },
    start: startByte,
    end: endByte,
  });
  check(
    "the enclosing node holds the whole range",
    expandSpanResult &&
      expandSpanResult.span[0] <= startByte &&
      endByte <= expandSpanResult.span[1],
    JSON.stringify(expandSpanResult),
  );
  check(
    "no error was reported along the way",
    editor.state.errors.length === 0,
    JSON.stringify(editor.state.errors),
  );

  await client.shutdown();
  client.notify("exit", null);
  const code = await new Promise((resolve) => server.on("close", resolve));
  check("server exits after shutdown and exit", code === 0, `exit code ${code}`);

  console.log(
    failures === 0
      ? "weave W1.5 structured demo: PASS"
      : `weave W1.5 structured demo: FAIL (${failures})`,
  );
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((error) => {
  console.log(`FAIL  ${error.message}`);
  server.kill();
  process.exit(1);
});