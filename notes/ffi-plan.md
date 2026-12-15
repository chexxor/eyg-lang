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

Milestones 1-4 serve both tracks; 5-6 are capability; 7-11 are performance; 12 is a runtime
property; 13-15 are tooling and host-support questions that grew out of the boundary work. Milestone 4 is now a
**prerequisite** of the performance track: without value-carrying breaks in the shared suite there is
nothing to measure a fast body against, since the pure-EYG-body rule has been removed.

## Status of the milestones, 2026-12-07

Each milestone is one of the backlog items in `notes/ffi-backlog.md`. "Done" means a command or a test
in the repository proves it, not that the section below describes it well.

| milestone | backlog item | status | what proves it |
| --- | --- | --- | --- |
| 1 - contract as data | - | done | `spec/builtins.json`, the contract tests in all three packages |
| 2 - generate the tables | - | **half** | the checker reads the contract (`contract.gleam`, `check.gleam:42`); the interpreter and the backend still keep their own tables, pinned by tests rather than generated |
| 3 - totality as a check | - | **not done** | `eyg check -c '!fix((x) -> { x })'` says nothing about termination |
| 4 - value-carrying breaks in the suite | 2 | **done** | seven fixtures assert a payload in both runtimes, two of them the unhandled effect |
| 5 - capability builtins out of the core | - | not done | no builtin has moved |
| 6 - re-entrancy field | 3 | **half** | `kind` and `callbacks` are declared and the reentrant set is pinned; every reentrant entry declares `"all"`, so the narrowing is not enforced |
| 7 - build-time manifest | 7 | **half** | the invariant is registered; the manifest is still string literals in `js.gleam`, not a record beside a CID |
| 8 - refinement + guard | 4 | **done for one builtin** | the guard is emitted and discharged where the checker proves the precondition: `eyg compile -c '!int_multiply(6, 7)'` emits `(6 * 7)`; `int_multiply` is the only rule row |
| 9 - differential safe mode | 11 | not done | one implementation per builtin per runtime; nothing to differential |
| 10 - behaviour pinned in the suite | 2 | **done for breaks** | 13 fixtures assert a break, 7 of them with a payload |
| 11 - a guard must earn its cost | 1 | **half** | the measurement exists (`packages/gleam_cli/bin/bench.mjs`); the admission rule does not, and the discharged guard's gain is unmeasured |
| 12 - term depth bounded or measured | 12 | not done | a 300-element literal list overflows node's stack in the term walk; no bound is stated and no fixture pins the deepest term the suite guarantees |
| 13 - the IR knows where it came from | 13 | not started | nothing; `to_block` encodes the term only, so a published document has no positions |
| 14 - arity: bound it, then remove the wrappers | 10 | **bound: done (2026-12-07); wrappers: not started** | `max_host_arity` in the decoder, and tests that refuse arity 5, 0 and -1 while arity 1..4 run (`packages/gleam_cli/test/eyg/cli/ffi_test.gleam:163-196`) |
| 15 - a host binding that is not there | 15 | **decided, implementation partial** | `docs/world/decisions/ADR-006-host-binding-audit.md`; the grant audit now lists every miss (`ffi_test.gleam:199`); the audit of a published CID's names is not built |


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

## Milestone 4 - make the shared suite able to express a break with a value - **done**

`spec/evaluation/builtins_suite.json` is the cross-runtime conformance test. Its `break` expectation
used to be a flat dictionary of strings, so breaks that carry a value - `IncorrectTerm(expected, got)`,
`Unrepresentable(builtin, args)` - could not be pinned in a shared fixture.

They can now. The decoders are `packages/gleam_interpreter/test/eyg/interpreter_test.gleam:118-130`
and `packages/gleam_compiler/test/eyg/compile/spec_test.gleam:97-160`, and the fixtures prove it -
this is an excerpt, the `source` field carrying the IR term is left out:

```json
{"name": "int_multiply past the safe integer range breaks with the operands",
 "break": {"Unrepresentable": {"builtin": "int_multiply", "args": [{"integer": 4503599627370496}, {"integer": 2}]}}}
```

```
$ eyg eval -c '!never({})'   -> error: unexpected term, expected: Never got: {}   (exit 1)
```

`check` catches the same program earlier, on types. The interpreter's break now has a place in the
shared format: `never applied to a record breaks with the term it was given` asserts
`{"IncorrectTerm": {"expected": "Never", "got": {"record": {}}}}` and runs in both runtimes.

