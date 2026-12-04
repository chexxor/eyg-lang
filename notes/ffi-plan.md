---
name: ffi-plan
description: The milestone plan that follows from the FFI research and the accepted decision in docs/world/proposed/ffi-layer.md: what is done, what comes next, in what order, and which questions are deliberately left open.
date: 2026-12-04
---

# Where the builtin contract is and where it goes

`docs/world/proposed/ffi-layer.md` holds the decision and its reasoning. This note is the
sequencing: what each milestone changes, what it costs, and what tells you it worked.

## Done (milestone 1)

- **The contract is data.** `spec/builtins.json` records every declared builtin: name, arity,
  totality, and the declared type in a JSON grammar that mirrors
  `packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam`. Names the runtime needs but a
  program cannot name (`fixed`) and names the JavaScript backend injects for the effect runtime
  (`bind`, `handle`) are listed separately so they are not confused with the language.
- **The tables are checked against it.**
  `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam` compares the contract
  with the checker's declared builtins (names and types) and with the definitions the backend
  emits; `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam` compares it with the
  runtime's table and each implementation's arity constructor.
- **`never` parity.** The backend had no clause for `never`, so a compiled program broke with
  `UndefinedBuiltin` where the interpreter broke with `IncorrectTerm`. It now emits a clause, and
  both sides are pinned: the interpreter test asserts the break shape, the compiler test evaluates
  the emitted JavaScript in the browser and asserts the same break.

Why the tests live in two packages rather than one: `eyg_analysis` has no JSON or file
dependency, and `eyg_interpreter` does not depend on `eyg_analysis`, so there is no single package
that can see all three tables. `eyg_compiler` sees the checker and the backend; `eyg_interpreter`
sees the runtime. The contract file is the join.

## Milestone 2 - generate, do not just compare

Right now the contract is a second copy of the truth that a test proves is not stale. The next
step is to make it the only copy:

- the CLI reads `spec/builtins.json` once, at the point where it already builds the inference
  context (`packages/gleam_cli/src/eyg/cli/check.gleam:33` does `infer.with_effects(interface.types(computer.effects()))`), and passes the declared builtins into the checker;
- `contextual.builtins()` becomes a parameter rather than a literal;
- the JavaScript backend's `render_builtin` clauses stay Gleam code - the marshalling cannot be
  data - but a test asserts every declared name has a clause, which is the part generation can
  guarantee.

Cost: one decoder and one signature change. No IR change, so no CID change.

## Milestone 3 - totality as a check, not a comment

`spec/README.md` says a program without `fix` terminates. The contract already carries `total`
per entry, with `fix` the only false value. A checker pass can walk a program's builtins and
report "this program may not terminate" instead of leaving it as prose. `binary_fold` and
`list_fold` are total only if their reducer is, which is a property of the program, not the entry -
so the flag is per entry and the reasoning is per call site.

## Milestone 4 - make the shared suite able to express a break with a value

`spec/evaluation/builtins_suite.json` is the cross-runtime conformance test, but its `break`
expectation is a flat dictionary of strings
(`packages/gleam_compiler/test/eyg/compile/spec_test.gleam` `Fixture.final`, and the interpreter's
`expectation_decoder` knows only `UndefinedVariable`, `UndefinedBuiltin` and `NotImplemented`).
Breaks that carry a value - `IncorrectTerm(expected, got)`, `UnhandledEffect(label, value)`,
`NoMatch(term)` - cannot be pinned in a shared fixture, so `never` is tested per package instead.
Fixing the format is what lets milestone 5's behaviour be conformance-tested rather than
locally asserted.

## Milestone 5 - move non-core builtins to effects (option B)

`spec/README.md:96-110` already says functionality like inspecting terms should be an effect, and
effects have everything an FFI needs: a declared name in the IR, a typed lift/lower pair
(`packages/touch_grass/src/touch_grass/interface.gleam:11-18`), a static row check in the checker,
narrowing with `interface.take`, and policy gating in the overlay. The blocker is purity:
`perform` needs a handler, and a handler takes a continuation, which is the wrong shape for
`!int_add`.

Two options were considered and neither is settled:

- give `Interface` a pure entry (no continuation), or
- keep builtins for pure operations and use effects only for the impure ones, which is what the
  contract's `kind` field would eventually say.

Deferred deliberately: can an effect interface carry a pure entry? Is an implementation's identity
a name plus version, or the CID of its contract plus a hub attestation
([release-attestation](../docs/world/proposed/release-attestation.md))? Do the runtime's own Gleam
`@external` bindings (`packages/loam/src/loam/system.gleam:416`) fall inside the contract or below
the language? Arity: is `Arity1..Arity4` worth keeping given every builtin is a curried chain and
`list_fold` re-enters the interpreter with a `Partial` value?

## What each milestone must not break

| guarantee | milestone 1 | milestone 2 | milestone 3 | milestone 4 | milestone 5 |
| --- | --- | --- | --- | --- | --- |
| CID stability (IR shape unchanged) | untouched | untouched | untouched | fixture format only | untouched if effects are used |
| interpreter/compiler parity | improved by test | derived, so it cannot drift | unchanged | improved | must be re-established per moved builtin |
| effect surface unchanged | yes | yes | yes | yes | yes by construction - new capability would need a new `computer.Effect` constructor |
| unknown names rejected statically | already true in `check`; now defined by the contract | same, with one source | unchanged | unchanged | unchanged |
| implementation swappable | not yet | not yet | not yet | not yet | yes - `interface.take` and nested `handle` |
