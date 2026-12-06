// The host side of a capability FFI: plain JavaScript, no EYG knowledge.
//
// A module is only callable when it declares what it exports. The certificate is
// data, not code - it is what makes `!word_count` grantable, and what makes a name
// the host never declared a static error rather than a run-time break.

export const __eygFfi = [
  {
    name: "word_count",
    export: "wordCount",
    arity: 1,
    kind: "pure",
    callbacks: "all",
    type: { t: "fun", arg: { t: "string" }, effect: { t: "empty" }, ret: { t: "integer" } },
  },
  {
    name: "most_frequent",
    export: "mostFrequent",
    arity: 1,
    kind: "pure",
    callbacks: "all",
    type: {
      t: "fun",
      arg: { t: "string" },
      effect: { t: "empty" },
      ret: {
        t: "union",
        rows: [
          { label: "Just", type: { t: "string" } },
          { label: "Nothing", type: { t: "record", rows: [] } },
        ],
      },
    },
  },
];

export function wordCount(text) {
  return text.split(/\s+/).filter((word) => word.length > 0).length;
}

export function mostFrequent(text) {
  const counts = new Map();
  for (const word of text.toLowerCase().split(/\s+/)) {
    if (!word) continue;
    counts.set(word, (counts.get(word) ?? 0) + 1);
  }
  let best = null;
  for (const [word, count] of counts) {
    if (best === null || count > best[1]) best = [word, count];
  }
  return best === null ? { tagged: { label: "Nothing", value: {} } } : { tagged: { label: "Just", value: best[0] } };
}
