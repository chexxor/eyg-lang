import fs from "node:fs";
const { bytes } = JSON.parse(fs.readFileSync("out.json", "utf8"));
const b = Buffer.from(bytes, "base64");
let i = 8;
function uleb() { let r = 0, s = 0; while (true) { const x = b[i++]; r |= (x & 127) << s; s += 7; if (!(x & 128)) break; } return r; }
const OPS = {0x00:"unreachable",0x01:"nop",0x02:"block",0x03:"loop",0x04:"if",0x05:"else",0x0b:"end",0x0c:"br",0x0d:"br_if",0x0f:"return",0x10:"call",0x11:"call_indirect",0x20:"local.get",0x21:"local.set",0x23:"global.get",0x24:"global.set",0x28:"i32.load",0x29:"i64.load",0x36:"i32.store",0x37:"i64.store",0x41:"i32.const",0x42:"i64.const",0x45:"i32.eqz",0x46:"i32.eq",0x6a:"i32.add"};
while (i < b.length) {
  const id = b[i++]; const size = uleb();
  if (id === 10) {
    const n = uleb();
    for (let f = 0; f < n; f++) {
      const blen = uleb(); const end = i + blen;
      const nl = uleb();
      for (let k = 0; k < nl; k++) { uleb(); b[i++]; }
      if (f !== 4) { i = end; continue; }
      console.log(`--- function ${f} (${blen} bytes)`);
      while (i < end) {
        const op = b[i++];
        const name = OPS[op] ?? ("op" + op.toString(16));
        if (op === 0x02 || op === 0x03 || op === 0x04) console.log("  ", name, "blocktype", b[i++]);
        else if (op === 0x28 || op === 0x29 || op === 0x36 || op === 0x37) { const al = b[i++]; const off = uleb(); console.log("  ", name, "align", al, "offset", off); }
        else if ([0x0c,0x0d,0x10,0x11,0x20,0x21,0x23,0x24,0x41,0x42].includes(op)) console.log("  ", name, uleb());
        else console.log("  ", name);
      }
      i = end;
    }
  } else i += size;
}
