---
name: ffi-backlog
description: Backlog of follow-up work after ADR-002-ffi-two-axes: the gaps the two-axis decision exposed, ordered by value, each with what would prove it done. Task state, not world-model claims.
date: 2026-12-04
---

# Follow-up backlog from the two-axis FFI decision

`docs/world/decisions/ADR-002-ffi-two-axes.md` is the decision. `notes/ffi-plan.md` is the
milestone sequence for the two tracks. This note is the *rest*: what the decision left unmeasured,
undefined or unratified, and the order to attack it.

Each item carries a status and the evidence that closes it. Nothing here is a claim about the code
in `docs/world/`; where an item would make a claim false, that claim's `verify` and `sources` must
change in the same commit.

Status vocabulary:

- **READY** - no external dependency, can start now.
- **BLOCKED** - waiting on a named predecessor item.
- **DECIDE** - needs a human/policy decision before any code is written.
- **MEASURE** - needs a number that does not exist yet.

On 2026-12-05 the owner authorised items 1-9. Items 10 and 11 are not authorised; they stay on the
list so the reasoning is not lost, but nobody is scheduled to do them. Authorisation changes what
may be started, not what is true: nothing below is implemented, and each item still has to clear
the gates in `notes/judging-a-language-change.md` before it reaches `docs/world/`.

| item | status | cost | authorised |
| --- | --- | --- | --- |
| 1 - benchmark baseline | MEASURE | small, reuses existing suite shapes | yes |
| 2 - value-carrying breaks in the suite | READY | small; a fixture format and one case per break shape | yes |
| 3 - enumerate the re-entrancy surface | READY | small; a grep plus tests | yes |
| 4 - one representation change with a discharged guard | BLOCKED (2, 1) | medium; one builtin, one guard, two suite cases | yes |
| 5 - ratify attestation at the hub | DECIDE | no code, one decision page | yes |
| 6 - contract: language or platform | DECIDE | no code, one sentence with consequences | yes |
| 7 - the manifest invariant | READY | one claim page and its verify command | yes |
| 8 - envelope or node | DECIDE (precedence half decided by ADR-005) | no code | yes |
| 9 - two hygiene fixes | READY | minutes | yes |
| 10 - arity removal | BLOCKED (3) | medium | no |
| 11 - differential mode in CI | BLOCKED (1, 4) | medium | no |

## 1. Benchmark baseline for the performance axis — MEASURE, do first

**Gap.** The performance axis promises "the same thing faster" and there is no measurement of
anything in the repository. `spike/` measured what an IR backend costs; nothing measures builtins,
interpreter vs JS backend, or host body vs EYG body.

**Would add value.** Every later performance milestone is unjustifiable without it. It also tells
you which builtin is worth optimising at all - the answer may be "none".

**Done when.** A repeatable harness reports, per builtin, interpreter time and JS-backend time, and
a repo-visible number for at least `!int_add`, `!list_fold`, `!string_concat` and `!binary_slice`.
Record the command and date in the note that holds the result.

**Cost.** Small. Reuses `spec/evaluation/builtins_suite.json` shapes.

## 2. Make the shared suite express a value-carrying break — READY, unblocks 3 and 4

**Gap.** `spec/evaluation/builtins_suite.json`'s `break` expectation is a flat dictionary of
strings (`packages/gleam_compiler/test/eyg/compile/spec_test.gleam` `Fixture.final`; the
interpreter's `expectation_decoder` knows only `UndefinedVariable`, `UndefinedBuiltin`,
`NotImplemented`). `IncorrectTerm(expected, got)`, `UnhandledEffect(label, value)` and `NoMatch(term)`
cannot be pinned cross-runtime, so `never` is asserted per package instead.

**Would add value.** It is the difference between a guarantee that is *checked* and one that is
*claimed*. Milestone 4 of the plan; everything in tracks A and B needs it.

**Done when.** A fixture can assert a break that carries a value, and at least one case per break
shape runs in both the interpreter and the emitted JavaScript.

## 3. Enumerate the re-entrancy surface before writing the contract field — READY