**Closed 2026-12-07:** `UnhandledEffect(label, value)`. The emitted runtime could not name it, because
the backend's handler was a function - an unknown label was a JavaScript TypeError, not a break. The
handler is a map now, the runtime looks the label up, and a label with no entry raises the same break
the reference machine raises, with the lifted value as its payload. Two fixtures in
`spec/evaluation/effects_suite.json` pin it in both runtimes.

Why it mattered: a moved builtin (milestone 5) and a swapped implementation (milestone 8) both break in
a way that carries a value. Before this, that break could only be asserted inside one package.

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

## Milestone 6 - state the re-entrancy rule in the contract entry - **half done**

Four entries call back into the machine: `fix`
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:25`), `fixed` (`:34`),
`list_fold` (`:296`), `binary_fold` (`:365`). Each resumes with whatever effect row happens to be in
scope. That is now written down: `spec/builtins.json` carries `kind: pure | reentrant | effect-shaped`
and `callbacks`, and three tests pin the set - `declared_kinds_match_the_runtime_test`
(`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:181`), which asserts the declared
reentrant entries equal the set read off the runtime's implementations, and
`reentrant_entries_are_the_ones_needing_the_effect_runtime_test`
(`packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam:359`), which asserts the same
set on the backend side.

What is not built is the restriction, and the half that is built has a defect: the check inspects the
row in scope at the call site rather than the callback's own row, so narrowing rejects a callback that
performs nothing. Measured 2026-12-07 on HEAD: `callbacks: ["StandardOut"]` errors naming `AppendFile`
for an inert `!list_fold` callback. The trade-off, the two commits that ordered the work, and the two
open design questions are in `notes/reentrancy-rule.md`. Every reentrant entry declares `"callbacks":
"all"` - the row in scope at the call site, which is today's behaviour stated out loud. A pure entry
declares no callbacks, and `pure_entries_declare_no_callbacks_test` (`:208`) makes that impossible to
get wrong.

Example, **pseudo** - the entry that would narrow it:

```json
{"name": "list_fold", "kind": "reentrant", "callbacks": ["StandardOut"]}
```

then a program whose folded function performs `Fetch` fails at check time rather than at run time with
`UnhandledEffect`.

Example, **run** - the failure mode the field is meant to prevent, today:

```
$ eyg check -c 'perform Log("x")'   -> error: missing row 'Log'   exit 1
```

That is a row error caught statically. A re-entered builtin gets the same treatment once the field
says something narrower than "all"; today it does not.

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

Example, **run** - the divergence that made this milestone non-theoretical. It is closed, and the
closure is the point:

```
$ eyg eval -c '!int_multiply(4503599627370496, 2)'
error: integer out of range in !int_multiply:  4503599627370496 2   (exit 1)
$ eyg compile -c '!int_multiply(4503599627370496, 2)'
let int_multiply = (x) => (y) => {
  const result = x * y;
  if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: "int_multiply", args: [x, y]}}};
  return result;
};
```

Both sides guard, and `spec/evaluation/builtins_suite.json` pins the break with its operands in both
runtimes. What is **not** there is a discharge: the guard is emitted for every call site, including
ones the checker could prove safe. A guard that can never disappear is a cost, not a refinement.

Example, **run** - the discharge exists. `packages/gleam_analysis/src/eyg/analysis/precondition.gleam`
proves a call site's precondition from the term - integer literals whose operator result is inside the
target's exact range - and `js.gleam` emits the operator instead of the guarded function:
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

Example, **run** - how much is pinned today:

```
$ node -e 'const d=require("./spec/evaluation/builtins_suite.json"); console.log(d.length, d.filter(x=>x.break).length)'
77 7
```

77 builtin cases, 70 with an expected value, 7 with an expected break, and five of those breaks carry
a payload - `Unrepresentable` with the builtin name and the operands, `IncorrectTerm` with the term
that was given. The out-of-range break the range guard produces is now expressible, which is what made
milestone 4 a prerequisite rather than a convenience.

Example, **pseudo** - a manifest entry under the new rule:

```
{"key": ["builtins.json", "int_multiply"], "backend": "javascript",
 "precondition": "abs(result) <= 2^53 - 1", "tier": "attested",
 "cases": ["int_multiply in range", "int_multiply out of range"]}
