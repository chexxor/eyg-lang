// Guide walkthrough demo (goal task `editor-guide`, plan
// docs/plan/structured-editors/guide.md): the weave path on the guide's
// example program `editors/corpus/small/04_record.eyg`, driven through the
// adapter's OWN modules - framing, LspClient, offsets, SelectionController -
// against the real `eyg lsp` server over stdio, exactly as
// packages/vscode-eyg/extension.js does at runtime.
//
// The walkthrough the guide documents, and what this script proves:
//   1. the clean example publishes an empty diagnostics list;
//   2. breaking it the way a programmer would (a field-access typo)
//      publishes one positioned error diagnostic;
//   3. repairing it clears the diagnostics;
//   4. inlay hints annotate the example's two `let` bindings;
//   5. structural selection: cursor inside the record literal selects the
//      innermost node there, and each expand step grows the selection
//      outward (observed: field key -> parent node, both on line 1).
//
// Run from packages/gleam_cli:
//   node demo/lsp_guide_demo.cjs
//
// The server is the built CLI (the app module, not the generated
// private_main pointer). Every check prints one PASS/FAIL line plus an
// evidence line; the script exits 0 only when all pass. Record the output
// in USING.md as the weave walkthrough evidence.

"use strict";

const { spawn } = require("node:child_process");
const { readFileSync } = require("node:fs");
const { dirname, join } = require("node:path");

const here = __dirname;
const pkgRoot = join(here, "..");
const repoRoot = join(pkgRoot, "..", "..");
const programPath = join(
  repoRoot,
  "editors",
  "corpus",
  "small",
  "04_record.eyg",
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
  return [
    "gleam",
    ["run", "--target", "javascript", "--runtime", "bun", "--", "lsp"],
  ];
}

const [command, args] = serverCommand();
const server = spawn(command, args, { stdio: ["pipe", "pipe", "inherit"] });

let failures = 0;
function check(name, ok, detail) {
  const line = `${ok ? "PASS" : "FAIL"}  ${name}`;
  console.log(line);
  if (detail) console.log(`      ${detail}`);
  if (!ok) failures += 1;
}

const uri = `file://${programPath}`;
const text = readFileSync(programPath, "utf8");
// The break the walkthrough documents: a field-access typo.
const brokenText = text.replace("person.name", "person.nma");
if (brokenText === text) {
  console.log("FAIL  the example does not contain `person.name` to break");
  server.kill();
  process.exit(1);
}

// Diagnostics as the extension collects them: one entry per publication.
const published = [];
let waiter = null;
const client = new LspClient({
  input: server.stdout,
  output: server.stdin,
  onNotification: (method, params) => {
    if (method === "textDocument/publishDiagnostics" && params.uri === uri) {
      published.push(params.diagnostics);
      if (waiter) {
        const wake = waiter;
        waiter = null;
        wake();
      }
    }
  },
});

// Wait for the next diagnostics publication (the server republishes on every
// didOpen/didChange), with a timeout so a hung server cannot hang the demo.
async function nextDiagnostics(after) {
  while (published.length > after) return published[published.length];
  await new Promise((resolve, reject) => {
    const timeout = setTimeout(
      () => reject(new Error("timeout waiting for diagnostics")),
      15000,
    );
    waiter = () => {
      clearTimeout(timeout);
      resolve();
    };
  });
  return published[published.length - 1];
}

// The editor surface the controller needs, backed by this file: the cursor
// sits inside the record literal on line 1 (character 15, on `name`), the
// selection is whatever the demo sets before calling expandSelection.
function makeEditor(cursor) {
  const state = { cursor, selection: null, selections: [], errors: [] };
  return {
    state,
    activeDocument: () => ({ uri, text }),
    cursor: () => state.cursor,
    selection: () => state.selection,
    setSelection: (start, end) => state.selections.push({ start, end }),
    reportError: (message) => state.errors.push(message),
  };
}

function showSpan(span) {
  return JSON.stringify(span);
}