**Gap.** `!list_fold` re-enters the interpreter with a `Partial` value
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:300-314`) and resumes with whatever
effect row is in scope. `binary_fold` and `fixed` do the same kind of thing. Nobody wrote down which
labels may cross the boundary, so milestone 6's `callbacks: none | labels(...)` field would be a
design invented in the abstract.

**Would add value.** Turns an invisible invariant into a test. Cheap, and it is the only place where
"an implementation is swappable" is currently false without anyone knowing.

**Done when.** A list of every entry that calls back into EYG, and tests pinning the row a callback
sees. Then the contract field is a description of reality, not a wish.

## 4. One representation change with a discharged guard — BLOCKED (2, 1)

**Gap.** `!int_add` on a host integer is only refinement-under-precondition
(`notes/integer-precision-on-javascript.md`, `ir/integer.gleam`'s `is_safe`). No entry states a
precondition today.

**Would add value.** Proves the refinement pattern end-to-end on the smallest possible case, with a
measurable win from item 1. One builtin is enough; the pattern is the deliverable.

**Cost.** Medium: one backend body, one guard emitted conditionally, two suite cases. Authorised
2026-12-05.

**Done when.** A guarded fast body exists, the guard is discharged statically where it can be, and the
runtime's own implementation runs where it is not - with a suite case for both paths.

## 5. Ratify the attestation question at the hub — DECIDE

**Gap.** `docs/world/proposed/release-attestation.md` and `docs/world/proposed/capability-records.md`
are proposals, not decisions. The certificate rung of the evidence ladder is reachable for EYG
because the hub is the host and the author is the producer (Necula's split), but nobody has decided
what the hub validates.

**Would add value.** This is the highest-leverage decision in the backlog: it determines whether
"attested" ever means anything, and whether a consumer can trust a published module without
re-running the analysis.

**Blocks.** The per-entry evidence tier in milestone 7.

**Cost.** No code. One page, plus whatever the hub schema has to say afterwards. Authorised
2026-12-05; the decision itself still has to be made by the owner.

**Done when.** A decision page states who produces the record, what it may claim (type agreement,
bounded check, proof), and what a consumer may infer from it.

## 6. Decide whether the contract describes the language or the platform — DECIDE

**Gap.** Do the runtime's Gleam `@external` bindings
(`packages/loam/src/loam/system.gleam:416`, and `pal`) sit inside the contract or below the
language?

**Would add value.** Milestone 2 (generate the tables from `spec/builtins.json`) has an undefined
boundary until this is answered, and the untyped FFI below EYG is currently unregulated.

**Done when.** One sentence in the ADR or a new decision page, plus the contract's `internal` /
`backend_helpers` sections reflecting it.

**Cost.** No code for the decision; the contract sections and the mirror seam follow from it.
Authorised 2026-12-05.

## 7. State the manifest's non-semantics as an invariant — READY

**Gap.** The implementation manifest is deliberately outside the IR, and therefore outside the Lean
mirror. Nothing in `docs/world/` says so. A future contributor could encode it in the document and
break CID stability without breaking a rule.

**Would add value.** Protects the central decision of ADR-002 with a checkable claim. Related:
`docs/world/proposed/surface-ir-bridge.md` already records that no theorem connects surface text to
the IR; a rewrite table makes that gap sharper.

**Done when.** A claim with a `verify` command that fails if a rewrite appears inside the IR.

The wording, ready to be registered as `invariant.manifest-outside-the-term` - deliberately **not**
in `docs/world/invariants.md` yet, because the invariant is only meaningful once a grant exists to
be manifest-attached to. Registering it now would state a rule nothing enforces, which is exactly
the failure mode ADR-000 exists to prevent:

> The performance manifest is not part of the document. A fast body may replace a definition only
> through a record held beside the module's CID; no rewrite, substitution or foreign call may
> appear in the IR term, because the term is the address.

The command that would carry it, run and passing on 2026-12-05:

```
grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && ! grep -qE
'(Rewrite|Substitution|Manifest|Foreign|Guard)\(' packages/gleam_ir/src/eyg/ir/tree.gleam
```

It checks two things at once: the builtin node still carries only a label, and no rewrite-shaped
constructor has been added to `Expression`. When the invariant is registered, the grant from item
4 must already exist, or the claim is a statement of intent rather than a property.

## 8. Decide the `ir-outbox` question: envelope or node — DECIDE

**Gap.** `docs/world/proposed/ir-outbox.md` now carries the counter-argument (a grant belongs to
the host; the policy value is the run's data; `match_rules` lets a program narrow the platform) and
the envelope alternative (the CAR header is not hashed, so a declared surface beside the CID costs
nothing in address terms). Neither is decided.

**Done when.** A decision page answers the precedence question - what happens when the program's
declared surface and the host's grant disagree - or closes the node idea in favour of the envelope.
**Half done:** the precedence question is answered by
`docs/world/decisions/ADR-005-grant-precedence.md` (host grant outer, declaration may only narrow).
The container - IR node versus CAR header - is still undecided.

## 9. Two hygiene fixes — READY

Authorised 2026-12-05. Cost: minutes. Done when each bullet below is gone.

- **Fixed 2026-12-05.** `docs/world/proposed/ffi-layer.md` listed the purity question under "Open
  questions (still open)" although ADR-002 answers it. The page now marks it answered and points at
  the successor.
- **Open.** `guides/builtins_reference.md` states the refinement rule normatively while it is still a
  future milestone. Either phrase it as intent, or back it with a test. The file is dirty in another
  thread's work, so this was left for that thread rather than edited here.

## 10. Arity removal — BLOCKED (3)

**Gap.** `Arity1..Arity4` is a marshalling artefact over curried chains. Removing it touches
`list_fold`'s `Partial` re-entry, so it is now entangled with item 3 rather than independent.

**Done when.** After the callback rule is pinned, a change that keeps every arity-1..4 call site
behaving identically, pinned by the suite from item 2.

## 11. Differential mode as a CI job, not only a debug flag — BLOCKED (1, 4)

**Gap.** ACL2's safe mode runs both bodies and checks equality. The plan puts EYG's version behind a
debug flag, which means it runs when someone thinks there is a bug - which is when it is least
useful.

**Done when.** A CI lane that runs the runtime's implementation and the fast body over the suite
 corpus and diffs, with the boundedness of the check stated in the record it produces.

## How to judge the next proposal

Before any of the above turns into a syntax or semantics change, run it through
`notes/judging-a-language-change.md`: does it change an existing CID, is the guarantee decidable at
check time, does it need a new `Effect` constructor, can the Lean mirror mirror it, what evidence
tier does it claim, and is it reversible.

## Ordering

1 → 2 → 3 is the cheap, high-value core: measure, make breaks expressible, pin the callback surface.
Then 4 as the proof of the pattern. 5, 6 and 8 are decisions a human must make - they cost no code,
and they gate everything that claims more than "attested". 7 and 9 are free. 10 and 11 follow, and
are not authorised yet.

The precedence question is closed: [ADR-005](../docs/world/decisions/ADR-005-grant-precedence.md)
decided that the host grant is the outer bound and a declaration may only narrow inside it. What is
left of item 8 is only the container question.
