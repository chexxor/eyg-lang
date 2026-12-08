---
name: ffi-backlog
description: Backlog of follow-up work after ADR-002-ffi-two-axes: the gaps the two-axis decision exposed, ordered by value, with the status of each as of 2026-12-07, the evidence that closed the finished ones, and the self-contained presentations for the ones only the owner can decide. Task state, not world-model claims.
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
- **DECIDE** - needs a human/policy decision before any code is written; a presentation exists, the
  answer does not.
- **MEASURE** - needs a number that does not exist yet.

On 2026-12-05 the owner authorised items 1-9. Items 10 and 11 are not authorised; they stay on the
list so the reasoning is not lost, but nobody is scheduled to do them. Item 12 was added on 2026-12-07
for the same reason: it names a sharp edge the runtime has today, and it is not authorised either.
Items 14 and 15 were authorised and landed on 2026-12-07: 14's bound half is shipped, 15 is decided in
`docs/world/decisions/ADR-006-host-binding-audit.md`. Authorisation changes what may be started, not
what is true.

For the three decisions (5, 6, 8) and the one proposal the owner has not authorised (10) there is a
self-contained presentation in `notes/ffi-presentation-*.md`. Each names the options, quotes the
evidence inline, states the consequence of each, and recommends. A presentation is not a decision.

## The table

| item | status | cost | predecessor | done when |
| --- | --- | --- | --- | --- |
| 1 - benchmark baseline | DONE (2026-12-07) | small, reuses existing suite shapes | none | a harness prints per-builtin interpreter and JS times; `notes/ffi-benchmark-baseline.md` holds the numbers and their bound |
| 2 - value-carrying breaks in the suite | DONE (2026-12-06) | small; a fixture format and one case per break shape | none | a fixture can assert a break that carries a value, and it runs in both runtimes |
| 3 - enumerate the re-entrancy surface | DONE (2026-12-06) | small; a grep plus tests | none | the reentrant set is named in tests, and the row a callback sees is pinned |
| 4 - one representation change with a discharged guard | DONE (2026-12-07) | medium; one builtin, one discharge rule, four suite cases | 1, 2 - both done | a guard is emitted where the precondition is not provable and *omitted* where the checker proves it, with a case for both paths |
| 5 - ratify attestation at the hub | DECIDE | no code, one decision page | 4 is not needed; it gates the tier | a decision page states who produces the record, what it may claim, and what a consumer may infer |
| 6 - contract: language or platform | DECIDE | no code, one sentence with consequences | none | one sentence, and the contract's `internal` / `backend_helpers` sections reflecting it |
| 7 - the manifest invariant | DONE (2026-12-07) | one claim page and its verify command | none | a claim with a verify command that fails if a rewrite appears inside the IR |
| 8 - envelope or node | DECIDE (precedence decided by ADR-005) | no code | none | a decision page closes the node idea or names the container |
| 9 - two hygiene fixes | DONE (2026-12-07) | minutes | none | each bullet below is gone |
| 10 - arity removal | BLOCKED (3) | medium | 3 - done, so it is unblocked in principle, still unauthorised | after the callback rule is *narrowed*, a change that keeps every arity 1..4 call site behaving identically |
| 11 - differential mode in CI | READY (was BLOCKED 1, 4; both are done) | medium | 1, 4 | a CI lane that runs the runtime's implementation and the fast body over the suite corpus and diffs, with the bound stated in the record it produces |
| 12 - term depth bounded or measured | NEW, unauthorised | medium; measure first, then bound or rewrite the walk | none | the deepest term the suite guarantees runs in both runtimes, and the depth where a host fails is written down with the command that fails |
| 13 - IR provenance: the document knows its source | NEW, unauthorised | small for the local tool (D), medium for a record beside the CID (B), medium for hub endpoints (C) | 8 - the container decision | a run can name the source line of the node it is stopped at, and two modules from one source can be compared node by node |
| 14 - bound the declared arity | **bound: DONE (2026-12-07)**; wrapper removal: BLOCKED (6), unauthorised | small: one constant in the decoder and a fixture per arity; the removal is medium | 3 - done; the removal needs 6's callback narrowing | arity 5, 0 and -1 are refused before the run, each named with its arity and the limit; 1..4 are pinned by fixtures |
| 15 - host bindings the machine does not have | **DECIDED (2026-12-07), implementation partial** | decided: no code. built: the audit reports every miss and names where it looked | 6 - still undecided; it decides where the audit lives, not whether it runs | a decision page states what a consumer may assume, and the CLI's missing-binding message matches it - it does for `--ffi` declarations; the CID side is not built |

