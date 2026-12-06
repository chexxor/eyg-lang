// The host side of the capability FFI.
//
// A declared foreign function is a name the checker granted, a module the host
// loaded, and an export in it. The registry lives on globalThis so the CLI and
// the interpreter see the same table even when they were built from different
// Gleam modules; nothing in a program can reach it, only the host registers it.
//
// Values cross in the JSON grammar `spec/evaluation/` already uses:
//
//   {"integer": 3}   {"string": "x"}   {"binary": {"/": {"bytes": "aGk"}}}
//   {"list": [...]}  {"record": {...}} {"tagged": {"label": "Ok", "value": ...}}
//
// A plain JavaScript number, string, array or object is read as the matching
// EYG value, so a host function written by someone who does not know the
// grammar still works for the values it can express.

// This file is ESM (it uses `export`), so bare `require` is not in scope. Node's
// `createRequire` gives the same synchronous load, and it can load a CommonJS or
// an ESM module - a workspace host file may be either.
import pathModule from "node:path";
import { createRequire } from "node:module";

const requireModule = createRequire(import.meta.url);
const loaded = new Map();

function loadModule(path) {
  if (!loaded.has(path)) loaded.set(path, requireModule(path));
  return loaded.get(path);
}

const registry = globalThis.__eygFfi ||= new Map();

function isGrammar(value) {
  return (
    value !== null &&
    typeof value === "object" &&
    !Array.isArray(value) &&
    ["integer", "string", "binary", "list", "record", "tagged", "empty", "never"].some(
      (key) => key in value,
    )
  );
}

// An EYG value in the grammar, written as ordinary JavaScript.
function fromGrammar(value) {
  if (value === null || value === undefined) return {};
  if (typeof value === "number") return value;
  if (typeof value === "string") return value;
  if (Array.isArray(value)) return value.map(fromGrammar);
  if (isGrammar(value)) {
    if ("integer" in value) return value.integer;
    if ("string" in value) return value.string;
    if ("binary" in value) return Buffer.from(value.binary["/"].bytes, "base64");
    if ("list" in value) return value.list.map(fromGrammar);
    if ("record" in value) return fromGrammar(value.record);
    if ("tagged" in value) return { [value.tagged.label]: fromGrammar(value.tagged.value) };
    return {};
  }
  const out = {};
  for (const [key, inner] of Object.entries(value)) out[key] = fromGrammar(inner);
  return out;
}

// Ordinary JavaScript back into the grammar. Returns null for a value the
// boundary cannot carry, which the Gleam side reports as a break rather than
// silently passing a shape the program was never typed for.
function toGrammar(value) {
  // A host that already writes the grammar is normalised, not passed through
  // untouched: the inner value of a hand-written `tagged` or `list` may still be
  // an ordinary string or number, and the boundary must carry one shape. This is
  // how a union return is expressed - plain JavaScript has no tagged unions, so a
  // function whose declared type is one writes `{tagged: {label, value}}`.
  if (isGrammar(value)) {
    if ("integer" in value) return { integer: value.integer };
    if ("string" in value) return { string: value.string };
    if ("binary" in value) return { binary: value.binary };
    if ("list" in value) return { list: value.list.map(toGrammar) };
    if ("record" in value) {
      const fields = [];
      for (const [key, inner] of Object.entries(value.record)) {
        const encoded = toGrammar(inner);
        if (encoded === null) return null;
        fields.push([key, encoded]);
      }
      return { record: Object.fromEntries(fields) };
    }
    if ("tagged" in value) {
      const inner = toGrammar(value.tagged.value);
      if (inner === null) return null;
      return { tagged: { label: value.tagged.label, value: inner } };
    }
    return value;
  }
  if (value === null || value === undefined) return { record: {} };
  if (typeof value === "number") {
    return Number.isSafeInteger(value) ? { integer: value } : null;
  }
  if (typeof value === "string") return { string: value };
  if (Buffer.isBuffer(value) || value instanceof Uint8Array) {
    return { binary: { "/": { bytes: Buffer.from(value).toString("base64") } } };
  }
  if (typeof value === "boolean") {
    return { tagged: { label: value ? "True" : "False", value: { record: {} } } };
  }
  if (Array.isArray(value)) {
    const items = value.map(toGrammar);
    return items.some((item) => item === null) ? null : { list: items };
  }
  if (typeof value === "object") {
    const entries = Object.entries(value);
    if (entries.length === 1 && entries[0][1] !== null && typeof entries[0][1] === "object") {
      const [label, inner] = entries[0];
      const value_ = toGrammar(inner);
      if (value_ !== null) return { tagged: { label, value: value_ } };
    }
    const fields = [];
    for (const [key, inner] of entries) {
      const encoded = toGrammar(inner);
      if (encoded === null) return null;
      fields.push([key, encoded]);
    }
    return { record: Object.fromEntries(fields) };
  }
  return null;
}

