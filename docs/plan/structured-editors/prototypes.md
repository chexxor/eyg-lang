# two additional editor prototypes — milestone plan (DRAFT, selection pending)

Level 2 of 3 (PLAN.md §4). This plan owns the work items of goal tasks
`next-two-editors-scope` and `next-two-editors-m0`: two additional editor
prototypes at M0 depth, selected by the operator from the source doc's
"Paradigms worth considering" table (source §2; `SOURCE.md` line 162).

**Status: DRAFT — selection PENDING (open decision O3, PLAN.md §8.1).** The
candidate analyses below are decision material. The plan is finalised - two
candidates selected, work items committed, Review filled in - after the
operator's ruling. **No prototype code starts before that.**

## Why this exists

D5 (PLAN.md §8) expanded the scope on 2026-12-15: two additional editor
prototypes at M0 depth. The source document defines exactly three editors;
its §2 table lists further paradigms worth considering. The goal adds two of
them, operator-selected. The four candidates in the goal's task list are the
four rows below that the trio does not already cover: the trio covers
projectional/cells (lattice), core IR + projection (lattice), structural text
(weave), and the modality spectrum is a cross-cutting concern all three carry.

## The candidates (source §2, costs verbatim)

| # | paradigm | core bet | reference | source's cost note |
|---|---|---|---|---|
| A | tile-based hybrid | terms -> tiles (delimiter groups) -> shards; regroup after each edit | tylr | "Low alienation, hard regrouping logic" |
| B | typed holes / gradual structure | every intermediate state is a legal term with holes | Hazel/Hazelnut | "Requires bidirectional typechecking" |
| C | live/notebook coupling | editor and running system are the same surface | Enso, EYG's shell | "Very high; needs effect story" |
| D | grammar-generated editor | derive the editor from the grammar, no annotation | Sandblocks, Freon | "Great for many languages, weakest UX" |

## Candidate analyses (M0 depth, grounded in this repo's assets)

### A. tile-based hybrid (tylr)

- **M0 shape**: a text document whose tree is tiles - delimiter groups
  (parenthesised expressions, record literals, list literals) - with shards
  inside; an edit regroups only the affected tiles. The document stays text
  (like weave), but the editing unit is the tile, not the node.
- **Reuses**: weave's lossless CST for the text surface and spans; morph
  `Editable` for the tile tree.
- **Risk**: the regrouping logic is the source's named difficulty; M0 would
  have to prove regrouping after an edit, not just tile rendering.
- **Kill signal**: after one edit, does regrouping restore the tile
  partition of the whole document (round-trip property on the corpus)?

### B. typed holes / gradual structure (Hazelnut)

- **M0 shape**: the document is always a legal IR term containing explicit
  holes; editor operations (fill, split, abstract) move terms through holes
  so every intermediate state is representable and classifiable by the
  checker (complete vs incomplete).
- **Grounding in this repo**: the IR already carries the hole as a first-
  class node - `Vacant` in `Expression` (`packages/gleam_ir/src/eyg/ir/
  tree.gleam`); the corpus holds `09_hole.eyg` ("vacant hole through a
  lambda", parse-only); the checker already classifies incomplete code
  ("code incomplete"). The bidirectional substrate exists: the checker's
  mismatch reports carry the requirement origin (the type a position needs
  before the value supplied).
- **Reuses**: morph `Editable`/`Projection` (the lattice base); the checker;
  the corpus hole program.
- **Risk**: M0 must keep every intermediate state legal - a hole-filling
  operation that can produce an ill-typed term without flagging it fails the
  paradigm's bet.
- **Kill signal**: is every intermediate editing state a legal IR term, and
  does the checker classify each one (complete vs incomplete) without a new
  pass?

### C. live/notebook coupling (Enso)

- **M0 shape**: sequential cells sharing state; editing a cell re-evaluates
  downstream cells in place and the value updates where it appears.
- **Reuses**: lever's pure pipeline (`run.gleam`: text -> IR -> value);
  lattice cells.
- **Risk**: the source rates it "very high; needs effect story", and this
  repo deliberately does not run effectful code in editors (the large editor
  "deliberately won't run effectful code" - source scorecard). At M0 the
  prototype could only prove the pure slice - which is exactly what lever M1
  already proved (edit-to-value synthesis with provenance). Marginal value
  over lever is the question, and the effect boundary is the hard part the
  source names.
- **Kill signal**: does a live cell edit propagate to every value that
  depends on it (provenance-complete in-place updates) on the pure corpus?

### D. grammar-generated editor (Sandblocks)

- **M0 shape**: an editor tree generated from the grammar / IR node
  inventory with no hand-written per-node annotation - every constructor
  gets a generic cell from the generator.
- **Grounding in this repo**: lattice M0's kill-signal datum already answers
  part of this paradigm: "no node needed hand-written per-node code (3 core
  editors pure structural, all 18 non-core constructors share one
  grammar-cell editor; corpus totality 32/32)". A generated editor is the
  natural extension, so the marginal cost is the lowest of the four.
- **Risk**: the source rates it "weakest UX"; the interesting M0 question is
  coverage and fidelity of generation, and lattice already demonstrated the
  dispatch datum - a full prototype partly re-proves it.
- **Kill signal**: does the generator cover 100% of IR constructors at
  M0 fidelity (every node renderable + editable from generated cells
  alone)?

## Delegate lean (decision material, NOT a ruling)

**B (typed holes) + A (tile-based hybrid).** B is the paradigm the trio does
not cover at all and the one the source's own recommended combination
includes (source line 175: "core IR + projection + hole-based gradual editing
+ a modality spectrum"); the `Vacant` node and the checker's incomplete-code
classification mean the M0 bet is testable on existing assets. A is a
genuinely different editing model (regroup-after-edit) with low alienation,
and weave's CST is reusable. D has the lowest marginal cost but lattice M0
already demonstrated its central datum; C is the most redundant with lever and
the source rates its cost highest. The operator picks any two.

## Work items (finalised after the ruling)

- **P0.1** - selection recorded in PLAN.md §8.1 (O3 ruled) and here.
- **P0.2** - this plan finalised: work items for the two selected prototypes
  (M0 scope, learn-or-kill signal, gate per prototype), Review filled in.
- **P0.3** - prototype 1 at M0 depth on the corpus; signal recorded; gates.
- **P0.4** - prototype 2 at M0 depth on the corpus; signal recorded; gates.

## Review

(empty - filled when the selection is ruled and the plan is finalised,
before any prototype work item starts)