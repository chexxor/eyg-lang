---
id: ADR-002-ffi-two-axes
type: adr
owner: delegate
status: accepted
verified_at: 2026-12-07
verify: "grep -q 'supersedes: ffi-layer' docs/world/decisions/ADR-002-ffi-two-axes.md && grep -q 'superseded_by: ADR-002-ffi-two-axes' docs/world/proposed/ffi-layer.md && grep -q 'Perform(label: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'computer.cast(label, lift)' packages/loam/src/loam/execute.gleam && grep -q 'Empty -> Error(break.UnhandledEffect(label, arg))' packages/gleam_interpreter/src/eyg/interpreter/state.gleam && grep -q '\"total\"' spec/builtins.json"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam, packages/touch_grass/src/touch_grass/interface.gleam, packages/loam/src/loam/execute.gleam, packages/loam/src/loam/platform/computer.gleam, spec/builtins.json, spec/README.md, notes/ffi-research.md, notes/ffi-plan.md, notes/integer-precision-on-javascript.md, docs/world/proposed/ffi-layer.md]
supersedes: ffi-layer
superseded_by: null
---

# ADR-002: the foreign boundary has two axes, not one

## Context

[ffi-layer](../proposed/ffi-layer.md) decided that the builtin set is data in
`spec/builtins.json` and that the tables which give `!name` its meaning are tested against it.
That decision is kept here; it is milestone 1 of the plan and it still holds. What it got wrong
is the frame: options A–D were scored as if there were one thing called "an FFI". There are two,
and they want opposite guarantees.