Ordering, now that seven of the fifteen are closed: **4 is done**, so 11 is the next thing to build, and
5, 6 and 8 are waiting on the owner's answer, not on code. 10, 12 and 13 are on the list but unauthorised;
14's bound and 15's decision are closed, and 14's wrapper removal is waiting on 6.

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

The proof is in the fixtures, not in the prose. `spec/evaluation/builtins_suite.json` contains 77
cases, 7 of which assert a break, and five of those assert a payload:

```
int_add past the safe integer range breaks with the operands
  {"Unrepresentable":{"builtin":"int_add","args":[{"integer":9007199254740991},{"integer":1}]}}
int_multiply past the safe integer range breaks with the operands
  {"Unrepresentable":{"builtin":"int_multiply","args":[{"integer":4503599627370496},{"integer":2}]}}
never applied to a record breaks with the term it was given
  {"IncorrectTerm":{"expected":"Never","got":{"record":{}}}}
```

Both runtimes run the same file: the interpreter prints "Reference runtime: 120 fixtures from
spec/evaluation/", the compiler prints "Spec: 142/142 fixtures passed across 5 suites" (the four
evaluation suites plus `spec/ir_suite.json`). 120 fixtures total, 13 asserting a break, 7 of them
carrying a payload.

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
- `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam:359`
  `reentrant_entries_are_the_ones_needing_the_effect_runtime_test` asserts the same set on the
  compiler side: the entries declared reentrant are exactly the ones whose emitted code needs the
  effect runtime.
- The row a callback sees is pinned by the fixture "effects are used correctly in builtin" in
  `spec/evaluation/builtins_suite.json`, which performs an effect inside a folded function.

**What is not closed.** Every reentrant entry declares `"callbacks": "all"` - the row in scope at the
call site, which is today's behaviour stated out loud. The field exists; the narrowing does not.
Milestone 6 is therefore half done: the contract can *describe* the rule, the checker does not yet
*enforce* it. That is the remaining work, and it is what item 10 depends on.

## 4. One representation change with a discharged guard — DONE

