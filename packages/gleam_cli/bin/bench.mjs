// A repeatable measurement of the reference interpreter against the emitted
// JavaScript, for a named set of builtins.
//
// What it does, in order, for each builtin:
//
//   reference  eyg eval -c '<program>'                 the Gleam reference interpreter
//   backend    eyg compile -c '<program>'  ->  node   the JavaScript the compiler emits
//
// Both sides run the identical IR, so the difference is the runtime, not the program.
// Each program calls the builtin N times inside a fold, so the number being measured
// is the builtin's cost in the two runtimes rather than the cost of starting a process.
// The startup of each side is measured separately (a bare integer through the same
// command) and subtracted. What remains is a bound on the pipeline, not a measurement
// of the builtin in isolation.
//
// The result of both sides is normalised and compared, so a row that is faster is also
// a row that still agrees.
//
//   node packages/gleam_cli/bin/bench.mjs [--reps 11] [--n 2000] [--list-n 250]
//
// Requires `gleam build` to have run in packages/gleam_cli. Set EYG_BIN to point the
// reference side at a different CLI (default: bin/eyg-dev.mjs, the dev build).
//
// Every subprocess runs under `ulimit -v` and `timeout`: the reference interpreter has
// a history of unbounded memory on large terms, and a measurement that OOMs is not a
// measurement.
//
// Read the numbers with their bound. They are wall time of a process on one machine on
// one day. They are not a proof of anything, and the harness says so in its own output.

import { execSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";

const SELF = new URL(import.meta.url).pathname;
const HERE = path.dirname(SELF);
const PACKAGE_ROOT = path.resolve(HERE, "..");
const REPO_ROOT = path.resolve(HERE, "../../..");
const CLI = process.env.EYG_BIN || path.join(HERE, "eyg-dev.mjs");
const OUT_DIR = path.join(PACKAGE_ROOT, "build/bench");

// The out-of-range break shape is deliberately not measured: the emitted JavaScript
// guards, the interpreter guards, and the two shapes differ. That is backlog item 2.

const LIMIT_KB = 3000000; // 3 GB per subprocess
const TIME_LIMIT = 120; // seconds per subprocess

function argv() {
  const out = { reps: 11, n: 2000, listN: null, runjs: null };
  const args = process.argv.slice(2);
  for (let i = 0; i < args.length; i += 1) {
    if (args[i] === "--reps") out.reps = Number(args[++i]);
    else if (args[i] === "--n") out.n = Number(args[++i]);
    else if (args[i] === "--list-n") out.listN = Number(args[++i]);
    else if (args[i] === "--runjs") out.runjs = args[++i];
    else {
      console.error("unknown argument: " + args[i]);
      process.exit(2);
    }
  }
  return out;
}

function normalize(value) {
  if (value === null || value === undefined) return "nothing";
  if (typeof value === "number") return String(value);
  if (typeof value === "string") return value;
  if (value instanceof Uint8Array) return "binary(" + value.length + " bytes)";
  if (Array.isArray(value)) return "[" + value.map(normalize).join(", ") + "]";
  if (typeof value === "object") {
    if (Object.hasOwn(value, "$T")) return value.$T + "(" + normalize(value.$V) + ")";
    const keys = Object.keys(value).sort();
    if (keys.length === 0) return "{}";
    return "{" + keys.map((key) => key + ": " + normalize(value[key])).join(", ") + "}";
  }
  return String(value);
}

// Put both sides' printed text into one shape. The CLI prints an integer as `5`, a
// string as `"x"` and a binary as `Binary(200 bytes): <base64>`; the runner below
// prints `value 5`, `value x` and `value binary(200 bytes)`. Without this every row
// would read as a mismatch for a printing reason rather than a semantic one.
function canon(text) {
  let body = text.trim();
  if (body.startsWith("value ")) body = body.slice(6);
  if (body.length >= 2 && body.startsWith('"') && body.endsWith('"')) body = body.slice(1, -1);
  const binary = body.match(/^Binary\((\d+) bytes\): /i);
  if (binary) return "binary(" + binary[1] + " bytes)";
  return body;
}

// `--runjs <file>` mode: run one emitted program, print the result in the same shape
// the reference side prints.
function runEmitted(file) {
  const code = fs.readFileSync(file, "utf8");
  try {
    const value = eval(code);
    console.log("value " + normalize(value));
  } catch (error) {
    if (error && error.eygBreak) {
      const keys = Object.keys(error.eygBreak);
      if (keys.length === 1) {
        console.log("break " + keys[0] + " " + normalize(error.eygBreak[keys[0]]));
      } else {
        console.log("break " + normalize(error.eygBreak));
      }
    } else {
      console.log("break host(" + error.message + ")");
    }
  }
}

function sh(command) {
  return execSync(
    "ulimit -v " + LIMIT_KB + "; timeout " + TIME_LIMIT + " " + command,
    { encoding: "utf8" }
  ).trim();
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.floor(sorted.length / 2)];
}

function timed(fn) {
  const start = process.hrtime.bigint();
  const result = fn();
  const end = process.hrtime.bigint();
  return { ms: Number(end - start) / 1e6, result };
}

