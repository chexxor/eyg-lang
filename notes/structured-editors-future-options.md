---
name: structured-editors-future-options
description: Prototype candidates not built and deferred fix paths from the three-editors effort - what each would cost and what would trigger picking them up.
date: 2026-12-15
---

# Structured editors - options kept for future work

The effort (`docs/plan/structured-editors/`, branch `feat/structured-editors`)
built two additional prototypes selected 2026-12-15 (PLAN.md D8): **typed
holes (Hazelnut)** and **tile-based hybrid (tylr)**. This note records the
options NOT taken, so a future extension does not re-derive them. Full
analyses live in `docs/plan/structured-editors/prototypes.md`.

## Prototype candidates not built

### C. live/notebook coupling (Enso)

Editor and running system are the same surface: sequential cells share state,
editing a cell re-evaluates downstream cells in place.

- Why not: mostly redundant with lever M1, which already proved edit-to-value
  synthesis with provenance (preview before apply, one gesture = one undo). At
  M0 depth a notebook prototype could only prove the pure slice - the hard
  part is the effect story (the source rates it "very high; needs effect
  story"), and this repo deliberately does not run effectful code inside
  editors. High cost, low marginal learning.
- Reuse path if picked up: lever's `run.gleam` pipeline (text -> IR -> value)
  is the evaluation engine; lattice cells are the display; the missing piece
  is an effect story - which is a language decision, not an editor one.
- Trigger: the operator wants live evaluation in editors AND an effect policy
  for editor-hosted evaluation exists.

### D. grammar-generated editor (Sandblocks/Freon)

Editor derived from the grammar with no hand-written per-node annotation.

- Why not: lattice M0's kill-signal datum already answered its central
  question - no node needed hand-written per-node code (3 core editors pure
  structural, all 18 non-core constructors share one grammar-cell editor,
  corpus totality 32/32). A full prototype would largely re-prove that datum,
  and the source rates the paradigm "weakest UX".
- Reuse path if picked up: lattice's cell dispatch is the generation target;
  the generator would replace the hand-written core editors with grammar
  output. The interesting open question is fidelity at sugar levels, not
  coverage.
- Trigger: a second language (or a large grammar change) makes hand-written
  per-node editors expensive - then generation pays for itself.

## Deferred fix paths

### F5-A: morph destructuring navigation (ruled B-for-now 2026-12-15)

The navigation property suite carves 7 destructuring programs out of I1/I3 as
a documented, pinned exception (`destructuring_programs_drift_test` pins the
set). Long-term path A: fix the reverse direction (`to_annotated`) plus the
AssignField/AssignPattern granularity pair in morph, then delete the carve-out
and the pin. Trigger: the first editor that needs destructuring navigation.
Until then the pin fails if behaviour changes - the gap cannot rot silently.

### F6: stack-safe `to_annotated` (deferral confirmed 2026-12-15)

`morph`'s `to_annotated` exceeds the JS stack on deep chains (finding:
large/01_chain, depth 1501; the 27 programs <= 108 objects round-trip; the 5
large programs span 1205-1626 objects). The lattice coverage test skips
round-trip above depth 200 with a PRINTED skip line - a documented boundary,
not a workaround. Deferral confirmed because it is a JS runtime stack limit
in a recursive fold, not a correctness bug, and no editor in scope renders
programs that deep. Trigger: the first program needing round-trip above depth
200. Fix shape: iterative/explicit-stack fold (the BEAM target does not have
the problem).

## The gate.sh format-check fault (fix approved 2026-12-15)

`bin/agent/gate.sh` runs `gleam format --check src test` inside a subshell
that is part of an `&&`/`||` list, where `set -e` is disabled - a format
failure prints but cannot fail the gate. Observed twice for real (the parser
corpus snapshot and lever's ambiguity test were unformatted while the gate
reported PASS; fixed in 018d31fa). Approved fix:
`gleam format --check src test || exit 1`. The worktree half is applied on
this branch; **the main-repo (chexxor) half is the operator's act** - until
then the main repo's gate keeps the same fault.