function resolve(path) {
  if (path.startsWith("/")) return path;
  return pathModule.resolve(process.cwd(), path);
}

// The names a module actually exports.
//
// A certificate is written by a human, in a file that need not be the module. That
// makes it possible for the words on the page and the code on the disk to disagree,
// so the host checks the export exists before the name is granted. A certificate
// naming an export the module does not have is a declaration error, found before
// the program runs, not a require failure on the first call.
export function exportsOf(modulePath) {
  try {
    const module = loadModule(resolve(modulePath));
    return JSON.stringify({ ok: true, payload: JSON.stringify(Object.keys(module)) });
  } catch (error) {
    return JSON.stringify({ ok: false, payload: String(error?.message ?? error) });
  }
}

// A host module declares what it exports. The certificate is data, not a guess
// from what the program happens to call: without it a name is not grantable.
// Where the data lives is the host's choice - beside the module, named on the
// command line, or exported by the module itself. The module is loaded here, by
// the host, before any program runs.
export function readFfi(modulePath) {
  try {
    const module = loadModule(resolve(modulePath));
    const certificate = module.__eygFfi ?? module.eygFfi ?? module.declarations;
    if (!Array.isArray(certificate)) {
      return JSON.stringify({
        ok: false,
        payload: `${modulePath} declares no certificate: export __eygFfi as a list of {name, export, arity, type, kind, callbacks}`,
      });
    }
    return JSON.stringify({ ok: true, payload: JSON.stringify(certificate) });
  } catch (error) {
    return JSON.stringify({ ok: false, error: String(error?.message ?? error) });
  }
}

export function registerFfi(modulePath, declarationsJson) {
  let declarations;
  try {
    declarations = JSON.parse(declarationsJson);
  } catch (error) {
    return -1;
  }
  for (const declaration of declarations) {
    registry.set(declaration.name, {
      module: resolve(modulePath),
      export: declaration.export ?? declaration.name,
      arity: declaration.arity,
    });
  }
  return registry.size;
}

export function ffiRegistry() {
  return JSON.stringify(
    [...registry.entries()].map(([name, entry]) => ({
      name,
      module: entry.module,
      export: entry.export,
      arity: entry.arity,
    })),
  );
}

export function callFfi(modulePath, exportName, argsJson) {
  try {
    const module = loadModule(resolve(modulePath));
    const fn = module[exportName];
    if (typeof fn !== "function") {
      return JSON.stringify({
        ok: false,
        error: `module ${modulePath} has no exported function ${exportName}`,
      });
    }
    const args = JSON.parse(argsJson).map(fromGrammar);
    const result = fn(...args);
    const value = toGrammar(result);
    if (value === null) {
      return JSON.stringify({
        ok: false,
        error: `${exportName} returned a value the boundary cannot carry`,
      });
    }
    return JSON.stringify({ ok: true, value });
  } catch (error) {
    return JSON.stringify({ ok: false, payload: String(error?.message ?? error) });
  }
}