// The programs. Each one is endomorphic - the accumulator goes in and comes back with
// the same type - so the fold is well typed. `list_fold` is measured with an identity
// reducer so the row is the cost of the fold machinery rather than the cost of a
// builtin nested inside it.
//
// The input data is one long string literal, not a list of N integers. A literal list
// is built as an IR term of depth N, and `ir/tree.mjs`'s rewrite walks it with
// recursion: at 300 elements the dev build dies with "RangeError: Maximum call stack
// size exceeded". A single string literal is one node however long it is, so the size
// of the data costs nothing in parser or rewrite depth. That is why every row but
// `list_fold` folds over a binary made from a string.
//
// `list_fold` needs a real list, so its call count is capped at LIST_MAX, the largest
// literal list the dev build can rewrite. Override it with `--list-n` when pointing the
// harness at a CLI that can handle deeper terms (the bun-compiled `dist/eyg` takes a
// 2000-element literal where the dev build dies at 300).
const LIST_MAX = 250;

function programs(n, listN) {
  const text = "a".repeat(n);
  const list = Array.from({ length: listN }, (_, i) => i).join(",");
  const listCalls = listN;

  return [
    {
      name: "int_add",
      source:
        "!binary_fold(!string_to_binary(\"" + text + "\"), 0, " +
        "(b, acc) -> { !int_add(acc, b) })",
      calls: n,
    },
    {
      name: "int_multiply",
      source:
        "!binary_fold(!string_to_binary(\"" + text + "\"), 1, " +
        "(b, acc) -> { !int_multiply(acc, 1) })",
      calls: n,
    },
    {
      name: "list_fold",
      source: "!list_fold([" + list + "], 0, (e, acc) -> { acc })",
      calls: listCalls,
    },
    {
      name: "string_append",
      source:
        "!binary_fold(!string_to_binary(\"" + text + "\"), \"\", " +
        "(b, acc) -> { !string_append(acc, " + '"a"' + ") })",
      calls: n,
    },
    {
      name: "binary_concat",
      source:
        "!binary_fold(!string_to_binary(\"" + text + "\"), !binary_from_integers([]), " +
        "(b, acc) -> { !binary_concat(acc, !binary_from_integers([b])) })",
      calls: n,
    },
  ];
}

function main() {
  const opts = argv();

  if (opts.runjs) {
    runEmitted(opts.runjs);
    return;
  }

  if (!fs.existsSync(CLI)) {
    console.error("CLI not found at " + CLI);
    console.error("run `gleam build` in packages/gleam_cli, or set EYG_BIN.");
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const programFile = path.join(OUT_DIR, "program.js");

  const baseline = {
    cli: median(
      Array.from({ length: opts.reps }, () =>
        timed(() => sh("node " + CLI + " eval -c '1'")).ms
      )
    ),
    node: median(
      Array.from({ length: opts.reps }, () => {
        fs.writeFileSync(programFile, "1");
        return timed(() => sh("node " + SELF + " --runjs " + programFile)).ms;
      })
    ),
  };

  const builtins = programs(opts.n, opts.listN === null ? LIST_MAX : opts.listN);

  console.log("builtins measured " + builtins.length + "  calls per run " + opts.n + "  reps " + opts.reps);
  console.log("cli " + CLI);
  console.log("baseline: `eval -c '1'` " + baseline.cli.toFixed(1) + " ms, node of a bare integer " + baseline.node.toFixed(1) + " ms");
  console.log("(those two are process startup plus one integer. Every number below is a whole");
  console.log("process wall time with its own startup subtracted, so it bounds the pipeline,");
  console.log("not the builtin.)");
  console.log("list_fold runs " + (opts.listN === null ? LIST_MAX : opts.listN) + " calls: a literal list of 300 elements is a");
  console.log("term the dev build cannot rewrite (RangeError: Maximum call stack size exceeded).");
  console.log("");
  console.log("  builtin          reference ms   backend ms   delta ms   us per call   same result");
  console.log("  " + "-".repeat(74));

  fs.writeFileSync(
    path.join(OUT_DIR, "sources.txt"),
    builtins
      .map((p) => p.name + "\n  " + p.source + "\n")
      .join("")
  );

  let mismatches = 0;
  for (const builtin of builtins) {
    const emitted = sh("node " + CLI + " compile -c " + JSON.stringify(builtin.source));

    const referenceTimes = [];
    let referenceValue = "";
    for (let i = 0; i < opts.reps; i += 1) {
      const { ms, result } = timed(() => sh("node " + CLI + " eval -c " + JSON.stringify(builtin.source)));
      referenceTimes.push(ms);
      referenceValue = result;
    }

    const backendTimes = [];
    let backendValue = "";
    for (let i = 0; i < opts.reps; i += 1) {
      fs.writeFileSync(programFile, emitted);
      const { ms, result } = timed(() => sh("node " + SELF + " --runjs " + programFile));
      backendTimes.push(ms);
      backendValue = result;
    }

    const reference = median(referenceTimes) - baseline.cli;
    const backend = median(backendTimes) - baseline.node;
    const same = canon(referenceValue) === canon(backendValue);
    if (!same) mismatches += 1;

    console.log(
      "  " +
        builtin.name.padEnd(14) +
        reference.toFixed(1).padStart(13) +
        backend.toFixed(1).padStart(12) +
        (reference - backend).toFixed(1).padStart(10) +
        ((reference - backend) * 1000 / builtin.calls).toFixed(2).padStart(13) +
        (same ? "      yes" : "      NO  (" + referenceValue + " vs " + backendValue + ")")
    );
  }

  console.log("");
  console.log("result mismatches between the two runtimes: " + mismatches);
  console.log("Programs run are in " + path.relative(REPO_ROOT, path.join(OUT_DIR, "sources.txt")));
  console.log("Wall time of a process minus that process's own startup bound, median of reps,");
  console.log("one machine, one day. Not a proof of anything.");
  console.log("At a small --n the noise is bigger than the signal - deltas go negative. Use --n in");
  console.log("the thousands before believing a us-per-call figure.");
}

main();
