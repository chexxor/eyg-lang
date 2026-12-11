#!/usr/bin/env bun
// Pins the corpus entries a Gleam snapshot test cannot hold.
//
// Two reasons an entry lands here instead of in test/eyg/cli/error_corpus_test.gleam:
// the defect is in the JavaScript the compiler emits (the suite does not run emitted
// programs), and a named package reference reaches the configured hub (a unit test
// must not depend on the network).
//
// `E1` and `E2` used to be here because the compile path crashed - a panicking test
// fails the suite rather than snapshotting. The compiler reports instead of panicking
// now, so they are snapshot entries (`corpus E1`, `corpus E2` in the CLI suite) and
// this script no longer mentions a Gleam panic.
//
// JavaScript rather than EYG because this has to start the real CLI process and, for
// one entry, run the emitted file; EYG has no effect that runs a program. bun and JS
// rather than the bash script this replaces (2026-12-10) because bash needs a POSIX
// shell on Windows (cygwin and friends) while bun runs natively wherever EYG's
// javascript target does. On Windows, point EYG at the CLI executable directly.
//
// The inputs are inline below, written to the scratch directory at check time -
// there is no fixture file to read (the corpus retired them: every other entry's
// input lives in its snapshot test and is echoed into its pin).
//
// Usage: bun spec/error_corpus/reproduce.mjs [id ...]      (no ids: run all three)
// EYG=/path/to/eyg bun spec/error_corpus/reproduce.mjs     (default: eyg on PATH)
//
// Each check is a property of today's output, not a byte-for-byte transcript, so the
// volatile parts of a stack trace do not make it flap. When a defect is fixed the
// property here has to be rewritten in the same commit - flapping is the point.

import { spawnSync } from "node:child_process";
import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { fileURLToPath } from "node:url";

const EYG = process.env.EYG ?? "eyg";
const repoRoot = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../..",
);
const work = fs.mkdtempSync(path.join(os.tmpdir(), "eyg-corpus-"));

let fails = 0;
const wanted =
  process.argv.slice(2).length > 0 ? process.argv.slice(2) : ["C7b", "D5", "E3"];

// The old script's `expect`: the exit code first, then a fixed-string substring of
// the merged output - both properties, neither more.
function expect(id, wantExit, want, actualExit, got) {
  if (wantExit !== actualExit) {
    console.log(`FAIL ${id}: exit ${actualExit}, expected ${wantExit}`);
    console.log(got);
    fails += 1;
    return;
  }
  if (!got.includes(want)) {
    console.log(`FAIL ${id}: output does not contain ${want}`);
    console.log(got);
    fails += 1;
    return;
  }
  console.log(`ok   ${id}`);
}

// Run the CLI, merging its two streams as the bash script's `2>&1` did. Substring
// checks do not depend on the interleaving, so concatenation is enough.
function run(args) {
  const r = spawnSync(EYG, args, { cwd: repoRoot, encoding: "utf8" });
  if (r.error != null) {
    throw new Error(`cannot run EYG=${EYG}: ${r.error.message}`);
  }
  return { code: r.status ?? 1, out: (r.stdout ?? "") + (r.stderr ?? "") };
}

function write(name, contents) {
  const file = path.join(work, name);
  fs.writeFileSync(file, contents);
  return file;
}

function runEntry(id) {
  switch (id) {
    case "C7b": {
      // Was SILENT: a bare unpinned package reference "succeeded" with exit 0
      // and nothing said. The program performed no effect of its own, so the
      // rule for "the program produced nothing" reports it: an info message on
      // the one channel (nothing went wrong) and a non-zero exit, so a script
      // can notice. The severity moved warning -> info with the message family
      // rework; the pin follows the property, not the byte.
      const file = write("C7b.eyg", "@standard\n");
      const r = run(["run", file]);
      expect(id, 1, "info: the program produced nothing", r.code, r.out);
      break;
    }
    case "D5": {
      const file = write("D5.eyg", "@standard:3\n");
      const r = run(["run", file]);
      expect(id, 1, "version undefined: @standard:3", r.code, r.out);
      break;
    }
    case "E3": {
      // The stub is gone, so this entry pins both halves of what replaced it: the
      // emitted table says exactly what it performs and carries no placeholder
      // value (`Ask: (_) => 10` used to sit there, corpus `E3`), a program that
      // performs a label outside it is refused at compile time (what `E2` used to
      // reach as a raw `TypeError`), and `Log` - a label the table really does
      // perform - prints the value it was given when the emitted file runs.
      const file = write("E3.eyg", "let boom = (x) -> { perform Log(x) } boom(1)\n");
      const emitted = path.join(work, "e3.mjs");
      const fd = fs.openSync(emitted, "w");
      const compiled = spawnSync(EYG, ["compile", file], {
        cwd: repoRoot,
        stdio: ["ignore", fd, "ignore"],
      });
      fs.closeSync(fd);
      if (compiled.error != null) {
        throw new Error(`cannot run EYG=${EYG}: ${compiled.error.message}`);
      }
      const table = fs.readFileSync(emitted, "utf8");
      if (table.includes("=> 10")) {
        console.log("FAIL E3: the emitted table carries a stub value again");
        fails += 1;
      }
      const effectsLine =
        "const effects = {Alert: (x) => window.alert(x), Log: (x) => console.log(x)};";
      if (!table.includes(effectsLine)) {
        console.log("FAIL E3: the emitted table no longer names what it performs");
        fails += 1;
      }
      // The emitted file runs on the bun executing this script - the same runtime
      // EYG's javascript target emits for, on every platform bun supports.
      const ran = spawnSync(process.execPath, [emitted], {
        cwd: repoRoot,
        encoding: "utf8",
      });
      if (ran.error != null) {
        throw new Error(`cannot run the emitted file with bun: ${ran.error.message}`);
      }
      expect(
        id,
        0,
        "1",
        ran.status ?? 1,
        (ran.stdout ?? "") + (ran.stderr ?? ""),
      );
      const refused = run(["compile", "-c", "perform Ask(1)"]);
      expect(
        id,
        1,
        "Ask is not an effect this runtime compiles",
        refused.code,
        refused.out,
      );
      break;
    }
    default:
      console.log(`unknown corpus id: ${id}`);
      fails += 1;
  }
}

try {
  for (const id of wanted) {
    runEntry(id);
  }
} finally {
  fs.rmSync(work, { recursive: true, force: true });
}

if (fails > 0) {
  console.log(`${fails} of ${wanted.length} pinned entries drifted`);
  process.exit(1);
}
console.log("all pinned entries match the recorded behaviour");
process.exit(0);