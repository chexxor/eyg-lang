---
name: ffi-decision-contract-boundary
description: Decision brief for backlog item 6 - does the builtin contract describe the language or the platform that runs it. Options, consequence of each, a recommendation. No decision is made here.
date: 2026-12-07
---

# Brief for the owner: where does the contract end?

Backlog item 6. The question is one sentence and it has a cost attached to it, so it is worth
answering before milestone 2 of the plan is extended any further.

## The question in one sentence

Is the contract the set of names a program may write, or is it the set of functions a runtime is
allowed to call underneath those names?

## What is already true (checked on HEAD 588591a)

- `spec/builtins.json` already splits the world into three lists and says what each means:
  `builtins` (names a program may write), `internal` (functions the reference runtime needs, which a
  program cannot name - today only `fixed`), and `backend_helpers` (`bind`, `handle` - definitions the
  JavaScript backend injects for the effect runtime, explicitly "not part of the language").
- Below those names there are 39 `@external` bindings in the runtime packages. The ones that matter
  for this question: `packages/loam/src/loam/system.gleam:416` (`readStdin`) and `:419`
  (`readAtOffset`), `packages/gleam_ir/src/eyg/ir/integer.gleam:14` (`isSafeInteger`), and the five in
  `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam` that are the host-FFI registry itself.
- A builtin is a capability entry (ADR-003): the checker refuses a name not in the grant
  (`infer.with_builtins(grant)` at `packages/gleam_cli/src/eyg/cli/check.gleam:42`), and the runtime
  refuses one the host never registered.
- Nothing regulates the `@external` layer. `isSafeInteger` is the precondition ADR-004 makes the
  refinement claim rest on, and it is a JavaScript builtin reachable from a Gleam declaration with no
  entry in any contract.
- The behaviour claim in `guides/builtins_reference.md` is "Builtins have the same behaviour over all
  EYG implementations", and what makes that checkable is `spec/evaluation/` - 114 fixtures, four
  suites, run in both runtimes.

## Option A - the contract is the language

Names, types, arity, totality, kind. Everything below is platform: the Gleam implementation, the
`@external` body, the emitted JavaScript. A platform may implement a builtin any way it likes as long
as it passes the pinned cases.

- **Consequence.** The contract stays a document a program can read and a checker can use. The
  platform boundary is invisible to programs, so it needs no program-facing rule.
- **Cost.** The guarantee is then exactly as strong as the fixture set, and the repository has to say
  that out loud: "same behaviour" means "same observable results on the pinned cases", not "same
  code". The `@external` layer remains unregulated - a bug there is invisible to a program until it
  shows up as a wrong value.

## Option B - the contract is the platform

Every function reachable from a builtin's implementation is inside the contract: `isSafeInteger`,
`readStdin`, the FFI registry.

- **Consequence.** Auditing becomes possible at the level where bugs actually live. A new backend
  must declare its foreign boundary as part of being a backend.
- **Cost.** Target-specific facts leak into the language. `Number.isSafeInteger` is a JavaScript
  property; Erlang has bignums. A platform contract that names per-target predicates stops being a
  language contract, and the `backend_helpers` note in `builtins.json` ("a runtime may implement
  effects any way it likes") would have to be reversed.

## Option C - two documents, one shape

The contract names what a program may write. The platform declaration is a *separate* record, written
in the shape the repository already built for `--ffi`: a module, its exports, their arities and types
(`cli.ffi-declaration`). The runtime's own bindings get the same treatment as a user's FFI module.

- **Consequence.** The language stays clean and the platform becomes inspectable without inventing a
  new mechanism: the declaration format exists, the parity tests exist, the registry exists.
- **Cost.** Someone has to write the platform's own declaration, and a second runtime then has to
  match it or declare a different one. That is work the repository does not need until a second
  backend exists.

## Recommendation

**A now, C when a second backend is real.** The reason is the evidence ladder in
`notes/ffi-research.md`: nothing in the repository currently rises above `checked`, and naming the
platform in the contract would claim a precision the fixtures do not support. Option C is the only
route to a platform contract that does not bend the language contract, and it is cheap because the
declaration machinery is already built.

Say in `spec/builtins.json`'s `how_to_read`, in one sentence, which of the two is being asserted:
"same behaviour" means the pinned cases, and the implementations below them are the platform's
business until a platform declaration exists.

## What this gates

Milestone 2 of the plan (generate the tables from the contract) has an undefined boundary: if the
platform is inside the contract, then generating the runtime's table from `builtins.json` is not
enough - the `@external` declarations would also have to be generated from it.

## What the owner still has to answer

- Does `internal: [fixed]` mean "runtime-private" or "not part of the language"? Today the file says
  the first, and the two are not the same claim.
- Is `backend_helpers` a third category or a platform declaration in disguise?
