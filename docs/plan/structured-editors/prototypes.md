# two additional editor prototypes — milestone plan (DRAFT, selection pending)

Level 2 of 3 (PLAN.md §4). This plan owns the work items of goal tasks
`next-two-editors-scope` and `next-two-editors-m0`: two additional editor
prototypes at M0 depth, selected by the operator from the source doc's
"Paradigms worth considering" table (source §2; `SOURCE.md` line 162).

**Status: FINAL 2026-12-15 — selection ruled: B (typed holes, Hazelnut) + A
(tile-based hybrid, tylr); the operator approved the recommendation (PLAN.md
D8, §8.1 O3).** The candidate analyses below remain the decision record —
including the two NOT built (C, D), mirrored in
`notes/structured-editors-future-options.md`. Work starts at P0.3.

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

## Work items (finalised 2026-12-15 after the ruling)

- **P0.1** - DONE 2026-12-15: selection recorded (PLAN.md §8.1 O3 ruled
  B + A; D8 carries the F5/F6/gate.sh rulings).
- **P0.2** - DONE 2026-12-15: this plan finalised (below); Review filled.
  No prototype code exists before this point.
- **P0.3 — typed holes prototype (Hazelnut), M0 depth.** Shape: the document
  is an IR term with explicit `Vacant` holes; the operations fill, split and
  abstract move terms through holes so every intermediate state stays a legal
  IR term; the analysis pass classifies each state (complete vs "code
  incomplete"). Reuses: morph `Editable`/`Projection`; the analysis pass;
  corpus `09_hole.eyg`. Package shape: a new `packages/` package following the
  lever/lattice pattern, dependencies limited to what those already use - a
  new external dependency is an escalation, not a detail. Demo on the corpus:
  hole-bearing programs edited through the prototype, one program per
  operation. **Learn-or-kill signal:** is every intermediate editing state a
  legal IR term, and does the checker classify each one without a new pass?
  Gate: `bin/agent/gate.sh` on every touched package.
- **P0.4 — tile-based hybrid prototype (tylr), M0 depth.** Shape: a text
  document; the tile tree is delimiter groups (shards inside); an edit
  regroups only the affected tiles, and regrouping must restore the partition
  of the whole document. Reuses: weave's lossless CST for the text surface and
  spans. Same package-shape rule as P0.3. Demo on the corpus: programs edited
  through the tile layer, round-trip after edits. **Learn-or-kill signal:**
  after one edit, does regrouping restore the tile partition of the whole
  document (round-trip property over the corpus)? Gate likewise.

## Review

- 2026-12-15, delegate (P0.3 executed, task `next-two-editors-m0`):
  typed-holes prototype built at M0 depth as `packages/holes/` (javascript
  target; deps gleam_stdlib + the in-repo eyg_ir, eyg_parser, eyg_analysis -
  no new external dependency; registered in CONTRIBUTING.md's javascript
  list). The document is the IR term itself (`ir.Node(Expression(Nil))` with
  `Vacant` holes); `fill`, `abstract` and `split` are pure and `fill_by_name`
  reuses `ir.link.fill` (the declared-hole form the checker's extern table
  names); classification is `eyg_analysis`'s checker reused with no new pass
  (`classify` splits the reports into `Todo` and everything else).
  **Kill signal: SURVIVES.** Evidence over the 32-program corpus snapshot
  (generated from the manifest by `generate/corpus_snapshot.sh`): 15849
  abstract/fill + 8282 split/refill round trips over every position of every
  program; 2351 intermediate states classified by the checker, whose `Todo`
  reports are exactly the document's holes; 736 Lookup boundaries (the
  realistic imports - the same boundary `eyg check` carries). Gate:
  `bin/agent/gate.sh holes` PASS (pass=2 fail=0, 69s); audit.sh exit 0.
  Demos: 09_hole fill (incomplete -> complete), abstract, split scaffold,
  text entry + declared-hole fill. Two deviations from the plan's letter,
  recorded: (1) morph `Editable`/`Projection` is NOT the M0 document -
  `from_annotated` panics on bare cons/extend/overwrite and carries the F5
  destructuring gap, and the plan's Shape names the IR term, so morph
  projection stays a host concern (post-M0, as lattice demonstrated). (2) The
  classification sweep is exhaustive over small/medium/realistic and strided
  (32) over the large class: the large programs are 2400-3250-position chains
  and a full sweep is quadratic - one program alone timed out at 300 s before
  the sweep split into legality (every position, no inference) +
  classification (scheduled positions). Legality and round trip still cover
  every position of every program.

