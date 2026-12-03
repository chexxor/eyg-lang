// Branch-aware stack checker for the flat WAT this spike emits.
// Convention: every fragment leaves exactly one i32; every function is
// (env, arg) -> value. This script is the test harness for the runtime:
// wat2wasm only reports the first three errors, so a local checker is needed.
import fs from "node:fs";

const lines = fs.readFileSync("out.wat", "utf8").split("\n");
const funcs = [];
let cur = null;
for (const [i, raw] of lines.entries()) {
  const l = raw.trim();
  if (l.startsWith("(func")) {
    const name = l.includes('"main"') ? "main" : (l.match(/\$(\w+)/)?.[1] ?? "?");
    cur = { name, params: (l.match(/\(param i(?:32|64)\)/g) ?? []).length,
            result: l.includes("(result i32)") ? 1 : 0, body: [], endLine: 0 };
    funcs.push(cur);
  } else if (l === ")" && cur) { cur.endLine = i + 1; cur = null; }
  else if (cur) cur.body.push({ line: i + 1, op: l });
}
const sigs = Object.fromEntries(funcs.map(f => [f.name, f]));

let problems = 0;
for (const f of funcs) {
  let depth = 0;
  const blocks = [];
  const errs = [];
  for (const ins of f.body) {
    const sp = ins.op.indexOf(" ");
    const op = sp < 0 ? ins.op : ins.op.slice(0, sp);
    const arg = sp < 0 ? "" : ins.op.slice(sp + 1).trim();
    let pop = 0, push = 0;
    switch (op) {
      case "i32.const": case "i64.const": case "local.get": case "global.get": push = 1; break;
      case "local.set": case "global.set": pop = 1; break;
      case "i32.load": case "i32.load8_u": case "i64.load": pop = 1; push = 1; break;
      case "i32.store": case "i32.store8": case "i64.store": pop = 2; break;
      case "i32.eqz": pop = 1; push = 1; break;
      case "i32.add": case "i32.sub": case "i32.lt_s": case "i32.eq":
      case "i64.add": case "i64.sub": case "i64.mul": case "i64.div_s":
      case "i64.eq": case "i64.lt_s": case "i64.gt_s": pop = 2; push = 1; break;
      case "call": { const s = sigs[arg.replace("$", "")]; pop = s?.params ?? 0; push = s?.result ?? 1; break; }
      case "call_indirect": pop = 3; push = 1; break; // two args + the function index
      case "if": {
        const res = ins.op.includes("(result i32)") ? 1 : 0;
        blocks.push({ start: depth - 1, res, kind: "if", line: ins.line, dead: false });
        pop = 1; push = 0; break; // the result is produced by the branch body
      }
      case "else": {
        const b = blocks[blocks.length - 1];
        const net = depth - b.start;
        if (!b.dead && net !== b.res)
          errs.push(`line ${ins.line}: true-branch nets ${net}, expects ${b.res}`);
        depth = b.start;
        break;
      }
      case "end": {
        const b = blocks.pop();
        if (b) {
          const net = depth - b.start;
          if (!b.dead && net !== b.res)
            errs.push(`line ${ins.line}: ${b.kind} branch nets ${net}, expects ${b.res}`);
          depth = b.start + b.res;
        }
        break;
      }
      case "block": case "loop": blocks.push({ start: depth, res: 0, kind: op, line: ins.line, dead: false }); break;
      case "br": break;
      case "drop": pop = 1; break;
      case "unreachable":
        if (blocks.length) blocks[blocks.length - 1].dead = true;
        break;
      default: errs.push(`line ${ins.line}: unknown op "${ins.op}"`);
    }
    depth += push - pop;
    if (depth < 0) { errs.push(`line ${ins.line}: underflow after "${ins.op}"`); depth = 0; }
  }
  const traps = f.body.some(b => b.op === "unreachable")
  if (!traps && depth !== f.result)
    errs.push(`line ${f.endLine}: ${f.name} ends with ${depth} values, signature says ${f.result}`);
  if (errs.length) { problems += errs.length; console.log(`${f.name} (${f.params} params -> ${f.result}):`); errs.forEach(e => console.log("   " + e)); }
}
console.log(`\nchecked ${funcs.length} functions, ${problems} problems`);
