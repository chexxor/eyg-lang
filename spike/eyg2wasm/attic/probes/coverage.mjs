import fs from "node:fs";
const read = (p) => JSON.parse(fs.readFileSync(p, "utf8"));
const core = read("../../spec/evaluation/core_suite.json");
const builtins = read("../../spec/evaluation/builtins_suite.json");
const kinds = new Set();
for (const c of [...core, ...builtins]) {
  const s = JSON.stringify(c.source);
  for (const m of s.match(/"0":"([a-z#@.])"/g) || []) kinds.add(m.slice(4, -1));
}
console.log("node codes exercised by the spec suites:", [...kinds].sort().join(" "));