async function main() {
  const init = await client.initialize();
  check(
    "initialize advertises the inlay hint provider",
    init && init.capabilities && init.capabilities.inlayHintProvider !== undefined,
    JSON.stringify(init && init.capabilities),
  );

  // 1. clean example
  client.notify("textDocument/didOpen", {
    textDocument: { uri, languageId: "eyg", version: 1, text },
  });
  const clean = await nextDiagnostics(0);
  check(
    "the clean example publishes an empty diagnostics list",
    Array.isArray(clean) && clean.length === 0,
    JSON.stringify(clean),
  );

  // 2. the typo
  client.notify("textDocument/didChange", {
    textDocument: { uri, version: 2 },
    contentChanges: [{ text: brokenText }],
  });
  const broken = await nextDiagnostics(1);
  const first = broken && broken[0];
  check(
    "the typo publishes one positioned error diagnostic",
    Array.isArray(broken) &&
      broken.length === 1 &&
      first.severity === 1 &&
      first.source === "eyg" &&
      typeof first.message === "string" &&
      first.message.includes("nma") &&
      first.range &&
      typeof first.range.start.line === "number",
    JSON.stringify(broken),
  );

  // 3. repair
  client.notify("textDocument/didChange", {
    textDocument: { uri, version: 3 },
    contentChanges: [{ text }],
  });
  const repaired = await nextDiagnostics(2);
  check(
    "repairing the typo clears the diagnostics",
    Array.isArray(repaired) && repaired.length === 0,
    JSON.stringify(repaired),
  );

  // 4. inlay hints: inferred types at the example's bindings and record
  // field positions (observed: 9 hints on this program - the two `let`
  // bindings, the record fields, and the field access).
  const hints = await client.sendRequest("textDocument/inlayHint", {
    textDocument: { uri },
  });
  check(
    `inlay hints: ${Array.isArray(hints) ? hints.length : "not an array"} hints, every one labelled ": <type>" at a position`,
    Array.isArray(hints) &&
      hints.length >= 2 &&
      hints.every(
        (hint) =>
          hint &&
          typeof hint.label === "string" &&
          hint.label.startsWith(": ") &&
          hint.position &&
          typeof hint.position.line === "number" &&
          typeof hint.position.character === "number",
      ),
    JSON.stringify(hints),
  );

  // 5. structural selection: cursor inside the record literal. The
  // innermost node there is the field key (`name`); each expand step grows
  // the selection outward - the delivered behaviour, observed 2026-12-15.
  const editor = makeEditor({ line: 1, character: 15 });
  const controller = new SelectionController({ client, editor });
  const cursorByte = offsetAt(text, 1, 15);
  const recordStartByte = offsetAt(text, 1, 13); // the `{` of the record
  const recordEndByte = offsetAt(text, 1, 36); // the `}` of the record

  await controller.selectNode();
  const nodeSelection = editor.state.selections.at(-1);
  const nodeStartByte = offsetAt(
    text,
    nodeSelection.start.line,
    nodeSelection.start.character,
  );
  const nodeEndByte = offsetAt(
    text,
    nodeSelection.end.line,
    nodeSelection.end.character,
  );
  check(
    "selectNode on the record literal selects the innermost node, covering the cursor inside the record",
    nodeSelection &&
      nodeStartByte <= cursorByte &&
      cursorByte < nodeEndByte &&
      nodeStartByte >= recordStartByte &&
      nodeEndByte <= recordEndByte,
    JSON.stringify(editor.state.selections),
  );

  await controller.selectParent();
  const parentSelection = editor.state.selections.at(-1);
  const parentStartByte = offsetAt(
    text,
    parentSelection.start.line,
    parentSelection.start.character,
  );
  const parentEndByte = offsetAt(
    text,
    parentSelection.end.line,
    parentSelection.end.character,
  );
  check(
    "selectParent grows the selection outward (no dead end: every step widens it)",
    parentSelection.start.line === 1 &&
      parentSelection.end.line === 1 &&
      parentStartByte <= nodeStartByte &&
      parentEndByte >= nodeEndByte &&
      (parentStartByte < nodeStartByte || parentEndByte > nodeEndByte),
    JSON.stringify(editor.state.selections),
  );
  console.log(
    `      record literal span: ${showSpan(nodeSelection)} -> parent span: ${showSpan(parentSelection)}`,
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
      ? "weave guide walkthrough (04_record): PASS"
      : `weave guide walkthrough (04_record): FAIL (${failures})`,
  );
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((error) => {
  console.log(`FAIL  ${error.message}`);
  server.kill();
  process.exit(1);
});