// LSP message framing for the weave VS Code adapter (docs/plan/
// structured-editors/weave.md W1.5).
//
// The wire format is the one the EYG server already speaks: JSON-RPC 2.0
// bodies under a `Content-Length` header, `\r\n\r\n` separator, byte counts.
// This module is pure - no vscode, no streams - so the headless adapter
// test (test/framing.test.js) proves it directly.
//
// Two recorded choices, mirrored from the server's own framer:
// - headers are ASCII, so splitting on the separator is safe;
// - bodies are counted in BYTES (Content-Length is bytes), so the parser
//   works on Buffers and only decodes to text once a body is complete.

"use strict";

const SEPARATOR = "\r\n\r\n";

/**
 * Encode a JSON body into one framed message.
 * @param {object} body - the JSON-RPC message
 * @returns {Buffer}
 */
function encodeMessage(body) {
  const json = JSON.stringify(body);
  const payload = Buffer.from(json, "utf8");
  const header = `Content-Length: ${payload.length}${SEPARATOR}`;
  return Buffer.concat([Buffer.from(header, "ascii"), payload]);
}

/**
 * Create a stream parser. Feed it chunks; complete messages come back to
 * `onMessage` as parsed JSON objects, earliest first. Incomplete trailing
 * bytes are kept for the next chunk - the parser is incremental by
 * construction.
 * @param {(message: object) => void} onMessage
 * @returns {{ feed: (chunk: Buffer) => void }}
 */
function createParser(onMessage) {
  let buffer = Buffer.alloc(0);

  function feed(chunk) {
    buffer = Buffer.concat([buffer, chunk]);
    for (;;) {
      const header_end = buffer.indexOf(SEPARATOR);
      if (header_end === -1) return;
      const headers = buffer.subarray(0, header_end).toString("ascii");
      const length = contentLength(headers);
      if (length === null) {
        throw new Error(
          `message headers carry no Content-Length: ${JSON.stringify(headers)}`,
        );
      }
      const body_start = header_end + SEPARATOR.length;
      if (buffer.length < body_start + length) return;
      const body = buffer.subarray(body_start, body_start + length);
      buffer = buffer.subarray(body_start + length);
      onMessage(JSON.parse(body.toString("utf8")));
    }
  }

  return { feed };
}

function contentLength(headers) {
  for (const line of headers.split("\r\n")) {
    const colon = line.indexOf(":");
    if (colon === -1) continue;
    const name = line.slice(0, colon).trim().toLowerCase();
    if (name === "content-length") {
      const value = Number(line.slice(colon + 1).trim());
      return Number.isFinite(value) ? value : null;
    }
  }
  return null;
}

module.exports = { encodeMessage, createParser };