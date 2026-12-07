---
name: ffi-backlog
description: Backlog of follow-up work after ADR-002-ffi-two-axes: the gaps the two-axis decision exposed, ordered by value, with the status of each as of 2026-12-07, the evidence that closed the finished ones, and the briefs for the ones only the owner can decide. Task state, not world-model claims.
date: 2026-12-07
---

# Follow-up backlog from the two-axis FFI decision

`docs/world/decisions/ADR-002-ffi-two-axes.md` is the decision. `notes/ffi-plan.md` is the
milestone sequence for the two tracks. This note is the *rest*: what the decision left unmeasured,
undefined or unratified, and the order to attack it.

Each item carries a status and the evidence that closes it. Nothing here is a claim about the code
in `docs/world/`; where an item would make a claim false, that claim's `verify` and `sources` must
change in the same commit.

Status vocabulary:

- **DONE** - shipped, with named tests or a command that proves it.
- **READY** - no external dependency, can start now.
- **BLOCKED** - waiting on a named predecessor item.
- **DECIDE** - needs a human/policy decision before any code is written; a brief exists, the answer
  does not.
- **MEASURE** - needs a number that does not exist yet.

On 2026-12-05 the owner authorised items 1-9. Items 10 and 11 are not authorised; they stay on the
list so the reasoning is not lost, but nobody is scheduled to do them. Authorisation changes what may
be started, not what is true.

## The table

| item | status | cost | predecessor | done when |
| --- | --- | --- | --- | --- |
| 1 - benchmark baseline | DONE (2026-12-07) | small, reuses existing suite shapes | none | a harness prints per-builtin interpreter and JS times; `notes/ffi-benchmark-baseline.md` holds the numbers and their bound |
| 2 - value-carrying breaks in the suite | DONE (2026-12-06) | small; a fixture format and one case per break shape | none | a fixture can assert a break that carries a value, and it runs in both runtimes |
| 3 - enumerate the re-entrancy surface | DONE (2026-12-06) | small; a grep plus tests | none | the reentrant set is named in tests, and the row a callback sees is pinned |
| 4 - one representation change with a discharged guard | READY (was BLOCKED 2, 1) | medium; one builtin, one discharge rule, two suite cases | 1, 2 - both done | a guard is emitted where the precondition holds and *omitted* where the checker proves it, with a case for both paths |
| 5 - ratify attestation at the hub | DECIDE | no code, one decision page | 4 is not needed; it gates the tier | a decision page states who produces the record, what it may claim, and what a consumer may infer |
| 6 - contract: language or platform | DECIDE | no code, one sentence with consequences | none | one sentence, and the contract's `internal` / `backend_helpers` sections reflecting it |
| 7 - the manifest invariant | DONE (2026-12-07) | one claim page and its verify command | none | a claim with a verify command that fails if a rewrite appears inside the IR |
| 8 - envelope or node | DECIDE (precedence decided by ADR-005) | no code | none | a decision page closes the node idea or names the container |
| 9 - two hygiene fixes | DONE (2026-12-07) | minutes | none | each bullet below is gone |
| 10 - arity removal | BLOCKED (3) | medium | 3 - done, so it is unblocked in principle, still unauthorised | after the callback rule is *narrowed*, a change that keeps every arity 1..4 call site behaving identically |
| 11 - differential mode in CI | BLOCKED (1, 4) | medium | 1 done, 4 not | a CI lane that runs the runtime's implementation and the fast body over the suite corpus and diffs, with the bound stated in the record it produces |

Ordering, now that five of the nine are closed: **4 is the next thing to build**; 5, 6 and 8 are
waiting on the owner's answer, not on code.

## 1. Benchmark baseline for the performance axis — DONE

**Gap.** The performance axis promises "the same thing faster" and nothing in the repository
measured anything. `spike/` measured what an IR backend costs; nothing measured builtins,
interpreter vs JS backend, or host body vs EYG body.

**Why it mattered.** Every later performance milestone is unjustifiable without it. It also tells you
which builtin is worth optimising at all - the answer may be "none".