```

Example, **run** - the case that used to be inexpressible, verbatim from the suite (the `source` is
the IR term for `!int_multiply(4503599627370496, 2)`):

```json
{"name": "int_multiply past the safe integer range breaks with the operands",
 "source": {"0": "a", "f": {"0": "a", "f": {"0": "b", "l": "int_multiply"}, "a": {"0": "i", "v": 4503599627370496}}, "a": {"0": "i", "v": 2}},
 "break": {"Unrepresentable": {"builtin": "int_multiply", "args": [{"integer": 4503599627370496}, {"integer": 2}]}}}
```

## Milestone 11 - a fast body has to earn its guard, and earning it is a measurement

Milestones 7 and 8 make a replacement legal; neither makes it *worth it*. A guard added at a call
site costs something, and the reference interpreter is not uniformly slower than the backend in a
way anyone has measured. Milestone 11 is the gate: an entry is admitted only with a measured gain
attached to it, and the resolver refuses an entry whose gain does not cover the guard it forces.

- **Axis:** performance.
- **Cost:** the resolver rule plus a script that runs the differential on a named set of builtins.
  The measuring half is in the repository now: `packages/gleam_cli/bin/bench.mjs` (backlog item 1,
  numbers in `notes/ffi-benchmark-baseline.md`). The admission rule - refuse an entry whose gain is
  smaller than the guard it forces - is not written.
- **CID consequence:** none. The gain number lives in the manifest beside the document, not in the
  term. Nothing hashed changes.
- **Prerequisite:** milestone 4. Without a value-carrying break in the shared suite, the case the
  guard produces cannot be pinned, so the entry that needs the guard can never be promoted past
  `attested`.
- **Done when:** every manifest entry carries a `gain` produced by a run in the repository, the
  resolver prints it, and an entry whose gain is smaller than the cost of its guard is refused
  rather than selected.

Example, **run** - the mechanism, executed in `spike/ffi/` on 2026-12-05. `./run.sh 11` runs the
resolver, the fixtures against the reference interpreter, the fixtures against the emitted
JavaScript, and the measurement. Output is in `spike/ffi/RESULTS.md` and `spike/ffi/out/run.log`:

```
$ node spike/ffi/resolve.mjs
  int_multiply    SELECT   attested 2/2 cases pinned in the shared suite; 2 break case(s) asserted only in this spike
  int_subtract    FALLBACK -        entry is for backend erlang, this build targets javascript
  base64_encode   REJECT   -        the contract does not declare base64_encode
  list_fold       REFUSE   -        precondition "the reducer performs no effects" cannot be discharged at the call site
```

The four decisions are the four the resolver needs to be able to make. The guard is emitted only
where the call site's literals do not discharge the precondition, and there the shipped body and
the reference interpreter disagree - measured, not asserted:

```
--- int_multiply out of range
  reference (cli)    : break Unrepresentable
  shipped body       : value 9007199254740992
  guard              : emitted - precondition "abs(x) <= 94906265 and abs(y) <= 94906265" not discharged
  guarded run        : break Unrepresentable {args: [4503599627370496, 2], builtin: int_multiply}