**Gap.** `!int_add` on a host integer is refinement-under-precondition
(`notes/integer-precision-on-javascript.md`, `eyg/ir/integer.gleam`'s `is_safe`). The guard was
emitted unconditionally, so nothing ever proved a call site was inside the range.

**The state, corrected.** The old example in `notes/ffi-plan.md` milestone 8, "the interpreter guards,
the emitted JavaScript does not", was already no longer true before this item. On HEAD 588591a:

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

**Closed.** The rule is `packages/gleam_analysis/src/eyg/analysis/precondition.gleam`: a call site is
discharged when it is fully applied and both arguments are integer literals whose operator result the
target represents exactly. `packages/gleam_compiler/src/eyg/compiler/js.gleam` asks the checker at each
call site and emits the operator instead of the guarded function:

```
$ eyg compile -c '!int_multiply(6, 7)'
(6 * 7)
```

Four fixtures in `spec/evaluation/builtins_suite.json` assert the emitted text as well as the value - a
new `emitted` field, read by `check_shape` in
`packages/gleam_compiler/test/eyg/compile/spec_test.gleam` and ignored by the reference runtime. One of
them puts a discharged call next to a guarded call in the same program, so the two paths are pinned side
by side rather than in two programs. Nine cases in
`packages/gleam_analysis/test/eyg/analysis/precondition_test.gleam` pin the rule itself, including the
boundary: 2^53 - 1 discharged, 2^53 not.

**Two decisions made while building it.** The discharge is per call site, not per term: the guarded
definition is emitted only while at least one call still needs it, and a builtin used as a value is
never discharged. The discharge does not touch the IR term, so a discharged call has the same CID as a
guarded one - the rule lives in the checker, beside the document, exactly as `invariant.manifest-outside-the-term`
requires.

**The pilot is one builtin.** `int_multiply` is the only row in the rule's table. `int_add` and
`int_subtract` carry the same precondition and are one row each away; they are left unenabled because
milestone 11 says a guard has to earn its cost, and nothing has measured the discharged guard against
the guarded one.

**What this did not do.** It did not build the manifest (item 8), and it did not produce the differential
lane (item 11) that would promote the tier from `attested` to `checked`. The gain is asserted by the
benchmark's 40 ms interpreter-versus-JS gap, not measured per call site.

**One dependency change worth recording.** `packages/gleam_compiler/gleam.toml` now reads
`eyg_analysis = { path = "../gleam_analysis" }`. Before this, the compiler compiled against the
Hex-published `eyg_analysis`, so a rule written in the analysis package was invisible to the backend.
The same pattern already exists in `packages/loam/gleam.toml` and `packages/gleam_cli/gleam.toml` for
the interpreter. Check it: `grep -n 'eyg_analysis' packages/gleam_compiler/gleam.toml`.

## 5. Ratify the attestation question at the hub — DECIDE

**Gap.** `docs/world/proposed/release-attestation.md` and
`docs/world/proposed/capability-records.md` are proposals, not decisions. The hub runs the gate and
throws the answer away; the stored row is `cid`, `source`, `inserted_at`.

**Why it is the highest-leverage item.** It determines whether "attested" ever means anything, and
whether a consumer can trust a published module without re-running the analysis.

**Blocks.** The per-entry evidence tier in milestone 7, and anything that claims more than `checked`.

**Presentation.** `notes/ffi-presentation-hub-attestation.md` - four options (columns on `modules`, an
`Attest` ledger event, an on-demand verify endpoint, nothing), the hub row and the gate quoted verbatim,
and a recommendation with the two things the record must state: who is the authority, and what the
record may claim.

**Done when.** A decision page states who produces the record, what it may claim (type agreement,
bounded check, proof), and what a consumer may infer from it.

## 6. Decide whether the contract describes the language or the platform — DECIDE

**Gap.** Do the runtime's Gleam `@external` bindings
(`packages/loam/src/loam/system.gleam:416`, `packages/pal/src/pal/system.gleam`, and the five in
`packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam`) sit inside the contract or below the
language? There are 42 of them in 12 files (37 distinct external names) and none of them is declared
anywhere; the presentation lists every one.

**Would add value.** Milestone 2 (generate the tables from `spec/builtins.json`) has an undefined
boundary until this is answered, and the untyped FFI below EYG is currently unregulated.

**Presentation.** `notes/ffi-presentation-contract-boundary.md` - the contract as language, the contract as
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

**Presentation.** `notes/ffi-presentation-manifest-container.md` - hub record, envelope, IR node, or CLI
flag, with the cost of each, including the fact that CARv1's `roots` is a list while the hub rejects a
bundle with more than one root.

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

**A defect found while writing the case, closed on 2026-12-07.** `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234`
builds a host builtin with cases for arity 1, 2, 3, 4 and a fallback arm of `state.Arity1`, and nothing
validated the declared arity (`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:238` decoded it
with no bound). An arity-5 declaration was therefore accepted by the checker and
mis-executed by the runtime - measured at HEAD `864e68d`:

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --ffi five.mjs --certificate five.eygffi.json eval -c '!five(1, 2, 3, 4, 5)'
error: function expected got: [1, {}, {}, {}, {}]
```

That was a bound check, not a redesign, and it was separable from the wrapper removal. Item 14 shipped
it; the removal stays blocked. The case for both
is `notes/ffi-presentation-arity-removal.md`.

**Mitigation status, closed on one side (2026-12-07).** The bound landed: a declaration whose `arity` is
outside 1..4 is refused where it is decoded, so the mis-execution cannot happen. The wrapper removal
itself is still blocked - see item 14. See milestone 14 in `notes/ffi-plan.md`.

## 13. IR provenance: the document should know its source — NEW, unauthorised

**Gap.** The parser stamps every node with a `Location(origin, source)`
(`packages/loam/src/loam/source.gleam:32-34`) and the machine carries it through the CEK stack, but
`to_block` (`packages/gleam_ir/src/eyg/ir/dag_json.gleam:222-224`) encodes the expression only, so a
published CID has no positions. A debugger cannot name the line a node came from, and two modules built
from the same source have nothing in common except their own addresses.

**Why it is a plan item and not a trap.** Nobody has measured what a debugger needs; the options are
real and their costs differ in kind, not degree.

**Cost.** Option D (re-parse and walk in lockstep, nodes addressed by subtree CID) is a tool with no
format change. Option B (a provenance record beside the CID) needs the container decision in item 8.
Option C (hub-side source maps) needs the reverse-lookup endpoints proposed in
`docs/world/proposed/origin-resolution.md`.

**Done when.** `eyg run` can stop at a node and print its source line, and two published modules with a
common origin can be compared node by node. Design and recommendation:
`docs/world/proposed/ir-source-bridge.md`. Milestone 13.

## 14. Bound the declared arity — DONE for the bound, BLOCKED for the removal

**Gap.** `packages/gleam_cli/src/eyg/cli/internal/contract.gleam:238` decoded `arity` with no bound;
`packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234` builds the marshalling ladder, and its
fallback arm silently maps anything above four to `Arity1`:

```gleam
fn builtin(declaration: Declaration) -> state.Builtin(m) {   // :211
  case declaration.arity {                                   // :212
    1 -> state.Arity1(...)  // then 2 -> at :217, 3 -> at :221, 4 -> at :225
    _ ->                                                    // :229-232
      state.Arity1(fn(first, _meta, env, k) {
        invoke(declaration, [first], env, k)              // five declared, one applied
      })
  }
}
```

Item 10 is the redesign; this is the fence that stops the defect while the
redesign is waiting.

**Closed 2026-12-07 (commit `5329630`).** `pub const max_host_arity = 4` sits in the decoder, and every
declaration source - `--certificate`, the sibling `<stem>.eygffi.json`, the module's own `__eygFfi` -
passes through `decode_entries`, so all three are bounded. Four tests pin it
(`packages/gleam_cli/test/eyg/cli/ffi_test.gleam:163-196`): arity 1, 2, 3 and 4 run; 5, 0 and -1 are
refused before the run, with every out-of-range entry named in one message, and the message gives the
entry, the declared arity, the limit and the file the declaration came from. The policy is
`docs/world/decisions/ADR-006-host-binding-audit.md`.

**Done when.** A certificate declaring arity 5 is refused at check time with a message naming the entry
and the limit, and fixtures pin arity 1..4 behaviour. **That is now true.** The remaining half - removing
`Arity1..Arity4` - is milestone 14's second half, still blocked on milestone 6's callback rule.
Milestone 14.

## 15. What the project guarantees about a missing host binding — DECIDED, implementation partial

**Gap.** An IR module can name a host function the running machine does not provide: a browser-targeted
package expecting `jQuery`, a module granted a binding the operator did not install. Nothing in the
repository says what happens, or what the message should say.

**Research.** `notes/ffi-research-host-bindings.md` compares five languages with sources; the WASM
component model is the closest fit to EYG's design (imports are declared, and instantiation fails if the
host does not define them), Erlang is the friendliest (every NIF must have an Erlang fallback).

**Done when.** A decision page states the guarantee and the CLI's error wording matches it.

**Closed 2026-12-07, in part.** `docs/world/decisions/ADR-006-host-binding-audit.md` is the policy: a run
is refused before it starts when a declaration names a binding the host cannot supply; the failure names
every missing declaration, the file the declaration came from, and what the module exports; a declared
arity has to be 1..4. The audit reports every miss now, not the first
(`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:455`, `missing_export_error` at `:515-562`),
pinned by `packages/gleam_cli/test/eyg/cli/ffi_test.gleam:199`.

**What is not built.** The audit sees the declarations the invocation names. A published CID carries no
record of the bindings its term needs, so a module fetched from the hub still finds out one name at a
time at the first call site the checker reaches. That needs the container decision (item 8) and the
term walk (item 12). Item 6 is explicitly not decided by ADR-006: it changes where the audit lives, not
whether it runs. Options and the original recommendation remain in
`notes/ffi-presentation-host-ffi-dependency.md`. Milestone 15.

## 11. Differential mode as a CI job, not only a debug flag — READY

**Gap.** ACL2's safe mode runs both bodies and checks equality. The plan puts EYG's version behind a
debug flag, which means it runs when someone thinks there is a bug - which is when it is least useful.

**Status, changed by item 4.** Items 1 and 4 are both done, so there is something to differential: the
same builtin emitted guarded and emitted discharged. Each builtin still has one implementation per
runtime, so the differential is between two emissions of one term rather than two bodies. The harness in
`packages/gleam_cli/bin/bench.mjs` already runs the same IR through both runtimes and compares the printed
result; making that a CI lane is a small port of the same idea.

**Done when.** A CI lane that runs the runtime's implementation and the fast body over the suite
corpus and diffs, with the boundedness of the check stated in the record it produces.

## 12. Term depth is unbounded and unmeasured — NEW, unauthorised

**Gap.** Nothing bounds the depth of a term, and nothing measures how deep a program can go before the
machine stops. It is the same class of failure as the printer blowup from the previous goal: the language
has no depth rule, the implementation has a stack.

**The evidence, reproducible on HEAD.** A literal list of 300 integers:

```
$ node packages/gleam_cli/bin/eyg-dev.mjs eval -c '[0,1,...,299]'
RangeError: Maximum call stack size exceeded   (eyg_ir/eyg/ir/tree.mjs:662, the defunctionalised fold)
$ bun  packages/gleam_cli/bin/eyg-dev.mjs eval -c '[0,1,...,299]'
the same program, printed - a host with a larger stack gets further
```

200 elements is fine under node, 300 is not. The difference is the host's stack, not a rule of the
language, which is the problem: a program's behaviour depends on which binary ran it.

**Why it is a plan item and not a trap entry.** A trap records a wrong assumption someone made. This is a
property nobody has measured, and the fix is a choice: bound depth in the checker with a stated limit and
a clean error, or make the walk iterative so the depth is the heap's. Either needs a number first.

**Cost.** Medium. The measurement is a loop over increasing term depth in both runtimes, a few lines on
top of `packages/gleam_cli/bin/bench.mjs`. The iterative fix rewrites `eyg/ir/tree.gleam`'s fold, which
`list_builtins`, `list_references`, the purity pass and the CID path all use, so it touches everything
that walks a term.

**Done when.** A fixture in `spec/evaluation/` pins the deepest term the suite guarantees in both runtimes,
and the depth at which each host fails is written down with the command that fails.

## How to judge the next proposal

Before any of the above turns into a syntax or semantics change, run it through
`notes/judging-a-language-change.md`: does it change an existing CID, is the guarantee decidable at
check time, does it need a new `Effect` constructor, can the Lean mirror mirror it, what evidence
tier does it claim, and is it reversible.

## Ordering

What is left, in order:

1. **5, 6, 8** - the owner's answers. They cost no code and gate everything that claims more than
   "attested". A presentation exists for each.
2. **11** - differential in CI. Item 4 is done, so there is something to differential: one term, emitted
   guarded and emitted discharged.
3. **10** - arity. The bound-check defect above is closed (item 14); removing the wrappers is not, and
   is not authorised, until the callback rule is narrowed.
4. **12** - term depth. Measure first, then decide whether the bound is a checker rule or an iterative
   walk. Not authorised.