**Closed.** `packages/gleam_cli/bin/bench.mjs` runs one program through the reference interpreter and
through the emitted JavaScript, subtracts each side's own startup, and prints the median of N reps
with a same-result column. Run: `gleam build` in `packages/gleam_cli`, then
`node packages/gleam_cli/bin/bench.mjs --reps 11 --n 2000`. The numbers, the machine, the date and
what the measurement does not cover are in `notes/ffi-benchmark-baseline.md`.

**One correction to the item as written.** The "done when" line named `!string_concat` and
`!binary_slice`. Neither is declared: `spec/builtins.json` declares 29 names and those two are not
among them. The nearest declared names are `!string_append` and `!binary_concat`, and those are what
the harness measures. The error was in this note, not in the code.

**What it did not do.** It did not make a differential CI lane (item 11), and it did not measure a
fast body against a slow one, because there is only one body per builtin today.

## 2. Make the shared suite express a value-carrying break — DONE

**Gap.** `spec/evaluation/builtins_suite.json`'s `break` expectation was a flat dictionary of
strings. Breaks that carry a value - `IncorrectTerm(expected, got)`, `Unrepresentable(builtin, args)`,
`UnhandledEffect(label, value)` - could not be pinned cross-runtime, so they were asserted per
package instead.

**Closed.** A break now carries its payload in the same value grammar as a result. The decoders are
`packages/gleam_interpreter/test/eyg/interpreter_test.gleam:118-130`
(`unrepresentable_decoder`, `incorrect_term_decoder`, inside `expectation_decoder`) and
`packages/gleam_compiler/test/eyg/compile/spec_test.gleam:97-160` (`break_decoder`, which rebuilds the
payload as JSON so the emitted side can be compared structurally).

The proof is in the fixtures, not in the prose. `spec/evaluation/builtins_suite.json` contains 73
cases, 5 of which assert a break, and three of those assert a payload:

```
int_add past the safe integer range breaks with the operands
  {"Unrepresentable":{"builtin":"int_add","args":[{"integer":9007199254740991},{"integer":1}]}}
int_multiply past the safe integer range breaks with the operands
  {"Unrepresentable":{"builtin":"int_multiply","args":[{"integer":4503599627370496},{"integer":2}]}}
never applied to a record breaks with the term it was given
  {"IncorrectTerm":{"expected":"Never","got":{"record":{}}}}
```

Both runtimes run the same file: the interpreter prints "Reference runtime: 116 fixtures from
spec/evaluation/", the compiler prints "Spec: 138/138 fixtures passed across 5 suites" (the four
evaluation suites plus `spec/ir_suite.json`). 116 fixtures total, 11 asserting a break.

**Closed 2026-12-07.** `UnhandledEffect(label, value)` now has fixtures. The emitted runtime had no
way to name it: the backend's handler was a function, so a label the host did not name was a
JavaScript TypeError, while the reference machine raised a named break. `js.gleam` now emits the
handler as a map and looks the label up, and a label with no entry throws
`{eygBreak: {UnhandledEffect: {label, value}}}`. Two fixtures in `spec/evaluation/effects_suite.json`
run in both runtimes: `perform Foo(1)` with no handler, and `perform Config({a: 1})` where the
payload is a record rather than a number - the payload is what the assertion is about, so a label
alone would not pin it.

## 3. Enumerate the re-entrancy surface — DONE

