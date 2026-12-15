// Byte-offset <-> (line, character) conversion for the weave VS Code
// adapter (docs/plan/structured-editors/weave.md W1.5).
//
// The two sides of the wire count differently, and this module is where the
// difference is paid:
// - VS Code positions are UTF-16 code units (`position.character`);
// - the EYG server's structural-selection requests carry UTF-8 byte offsets
//   (the spans the CST works in).
//
// On the ASCII corpus the encodings agree byte for byte; the conversion
// here is exact for any UTF-8, so an emoji-heavy source does not silently
// shift a selection. Pure - no vscode, no streams - so the headless adapter
// test (test/adapter.test.js) proves it directly.

"use strict";

/**
 * The UTF-8 byte size of one code point.
 * @param {number} code
 * @returns {number}
 */
function utf8Size(code) {
  if (code < 0x80) return 1;
  if (code < 0x800) return 2;
  if (code < 0x10000) return 3;
  return 4;
}

/**
 * The byte offset of a VS Code position into `text`.
 * @param {string} text
 * @param {number} line - 0-based
 * @param {number} character - UTF-16 code units from the line start
 * @returns {number}
 */
function offsetAt(text, line, character) {
  let current_line = 0;
  let bytes = 0;
  let units = 0;
  while (units < text.length && current_line < line) {
    const code = text.codePointAt(units);
    if (text[units] === "\n") current_line += 1;
    bytes += utf8Size(code);
    units += code > 0xffff ? 2 : 1;
  }
  // At the start of `line`: walk `character` code units, never crossing the
  // line end.
  let remaining = character;
  while (units < text.length && remaining > 0) {
    const code = text.codePointAt(units);
    if (text[units] === "\n") break;
    bytes += utf8Size(code);
    units += code > 0xffff ? 2 : 1;
    remaining -= code > 0xffff ? 2 : 1;
  }
  return bytes;
}

/**
 * The VS Code position of a byte offset into `text`. A byte offset inside a
 * multi-byte character snaps to that character's start (the position the
 * reader sees, not a cut grapheme).
 * @param {string} text
 * @param {number} byteOffset
 * @returns {{line: number, character: number}}
 */
function positionAt(text, byteOffset) {
  let line = 0;
  let lineStartUnits = 0;
  let bytes = 0;
  let units = 0;
  while (units < text.length) {
    const code = text.codePointAt(units);
    const size = utf8Size(code);
    if (bytes + size > byteOffset) {
      return { line, character: units - lineStartUnits };
    }
    if (text[units] === "\n") {
      line += 1;
      lineStartUnits = units + 1;
    }
    bytes += size;
    units += code > 0xffff ? 2 : 1;
  }
  return { line, character: text.length - lineStartUnits };
}

module.exports = { offsetAt, positionAt, utf8Size };