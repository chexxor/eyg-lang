// The resolver. Manifest + contract + shared suite in, one decision per entry out.
//
// ADR-004 says a performance implementation is a table keyed by (contract, name,
// backend). This is that table read by the code that would build a program: it never
// touches the IR term, so the program's content identifier is unchanged.
//
//   node resolve.mjs
//
// The decisions are reproducible: the manifest and the contract are hashed, and the
// same three files always give the same table.

import fs from "node:fs";
import crypto from "node:crypto";
import path from "node:path";

// Paths are relative to this file, so the spike runs from the repository root as well
// as from spike/ffi.
const HERE = path.dirname(new URL(import.meta.url).pathname);

const MANIFEST = process.env.MANIFEST || path.join(HERE, "manifest.json");
const CONTRACT = process.env.CONTRACT || path.join(HERE, "../../spec/builtins.json");
const SUITE = process.env.SUITE || path.join(HERE, "../../spec/evaluation/builtins_suite.json");
const TARGET = process.env.BACKEND || "javascript";

const sha = (text) => crypto.createHash("sha256").update(text).digest("hex").slice(0, 16);

const manifest = JSON.parse(fs.readFileSync(MANIFEST));
const contract = JSON.parse(fs.readFileSync(CONTRACT));
const suite = JSON.parse(fs.readFileSync(SUITE));

const declared = new Map(contract.builtins.map((entry) => [entry.name, entry]));
const pinned = new Set(suite.map((testCase) => testCase.name));

import { parseBody } from "./guard.mjs";

// Arity drift between the contract and a candidate body is exactly what ADR-002's
// parity tests are meant to catch, so the resolver checks it before selecting.
function bodyArity(body) {
  const parsed = parseBody(body);
  return parsed === null ? null : parsed.params.length;
}

function decide(entry) {
  const [, name] = entry.key;
  const reasons = [];

  const declaredEntry = declared.get(name);
  if (!declaredEntry) {
    return { name, decision: "REJECT", why: `the contract does not declare ${name}` };
  }

  if (entry.backend !== TARGET) {
    return {
      name,
      decision: "FALLBACK",
      why: `entry is for backend ${entry.backend}, this build targets ${TARGET}`,
    };
  }

  const arity = bodyArity(entry.body);
  if (arity !== null && arity !== declaredEntry.arity) {
    return {
      name,
      decision: "REJECT",
      why: `body takes ${arity} arguments, the contract declares arity ${declaredEntry.arity}`,
    };
  }

  if (!entry.precondition.decidable_from_literals) {
    return {
      name,
      decision: "REFUSE",
      why: `precondition "${entry.precondition.statement}" cannot be discharged at the call site`,
    };
  }

  const pinnedCases = entry.cases.filter((testCase) => pinned.has(testCase));
  const missing = entry.cases.filter((testCase) => !pinned.has(testCase));
  const spikeOnly = entry.spike_cases || [];
  // A tier of "checked" needs every case the entry claims, including the break cases.
  // The shared suite cannot yet express a break that carries a value, so break cases
  // can only be asserted here, in the spike. That is milestone 4 of notes/ffi-plan.md.
  const tier =
    pinnedCases.length === entry.cases.length && pinnedCases.length > 0 && spikeOnly.length === 0
      ? "checked"
      : "attested";

  return {
    name,
    decision: "SELECT",
    why:
      `${pinnedCases.length}/${entry.cases.length} cases pinned in the shared suite` +
      (missing.length ? `; missing: ${missing.join(", ")}` : "") +
      (spikeOnly.length
        ? `; ${spikeOnly.length} break case(s) asserted only in this spike - the suite has no field for a break carrying a value`
        : ""),
    tier,
    guard: entry.precondition.kind === "none" ? "never needed" : "per call site",
  };
}

console.log("manifest   " + MANIFEST + "  sha256 " + sha(fs.readFileSync(MANIFEST)));
console.log("contract   " + CONTRACT + "  sha256 " + sha(fs.readFileSync(CONTRACT)));
console.log("suite      " + SUITE + "  sha256 " + sha(fs.readFileSync(SUITE)));
console.log("target     " + TARGET);
console.log("safe bound " + manifest.bound.value + "  sqrt bound " + manifest.bound.sqrt_bound);
console.log("");

const decisions = manifest.entries.map(decide);
for (const decision of decisions) {
  console.log(
    "  " +
      decision.name.padEnd(16) +
      decision.decision.padEnd(9) +
      (decision.tier || "-").padEnd(9) +
      decision.why
  );
}

console.log("");
console.log("selected " + decisions.filter((d) => d.decision === "SELECT").length);
console.log("fallback " + decisions.filter((d) => d.decision === "FALLBACK").length);
console.log("refused  " + decisions.filter((d) => d.decision === "REFUSE").length);
console.log("rejected " + decisions.filter((d) => d.decision === "REJECT").length);
