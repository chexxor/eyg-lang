// Headless LSP client for the weave W1.1 gate
// (docs/plan/structured-editors/weave.md).
//
// Spawns the built CLI as an LSP server over stdio and drives it like a real
// editor would: initialize, open a benchmark corpus program, break it, repair
// it, close, shutdown, exit. Every check prints one PASS/FAIL line; the
// script exits 0 only when all pass. Record the output in the weave.md Review
// as the W1.1 evidence (commands run plus observed output).
//
// Run from packages/gleam_cli:
//   bun demo/lsp_client.cjs

import { spawn } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const pkgRoot = join(here, "..");
const repoRoot = join(pkgRoot, "..", "..");
const corpusProgram = join(repoRoot, "editors", "corpus", "small", "01_arith.eyg");

// The built CLI's entry. `gleam run` generates a private_main wrapper that
// just calls main(); prefer it (no recompile per spawn), fall back to
// `gleam run` when the build directory is absent.
function serverCommand() {
  const buildDir = join(pkgRoot, "build", "dev", "javascript", "eyg_cli");
  try {
    const entry = readdirSync(buildDir).find((name) =>
      name.startsWith("gleam@@private_main_")
    );
    if (entry) return [process.execPath, [join(buildDir, entry), "lsp"]];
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

// --- stdio framing (the client's own, independent of the server's) ---
let buffer = Buffer.alloc(0);
const inbox = [];
let waiters = [];

server.stdout.on("data", (chunk) => {
  buffer = Buffer.concat([buffer, chunk]);
  for (;;) {
    const sep = buffer.indexOf("\r\n\r\n");
    if (sep === -1) break;
    const headers = buffer.subarray(0, sep).toString("ascii");
    const match = /content-length:\s*(\d+)/i.exec(headers);
    if (!match) {
      console.log("FAIL  server sent headers without Content-Length");
      process.exit(1);
    }
    const length = Number(match[1]);
    const bodyStart = sep + 4;
    if (buffer.length < bodyStart + length) break;
    const body = buffer
      .subarray(bodyStart, bodyStart + length)
      .toString("utf8");
    buffer = buffer.subarray(bodyStart + length);
    inbox.push(JSON.parse(body));
    const pending = waiters;
    waiters = [];
    for (const wake of pending) wake();
  }
});

function send(message) {
  const body = JSON.stringify(message);
  const bytes = Buffer.byteLength(body, "utf8");
  server.stdin.write(`Content-Length: ${bytes}\r\n\r\n${body}`);
}

function nextMessage(predicate, what) {
  const found = inbox.findIndex(predicate);
  if (found !== -1) return Promise.resolve(inbox.splice(found, 1)[0]);
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(() => reject(new Error(`timeout waiting for ${what}`)), 15000);
    waiters.push(() => {
      clearTimeout(timeout);
      const index = inbox.findIndex(predicate);
      if (index === -1) reject(new Error(`message vanished while waiting for ${what}`));
      else resolve(inbox.splice(index, 1)[0]);
    });
  });
}

async function main() {
  const uri = `file://${corpusProgram}`;
  const cleanText = readFileSync(corpusProgram, "utf8");

  send({ jsonrpc: "2.0", id: 1, method: "initialize", params: { capabilities: {} } });
  const init = await nextMessage((m) => m.id === 1, "initialize response");
  check(
    "initialize returns capabilities with full textDocumentSync",
    init.result && init.result.capabilities && init.result.capabilities.textDocumentSync === 1,
    JSON.stringify(init),
  );

  send({ jsonrpc: "2.0", method: "initialized", params: {} });
  send({
    jsonrpc: "2.0",
    method: "textDocument/didOpen",
    params: { textDocument: { uri, languageId: "eyg", version: 1, text: cleanText } },
  });
  const open = await nextMessage(
    (m) => m.method === "textDocument/publishDiagnostics" && m.params.uri === uri,
    "didOpen diagnostics",
  );
  check(
    "clean corpus program publishes an empty diagnostics list",
    Array.isArray(open.params.diagnostics) && open.params.diagnostics.length === 0,
    JSON.stringify(open.params),
  );

  send({
    jsonrpc: "2.0",
    method: "textDocument/didChange",
    params: {
      textDocument: { uri, version: 2 },
      contentChanges: [{ text: "let x = " }],
    },
  });
  const broken = await nextMessage(
    (m) => m.method === "textDocument/publishDiagnostics" && m.params.uri === uri,
    "didChange diagnostics",
  );
  const first = broken.params.diagnostics[0];
  check(
    "broken program publishes one positioned error diagnostic",
    broken.params.diagnostics.length === 1 &&
      first.severity === 1 &&
      first.source === "eyg" &&
      first.range &&
      typeof first.range.start.line === "number",
    JSON.stringify(broken.params),
  );

  send({
    jsonrpc: "2.0",
    method: "textDocument/didChange",
    params: {
      textDocument: { uri, version: 3 },
      contentChanges: [{ text: cleanText }],
    },
  });
  const repaired = await nextMessage(
    (m) => m.method === "textDocument/publishDiagnostics" && m.params.uri === uri,
    "repair diagnostics",
  );
  check(
    "repaired program clears its diagnostics",
    repaired.params.diagnostics.length === 0,
    JSON.stringify(repaired.params),
  );

  send({ jsonrpc: "2.0", id: 2, method: "shutdown" });
  const shutdown = await nextMessage((m) => m.id === 2, "shutdown response");
  check("shutdown returns null", shutdown.result === null, JSON.stringify(shutdown));
  send({ jsonrpc: "2.0", method: "exit" });

  const code = await new Promise((resolve) => server.on("close", resolve));
  check("server exits after exit notification", code === 0, `exit code ${code}`);

  console.log(failures === 0 ? "weave W1.1 headless LSP gate: PASS" : `weave W1.1 headless LSP gate: FAIL (${failures})`);
  process.exit(failures === 0 ? 0 : 1);
}

main().catch((error) => {
  console.log(`FAIL  ${error.message}`);
  server.kill();
  process.exit(1);
});