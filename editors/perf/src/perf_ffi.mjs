// FFI for the perf harness: timing, clock, corpus I/O and process argv —
// the primitives the pure Gleam side cannot express on its own.
// Everything here is measurement infrastructure, never editor logic.
import fs from "node:fs";
import nodePath from "node:path";
import { fileURLToPath } from "node:url";
import { execFileSync } from "node:child_process";
import os from "node:os";

export function now_ms() {
  return performance.now();
}

export function now_iso() {
  return new Date().toISOString();
}

export function node_version() {
  return process.version;
}

export function read_file_text(path) {
  return fs.readFileSync(path, "utf8");
}

export function argv_count() {
  return process.argv.length - 2;
}

export function argv_at(i) {
  const value = process.argv[i + 2];
  return value === undefined ? "" : value;
}

// Run `thunk`, catching panics and runtime throws so one bad corpus program
// cannot take the whole measurement run down. Returns [ok, value, message].
export function attempt(thunk) {
  try {
    return [true, thunk(), ""];
  } catch (e) {
    return [false, null, String((e && e.message) || e)];
  }
}

// True when this process was started by run_child: child processes print
// machine-readable RESULT lines; the parent prints the human report.
export function child_mode() {
  return process.env.EYG_PERF_CHILD === "1";
}

// Re-run this harness as a fresh node process and return its stdout. Each
// measured pass gets its own process, so heap growth and JIT state do not
// carry between passes; the same argv (class, feature) is forwarded.
export function run_child() {
  const dir = nodePath.dirname(fileURLToPath(import.meta.url));
  const entries = fs
    .readdirSync(dir)
    .filter((f) => f.includes("private_main"));
  if (entries.length === 0) {
    throw new Error("no compiled entry point found next to perf_ffi.mjs");
  }
  return execFileSync(process.execPath, [nodePath.join(dir, entries[0]), ...process.argv.slice(2)], {
    encoding: "utf8",
    env: { ...process.env, EYG_PERF_CHILD: "1" },
    maxBuffer: 64 * 1024 * 1024,
  });
}
export function load_avg() {
  return os.loadavg()[0];
}