- 2026-12-15, delegate (finalisation, task `next-two-editors-scope`):
  selection ruled by the operator - **B (typed holes) + A (tile-based
  hybrid)**, recommendation approved (PLAN.md D8). Plan finalised before any
  prototype code: P0.3/P0.4 carry the M0 scope, reuse list, kill signal and
  gate for each prototype; the package-shape rule (new package, no new
  external dependency without escalation) is stated so the escalation boundary
  is explicit before work starts. The four candidate analyses above remain the
  decision record, including the two not built (C, D) - mirrored in
  `notes/structured-editors-future-options.md` so a future extension does not
  re-derive them. Self-review per PLAN.md §4 (no scope- or cost-changing
  revision, so self-review is the review): the plan follows the
  lever.md/weave.md/lattice.md pattern (work items, signals, gates, Review);
  the M0 depth contract comes from D5; the kill signals are the source doc's
  own cost notes turned into falsifiable questions.

- 2026-12-15, delegate (P0.4 executed, task `next-two-editors-m0`):
  tile-based hybrid prototype built at M0 depth as `packages/tiles/`
  (javascript target; deps gleam_stdlib + the in-repo eyg_parser only - no new
  external dependency; registered in CONTRIBUTING.md's javascript list). The
  document is text partitioned into delimiter-group tiles (shards inside,
  nested tiles inside those); `scan` runs over the lexer's token stream and is
  TOTAL - text with unmatched delimiters is not rejected, its openers are
  recorded as `Opener`s and stray closers as `Mismatch`es (the tile paradigm's
  incomplete state, the analogue of the typed holes' `Todo`); `replace_content`
  + `regroup` are the edit, `check_partition` the partition invariant, and
  `locality` the preservation guarantee. The CST is reused as a datum only
  (the corpus sweep asserts every program is CST-representable) - the tile
  layer does not need it, and an edited document need not parse for the tile
  layer to say something true.
  **Kill signal: SURVIVES.** Evidence over the 32-program corpus text snapshot
  (`generate/corpus_text_snapshot.sh`): every program scans to a valid,
  clean partition and is CST-parseable; 2856 no-op tile edits (every tile of
  every program, shard replaced by its own bytes) regroup to the byte-exact
  original document; 2856 length-change edits (shard + one byte) regroup to a
  valid partition with locality preserved - every untouched tile still there
  at its own span (before the edit) or shifted span (after). Gate:
  `bin/agent/gate.sh tiles` PASS (pass=2 fail=0, 93s). Demos: a record-literal
  shard edit on small/04 (before/after tile text), and the incomplete state on
  small/01 with one closer deleted (openers name the position).
  Three findings recorded, each caught by the tests before commit: (1) the
  first scan duplicated the parent on the stack when closing a nested group
  (`[grow(parent, tile), ..rest]` re-added the parent already at rest's head),
  which broke nesting and duplicated openers - fixed to consume the parent;
  (2) a mismatched closer now consumes the innermost group instead of leaving
  a phantom opener behind; (3) `locality` was O(old x new) per edit - quadratic
  per program on the 1211-tile tower - and mis-shifted tiles before the edited
  region; rewritten as a single forward merge walk (expected spans are
  non-decreasing for any delta, so one cursor suffices), which also fixed the
  suite's runtime from >400 s (timeout) to 72 s. The scan bug and the locality
  bug are why the corpus sweep exists: both passed the hand-built unit tests
  and failed only at corpus scale.