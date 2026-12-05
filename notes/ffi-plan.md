---
name: ffi-plan
description: The milestone plan that follows from the FFI research and the accepted decisions in docs/world/decisions/ADR-002-ffi-two-axes.md, ADR-003-capability-ffi.md and ADR-004-performance-ffi.md: what is done, what comes next, in what order, split by the two axes (capability vs performance), with a worked example per milestone and the open items tracked in notes/ffi-backlog.md.
date: 2026-12-05
---

# Where the builtin contract is and where it goes

The decisions live in `docs/world/decisions/`: ADR-002 (the two axes), ADR-003 (the capability
design: a granted primitive set), ADR-004 (the performance design: a manifest beside the document).
`docs/world/proposed/ffi-layer.md` is superseded; it still records the contract decision, which
stands. `notes/ffi-research.md` holds the evidence; `notes/ffi-backlog.md` holds the work items and
their ordering. This note is the sequencing: what each milestone changes, what it costs, and the
example that shows it working.

Every milestone below carries an example of one of two kinds, and the kind is always stated:

- **run** - a command that works today, with its real output;
- **pseudo** - the shape of the thing being proposed, which does not exist yet.

## The plan has two tracks

| axis | the question | where the mechanism lives | what must be true |
| --- | --- | --- | --- |
| capability | can the program do something it could not do before? | the IR: `Perform(label)`, typed by the effect row, discharged by a handler; plus a *granted* builtin set (ADR-003) | the row is checked statically; an ungranted label or builtin fails in `check` |
| performance | can the program do the same thing faster? | outside the IR: a build-time table keyed by `(key, backend)` (ADR-004) | the fast body refines the slow one under a stated precondition, and the slow one still exists |

Milestones 1-4 serve both tracks; 5-6 are capability; 7-10 are performance. Milestone 4 is now a
**prerequisite** of the performance track: without value-carrying breaks in the shared suite there is
nothing to measure a fast body against, since the pure-EYG-body rule has been removed.

## Done (milestone 1) - the contract is data

- **The contract is data.** `spec/builtins.json` records every declared builtin: name, arity,
  totality, and the declared type in a JSON grammar that mirrors
  `packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam`. Names the runtime needs but a
  program cannot name (`fixed`) and names the JavaScript backend injects for the effect runtime
  (`bind`, `handle`) are listed separately.
- **The tables are checked against it.**
  `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam` compares the contract with
  the checker's declared builtins and the definitions the backend emits;
  `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam` compares it with the runtime's
  table and each implementation's arity constructor.
- **`never` parity.** The backend had no clause for `never`, so a compiled program broke with
  `UndefinedBuiltin` where the interpreter broke with `IncorrectTerm`. It now emits a clause, and
  both sides are pinned.

Example, **run** (2026-12-05, from the repository root):

```
$ eyg eval -c '!int_parse("42")'   -> Ok(42)
$ eyg eval -c '!base64_encode("hi")' -> error: builtin undefined: !base64_encode
```

The second line is milestone 1 doing its job: the capability names the author commented out in
`contextual.gleam:612-632` are not in the contract, so they are not in the runtime, and the failure
names the contract as the source of truth.

**What milestone 1 does not do.** It removes drift between tables. It does not put an evidence tier
on anything. The parity tests are the second half of the "trust-me" rung in
`notes/ffi-research.md` §11: they detect a disagreement between three copies of the truth, they do
not establish that a fast body computes the same thing as a slow one.

## Milestone 2 - generate, do not just compare

Right now the contract is a second copy of the truth that a test proves is not stale. The next step
is to make it the only copy: the CLI reads `spec/builtins.json` at the point where it already builds
the inference context, `contextual.builtins()` becomes a parameter rather than a literal, and a test
asserts every declared name has a backend clause (the clause text itself cannot be data).

Example, **run** - the anchor the change attaches to, `packages/gleam_cli/src/eyg/cli/check.gleam:35`:

```
infer.pure() |> infer.with_effects(interface.types(computer.effects()))
```

Example, **pseudo** - the same call, one argument richer:

```
|> infer.with_effects(interface.types(computer.effects()))
|> infer.with_builtins(grant(names, contract_cid))
```

Cost: one decoder and one signature change. No IR change, so no CID change. Axis: substrate - it is
the table both later tracks read.

## Milestone 3 - totality as a check, not a comment

