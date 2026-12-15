---
name: judging-a-language-change
description: The criteria this repository uses to rank a proposed syntax or semantics change, derived from the invariants the code already enforces (CID stability, the effect row, the mirror seam, the evidence ladder). Use it before writing a proposal, not after.
date: 2026-12-04
---

# How a syntax or semantics change is judged here

The criteria are not taste. Each one is something the repository already enforces, so a change
either passes it or has to say what it breaks.

## The six tests

**1. Does it change the CID of an existing document?**
A module is addressed by the CID of its IR (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`,
ADR-001). Anything written *inside* the term changes the bytes, and the bytes are the address. This
is the reason `ir-version-attribute` puts the version in the CAR envelope rather than the document,
and the reason a syntax change that lowers to an existing node (`"""` blocks compile to the same
string node as an ordinary literal) is cheap while a new constructor is not.

**2. Is the guarantee it claims decidable at check time?**
EYG's strongest property is that a program that performs an ungranted label fails *statically*
(`unify.gleam:203`, `check.gleam:35`). A change that moves a guarantee from "the runner checks it at
run time" to "the checker refuses it at check time" is almost always better. A change that moves it
the other way is a regression dressed as a feature.

**3. Does it need a new effect constructor?**
The effect surface is `packages/touch_grass/src/touch_grass/harness/computer.gleam`'s `Effect`
type (`invariant.cli.effect-surface`). A new capability means a new constructor, which means every
runtime must implement it. Prefer reusing the row: `Perform` + narrowing (`interface.take`) + policy
gating already cover most of what a "new capability" proposal wants.

**4. Can the mirror mirror it?**
`formal/lean/Theorems.lean` reasons about nodes that exist in the IR. `surface-ir-bridge` records
plainly that no theorem connects source text to the IR. A semantics change that adds a rewrite
inside the document gives the mirror a node whose asserted equivalence no theorem establishes -
GHC's rewrite rules are the cautionary precedent ("GHC makes absolutely no attempt to verify that
the LHS and RHS of a rule have the same meaning").

**5. What evidence tier does it claim, and can we afford it?**
The ladder in `notes/ffi-research.md` §11: trust-me → type agreement → proof obligation → proof
term → bounded automation → certificate. A proposal that says "this is equivalent" without naming a
rung is asserting a tier the project does not have. Naming the tier honestly is the cheapest part
of most proposals.

**6. Is it reversible, and who pays the compatibility cost?**
`guides/ir_backends.md`: adding a constructor is allowed with a spec entry and a suite; removing or
renumbering one is not. Syntax behind an opt-in flag (`--classes`/`--table`) is reversible; syntax
that becomes the only spelling is not, because published modules already carry the old spelling.

## The six tests applied to the two FFI decisions

Written 2026-12-05 against `docs/world/decisions/ADR-003-capability-ffi.md` and
`docs/world/decisions/ADR-004-performance-ffi.md`. Both were accepted before this table existed;
running them through the tests is what shows where each is still a plan rather than a property.

| test | ADR-003 - the capability grant | ADR-004 - the performance manifest |
| --- | --- | --- |
| 1. CID of an existing document | none - the grant is a parameter to the checker; `Builtin(identifier: String)` is unchanged | none - the manifest sits in the unhashed CAR header (`car.gleam:15-22`); `cid.gleam:8-22` hashes only the term |
| 2. decidable at check time | partly: labels are refused statically (`unify.gleam:203`), primitives are not. `eyg run -c 'perform Log("x")'` fails at run time with `unhandled effect`, exit 1 - the guarantee is static only on the paths that call the checker | no, not yet. The precondition `abs(result) <= 2^53 - 1` is decidable in principle (`integer.gleam:14` already has the predicate) but the checker does not discharge it, and the suite cannot express the out-of-range break (milestone 4 is the prerequisite) |
| 3. needs a new effect constructor | no - `Perform` + row + handler, narrowed with `interface.take` (`interface.gleam:21-29`) | no - a fast body is not an effect; it never reaches the row |
| 4. can the mirror mirror it | only as a hypothesis about the checker, not about an IR node | no new node to mirror; the refinement claim would be a separate theorem, and `surface-ir-bridge` records that no theorem yet connects text to IR |
| 5. evidence tier claimed | `attested`: the contract plus parity tests detect drift between tables, they do not establish equivalence | `attested` for every entry today, including the shipped `int_multiply` fast path (`js.gleam:276`); the design's target is `checked` once breaks can be pinned |
| 6. reversible | yes - remove the grant parameter and the ambient set is back; published modules carry no grant, so nothing breaks | yes - the manifest is additive and outside the term; deleting every entry reproduces today's behaviour exactly |

Both decisions pass 1, 3, 4 and 6 outright, and fail 2 and 5 in the same direction: they name a
guarantee the checker does not yet enforce and a tier the repository cannot yet afford. That is the
honest state, and it is why milestone 4 of `notes/ffi-plan.md` gates the performance track.

## The recurring anti-pattern

Three proposals in `docs/world/proposed/` fail the same test in different ways: they put something
**inside the document** that is properly a property of the **envelope or the runner** - the format
version, the policy mapping, the attestation record. Inside the document, all three would make an
address carry mutable, organisational or toolchain-dependent meaning. `repository-architecture`
states the rule directly: *an address may only point at immutable content; anything mutable is a
locator, not an address.*

The second anti-pattern is **two mechanisms for one invariant**. `capability-records` reifies the
effect set as a record value while the effect row already checks it, earlier and statically. When a
proposal adds a second way to express something the checker already enforces, the reviewer has to
decide which one is normative - and that decision never appears in the code.

## The five gates a proposal must clear before it is written

```sh
eyg script entry.eyg                    # 87 passed, 0 failed
node ../pi-eyg-codemode/pi-simple-world-model/bin/world_lint.mjs
node ../pi-eyg-codemode/pi-simple-world-model/bin/world_verify.mjs --all
grep -c '"cid"' spec/ir_suite.json      # the suite pins one expected CID per constructor
```

Plus, in prose: which CID does this not change; which checker refusal makes the guarantee real;
which tier of the ladder the change claims; and what in the mirror can now say about it.
