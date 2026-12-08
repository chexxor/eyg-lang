---
id: compiler.guard-discharge
type: entity
owner: delegate
status: current
verified_at: 2026-12-08
verify: "grep -q 'pub fn discharged_call' packages/gleam_analysis/src/eyg/analysis/precondition.gleam && grep -q 'precondition.discharged_call' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'check_shape' packages/gleam_compiler/test/eyg/compile/spec_test.gleam && grep -c '\"emitted\"' spec/evaluation/builtins_suite.json | grep -qx 4 && (cd packages/gleam_analysis && gleam test --target javascript 2>&1 | tail -1 | grep -q 'no failures')"
confidence: high
sources: [packages/gleam_analysis/src/eyg/analysis/precondition.gleam, packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/gleam_analysis/test/eyg/analysis/precondition_test.gleam, packages/gleam_compiler/test/eyg/compile/spec_test.gleam, spec/evaluation/builtins_suite.json, notes/ffi-backlog.md, guides/builtins_reference.md]
supersedes: null
superseded_by: null
---

# The discharged guard

A guard is a run-time check of a precondition the checker could have proved statically. The backend
emits one for every call site of a builtin whose result has to stay inside the range the target
represents exactly. `packages/gleam_analysis/src/eyg/analysis/precondition.gleam` is the checker's rule
for when the check is dead code, and `packages/gleam_compiler/src/eyg/compiler/js.gleam` is where the
emission changes.

Three things make the rule decidable rather than a guess:

- the arguments are integer literals in the term, so nothing has to be evaluated to know them;
- the precondition is "the operator's result is an exact integer on the target", and the target's
  bound is a constant: 2^53 - 1 (`precondition.gleam:24`);
- the test is equivalent to "the guard would not have fired". A product inside the range is computed
  exactly, and a product outside it rounds to a magnitude of at least 2^53, never back inside.

Only `int_multiply` has a row (`precondition.gleam:32-34`). The table is a list of
`(builtin, operator)` pairs; `int_add` and `int_subtract` are one row each away and are deliberately
not enabled until the measurement in item 11 of the backlog says a guard is worth its cost.

The two paths are pinned in the shared suite, not described in prose. Four fixtures in
`spec/evaluation/builtins_suite.json` carry an `emitted` field - strings the generated JavaScript must
contain and strings it must not - and the same fixtures run in the reference runtime:
120 fixtures, 13 asserting a break.

```
$ eyg compile -c '!int_multiply(6, 7)'
(6 * 7)
```

The discharge is per call site. A program with one provably safe call and one unsafe call inlines the
first and keeps the guarded definition for the second; the definition is emitted only when at least one
call still needs it (`precondition.gleam:143-166`).

## Not this

It is not a rewrite and it is not a manifest. The IR term is unchanged - no node is added, no subtree
is replaced - so a discharged call has exactly the same CID as a guarded one. The rule lives beside the
term, in the checker, which is what `invariant.manifest-outside-the-term` requires.

It is not a proof. `precondition.gleam` mirrors no Lean definition; the mirror covers the
class-dictionary pass only. The tier of a discharged call is `checked`: pinned by the suite cases, on
the pinned inputs, and nothing more. `operator_is_exact` is a hand-written predicate with hand-written
tests (`packages/gleam_analysis/test/eyg/analysis/precondition_test.gleam`, 9 cases), not a theorem.

It is not a performance claim. The benchmark in `packages/gleam_cli/bin/bench.mjs` measures the
interpreter against the emitted JavaScript; it has no guarded-versus-unguarded comparison, so the
discharge's gain is unmeasured as of 2026-12-07.
