// The differential. Every fixture in fixtures/breaks.json is run three ways:
//
//   1. the reference interpreter, through the CLI   (what a program sees today)
//   2. the shipped, unguarded JavaScript body        (what the backend emits today)
//   3. the body the resolver emits for that call site (what milestone 8 would emit)
//
// and compared against the expectation the fixture carries, including the payload a
// break can now carry. Nothing in packages/ is touched: the guard is spliced into the
// text the real backend produced, by replacing the one line it emitted for that
// builtin.
//
//   node differential.mjs

import fs from "node:fs";
import path from "node:path";
import { execSync } from "node:child_process";
import { callSites, emit, manifest } from "./guard.mjs";

const HERE = path.dirname(new URL(import.meta.url).pathname);

const MANIFEST = manifest(process.env.MANIFEST || path.join(HERE, "manifest.json"));
const FIXTURES = JSON.parse(fs.readFileSync(path.join(HERE, "fixtures/breaks.json")));
const TARGET = process.env.BACKEND || "javascript";
const OUT = path.join(HERE, "out");
const RUNJS = path.join(HERE, "runjs.mjs");

fs.mkdirSync(OUT, { recursive: true });

// The bound the guard relies on, computed with BigInt rather than asserted. A 64-bit
// double cannot hold it exactly, so the arithmetic that decides "is this call site safe"
// is done here in integers and only then compared with the number written in the manifest.
const LIMIT = 2n ** 53n - 1n;
let root = 0n;
while ((root + 1n) * (root + 1n) <= LIMIT) root += 1n;
const manifestBound = BigInt(MANIFEST.bound.value);
const manifestSqrt = BigInt(MANIFEST.bound.sqrt_bound);
console.log("safe integer bound " + LIMIT.toString() + " (2^53 - 1)");
console.log("manifest bound matches   : " + (manifestBound === LIMIT));
console.log("largest n with n*n <= bound : " + root.toString() + ", n*n = " + (root * root).toString());
console.log("next integer " + (root + 1n).toString() + ", squared = " + ((root + 1n) * (root + 1n)).toString() + ", outside it");
console.log("manifest sqrt_bound matches: " + (manifestSqrt === root));
console.log("");

const entries = new Map(
  MANIFEST.entries.filter((entry) => entry.backend === TARGET).map((entry) => [entry.key[1], entry]),
);

// Render a fixture expectation in the same text shape runjs.mjs prints results in,
// so the two sides can be compared as strings.
function expectText(fixture) {
  const value = (node) => {
    if (typeof node === "number") return String(node);
    if (typeof node === "string") return node;
    if (node.integer !== undefined) return String(node.integer);
    if (node.string !== undefined) return node.string;
    if (node.tagged !== undefined)
      return node.tagged.label + "(" + value(node.tagged.value) + ")";
    if (node.record !== undefined) return "{}";
    if (Array.isArray(node)) return "[" + node.map(value).join(", ") + "]";
    const keys = Object.keys(node).sort();
    return "{" + keys.map((key) => key + ": " + value(node[key])).join(", ") + "}";
  };
  if (fixture.expect.value !== undefined) return "value " + value(fixture.expect.value);
  const [kind, payload] = Object.entries(fixture.expect.break)[0];
  return "break " + kind + " " + value(payload);
}

// The CLI renders a break as prose and drops the payload; map the prose back to a kind.
function cliText(text) {
  if (text.startsWith("error: integer out of range")) return "break Unrepresentable";
  if (text.startsWith("error: builtin undefined")) return "break UndefinedBuiltin";
  if (text.startsWith("error: variable undefined")) return "break UndefinedVariable";
  if (text.startsWith("error:")) return "break other(" + text.split("\n")[0] + ")";
  return "value " + text;
}

function run(code) {
  const file = path.join(OUT, "program.js");
  fs.writeFileSync(file, code);
  try {
    return execSync("node " + RUNJS + " " + file).toString().trim();
  } catch (error) {
    return "host failure: " + (error.stdout || error.message).toString().split("\n")[0];
  }
}

function reference(source) {
  try {
    return cliText(execSync("eyg eval -c " + JSON.stringify(source) + " 2>&1").toString().trim());
  } catch (error) {
    return cliText((error.stdout || "").toString().trim());
  }
}

function splice(js, definition) {
  // Replace exactly the line the backend emitted for this builtin with the generated one.
  const name = definition.split(" ")[1].replace("=", "");
  const pattern = new RegExp("let " + name + " = [^;]*;");
  if (!pattern.test(js)) return null;
  return js.replace(pattern, definition + ";");
}

let diverging = 0;
let bothCorrect = 0;

for (const fixture of FIXTURES) {
  const source = JSON.stringify(fixture.source);
  const expected = expectText(fixture);
  const sites = callSites(fixture.source);
  const site = sites.find((candidate) => entries.has(candidate.builtin));

  console.log("--- " + fixture.name);
  console.log("  expected           : " + expected);

  console.log("  reference (cli)    : " + reference(source));

  let emitted;
  try {
    emitted = execSync("eyg compile -c " + JSON.stringify(source)).toString().trim();
  } catch (error) {
    console.log("  compile failed     : " + error.message.split("\n")[0]);
    continue;
  }

  const shipped = run(emitted);
  console.log("  shipped body       : " + shipped);

  if (site && entries.has(site.builtin)) {
    const entry = entries.get(site.builtin);
    const generated = emit(entry, site.args);
    const patched = splice(emitted, generated.text);
    const guarded = patched === null ? "no definition found to splice" : run(patched);

    console.log(
      "  guard              : " +
        (generated.guard ? "emitted" : "elided") +
        " - " +
        generated.reason
    );
    console.log("  emitted body       : " + generated.text);
    console.log("  guarded run        : " + guarded);

    if (guarded !== expected) {
      console.log("  verdict            : the guarded body does NOT match the fixture expectation");
    } else {
      console.log("  verdict            : the guarded body matches the fixture expectation");
    }

    if (shipped === guarded) {
      console.log("  shipped vs guarded : agree on this case");
    } else {
      diverging += 1;
      console.log("  shipped vs guarded : DIVERGENCE shipped=" + shipped + " guarded=" + guarded);
    }
  }

  console.log("");
}

console.log("fixtures " + FIXTURES.length + "  diverging between shipped and guarded: " + diverging);
