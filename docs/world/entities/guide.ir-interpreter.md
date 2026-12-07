---
id: guide.ir-interpreter
type: entity
owner: delegate
status: current
verified_at: 2026-12-07
verify: "test -f guides/ir_interpreter.md && grep -c '^```mermaid' guides/ir_interpreter.md | grep -qx 4 && grep -c 'dict.insert' packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam | grep -qx 30 && grep -q 'pub fn deep(label, handle, exec, meta, env, k)' packages/gleam_interpreter/src/eyg/interpreter/state.gleam && grep -q 'UnhandledEffect' packages/gleam_interpreter/src/eyg/interpreter/break.gleam"
confidence: high
sources: [guides/ir_interpreter.md, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_interpreter/src/eyg/interpreter/break.gleam, packages/loam/src/loam/execute.gleam]
supersedes: null
superseded_by: null
---

# guide.ir-interpreter

`guides/ir_interpreter.md` documents the reference runtime: an explicit CEK machine in
`packages/gleam_interpreter/src/eyg/interpreter/`. Control (`E` expression or `V` value),
environment (scope plus a builtin dict), and a continuation stack of `Kontinue` frames.

The load-bearing properties the guide asserts, and where they live:

- 30 builtins are registered in `builtin.gleam`'s `all/0`; the arity type is in `state.gleam`.
- Effects are delimited continuations: `deep/6` installs a `Delimit` frame, `do_perform` walks the
  stack for it and hands the handler the frames it popped as a `Resume` partial.
- Only deep handlers exist: the shallow variant is commented out at `state.gleam:277-280`, and the
  `shallow` flag is always false (`state.gleam:250`).
- Two breaks are requests, not failures - `UnhandledEffect` and `UndefinedReference` - and the host
  loop in `packages/loam/src/loam/execute.gleam` answers them with harness effects and the hub cache.

## Not this

Not the user-facing effect syntax; that is `guides/advanced_effects.md` and
`guides/cli_effects_reference.md`. Not the contract a *second* backend must honour, which is
`guides/ir_backends.md`. Not the type system: inference is `packages/gleam_analysis`, and it is not
part of the run path.
