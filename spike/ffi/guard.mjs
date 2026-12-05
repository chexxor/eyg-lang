// Emit the body a backend would produce for one call site.
//
// The precondition in the manifest entry is discharged *per call site*, from the
// literals that call site carries. If the checker can prove the bound, the guard is
// not emitted; if it cannot, the guard is. That is milestone 8 of notes/ffi-plan.md,
// run on real data rather than described in prose.
//
// The bound of the check is stated, not implied: for a product the guard can be
// omitted only when both operands are within floor(sqrt(2^53-1)) = 94906265, because
// 94906265^2 = 9007199136250225 <= 9007199254740991 and 94906266^2 = 9007199326062756
// is not. Both numbers are checked by differential.mjs against the interpreter.

import fs from "node:fs";

// Walk the IR and collect every builtin call site with its argument nodes.
export function callSites(source) {
  const sites = [];
  const walk = (node) => {
    if (!node || typeof node !== "object") return;
    if (node["0"] === "a") {
      // Record the whole application before descending, so a partial application of
      // an arity-2 builtin is not mistaken for a call.
      if (node.f && node.f["0"] === "a" && node.f.f && node.f.f["0"] === "b") {
        sites.push({ builtin: node.f.f.l, args: [node.f.a, node.a] });
      } else if (node.f && node.f["0"] === "b") {
        sites.push({ builtin: node.f.l, args: [node.a] });
      }
      walk(node.f);
      walk(node.a);
    } else {
      for (const key of Object.keys(node)) walk(node[key]);
    }
  };
  walk(source);
  return sites;
}

// "let int_multiply = (x) => (y) => x * y" -> { name, params, expression }
export function parseBody(body) {
  const match = body.match(/^let\s+(\w+)\s*=\s*(.+)$/);
  if (!match) return null;
  const name = match[1];
  let rest = match[2];
  const params = [];
  while (true) {
    const arrow = rest.match(/^\(([^)]*)\)\s*=>\s*(.*)$/);
    if (!arrow) break;
    if (arrow[1].trim() !== "") params.push(arrow[1].trim());
    rest = arrow[2];
  }
  return { name, params, expression: rest };
}

// A precondition is discharged when every operand is an integer literal inside the
// bound the entry states. A variable, a nested call, or a literal outside the bound
// is not discharged.
export function discharged(precondition, args) {
  if (precondition.kind === "none") return true;

  const literals = args.map((node) => (node && node["0"] === "i" ? node.v : null));
  if (literals.some((value) => value === null)) return false;

  switch (precondition.kind) {
    case "bounded_product":
      return literals.every((value) => Math.abs(value) <= precondition.bound);
    case "bounded_sum":
      return literals.reduce((total, value) => total + Math.abs(value), 0) <= precondition.bound;
    case "nonzero_divisor":
      return literals.length > 1 && literals[1] !== 0;
    default:
      return false;
  }
}

// The definition the backend would emit for this call site. The throw shape matches
// the one the shipped backend already uses for breaks: js.gleam emits
// `throw {eygBreak: {IncorrectTerm: "Never"}}` for `!never`.
export function emit(entry, args) {
  const parsed = parseBody(entry.body);
  if (!parsed) return { guard: false, text: entry.body, reason: "body is not a JS definition" };

  if (discharged(entry.precondition, args)) {
    return { guard: false, text: entry.body, reason: "precondition proved at the call site" };
  }

  if (entry.precondition.kind === "nonzero_divisor") {
    // The zero check is already inside the body; there is nothing to add.
    return { guard: false, text: entry.body, reason: "the body already carries the check" };
  }

  const params = parsed.params.join(", ");
  return {
    guard: true,
    text:
      `let ${parsed.name} = ${parsed.params.map((p) => `(${p}) =>`).join("")} {` +
      ` const r = ${parsed.expression};` +
      ` if (!Number.isSafeInteger(r)) throw {eygBreak: {Unrepresentable: {builtin: "${parsed.name}", args: [${parsed.params.join(", ")}]}}};` +
      ` return r;` +
      `}`,
    reason: `precondition "${entry.precondition.statement}" not discharged`,
  };
}

export function manifest(path = "manifest.json") {
  return JSON.parse(fs.readFileSync(path));
}
