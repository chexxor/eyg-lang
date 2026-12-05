---
id: spike.ffi-mechanism
type: entity
owner: delegate
status: current
verified_at: 2026-12-05
verify: "test -f spike/ffi/PURPOSE && test -f spike/ffi/RESULTS.md && node spike/ffi/resolve.mjs | grep -q 'selected 3' && grep -q 'DIVERGENCE shipped=value 9007199254740992' spike/ffi/RESULTS.md && grep -q 'Milestone 11' notes/ffi-plan.md"
confidence: high
sources: [spike/ffi/PURPOSE, spike/ffi/RESULTS.md, spike/ffi/manifest.json, spike/ffi/resolve.mjs, spike/ffi/guard.mjs, spike/ffi/differential.mjs, notes/ffi-plan.md, docs/world/decisions/ADR-004-performance-ffi.md, packages/gleam_interpreter/test/eyg/interpreter_test.gleam, packages/gleam_compiler/test/eyg/compile/spec_test.gleam]
supersedes: null
superseded_by: null
---

# spike/ffi - the manifest mechanism, run once outside the language

`spike/ffi/` is a throwaway that runs the mechanism ADR-004 decided, on real data, without
changing any shipped code. It exists because a manifest described in prose is not the same thing
as a manifest a resolver reads. Four parts, each of which was a named blocker in `notes/ffi-plan.md`:
the manifest and its resolver, a fixture format that can carry the value a break produces, a guard
generated per call site, and a measurement of the reference interpreter against the emitted
JavaScript.

Three things this page asserts, each checked by the command in the front matter:

- the resolver produces four distinguishable decisions on the manifest in the repository:
  `selected 3`, one backend mismatch falling back, one name the contract does not declare rejected,
  one precondition it cannot discharge refused;
- the divergence the plan claims is real and is recorded in `spike/ffi/RESULTS.md`: the shipped
  unguarded body returns `9007199254740992` where the reference interpreter breaks with
  `Unrepresentable`, and the guarded body breaks the same way the reference does;
- the plan now carries milestone 11, the rule that a fast body must earn the cost of its guard with
  a measured gain.

The tier reached is **attested**, and the bound is stated rather than implied: seven fixtures agree
on both sides. Seven inputs are not equivalence, and no theorem in `formal/lean/Theorems.lean`
connects a host fast path to the definition it replaces. The bound of the guard is arithmetic the
spike computes with integers - 94906265 is the largest integer whose square is inside 2^53 - 1 - and
the guard is emitted only where a call site's literals do not discharge it.

The three anchor points in `packages/` that milestone 4 would have to change are named in
`spike/ffi/RESULTS.md` and in the plan, with line numbers. They were read, not edited.

## Not this

This page is not responsible for whether the mechanism is adopted. It records that the mechanism
runs and what it showed on 2026-12-05. It is not a benchmark report: the numbers in
`spike/ffi/RESULTS.md` are whole-process wall times dominated by startup, and the page says so.
Nothing in `spike/ffi/` is shipped, nothing is run by `entry.eyg`, and the guard text it generates
is spliced into output the real compiler already produced - it is never emitted by the compiler.
