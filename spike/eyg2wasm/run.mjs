// Decode the cell `main` returns and print it in the same shape `eyg eval`
// prints, so the corpus comparison is a plain string diff.
import fs from "node:fs";

const bytes = fs.readFileSync(process.argv[2] ?? "out.wasm");
let inst;
try { inst = await WebAssembly.instantiate(bytes, {}); } catch (e) { console.log("INSTANTIATE " + e.message); process.exit(0); }
const exp = inst.exports ?? inst.instance.exports;
let p;
try { p = exp.main(); } catch (e) { console.log("TRAP " + e.message); process.exit(0); }
const mem = new Uint8Array(exp.mem.buffer);
const u32 = (a) => mem[a] + mem[a+1]*256 + mem[a+2]*65536 + mem[a+3]*16777216;
const i64 = (a) => { const v = u32(a) + u32(a+4)*4294967296; return v >= 2**63 ? v - 2**64 : v; };
const LABELS = {100:"True",101:"False",102:"Eq",103:"Lt",104:"Gt",105:"Ok",106:"Error",200:"Ok"};

function decode(addr, depth = 0) {
  if (depth > 12) return "<too deep>";
  const tag = u32(addr), a = u32(addr+4), b = u32(addr+8), c = u32(addr+12);
  switch (tag) {
    case 0: return String(i64(addr+4));
    case 1: return "{}";
    case 2: return '"' + String.fromCharCode(...mem.slice(a, a+b)) + '"';
    case 3: return "Binary(" + b + " bytes)";
    case 4: return "closure(" + a + ")";
    case 5: {
      const fields = [];
      let cur = addr;
      while (u32(cur) === 5 && fields.length < 20) { fields.push(decode(u32(cur+8), depth+1)); cur = u32(cur+12); }
      return "{" + fields.map(f => f).join(", ") + "}";
    }
    case 6: {
      const items = [];
      let cur = addr;
      while (u32(cur) === 6 && items.length < 40) { items.push(decode(u32(cur+4), depth+1)); cur = u32(cur+8); }
      return "[" + items.join(", ") + "]";
    }
    case 7: return (LABELS[a] ?? "Tag" + a) + "(" + decode(b, depth+1) + ")";
    case 8: return "[]";
    default: return "<tag " + tag + ">";
  }
}
console.log(decode(p));
