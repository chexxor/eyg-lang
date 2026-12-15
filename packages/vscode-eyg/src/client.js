// A minimal LSP client for the weave VS Code adapter (docs/plan/
// structured-editors/weave.md W1.5).
//
// The EYG server speaks the subset of JSON-RPC 2.0 over stdio that the
// adapter needs: requests with correlated ids, notifications, and framed
// bodies (see src/framing.js). vscode-languageclient would do more -
// capability negotiation, document sync machinery - but the server is full
// sync over four custom requests, so a hand-rolled client keeps the adapter
// dependency-free: the extension has no npm runtime dependencies at all.
// Recorded in weave.md; if the protocol grows beyond this subset, the client
// is the place to replace, and framing is already proven headlessly.
//
// Pure over its injected streams: the headless adapter test drives it with
// buffers, no vscode involved.

"use strict";

const { encodeMessage, createParser } = require("./framing");

class LspClient {
  /**
   * @param {object} options
   * @param {import("stream").Readable} options.input - server stdout
   * @param {import("stream").Writable} options.output - server stdin
   * @param {(method: string, params: object | null) => void} options.onNotification
   */
  constructor({ input, output, onNotification }) {
    this.output = output;
    this.onNotification = onNotification || (() => {});
    this.nextId = 1;
    this.pending = new Map();
    this.parser = createParser((message) => this.receive(message));
    input.on("data", (chunk) => this.parser.feed(chunk));
  }

  /**
   * Send a request and resolve with its result, or reject with its error.
   * @param {string} method
   * @param {object} params
   * @returns {Promise<*>}
   */
  sendRequest(method, params) {
    const id = this.nextId;
    this.nextId += 1;
    this.output.write(encodeMessage({ jsonrpc: "2.0", id, method, params }));
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
    });
  }

  /**
   * Send a notification (no id, no response).
   * @param {string} method
   * @param {object} params
   */
  notify(method, params) {
    this.output.write(encodeMessage({ jsonrpc: "2.0", method, params }));
  }

  /**
   * The initialize handshake every LSP server expects before work.
   * @returns {Promise<object>} the server's capabilities
   */
  async initialize() {
    const result = await this.sendRequest("initialize", {
      processId: null,
      clientInfo: { name: "eyg-vscode", version: "0.1.0" },
      rootUri: null,
      capabilities: {},
    });
    this.notify("initialized", {});
    return result;
  }

  /**
   * Graceful stop: shutdown, then exit.
   * @returns {Promise<void>}
   */
  async shutdown() {
    try {
      await this.sendRequest("shutdown", null);
    } finally {
      this.notify("exit", null);
    }
  }

  receive(message) {
    if (message.id !== undefined) {
      const pending = this.pending.get(message.id);
      if (!pending) return;
      this.pending.delete(message.id);
      if (message.error) {
        pending.reject(new Error(message.error.message || "LSP error"));
      } else {
        pending.resolve(message.result);
      }
      return;
    }
    if (message.method) {
      this.onNotification(message.method, message.params || null);
    }
  }
}

module.exports = { LspClient };