// The weave VS Code adapter (docs/plan/structured-editors/weave.md).
//
// Thin by design: it spawns the `eyg lsp` server, routes diagnostics and
// inlay hints to the editor, keeps the server's document store in sync,
// and binds the structural-selection and transformation commands to the
// server's custom requests. Selection and transformations are never
// reimplemented here (weave pitfall 3) - the logic lives in src/, and the
// headless adapter test (test/) proves it without VS Code.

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

  // Document sync (weave W2.3): the server's structural requests need the
  // document text it holds, and the server advertises full sync
  // (textDocumentSync: 1) - one contentChange carrying the whole document.
  // Without these notifications every request would answer "document is not
  // open" in real use (the M1 demos sent didOpen by hand).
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
    vscode.commands.registerCommand("eyg.wrapLambda", () =>
      prompt_wrap("lambda", "Wrap in lambda", "Parameter name"),
    ),
    vscode.commands.registerCommand("eyg.wrapList", () =>
      controller.wrap("list", ""),
    ),
    vscode.commands.registerCommand("eyg.wrapRecord", () =>
      prompt_wrap("record", "Wrap in record field", "Field name"),
    ),
    vscode.commands.registerCommand("eyg.abstract", () =>
      prompt_abstract(),
    ),
    // Documents already open when the extension activates: the server
    // starts empty, so every open .eyg document is announced once.
    ...vscode.workspace.textDocuments.map((document) => {
      if (document.languageId === "eyg" && client) {
        client.notify("textDocument/didOpen", {
          textDocument: {
            uri: document.uri.toString(),
            languageId: document.languageId,
            version: document.version,
            text: document.getText(),
          },
        });
      }
      return { dispose: () => {} };
    }),
    vscode.workspace.onDidOpenTextDocument((document) => {
      if (document.languageId === "eyg" && client) {
        client.notify("textDocument/didOpen", {
          textDocument: {
            uri: document.uri.toString(),
            languageId: document.languageId,
            version: document.version,
            text: document.getText(),
          },
        });
      }
    }),
    vscode.workspace.onDidChangeTextDocument((event) => {
      if (event.document.languageId === "eyg" && client) {
        client.notify("textDocument/didChange", {
          textDocument: {
            uri: event.document.uri.toString(),
            version: event.document.version,
          },
          // Full sync: one change, the whole document.
          contentChanges: [{ text: event.document.getText() }],
        });
      }
    }),
    vscode.workspace.onDidCloseTextDocument((document) => {
      if (document.languageId === "eyg" && client) {
        client.notify("textDocument/didClose", {
          textDocument: { uri: document.uri.toString() },
        });
      }
    }),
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

// The label prompt the wrap and abstract commands share (weave W2.3):
// cancelled means no request; an empty answer never reaches the server.
async function prompt_wrap(kind, title, prompt) {
  const label = await vscode.window.showInputBox({
    title,
    prompt,
    validateInput: (value) =>
      value.trim() === "" ? "a name is required" : null,
  });
  if (label === undefined) return;
  await controller.wrap(kind, label);
}

async function prompt_abstract() {
  const name = await vscode.window.showInputBox({
    title: "Abstract to let",
    prompt: "Name for the extracted binding",
    validateInput: (value) =>
      value.trim() === "" ? "a name is required" : null,
  });
  if (name === undefined) return;
  await controller.abstract(name);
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
    // A transformation answer (weave W2.3): replace the whole document and
    // collapse the selection to the start - the old path is stale, and the
    // didChange listener keeps the server's copy in sync.
    async replaceDocumentText(text) {
      const editor = vscode.window.activeTextEditor;
      if (!editor) return;
      const document = editor.document;
      const whole = new vscode.Range(
        document.positionAt(0),
        document.positionAt(document.getText().length),
      );
      await editor.edit((builder) => builder.replace(whole, text));
      editor.selection = new vscode.Selection(0, 0, 0, 0);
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