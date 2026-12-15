//// Wall-clock probe for the per-keystroke budget measurement (weave W1.3,
//// docs/plan/structured-editors/weave.md).
////
//// One clock, two backends. BEAM: `erlang:timestamp/0` gives microseconds
//// since the epoch. JS: the ffi returns `#(0, 0, microseconds since load)`,
//// so `now_micros/0` behaves identically on both. Only the difference
//// between two readings is meaningful, never the absolute value.

@external(erlang, "erlang", "timestamp")
@external(javascript, "./perf_ffi.mjs", "now_parts")
pub fn now_parts() -> #(Int, Int, Int)

pub fn now_micros() -> Int {
  let #(mega, secs, micros) = now_parts()
  // No grouping parens and no line starting with "(": Gleam reads parens as
  // tuples/calls only, and a leading paren as a continuation of the line
  // above. Split the arithmetic into plain steps instead.
  let scaled = mega * 1_000_000 + secs
  scaled * 1_000_000 + micros
}