`spec/README.md` says a program without `fix` terminates. The contract already carries `total` per
entry, with `fix` the only false value. A checker pass can walk a program's builtins and report "this
program may not terminate" instead of leaving it as prose.

Example, **run** - the only non-total entry today:

```
$ eyg check -c '!fix((x) -> { x })'   -> (0) -> 2   (exit 0)
```

The type is inferred and the checker says nothing about termination, even though `spec/builtins.json`
marks `fix` as the one entry with `"total": false`.

Example, **pseudo** - what the report should look like:

```
warning: !fix is not declared total; this program may not terminate
```

`binary_fold` and `list_fold` are total only if their reducer is, which is a property of the program,
not the entry - so the flag is per entry and the reasoning is per call site. This is the precondition
machinery in miniature: it is the first place the checker has to say something about a call site
rather than a name.

## Milestone 4 - make the shared suite able to express a break with a value

`spec/evaluation/builtins_suite.json` is the cross-runtime conformance test, but its `break`
expectation is a flat dictionary of strings
(`packages/gleam_compiler/test/eyg/compile/spec_test.gleam` `Fixture.final`, and the interpreter's
`expectation_decoder` knows only `UndefinedVariable`, `UndefinedBuiltin` and `NotImplemented`).
Breaks that carry a value - `IncorrectTerm(expected, got)`, `UnhandledEffect(label, value)`,
`NoMatch(term)` - cannot be pinned in a shared fixture.

Example, **run** - a break that carries a value today and cannot be shared:

```
$ eyg eval -c '!never({})'   -> error: unexpected term, expected: Never got: {}   (exit 1)
```

`check` catches the same program earlier, on types (`type mismatch given: Never expected: {}`). The
break the interpreter raises carries the terms; the fixture format has nowhere to put them.

Example, **pseudo** - the fixture entry that would express it:

```
{"expr": "!never({})", "result": "break", "break": {"kind": "IncorrectTerm", "expected": "Never"}}
```

Fixing the format is not cosmetic: a moved builtin (milestone 5) and a swapped implementation
(milestone 8) both break in a way that carries a value, and today that break can only be asserted
inside one package. Axis: both, and it is the prerequisite for 5 and 8 being *checked* rather than
*claimed*.

# Track A - capability: name the grant

ADR-003 is the design. Track A has two milestones because the grant is two things: which labels may
be performed, and which primitives may be called.

## Milestone 5 - move the remaining capability-shaped builtins out

The names the author parked as comments (`debug`, `eval`, `serialize`, `capture`, `to_javascript`,
`encode_uri`, `base64_encode`) belong in `@standard` or in the effect row. Effects already carry
everything an FFI needs: a declared name in the IR, a typed lift/lower pair
(`packages/touch_grass/src/touch_grass/interface.gleam:11-18`), a static row check, narrowing with
`interface.take`, and policy gating in the overlay.

The blocker named in the earlier draft of this plan - "the handler takes a continuation, which is the
wrong shape for `!int_add`" - is not a blocker. Purity in EYG is a property of who handles the
operation: the host is the outermost handler
(`packages/loam/src/loam/execute.gleam:75-84`), and `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263`
is what happens when there is no handler at all.

Example, **run** - the mechanism already works for labels:

```
$ eyg check -c 'perform StandardOut("x")'  -> {}                      exit 0
$ eyg check -c 'perform Log("x")'          -> error: missing row 'Log'  exit 1
```

Example, **pseudo** - the same strength for primitives, once the grant exists:

```
$ eyg check -c '!int_add(1, 2)' --grant sandbox   -> error: missing builtin 'int_add'  exit 1
```

Ordering is decided by the row, not by purity: start with the builtins whose failure is already an
effect-shaped break, leave the arithmetic in place until milestone 8 exists.

## Milestone 6 - state the re-entrancy rule in the contract entry

