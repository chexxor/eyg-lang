// Structural selection commands over the EYG LSP (weave W1.5,
// docs/plan/structured-editors/weave.md).
//
// The adapter consumes the server's selection requests - it does not
// reimplement selection (weave pitfall 3). State: the current selection's
// path per document uri, so selectParent/selectChild can grow and shrink
// what the last request returned.
//
// The client and the editor are injected: the headless adapter test drives
// this controller with a fake client and a fake editor, no vscode involved.

"use strict";

const { offsetAt, positionAt } = require("./offsets");

class SelectionController {
  /**
   * @param {object} options
   * @param {{sendRequest: (method: string, params: object) => Promise<*>}} options.client
   * @param {object} options.editor - activeDocument(), cursor(),
   *   selection(), setSelection(start, end), reportError(message)
   */
  constructor({ client, editor }) {
    this.client = client;
    this.editor = editor;
    // uri -> the path of the current structural selection.
    this.paths = new Map();
  }

  /**
   * Select the innermost node under the cursor. The entry point every
   * structural selection starts from.
   */
  async selectNode() {
    const doc = this.editor.activeDocument();
    if (!doc) return;
    const cursor = this.editor.cursor();
    const result = await this.request("eyg/selectNode", {
      textDocument: { uri: doc.uri },
      offset: offsetAt(doc.text, cursor.line, cursor.character),
    });
    this.apply(doc, result);
  }

  /**
   * Grow the selection one step up the tree. The server's root is its own
   * parent, so this never dead-ends; with no selection yet, it says so.
   */
  async selectParent() {
    const doc = this.editor.activeDocument();
    if (!doc) return;
    const path = this.paths.get(doc.uri);
    if (!path) {
      this.editor.reportError(
        "no structural selection yet - run EYG: Select Node first",
      );
      return;
    }
    const result = await this.request("eyg/selectParent", {
      textDocument: { uri: doc.uri },
      path,
    });
    this.apply(doc, result);
  }

  /**
   * Shrink the selection one step down, at the cursor. At a leaf the
   * selection is unchanged - the server's fixed point.
   */
  async selectChild() {
    const doc = this.editor.activeDocument();
    if (!doc) return;
    const path = this.paths.get(doc.uri);
    if (!path) {
      this.editor.reportError(
        "no structural selection yet - run EYG: Select Node first",
      );
      return;
    }
    const cursor = this.editor.cursor();
    const result = await this.request("eyg/selectChild", {
      textDocument: { uri: doc.uri },
      path,
      offset: offsetAt(doc.text, cursor.line, cursor.character),
    });
    this.apply(doc, result);
  }

  /**
   * Grow a text range to the node that encloses it whole. An empty range
   * (the cursor) is a one-byte range. VS Code's range end is exclusive; the
   * server's is inclusive, so the last byte is sent as end - 1.
   */
  async expandSelection() {
    const doc = this.editor.activeDocument();
    if (!doc) return;
    const range = this.editor.selection();
    const start = offsetAt(doc.text, range.start.line, range.start.character);
    const end =
      range.end.line > range.start.line ||
      range.end.character > range.start.character
        ? offsetAt(doc.text, range.end.line, range.end.character) - 1
        : start;
    const result = await this.request("eyg/expandSelection", {
      textDocument: { uri: doc.uri },
      start,
      end,
    });
    this.apply(doc, result);
  }

  async request(method, params) {
    try {
      return await this.client.sendRequest(method, params);
    } catch (error) {
      this.editor.reportError(`EYG structural selection: ${error.message}`);
      return null;
    }
  }

  apply(doc, result) {
    if (!result) return;
    this.paths.set(doc.uri, result.path);
    const start = positionAt(doc.text, result.span[0]);
    const end = positionAt(doc.text, result.span[1]);
    this.editor.setSelection(start, end);
  }
}

module.exports = { SelectionController };