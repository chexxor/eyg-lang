#!/usr/bin/env bash
# Build the fixture corpus from the spec suites, so this spike is self-contained
# rather than pointing at fixtures owned by the WebAssembly spike.
set -u
node -e '
const fs = require("fs");
const out = "fixtures";
fs.mkdirSync(out, { recursive: true });
let n = 0;
const suites = [
  ["n", process.argv[1] + "/ir_suite.json"],
  ["x", process.argv[1] + "/evaluation/core_suite.json"],
  ["x", process.argv[1] + "/evaluation/builtins_suite.json"],
];
for (const [prefix, path] of suites) {
  const suite = JSON.parse(fs.readFileSync(path));
  for (const item of suite) {
    n += 1;
    fs.writeFileSync(out + "/" + prefix + n + ".json", JSON.stringify(item.source));
  }
}
console.log("fixtures written: " + n);
' ../../spec