```

The tier reached is `attested`: seven inputs agree on the reference side and the guarded side. That
is not equivalence, and the record says so - the bound is the seven inputs plus the arithmetic of
the bound, which the spike computes with integers rather than asserting.

## Milestone 12 - a term has to have a depth, and someone has to say what it is

Milestones 7-11 are about *which body runs*. Nothing says how deep a term may be, and nothing measures how
deep one can go before the host stops. A literal list of 300 integers is enough:

```
$ node packages/gleam_cli/bin/eyg-dev.mjs eval -c '[0,1,...,299]'   -> RangeError: Maximum call stack size exceeded
$ bun  packages/gleam_cli/bin/eyg-dev.mjs eval -c '[0,1,...,299]'   -> prints the list
```

The failure is in the walk of the term - the defunctionalised fold in `packages/gleam_ir/src/eyg/ir/tree`,
the same machinery `list_builtins` and the CID path use - and the difference between the two runtimes is
the host's stack. Depth becomes an unstated implementation detail a program can depend on.

Example, **pseudo** - the two ways to close it:

```
$ eyg check -c '<a term deeper than the bound>'   -> error: term depth 301 exceeds the bound 256
$ eyg eval -c '<the same term>'                   -> runs, because the walk is iterative
```

Which is right is a decision, not a bug fix: a bound is a rule the checker can state and the mirror can
mirror; an iterative walk is a property of one runtime. Either way the measurement comes first, and
`notes/ffi-backlog.md` item 12 holds the cost. Not authorised.

## Milestone 13 - the IR knows where it came from

- **Axis:** tooling, outside the term.
- **Why now:** the parser already stamps every node with `Location(origin, source)`
  (`packages/loam/src/loam/source.gleam:22-35`) and the machine carries it through the stack, but
  `to_block` hashes the term only, so a published module has no positions. A debugger and a
  shared-origin comparison both stop at that line.
- **Cost:** option D (compute the map from the source, nodes addressed by subtree CID) is a tool;
  option B (a provenance record beside the CID) is a container decision already in flight in
  milestone 8; option C (hub-side source maps) needs the reverse-lookup endpoints proposed in
  `docs/world/proposed/origin-resolution.md`.
- **CID consequence:** none, if the record stays outside the term. Option A - positions inside the
  document - changes every published CID and is rejected for that reason.
- **Prerequisite:** the manifest-container decision (backlog item 8). A source map is the same shape
  of record; designing it twice would be wasteful.
- **Done when:** `eyg run <file>` can stop at a node and print the source line it came from, and two
  published modules built from the same source can be compared node by node. The design is written
  in `docs/world/proposed/ir-source-bridge.md`; the recommendation is D then B then C.
- **Status:** not started, not authorised. Milestone number chosen 2026-12-07; 1-12 are taken.

## Milestone 14 - arity: bound the declaration, then remove the wrappers

- **Axis:** substrate.
- **Status, 2026-12-07:** the bound is **done** (commit `5329630`); the wrapper removal is **not started
  and not authorised**, blocked on milestone 6's callback rule being narrowed.
- **The defect, as it stood on HEAD `418a1b1`:** `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234`
  builds a host builtin with cases for arity 1, 2, 3, 4 and a fallback arm at `:229-232` that returns
  `state.Arity1`; `packages/gleam_cli/src/eyg/cli/internal/contract.gleam:238` decodes `arity` with no
  bound. The function, quoted:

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

  An arity-5 declaration checked and mis-executed:

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --ffi five.mjs --certificate five.eygffi.json eval -c '!five(1, 2, 3, 4, 5)'
error: function expected got: [1, {}, {}, {}, {}]
```

- **What the bound changed, and what it did not.** `max_host_arity` (`contract.gleam:68`) is checked in
  `decode_entries` (`:592-595`), and every declaration path - `--certificate`, the sibling
  `<stem>.eygffi.json`, the module's own `__eygFfi` - passes through it, so a certificate the runtime
  cannot honour is refused where it is read, before the program runs. The `Arity1..Arity4` ladder and
  its fallback arm are still in the interpreter: unreachable now, not removed. Name, type and export
  were already declared and checked; arity was the one field the runtime ignored above four.
- **Cost:** small for the bound (one constant plus a fixture per arity 1..4 and one rejecting 5) - done.
  Medium for removing `Arity1..Arity4`, which touches `list_fold`'s `Partial` re-entry - not done.
- **Prerequisite:** milestone 6's callback rule narrowed. Removing the wrappers changes how a callback
  is resumed, and today no rule says whether that is allowed.
- **Done when:** a declaration with arity outside 1..4 is refused before the run with a message naming
  the entry, its arity and the limit, and every arity 1..4 call site behaves identically after the
  wrappers go. The first half is true, the second is not.
- **Status:** bound done, removal blocked and unauthorised. Policy:
  `docs/world/decisions/ADR-006-host-binding-audit.md`. Case: `notes/ffi-presentation-arity-removal.md`.

## Milestone 15 - what happens when the host does not have the binding

- **Axis:** capability, and the host grant.
- **Status, 2026-12-07:** **decided** by `docs/world/decisions/ADR-006-host-binding-audit.md`, with the
  implementation partial: the grant audit is complete for the declarations the invocation names, the
  audit of a published CID's names is not built.
- **The question:** an IR module can name a host function that the machine running it does not have -
  the EYG-IR package written for a browser that expects `jQuery`. How much does the language
  guarantee, and what does it say when the guarantee is not met?
- **Research done:** five languages compared, with sources, in
  `notes/ffi-research-host-bindings.md`: Erlang requires a fallback implementation for every NIF;
  Node and Python fail at resolution with a message naming what they looked for; Rust fails at link
  time; the WASM component model checks every import before instantiation and offers an opt-in to
  stub them.
- **Options and the recommended error wording:** in
  `notes/ffi-presentation-host-ffi-dependency.md`. The recommendation was the WASM shape - a complete
  pre-run check, because it fails before any of the program runs - with Erlang's lesson attached:
  a declaration that names a binding the host cannot supply should be refused at the point the
  grant is accepted, not at the point the function is called. ADR-006 is that decision.
