// Run one emitted-JavaScript program and print the result in the shape the fixtures
// use, so the reference side and the backend side can be compared as text.

import fs from "node:fs";

function normalize(value) {
  if (value === null || value === undefined) return "nothing";
  if (typeof value === "number") return String(value);
  if (typeof value === "string") return value;
  if (value instanceof Uint8Array) return "binary(" + value.length + " bytes)";
  if (Array.isArray(value)) return "[" + value.map(normalize).join(", ") + "]";
  if (typeof value === "object") {
    if (Object.hasOwn(value, "$T")) return value.$T + "(" + normalize(value.$V) + ")";
    const keys = Object.keys(value).sort();
    if (keys.length === 0) return "{}";
    return "{" + keys.map((key) => key + ": " + normalize(value[key])).join(", ") + "}";
  }
  return String(value);
}

const code = fs.readFileSync(process.argv[2], "utf8");
try {
  const value = eval(code);
  console.log("value " + normalize(value));
} catch (error) {
  if (error && error.eygBreak) {
    // A break with exactly one constructor prints as `break Name payload`, the same text
    // shape the fixtures use, so the two sides of the differential compare as strings.
    const keys = Object.keys(error.eygBreak);
    if (keys.length === 1) {
      console.log("break " + keys[0] + " " + normalize(error.eygBreak[keys[0]]));
    } else {
      console.log("break " + normalize(error.eygBreak));
    }
  } else {
    console.log("break host(" + error.message + ")");
  }
}