Every language that crosses a boundary ends up with two distinct mechanisms, and the ones that
confuse them produce unsound optimisers. GHC's rewrite rules
([Users guide 6.19.1](https://downloads.haskell.org/ghc/latest/docs/users_guide/exts/rewrite_rules.html))
are a *replacement* of a definition, checked only for type; Lean's
[`@[implemented_by]`](https://lean-lang.org/doc/api/Lean/Compiler/ImplementedByAttr.html) is a
replacement whose equivalence is "not checked"; its `@[csimp]` variant, a table of
`{fromDeclName, toDeclName, thmName}`
([CSimpAttr](https://lean-lang.org/doc/api/Lean/Compiler/CSimpAttr.html)), is a replacement with a
proof. ACL2's `mbe`
([documentation](https://www.cs.utexas.edu/~moore/acl2/v6-3/MBE.html)) carries both a logic body
and an exec body and makes their equality a *guard proof obligation*. Isabelle's `code_printing`
maps a HOL constant to a target-language constant and trusts the mapping: "discrepancies in
behavior between the printed code in the target language and Isabelle/HOL leads to proofs of
`False` using the `eval` method"
([kernel soundness audit](https://isabelle.zulipchat.com/user_uploads/14278/5Xo7QeDWRBW-boCzzIqyc8oO/overview.md)).
Meanwhile OCaml's `external`
([C interface](https://ocaml.org/manual/5.5/intfc.html)) and Idris's `%foreign`
([FFI guide](https://idris2.readthedocs.org/en/latest/ffi/ffi.html)) are *new operations*: they add
capability, and nobody claims they preserve anything - "it is the programmer's responsibility to
make sure that the Idris function and C function have corresponding types. There is no way for the
machine to check this!"

The diagnostic question for a boundary entry is one line:

- **Does the program do something it could not do before?** That is a capability.
- **Does the program do the same thing faster?** That is a performance replacement.

## Decision

**1. Capability FFI goes through the effect system, and only the effect system.**
A new operation is a `Perform(label)` in the IR (`packages/gleam_ir/src/eyg/ir/tree.gleam:39`),
typed by the effect row (`packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam:18`),
and discharged by a handler installed by the runtime. A program that performs an ungranted label
fails statically (`packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam:203`).
Narrowing already exists (`packages/touch_grass/src/touch_grass/interface.gleam:21-29`).

**2. Performance FFI never enters the document.**
A fast implementation of an existing definition is a build-time table outside the IR, keyed by
`(definition CID, backend)`, with an evidence tier: `proved`, `checked`, `attested`. Putting the
substitution in the IR changes the CID of every program that uses it, which is exactly the
breakage `ffi-layer` was written to prevent.

**3. A `Foreign` IR node is rejected for performance FFI.** It is not rejected for capability,
provided it lowers to `Perform`; a node that reaches the host without the row is the one thing
this repository's invariants cannot allow.

**4. The obligation is refinement under a precondition, not equality.**
Alive2 checks refinement: "for every possible input state, a target function displays a subset of
the behaviors of a source function ... Refinement allows a transformation to remove
non-determinism, but not to add it. In the absence of undefined behaviors, refinement degenerates
to simple equivalence"
([PLDI 2021](https://users.cs.utah.edu/~regehr/alive2-pldi21.pdf)). In EYG the precondition is
decidable in the cases that matter: `!int_add` may use a host integer only where the checker can
show the result stays in range (`notes/integer-precision-on-javascript.md`). Where it cannot, the
EYG definition runs.

**5. Every replaceable definition has its behaviour pinned, not its body duplicated.** An
implementation is an optimisation, never a requirement. What a fast body is measured against is the
shared suite in `spec/evaluation/` - the cases every runtime must satisfy - not a second EYG
implementation. Erlang's NIF fallback rule is the precedent originally cited here; it is not adopted,
because in EYG the meaning of a name lives outside any one implementation: the contract in
`spec/builtins.json` and the conformance cases. A definition pinned nowhere is not replaceable; a name
that reaches the host with nothing pinning it is a capability, not a definition.

*Amended 2026-12-05: this decision previously required a pure EYG body beside every foreign one. The
requirement was dropped - see ADR-004, "What replaces the reference body".*

## Re-scoring A–D against both axes

| option | capability axis | performance axis |
| --- | --- | --- |
| A - contract as data in `spec/` | neutral: it declares names, it does not grant them | the right home for the table, but a table without an evidence tier is only a parity test |
| B - operations as effects | **yes**: `Perform` + row + handler is already a capability system, narrowing and gating included | no: an effect is by definition observable, so it cannot be a silent replacement |
| C - a `Foreign` IR node | possible, only if it lowers to `Perform` | **wrong**: a rewrite inside the document changes every CID that uses it and gives the Lean mirror a node that means nothing new |
| D - class dictionaries as the boundary | plausible once row arithmetic exists: a record of functions is passed, so it is chosen by the caller | no: a dictionary selected at run time cannot be keyed by `(CID, backend)` at build time |

Option A was the answer to the wrong question. It fixes drift between three tables. It says
nothing about who may do something (capability) or when a fast body may replace a slow one
(performance). B answers the first, a build-time table answers the second, and A is the substrate
both tables read.

## Why a `Foreign` node is wrong for performance FFI

Three facts from the code, not from taste:

- a module is addressed by the CID of its IR (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`,
  [ADR-001](ADR-001-ir-as-the-stable-interface.md)), so an IR change is a change of meaning under
  a stable-looking name;
- the mirror in `formal/lean/Theorems.lean` can only reason about nodes that exist in the IR;
  a rewrite node has no semantics to mirror, and the equivalence it asserts is precisely the thing
  no theorem would establish;
- GHC states the cost of exactly this design: "GHC makes absolutely no attempt to verify that the
  LHS and RHS of a rule have the same meaning. That is undecidable in general, and infeasible in
  most interesting cases. The responsibility is entirely the programmer's!"

A rewrite node would import that unverified responsibility into the language's stable interface.
A table outside the document imports nothing: the program still names only the definition it
means, and the backend's choice is recorded beside it, not inside it.

## What the precedents key the implementation on

The replacement mechanisms are all *outside* the definition they replace, and all are keyed by the
thing the definition is addressed by:

- Lean's `@[csimp]` state is `SMap Name Entry` keyed by `fromDeclName`, and "a `@[csimp]` theorem
  only affects code compiled after it, so code compiled before it may still call the slow
  definition" - a build-time table, per declaration, with no effect on code already linked
  ([CSimpAttr](https://lean-lang.org/doc/api/Lean/Compiler/CSimpAttr.html)).
- Idris's `%foreign_impl` "extends an FFI declaration in another file" and "in the case of multiple
  declarations for a given backend the one from the last module loaded is used"
  ([FFI guide](https://idris2.readthedocs.org/en/latest/ffi/ffi.html)) - keyed by (definition,
  backend), exactly the shape decision 2 proposes.
- ACL2 keeps both bodies and, in a "safe mode ... used in macroexpansion and evaluation of
  `defconst` forms", evaluates `:logic` and `:exec` and checks they agree - the debug path that
  makes the unproven equality observable
  ([MBE](https://www.cs.utexas.edu/~moore/acl2/v6-3/MBE.html)).

## The ladder of evidence, and where EYG is

| rung | what the compiler actually checks | precedent |
| --- | --- | --- |
| trust-me | nothing; the author asserts equivalence. Lean: "the provided implementation is not checked to be equivalent to the original definition". GHC: rules are typechecked, "must have the same type", nothing more | Lean `@[implemented_by]`, GHC `RULES`, Isabelle `code_printing`, Idris `%transform` |
| proof term | a stored theorem is applied at the call site | Lean `@[csimp]` (`thmName` in the entry) |
| proof obligation at definition time | the admission of the definition generates a goal the author must close | ACL2 `mbe` guard obligation `(equal exec-code logic-code)` |
| bounded automation | a tool searches for a counterexample within a bound; Alive2 "limits resource consumption by, for example, unrolling loops up to some bound, which means there are circumstances in which it misses bugs" | Alive2, GHC's rules are not checked for confluence or termination |
| certificate | the producer ships a proof; the consumer checks only a small verifier | Necula, Proof-Carrying Code, POPL 1997 |

EYG is at "trust-me plus tests" today. The contract in `spec/builtins.json` and the parity tests
are the second half of that rung: they detect drift between tables, they do not establish
equivalence. Moving up a rung is a decision about *who has to do the work and when*, not a
feature.

## The constraint that capability FFI must carry: re-entrancy

A foreign implementation may call back into EYG. That is where boundaries actually break. OCaml
found it the hard way: "effects are incompatible with the use of callbacks from C to OCaml ... It
is not possible for an effect to cross a call to caml_callback, this would instead result in an
Effect.Unhandled exception"
([effects chapter](https://ocaml.org/manual/5.5/effects.html)). The reason is that the C frames
would become part of the captured continuation.

EYG's CEK machine has the same shape: a `Perform` is resolved by walking the stack for a
`Delimit` frame, and if none is found the run ends in `UnhandledEffect`
(`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263`). So a foreign entry that takes
an EYG function as an argument must say, in its contract, whether it may resume that function, and
with which effect row. `!list_fold` already re-enters the interpreter with a `Partial` builtin
value (`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:310`): today that resumption
carries whatever row happens to be in scope. WasmFX's control tags and its `barrier` instruction
("a catch-all handler, that handles any control tag by invoking a trap")
([explainer](https://wasmfx.dev/specs/explainer/)) are the typed version of the same rule: a
boundary declares which tags may cross it.

## The open purity question, answered

`ffi-layer` asked whether an effect interface can carry a *pure* entry. It can, because purity in
EYG is not a property of the operation but of who handles it. The host is the outermost handler:
`packages/loam/src/loam/execute.gleam:75-84` catches `UnhandledEffect`, casts it through the
harness and resumes the continuation, and `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263`
is what happens when there is no handler at all. `!int_add` is an operation whose handler is
installed by the runtime before the program runs; "swap the implementation" means "link a
different root handler". No new interface kind is needed, and no user `handle` is required,
because the ambient handler discharges the row.

## Still open

- The scope of the runtime's own Gleam `@external` bindings
  (`packages/loam/src/loam/system.gleam:416`): inside the contract or below the language. Not
  decided; blocked on deciding whether the contract describes the language or the platform.
- The callback rule for `!list_fold` (which row a re-entered function may use). Not decided;
  blocked on the re-entrancy field in the contract.
- Which rung EYG commits to per entry. Not decided; the tiers exist in the plan, the choice is
  per milestone.
- Whether a representation change (`!int_add` on a host integer) can ever be admitted without a
  range precondition. Blocked on the precision work in `notes/integer-precision-on-javascript.md`.

## Verification performed

Run 2026-12-04 from the repository root, all exit 0:

```sh
grep -n 'Perform(label: String)' packages/gleam_ir/src/eyg/ir/tree.gleam
grep -n 'computer.cast(label, lift)' packages/loam/src/loam/execute.gleam
grep -c '"total": true' spec/builtins.json
```

The external citations were fetched from the pages linked above; each quotation in this page is taken
from the fetched text, and the record of what was confirmed, corrected or left unchecked is in
`notes/ffi-research.md`.