- **Built:** every declaration whose export is absent is named in one message, with the file the
  declaration came from and the module's export list (`contract.gleam:455`, `missing_export_error` at
  `:515-569`), pinned by `packages/gleam_cli/test/eyg/cli/ffi_test.gleam:199`; arity is bounded to 1..4
  where the declaration is read.
- **Not built:** a record beside a CID of the bindings its term needs. That needs the container decision
  (backlog item 8) and the term walk (item 12).
- **Cost:** no code was needed to decide it; the wording and where the check lives are the whole cost.
- **Prerequisite for moving the check:** the contract-boundary decision (backlog item 6) - "is a host
  binding inside the contract or below the language?" decides where the audit lives, not whether it
  runs. ADR-006 leaves it open.
- **Done when:** one sentence in `docs/world/decisions/` states what a consumer may assume about host
  bindings, and the CLI's failure message matches it. The sentence exists; the message matches it for
  declarations the invocation names.

## The three anchors the spike named - all applied

Three anchor points the spike identified, all now changed:

1. `packages/gleam_interpreter/test/eyg/interpreter_test.gleam:118-130` - `expectation_decoder` used
   to admit only `UndefinedVariable`, `UndefinedBuiltin` and `NotImplemented`. It now also decodes
   `Unrepresentable(builtin, args)` and `IncorrectTerm(expected, got)`.
2. `packages/gleam_compiler/test/eyg/compile/spec_test.gleam:97-160` - the expected break was built
   with `json.dict(reason, fn(k) { k }, json.string)`, comparing a payload as a string. It is now
   rebuilt as JSON so the emitted side is compared structurally.
3. The printer: `break.Unrepresentable(builtin, args)` no longer renders as "integer out of range"
   dropping the operands - `eyg eval -c '!int_multiply(4503599627370496, 2)'` prints
   `integer out of range in !int_multiply:  4503599627370496 2` with a hint about the safe range.

The payload was never the problem. `break.Unrepresentable(builtin, args)` already carried it
(`packages/gleam_interpreter/src/eyg/interpreter/break.gleam:17`) and four sites already raised it
(`builtin.gleam:72, 85, 98, 132`). Only the formats that could assert it and the printer that showed it
were too flat.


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
| 10 - behaviour pinned in the suite | performance | untouched | measured against pinned cases | unchanged | yes, per backend | the invariant all other tiers presuppose | 77 builtin cases, 7 breaks, 5 carrying a payload |
| 11 - a guard must earn its cost | performance | untouched - the gain number sits in the manifest | unchanged | unchanged | yes, and now on measured grounds | `attested`: seven inputs agree, the bound is stated | the spike's resolver refuses an entry it cannot justify |

## Deliberately still open

Tracked in `notes/ffi-backlog.md`; they stay open until a specific thing is decided. Four of them have
presentations written for the owner (`notes/ffi-presentation-*.md`): the options, the evidence quoted
inline, the consequence of each, a recommendation. A presentation is not a decision.

- **The scope of the runtime's Gleam `@external` bindings**
  (`packages/loam/src/loam/system.gleam:416`): inside the contract, or below the language. Brief:
  `notes/ffi-presentation-contract-boundary.md` (backlog item 6).
- **The callback rule for `!list_fold`**: which row a re-entered function may use. The reentrant set
  is pinned (milestone 6's field exists), but every reentrant entry declares `"all"`, so the rule is
  described rather than enforced (backlog item 3, remaining half).
- **Which evidence tier EYG commits to per entry.** The tiers exist; the honest current answer for
  every entry is "attested". Presentation: `notes/ffi-presentation-hub-attestation.md`
  (backlog item 5); `docs/world/proposed/release-attestation.md` has the record shape.
- **Envelope or hub metadata** for the manifest. ADR-004 says envelope; the CARv1 header the
  repository implements has exactly two fields, so the recommendation is a record beside the CID.
  Presentation: `notes/ffi-presentation-manifest-container.md` (backlog item 8).
- **Arity.** `Arity1..Arity4` is a marshalling detail, but removing it touches `!list_fold`'s
  `Partial` re-entry, so it is entangled with milestone 6 rather than independent of it. Unauthorised.
  Case: `notes/ffi-presentation-arity-removal.md` (backlog item 10), which also records the live bound
  defect: `ffi.gleam:212-225` falls back to `Arity1` for any declared arity above four.
- **Whether a representation change can ever be admitted without a precondition.** Under refinement,
  no. Blocked on `notes/integer-precision-on-javascript.md`.