Four entries already call back into the machine: `fix`
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:24-27`), `fixed` (`:33-42`),
`list_fold` (`:293-310`), `binary_fold` (`:362-379`). Each resumes with whatever effect row happens
to be in scope. Nobody wrote that down.

Add a per-entry field: `kind: pure | reentrant | effect-shaped` and `callbacks: none | labels(...)`.
An ungranted label crossing the boundary is an error, not a silent fall-through - the WasmFX
`barrier` instruction is the precedent, and Haskell's `safe`/`unsafe` FFI split is the same rule
without a type.

Example, **pseudo** - the entry for the fold that re-enters:

```
{"name": "list_fold", "kind": "reentrant", "callbacks": "labels(StandardOut)"}
```

then a program whose folded function performs `Fetch` fails at check time rather than at run time
with `UnhandledEffect`.

Example, **run** - the failure mode the field is meant to prevent, today:

```
$ eyg check -c 'perform Log("x")'   -> error: missing row 'Log'   exit 1
```

That is a row error caught statically. A re-entered builtin gets the same treatment once the field
exists; today it does not.

# Track B - performance: a fast body is a build-time table, never a document change

ADR-004 is the design. Its five decisions - key, storage, precedence, tier, precondition - are each
a milestone below.

## Milestone 7 - the manifest keyed by `(key, backend)`

A performance implementation is recorded outside the IR as a table. Lean's `csimp` state is an
`SMap Name Entry` keyed by `fromDeclName` and applies only to code compiled after it; Idris's
`%foreign_impl` is per backend. The shape is not invented here.

Example, **run** - why the key cannot be a CID for builtins:

```
$ eyg eval -c '!int_add(2, 3)'   -> 5
```

`Builtin(identifier: String)` carries a label and nothing else, and `packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`
hashes the term block, so there is no CID to key on. Two key kinds, as ADR-004 states: a published
definition is keyed by its CID, a builtin by `(contract CID, name)`.

Example, **pseudo** - an entry:

```
{"key": ["builtins.json", "int_multiply"], "backend": "javascript",
 "body": "guarded_multiply", "precondition": "abs(result) <= 2^53 - 1",
 "tier": "checked", "reference": "eyg/standard/int_multiply"}
```

Why not a `Foreign` IR node: an IR rewrite changes the CID of every program that uses it, and
`formal/lean/Theorems.lean` would have to mirror a node whose asserted equivalence no theorem
establishes. GHC states the cost plainly: "GHC makes absolutely no attempt to verify that the LHS
and RHS of a rule have the same meaning."

## Milestone 8 - refinement under a precondition, not equality

Alive2 checks refinement: for every input state the target shows a subset of the source's
behaviours; refinement may remove non-determinism but not add it. EYG's precondition in the case
that matters is decidable, and the predicate already exists as a Gleam `@external`
(`packages/gleam_ir/src/eyg/ir/integer.gleam:14`).

Example, **run** - the divergence that makes this milestone non-theoretical:

```
$ eyg eval -c '!int_multiply(4503599627370496, 2)'
error: integer out of range   (exit 1)
$ eyg compile -c 'let x = !int_multiply(4503599627370496, 2) perform StandardOut(!int_to_string(x))'
let int_multiply = (x) => (y) => x * y;
```

The interpreter guards (`builtin.gleam:91-99`); the emitted JavaScript does not. The fast path is
already shipped, unattested.

Example, **pseudo** - the entry that makes it honest: guard emitted when the precondition is not
discharged, guard omitted when the checker proves it. The thing the fast body is measured against is
the pinned cases in `spec/evaluation/`, not a second body written in EYG.

## Milestone 9 - ACL2-style safe mode: run the two implementations and diff

ACL2 keeps a logic body and an exec body and makes their equality a guard obligation; in safe mode
it evaluates both and checks they agree. EYG has no pair of bodies - it has one definition and a
possible host fast path - so the differential is between the interpreter and the backend, run on the
same pinned cases. A differential mode behind a debug flag gives the same observability without paying
for it on every run.

Example, **pseudo** - the invocation and its report:

```
$ eyg run --differential -c '!int_multiply(4503599627370496, 2)'
reference: break Unrepresentable("int_multiply", ...)
host:      9007199254740992
mismatch: 1 case; tier stays "checked"
```

Rung reached: `checked`, but bounded - like Alive2, a differential test only covers the inputs it
runs. Say so in the record; do not call it a proof.

## Milestone 10 - every replaceable definition has its behaviour pinned

The old rule - every replaceable definition keeps a pure EYG body - is **removed**. It asked for a
second implementation of every builtin, and EYG's meaning is not stored in implementations: it is
stored in the contract and the conformance suite. Erlang's NIF rule ("Each NIF must have an
implementation in Erlang to be invoked if the function is called before the NIF library is
successfully loaded", [erl_nif](https://www.erlang.org/doc/man/erl_nif.html)) is the precedent being
departed from, not adopted.

The new rule: a definition may appear in the manifest only if its observable behaviour is recorded in
`spec/evaluation/` as cases the fast body must also pass, and the entry states the precondition under
which the substitution is legal.

Example, **run** - how much is pinned today, and how little of it is the interesting part:

```
$ grep -c '"break"' spec/evaluation/builtins_suite.json   -> 2
```

70 builtin cases, 68 with an expected value, 2 with an expected break - and only
`UndefinedBuiltin` and `UndefinedVariable` can be expressed. The out-of-range break that the range
guard produces is exactly the case that cannot be pinned, which is why milestone 4 is now a
prerequisite rather than a convenience.

Example, **pseudo** - a manifest entry under the new rule:

```
{"key": ["builtins.json", "int_multiply"], "backend": "javascript",
 "precondition": "abs(result) <= 2^53 - 1", "tier": "attested",
 "cases": ["int_multiply in range", "int_multiply out of range"]}
