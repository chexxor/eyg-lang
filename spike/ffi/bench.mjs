// A repeatable measurement of the reference interpreter against the emitted
// JavaScript, for a named set of builtins.
//
// Every body here is endomorphic: the accumulator goes in and comes back with the same
// type, so a fold of it is well typed. That is why string_length is not in the set - a
// fold whose accumulator is a string cannot keep being a string after a length call.
// The exact source of each program is in out/bench_sources.txt so the measurement can be
// audited rather than trusted.
//
// Each builtin is run through a fold that calls it N times, so the number being
// measured is the builtin's cost in the two runtimes rather than process startup:
//
//   reference  eyg eval -c '!binary_fold(bytes, seed, (b) -> { (acc) -> { <body> } })'
//   backend    eyg compile -c '<same program>'  ->  node runjs.mjs out/program.js
//
// Both sides run the identical IR. The median over --reps runs is reported.
//
//   node bench.mjs [reps]

import { execSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const HERE = path.dirname(new URL(import.meta.url).pathname);
const OUT = path.join(HERE, "out");
const RUNJS = path.join(HERE, "runjs.mjs");
const PROGRAM = path.join(OUT, "program.js");

const REPS = Number(process.argv[2] || 11);
const N = Number(process.env.N || 2000);

const BUILTINS = [
  { name: "int_add", body: "!int_add(acc, b)", seed: "0" },
  { name: "int_subtract", body: "!int_subtract(acc, b)", seed: "1000000" },
  { name: "int_multiply", body: "!int_multiply(acc, 1)", seed: "1" },
  { name: "int_absolute", body: "!int_absolute(acc)", seed: "-1" },
  { name: "string_append", body: "!string_append(acc, \"x\")", seed: "\"\"" },
  { name: "string_uppercase", body: "!string_uppercase(acc)", seed: "\"a\"" },
  { name: "string_lowercase", body: "!string_lowercase(acc)", seed: "\"A\"" },
];

function program(builtin) {
  const bytes = Array.from({ length: N }, (_, i) => (i % 256)).join(",");
  return (
    "!binary_fold(!binary_from_integers([" + bytes + "]), " + builtin.seed + ", " +
    "(b) -> { (acc) -> { " + builtin.body + " } })"
  );
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.floor(sorted.length / 2)];
}

function time(fn) {
  const start = process.hrtime.bigint();
  const result = fn();
  const end = process.hrtime.bigint();
  return { ms: Number(end - start) / 1e6, result };
}

function runJs(code) {
  fs.writeFileSync(PROGRAM, code);
  return execSync("node " + RUNJS + " " + PROGRAM).toString().trim();
}

// The CLI prints a value bare and a string quoted; runjs.mjs prints `value X` and does
// not quote. Both sides are put in one shape before they are compared, otherwise every
// row would read as a mismatch for a printing reason.
function canon(text) {
  const trimmed = text.trim();
  const body = trimmed.startsWith("value ") ? trimmed.slice(6) : trimmed;
  if (body.length > 1 && body.startsWith('"') && body.endsWith('"')) return body.slice(1, -1);
  return body;
}

const baseline = {
  eval: median(
    Array.from({ length: REPS }, () => time(() => execSync("eyg eval -c '1'")).ms)
  ),
  node: median(
    Array.from({ length: REPS }, () => {
      fs.writeFileSync(PROGRAM, "1");
      return time(() => execSync("node " + RUNJS + " " + PROGRAM)).ms;
    })
  ),
};

console.log("builtins measured " + BUILTINS.length + "  calls per run " + N + "  reps " + REPS);
fs.writeFileSync(
  path.join(OUT, "bench_sources.txt"),
  BUILTINS.map((builtin) => builtin.name + "\n  " + program(builtin) + "\n").join(""),
);
console.log("baseline: eyg eval of a bare integer " + baseline.eval.toFixed(1) + " ms, node of a bare integer " + baseline.node.toFixed(1) + " ms");
console.log("(those two numbers are process startup plus reading one integer. Every number");
console.log("below is a whole-process wall time with its own startup subtracted, so it is a");
console.log("bound on the pipeline, not on the builtin.)");
console.log("");
console.log("  builtin            reference ms   backend ms   delta ms   us per call   same result");
console.log("  " + "-".repeat(72));

let mismatches = 0;
for (const builtin of BUILTINS) {
  const source = program(builtin);
  const emitted = execSync("eyg compile -c " + JSON.stringify(source)).toString().trim();

  const referenceTimes = [];
  let referenceValue = "";
  for (let i = 0; i < REPS; i += 1) {
    const { ms, result } = time(() => execSync("eyg eval -c " + JSON.stringify(source)).toString().trim());
    referenceTimes.push(ms);
    referenceValue = result;
  }

  const backendTimes = [];
  let backendValue = "";
  for (let i = 0; i < REPS; i += 1) {
    const { ms, result } = time(() => runJs(emitted));
    backendTimes.push(ms);
    backendValue = result;
  }

  const ref = median(referenceTimes) - baseline.eval;
  const back = median(backendTimes) - baseline.node;
  const same = canon(referenceValue) === canon(backendValue);
  if (!same) mismatches += 1;

  console.log(
    "  " +
      builtin.name.padEnd(16) +
      ref.toFixed(1).padStart(12) +
      back.toFixed(1).padStart(12) +
      (ref - back).toFixed(1).padStart(10) +
      ((ref - back) * 1000 / N).toFixed(2).padStart(13) +
      (same ? "      yes" : "      NO  (" + referenceValue + " vs " + backendValue + ")")
  );
}

console.log("");
console.log("result mismatches between the two runtimes: " + mismatches);
console.log("The numbers are wall time of a process, minus the startup baseline of that");
console.log("process. They bound the pipeline, not the builtin.");