**Gap.** `!list_fold` re-enters the interpreter with a `Partial` value
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:296-314`) and resumes with whatever
effect row is in scope. `binary_fold`, `fix` and `fixed` do the same thing. Nobody wrote down which
labels may cross the boundary, so milestone 6's `callbacks: none | labels(...)` field would have been
a design invented in the abstract.

**Closed.** The set is named and pinned by tests, and the contract states it as data:

- `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:181`
  `declared_kinds_match_the_runtime_test` asserts the reentrant entries are exactly
  `binary_fold, fix, fixed, list_fold` (`:202`), and asserts that set equals the set read off the
  runtime's own implementations (`runtime_reentrant_names`, `:144`).
- `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:208`
  `pure_entries_declare_no_callbacks_test` - a pure entry takes no function argument, so it has no
  callbacks to declare.
- `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam:319`
  `reentrant_entries_are_the_ones_needing_the_effect_runtime_test` asserts the same set on the
  compiler side: the entries declared reentrant are exactly the ones whose emitted code needs the
  effect runtime.
- The row a callback sees is pinned by the fixture "effects are used correctly in builtin" in
  `spec/evaluation/builtins_suite.json`, which performs an effect inside a folded function.

**What is not closed.** Every reentrant entry declares `"callbacks": "all"` - the row in scope at the
call site, which is today's behaviour stated out loud. The field exists; the narrowing does not.
Milestone 6 is therefore half done: the contract can *describe* the rule, the checker does not yet
*enforce* it. That is the remaining work, and it is what item 10 depends on.

## 4. One representation change with a discharged guard — READY

**Gap.** `!int_add` on a host integer is refinement-under-precondition
(`notes/integer-precision-on-javascript.md`, `eyg/ir/integer.gleam`'s `is_safe`). The guard is
emitted unconditionally, so nothing ever proves a call site is inside the range.

**The state, corrected.** The old example in `notes/ffi-plan.md` milestone 8, "the interpreter guards,
the emitted JavaScript does not", is no longer true. On HEAD 588591a:

```
$ eyg compile -c '!int_multiply(4503599627370496, 2)'
let int_multiply = (x) => (y) => {
  const result = x * y;
  if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: "int_multiply", args: [x, y]}}};
  return result;
};
```

Both sides now break the same way, and the shared suite pins it (item 2). So the fast path exists, it
refines rather than contradicts, and it is `attested` - not `checked`, because no test compares a
guarded body against an unguarded one.

**What remains, and what it costs.** Medium: one discharge rule in `gleam_analysis`, one conditional in
`packages/gleam_compiler/src/eyg/compiler/js.gleam`, two fixture cases (guard present, guard omitted).
The measurement that justifies it is item 1: a 2000-call fold costs about 40 ms more in the reference
interpreter than in the emitted JavaScript, so dropping a guard at a call site the checker can prove
safe is worth something - how much, this harness can answer per builtin once a second body exists.

**Done when.** A guarded fast body exists, the guard is *omitted* where the checker discharges the
precondition, the reference implementation runs where it is not, and a suite case pins both paths.

## 5. Ratify the attestation question at the hub — DECIDE

**Gap.** `docs/world/proposed/release-attestation.md` and
`docs/world/proposed/capability-records.md` are proposals, not decisions. The hub runs the gate and
throws the answer away; the stored row is `cid`, `source`, `inserted_at`.

**Why it is the highest-leverage item.** It determines whether "attested" ever means anything, and
whether a consumer can trust a published module without re-running the analysis.

**Blocks.** The per-entry evidence tier in milestone 7, and anything that claims more than `checked`.

**Brief.** `notes/ffi-decision-hub-attestation.md` - four options (columns on `modules`, an `Attest`
ledger event, an on-demand verify endpoint, nothing), the consequence of each, and a recommendation
with the two things the record must state: who is the authority, and what the record may claim.

**Done when.** A decision page states who produces the record, what it may claim (type agreement,
bounded check, proof), and what a consumer may infer from it.

## 6. Decide whether the contract describes the language or the platform — DECIDE

**Gap.** Do the runtime's Gleam `@external` bindings
(`packages/loam/src/loam/system.gleam:416`, `packages/pal/src/pal/system.gleam`, and the five in
`packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam`) sit inside the contract or below the
language? There are 39 of them in the runtime packages, and none of them is declared anywhere.

**Would add value.** Milestone 2 (generate the tables from `spec/builtins.json`) has an undefined
boundary until this is answered, and the untyped FFI below EYG is currently unregulated.

**Brief.** `notes/ffi-decision-contract-boundary.md` - the contract as language, the contract as
platform, or two documents in the declaration shape already built for `--ffi`, with the consequence
of each.

**Done when.** One sentence, plus the contract's `internal` / `backend_helpers` sections reflecting it.

## 7. State the manifest's non-semantics as an invariant — DONE

**Gap.** The implementation manifest is deliberately outside the IR, and therefore outside the Lean
mirror. Nothing in `docs/world/` said so. A future contributor could encode it in the document and
break CID stability without breaking a rule.

**Closed.** `docs/world/invariants.md` carries `invariant.manifest-outside-the-term`:

> The performance manifest is not part of the document. A fast body may replace a definition only
> through a record held beside the module's CID; no rewrite, substitution or foreign call may
> appear in the IR term, because the term is the address.

The verify command, which exits 0 on HEAD 588591a:

```
grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && ! grep -qE
'(Rewrite|Substitution|Manifest|Foreign|Guard)\(' packages/gleam_ir/src/eyg/ir/tree.gleam
```

It checks two things at once: the builtin node still carries only a label, and no rewrite-shaped
constructor has been added to `Expression`.

**Honest limit of the claim.** The invariant says the term contains no rewrite. It cannot say the
manifest exists - today the manifest is string literals in `js.gleam`, not a record beside a CID. The
invariant is a fence on the IR, and it is real because the grant mechanism it would attach to
(`cli.ffi-declaration`) does exist. Item 8 decides where the manifest itself lives.

## 8. Decide the `ir-outbox` question: envelope or node — DECIDE

**Gap.** `docs/world/proposed/ir-outbox.md` carries the counter-argument (a grant belongs to the host;
the policy value is the run's data; `match_rules` lets a program narrow the platform) and the
envelope alternative. Neither is decided.

**Half done, twice.** The precedence question is answered by
`docs/world/decisions/ADR-005-grant-precedence.md` (host grant outer, declaration may only narrow).
ADR-004 decision 2 says the manifest lives in the CAR envelope. What is left is whether that is
actually possible: the repository implements CARv1, whose header is exactly `version` and `roots`, so
"put it in the header" is a format change, not a free field.

**Brief.** `notes/ffi-decision-manifest-container.md` - hub record, envelope, IR node, or CLI flag,
with the cost of each.

**Done when.** A decision page closes the node idea in favour of a named container.

## 9. Two hygiene fixes — DONE

- **Fixed 2026-12-05.** `docs/world/proposed/ffi-layer.md` listed the purity question under "Open
  questions (still open)" although ADR-002 answers it. The page now marks it answered and points at
  the successor.
- **Fixed 2026-12-07.** `guides/builtins_reference.md` stated the refinement rule normatively while
  the discharge half of it was still a future milestone. The sentence now says what is true today -
  the emitted body carries the guard the reference runtime carries, and there is no entry saying a
  guard was discharged - and names the tests that pin it.

## 10. Arity removal — BLOCKED (3)

**Gap.** `Arity1..Arity4` is a marshalling artefact over curried chains. Removing it touches
`list_fold`'s `Partial` re-entry, so it is entangled with item 3 rather than independent.

**Status.** Item 3 is done, so the entanglement is understood: the reentrant set is pinned and the
contract declares `kind` and `callbacks`. What is *not* done is the narrowing - every reentrant entry
declares `callbacks: "all"`. Until the checker enforces a narrower row, removing the arity wrappers
changes how a callback is resumed without any rule saying whether that is allowed. Still unauthorised.

**Done when.** After the callback rule is narrowed and pinned, a change that keeps every arity 1..4
call site behaving identically, pinned by the suite from item 2.

## 11. Differential mode as a CI job, not only a debug flag — BLOCKED (1, 4)

**Gap.** ACL2's safe mode runs both bodies and checks equality. The plan puts EYG's version behind a
debug flag, which means it runs when someone thinks there is a bug - which is when it is least useful.

**Status.** Item 1 is done, item 4 is not. There is no second body to differential against: each
builtin has one implementation per runtime. The harness in `packages/gleam_cli/bin/bench.mjs` already
runs the same IR through both runtimes and compares the printed result; making that a CI lane is a
small port of the same idea, and it is what item 4 would make meaningful.

**Done when.** A CI lane that runs the runtime's implementation and the fast body over the suite
corpus and diffs, with the boundedness of the check stated in the record it produces.

## How to judge the next proposal

Before any of the above turns into a syntax or semantics change, run it through
`notes/judging-a-language-change.md`: does it change an existing CID, is the guarantee decidable at
check time, does it need a new `Effect` constructor, can the Lean mirror mirror it, what evidence
tier does it claim, and is it reversible.

## Ordering

What is left, in order:

1. **4** - the discharge rule. Everything else in the performance track either needs it or is
   waiting on a decision.
2. **5, 6, 8** - the owner's answers. They cost no code and gate everything that claims more than
   "attested".
3. **11** - differential in CI, once there is a fast body to compare with.
4. **10** - arity, once the callback rule is narrowed. Not authorised.