```

Example, **pseudo** - the case that the suite cannot express today, and must, for the rule to bite:

```
{"name": "int_multiply out of range", "code": "!int_multiply(4503599627370496, 2)",
 "break": {"label": "Unrepresentable", "value": null}}
```

## What each milestone must not break

| milestone | axis | CID stability | parity | effect surface | implementation swappable | evidence tier it reaches | example |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 - contract as data | substrate | untouched | improved by test | unchanged | no | trust-me + drift tests | `!base64_encode` is undefined because it is not in the contract |
| 2 - generate the tables | substrate | untouched | derived, so it cannot drift | unchanged | no | trust-me + drift tests | `infer.with_effects(...)` gains a builtin argument |
| 3 - totality as a check | perf (precondition machinery) | untouched | unchanged | unchanged | no | none yet - it checks a program, not a body | `!fix` warned as non-total |
| 4 - value-carrying breaks in the suite | both | fixture format only, not the IR | improved | unchanged | no | makes `checked` expressible | `!never({})` break pinned in a shared fixture |
| 5 - capability builtins out of the core | capability | untouched if effects are used | must be re-established per moved name | extended only by a new `computer.Effect` constructor | yes - `interface.take` and nested `handle` | n/a: capability is not an equivalence claim | `perform Log("x")` fails statically |
| 6 - re-entrancy field | capability | untouched | unchanged | unchanged labels, now declared per entry | yes, and now safely | `checked` for the callback rule | `list_fold` declares `callbacks: labels(StandardOut)` |
| 7 - build-time manifest | performance | untouched - this is the whole point | must be proven per backend | unchanged by construction | yes, per backend | `attested`, with the record next to the CID | key is `(contract CID, name)`, not a definition CID |
| 8 - refinement + guard | performance | untouched | unchanged where the guard fails | unchanged | yes, guard-dependent | `checked` under a discharged guard | emitted JS gets `Number.isSafeInteger` |
| 9 - differential safe mode | performance | untouched | measured, not asserted | unchanged | yes | `checked`, bounded by the inputs run | interpreter and backend run the same case, the diff is reported |
| 10 - behaviour pinned in the suite | performance | untouched | measured against pinned cases | unchanged | yes, per backend | the invariant all other tiers presuppose | 70 builtin cases, only 2 breaks expressible |

## Deliberately still open

Tracked in `notes/ffi-backlog.md`; they stay open until a specific thing is decided:

- **The scope of the runtime's Gleam `@external` bindings**
  (`packages/loam/src/loam/system.gleam:416`): inside the contract, or below the language. Blocked
  on deciding whether the contract describes the language or the platform (backlog item 6).
- **The callback rule for `!list_fold`**: which row a re-entered function may use. Blocked on the
  re-entrancy field from milestone 6 (backlog item 3).
- **Which evidence tier EYG commits to per entry.** The tiers exist; the honest current answer for
  every entry is "attested". See `docs/world/proposed/release-attestation.md` for the record shape.
- **Envelope or hub metadata** for the manifest. `docs/world/proposed/ir-outbox.md` carries both
  sides of the argument (backlog item 8).
- **Arity.** `Arity1..Arity4` is a marshalling detail, but removing it touches `!list_fold`'s
  `Partial` re-entry, so it is entangled with milestone 6 rather than independent of it.
- **Whether a representation change can ever be admitted without a precondition.** Under refinement,
  no. Blocked on `notes/integer-precision-on-javascript.md`.
