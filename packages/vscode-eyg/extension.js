// The weave VS Code adapter (docs/plan/structured-editors/weave.md W1.5).
//
// Thin by design: it spawns the `eyg lsp` server, routes diagnostics and
// inlay hints to the editor, and binds the structural-selection commands to
// the server's custom requests. Selection is never reimplemented here
// (weave pitfall 3) - the logic lives in src/, and the headless adapter
// test (test/) proves it without VS Code.

"use strict";

const vscode = require("vscode");
const { spawn } = require("child_process");
const { LspClient } = require("./src/client");
const { SelectionController } = require("./src/selection");

/** @type {LspClient | null} */
let client = null;
/** @type {SelectionController | null} */
let controller = null;
/** @type {import("child_process").ChildProcess | null} */
let server_process = null;

function activate(context) {
  const config = vscode.workspace.getConfiguration("eyg");
  const server_path = config.get("serverPath") || "eyg";
  const server_args = config.get("serverArgs") || ["lsp"];

  server_process = spawn(server_path, server_args, {
    stdio: ["pipe", "pipe", "inherit"],
  });

  const diagnostics = vscode.languages.createDiagnosticCollection("eyg");

  client = new LspClient({
    input: server_process.stdout,
    output: server_process.stdin,
    onNotification: (method, params) => {
      if (method === "textDocument/publishDiagnostics") {
        publish_diagnostics(diagnostics, params);
      }
    },
  });

  controller = new SelectionController({ client, editor: vscode_editor() });

  context.subscriptions.push(
    vscode.commands.registerCommand("eyg.selectNode", () =>
      controller.selectNode(),
    ),
    vscode.commands.registerCommand("eyg.selectParent", () =>
      controller.selectParent(),
    ),
    vscode.commands.registerCommand("eyg.selectChild", () =>
      controller.selectChild(),
    ),
    vscode.commands.registerCommand("eyg.expandSelection", () =>
      controller.expandSelection(),
    ),
    vscode.languages.registerInlayHintsProvider(
      { language: "eyg" },
      {
        provideInlayHints: (document) => request_hints(document),
      },
    ),
    diagnostics,
    { dispose: () => stop_server() },
  );

  client.initialize().catch(() => {
    // The server refused or died: diagnostics stay empty, the commands
    // report their own errors through the editor.
  });
}

function deactivate() {
  stop_server();
}

async function request_hints(document) {
  if (!client) return [];
  try {
    const hints = await client.sendRequest("textDocument/inlayHint", {
      textDocument: { uri: document.uri.toString() },
    });
    return (hints || []).map(to_vscode_hint);
  } catch {
    // An unparseable document answers with no hints, not an error; a dead
    // server answers with nothing. Either way: no hints.
    return [];
  }
}

function to_vscode_hint(hint) {
  return new vscode.InlayHint(
    new vscode.Position(hint.position.line, hint.position.character),
    hint.label,
    hint.paddingLeft !== false,
  );
}

function publish_diagnostics(collection, params) {
  if (!params) return;
  const uri = vscode.Uri.parse(params.uri);
  collection.set(uri, (params.diagnostics || []).map(to_vscode_diagnostic));
}

function to_vscode_diagnostic(diagnostic) {
  const range = new vscode.Range(
    diagnostic.range.start.line,
    diagnostic.range.start.character,
    diagnostic.range.end.line,
    diagnostic.range.end.character,
  );
  const severities = {
    1: vscode.DiagnosticSeverity.Error,
    2: vscode.DiagnosticSeverity.Warning,
    3: vscode.DiagnosticSeverity.Information,
  };
  const result = new vscode.Diagnostic(
    range,
    diagnostic.message,
    severities[diagnostic.severity] || vscode.DiagnosticSeverity.Error,
  );
  result.source = diagnostic.source;
  return result;
}

// The editor surface the selection controller needs. Kept in one place so
// the headless test can swap in a fake with the same shape.
function vscode_editor() {
  return {
    activeDocument() {
      const editor = vscode.window.activeTextEditor;
      if (!editor || editor.document.languageId !== "eyg") return null;
      return {
        uri: editor.document.uri.toString(),
        text: editor.document.getText(),
      };
    },
    cursor() {
      const active = vscode.window.activeTextEditor.selection.active;
      return { line: active.line, character: active.character };
    },
    selection() {
      const selection = vscode.window.activeTextEditor.selection;
      return {
        start: { line: selection.start.line, character: selection.start.character },
        end: { line: selection.end.line, character: selection.end.character },
      };
    },
    setSelection(start, end) {
      vscode.window.activeTextEditor.selection = new vscode.Selection(
        start.line,
        start.character,
        end.line,
        end.character,
      );
    },
    reportError(message) {
      vscode.window.showWarningMessage(message);
    },
  };
}

function stop_server() {
  if (client) {
    client.shutdown().catch(() => {});
  }
  if (server_process) {
    // The exit handshake races the kill; the server also ends on stdin EOF,
    // so a kill after the handshake is the belt to its braces.
    setTimeout(() => server_process && server_process.kill(), 500).unref?.();
    server_process.kill();
  }
}

module.exports = { activate, deactivate };