# Structured editors effort — effort plan

Level 1 of 3. This document owns scope, ordering and decisions. Milestone plans
(`trunk.md`, `lever.md`, `weave.md`, `lattice.md`, same directory) own work-item
breakdowns. Work items are tracked in the goal task list; commit messages name
their item id.

## 1. Purpose

Build three structured editors for EYG as experiments in program editing. Each
probes a different answer to "where does the edit happen":

| editor | edit happens on | host | bet |
|---|---|---|---|
| `lever` | the output / values | web browser (pure core, port-ready) | programmers think in examples |
| `weave` | the text | host editors via LSP (VS Code first) | programmers won't leave their editor |
| `lattice` | the tree | web browser (pure core, TUI-port-ready) | programmers accept the tree if it looks right |

Depth contract: each editor reaches **working-prototype depth** — its M0/M1
milestones from the source plan, with the learn-or-kill signal recorded and the
editor demonstrated on the benchmark corpus — and then **M2 depth** (operator
expanded the scope 2026-12-15, decision D5). M3–M4 and user studies remain out
of scope: confirmed after this effort, not assumed here.

## 2. Source of truth

`SOURCE.md` in this directory is a snapshot of the plan conversation
(`~/Downloads/making a structured code editor extension is VS Codium.md`,
2026-12-13), copied so the effort is self-contained. The source document is the
authority on design; where this plan and the source disagree, the source is
right and this plan is the bug — fix it here, in the same commit.

## 3. Working agreement

- Worktree `/home/chexxor/Git/eyg-structured-editors`, branch
  `feat/structured-editors`, off local `chexxor` @ `6dad0fcc` (2026-12-15).
  One branch for the whole effort. **Local commits only** — push, merge and
  publish are the operator's acts.
- Toolchain and gates, per `AGENTS.md` definition of done:
  `bin/agent/gate.sh <pkg>` PASS on every touched Gleam package;
  `eyg script entry.eyg` from the repository root with 0 failed when
  `eyg_packages/` changed; `bin/agent/audit.sh` exit 0; snapshot diffs read
  line by line (the `snapshot-review` skill governs).
- Editor cores are pure (no I/O); hosts are shells. IR (`.eyg.json`) is the
  canonical document for lever and lattice; weave keeps `.eyg` text.
- Escalate, do not guess: new effects, new `gleam.toml` dependencies, changes
  to `spec/ir_suite.json` or `spec/evaluation/`, policy defaults in
  `eyg_packages/overlay/policy.eyg`, reading `.env.eyg` → stop and ask.
- License gate before any reuse of external code (this repo is Apache-2.0).

## 4. Planning process (the rule)

1. **Effort level** — this document. Updated at every milestone boundary and
   whenever a decision changes.
2. **Milestone level** — one plan file per work package. It breaks the package
   into work items, each naming its learn-or-kill signal and the gate that
   proves it. Written **before** the package's work starts.
3. **Work item level** — the goal task list plus commits.

**Rule: no work item starts before the milestone plan that contains it exists
and its Review section is filled in** (date, reviewer, decisions). A milestone
closes only when its learn-or-kill signal is recorded in the plan and the
Review section is updated. Scope- or cost-changing revisions go to the
operator for review; other revisions are self-reviewed and the reasoning is
recorded in the document.

## 5. Order

Strictly sequential: **trunk → lever → weave → lattice**. Each app is finished
(M0+M1 demonstrated, findings written, milestone closed) before the next
starts. See decision D2 for why lever goes first even though the source doc
argues weave-first.

With M2 in scope (D5), each editor's M2 follows its own M1, and the editor
order still holds for work that has not started. One exception, recorded
2026-12-15: weave-m1 was in flight when the scope expanded (W1.3 measurements
in hand, tree clean at 8d16f946), so it completes first; then lever-m2, then
weave-m2, then lattice M0 → M1 → M2, then the two prototypes. Interrupting a
mid-milestone to re-order would throw away measured signal; the rule binds
work items that have not started.

## 6. Work packages

### 6.1 trunk (source §4, "the shared trunk")

Deliverables: benchmark corpus (20–30 EYG programs: small ~10 nodes, medium
~200, large 2–5k) with a selection harness; navigation spec (screen order vs
tree order) with property tests (up-then-down identity, no dead ends, no
unreachable nodes); command vocabulary (`selectParent`, `wrap`, `split`,
`abstract`, `gotoHole`) that all three editors share; basic perf harness
(keystroke→render, edit→typecheck on the corpus). `morph` is extended, not
forked. The source's evaluation-protocol document is out of scope at prototype
depth (no user studies).

### 6.2 lever — output-directed editor (first app)

Values rendered from IR become handles; a pointer edit synthesizes the code
edit that makes it true. Provenance scheme after Sketch-n-Sketch.

- **M0**: render EYG IR values as interactive widgets in the browser; no
  editing. Signal: can every `gleam_ir` value be rendered generically?
- **M1**: provenance tracing — drag/field edits patch constants, then record
  field and list element lenses; preview before apply; one drag = one undo.
  Signal: is provenance tracing through `apply`/`let` tractable?
- **M2** (D5): browser-demonstrate the list/constant lenses on the corpus
  (M1 closed with them unit-tested but browser-undemonstrated) and log the
  ambiguity rate for naive edits. Signal (source §lever M2): *how often is
  the naive edit ambiguous?* Note: M1 already built the record/list lenses
  the source places at M2 — M2 is their demonstration plus the rate, not new
  lens code.
- Pitfalls the milestone plan must honour (source §1): canvas is never the
  only surface (code pane always visible); no tracing through optimizing
  evaluation; no effect re-runs on drag; ≤4 lens kinds initially; inferred
  edits always shown as a diff before apply.

### 6.3 weave — structural editing over text (second app)

`.eyg` text stays the document; structure is an affordance layer served by one
LSP server. Design target: Deuce (widgets over text, shift-to-reveal, escape
to plain text).

- **M0 (kill gate)**: lossless CST for `.eyg` + round-trip property tests on
  the corpus. The current parser drops comments; until round-trip holds, stop
  and report rather than work around.
- **M1**: LSP with diagnostics + inlay hints, VS Code adapter, structural
  selection (expand/shrink). Signal: is IR↔CST mapping fast enough for
  per-keystroke use? VS Code/VSCodium is not installed on this host, so the
  adapter demonstration uses the headless-adapter-test path weave.md permits.
- **M2** (D5): transformation surface (a subset of the trunk command
  vocabulary — `wrap`/`split`/`abstract` — served as LSP custom requests over
  the CST) plus the selection property tests (up-then-down identity, no dead
  ends) across the VS Code adapter and the headless host. Signal (source
  §weave M2): *does expand-shrink satisfy "up then down = identity" as a
  property test?*
- Emacs/Neovim adapters and dependency analysis are M4 and out of scope here.

### 6.4 lattice — projectional workbench (third app)

The tree is the only truth; notation per node is a choice, not a fixed
rendering. Built on `morph` (`Editable`, `Projection`, `Buffer`).

- **M0**: cell framework + editors for the 3 core IR nodes (`lambda`, `apply`,
  `let`), IR-only storage. Signal: is a cell tree expressible without
  per-node imperative code?
- **M1**: sugar editors on `Editable` + zipper navigation with property tests.
  Signal: do the navigation invariants hold (screen-order, up/down inverse, no
  dead ends)?
- **M2** (D5): notation registry + three notations (text, table, diagram) +
  layout sidecar. Signal (source §lattice M2): *does a notation switch
  preserve selection and undo correctly?*
- Structural diff and three-way merge are M3–M4 and out of scope here.
  Keyboard-first plus icons/menus (EYG's own lesson: keys alone are not
  discoverable).

### 6.5 two additional editor prototypes (M0 depth)

The source document defines exactly three editors. The goal adds two more
prototypes at M0 depth, selected by the operator from the source's "Paradigms
worth considering" table (candidates: tile-based hybrid per tylr, typed holes
per Hazelnut, live/notebook coupling per Enso, grammar-generated per
Sandblocks). The selection is open decision O3 (§8.1) and must be confirmed
before prototype work starts; a milestone plan for the two prototypes is
written and reviewed before any prototype code.

## 7. Definition of done (per package)

- Gates pass (commands in §3), on every target the package supports.
- Demonstrated on the benchmark corpus with recorded evidence: commands run
  plus observed output, or the browser harness driving the demo.
- One-page findings document in this directory: what was built, what was
  measured, the learn-or-kill signal and its outcome, what would be done
  differently.
- Milestone plan Review section updated; status board below updated.

## 8. Decisions log

| id | decision | trade-off | date |
|---|---|---|---|
| D1 | The trio is lever/weave/lattice as planned; weave stays host-editor-based (not browser). | Operator confirmed; the browser preference cannot cover weave by design. | 2026-12-15 |
| D2 | lever first, against the source doc's weave-first ordering. | Source: weave's LSP+CST work is reused by the others. Chosen anyway: lever is browser-first (operator preference), needs no CST (weave's unproven gating prerequisite), and reuses IR + interpreter + morph. weave's CST risk stays explicit as its M0 kill gate. | 2026-12-15 |
| D3 | Prototype depth = M0/M1 per editor; full depth confirmed afterwards. | Avoids a ~35-week unconfirmed contract; keeps learn-or-kill value early. | 2026-12-15 |
| D4 | Pure cores, hosts as shells; lever+lattice web-hosted; weave's first host is VS Code. | Portability to TUI/desktop is an architectural requirement (source §1C), so editor logic never touches I/O. | 2026-12-15 |
| D5 | Scope expanded 2026-12-15 (operator): M2 depth for all three editors, two additional editor prototypes at M0 depth, editor usage guide. | Source-estimated ~7-10 extra weeks; the operator chose a longer horizon over early close. Supersedes D3 for M2; M3-M4 stay out. | 2026-12-15 |
| D6 | Quality bar: every milestone closes with gate.sh PASS on touched packages, audit.sh exit 0, a Review entry, the learn-or-kill signal and one-page finding committed, and evidence (commands + observed output) committed. No task complete on assertion alone. | Slower per-milestone close; the operator asked for all editors "without being sloppy", and the independent auditor checks evidence, not claims. | 2026-12-15 |
| D7 | O4 ruled: **B** — pure demo programs join the benchmark corpus; the goal's "20-30 programs" range is superseded (the corpus becomes 32). | Operator approved the recommendation 2026-12-15. The tracer needs zero changes (pure list literals already trace, provenance_test.gleam:41); the demos are manifest-selectable as-is; the cost is mechanical (manifest rows, weave snapshot regen, parser-suite re-run). Per the L2.3 finding the programs must exhibit shared use — that is where the naive edit is ambiguous. | 2026-12-15 |
| D8 | Rulings recorded 2026-12-15 (operator approved all four recommendations): O3 = **B + A** (typed holes + tile-based hybrid prototypes); F5 = **B for now** (proceed with the finding; the carve-out + pin stay; the long-term path is A — fix morph, then delete both — triggered by the first editor that needs destructuring navigation); F6 = **deferral confirmed** (the coverage skip stays until `to_annotated` is stack-safe; triggered by the first program needing round-trip above depth 200); gate.sh format-check fault = **fix approved** (worktree half applied here; the main-repo half is the operator's act). | Options not built (C live/notebook, D grammar-generated) and the deferred fix paths are recorded in `notes/structured-editors-future-options.md` so a future extension does not re-derive them. | 2026-12-15 |

## 8.1 Open operator decisions

Recorded per the plan-completeness rule; each is ruled on or deferred with a
trigger before the work item that needs it (task `operator-decisions`).

| id | decision | state | trigger |
|---|---|---|---|
| O1 | gleeunit dev-dependency for editors/perf smoke tests | deferred | when a perf smoke test first needs it (the trunk harness runs without it) |
| O2 | morph walk-closure extension timing | deferred | when lattice M1 (zipper navigation) or another editor first needs it |
| O3 | which two editor prototypes to build (source's paradigms table) | **ruled 2026-12-15: B + A** — typed holes (Hazelnut) + tile-based hybrid (tylr); operator approved the recommendation (see D8) | prototypes.md finalised with the two work-item pairs; no prototype code before its Review (P0.2) |
| O4 | lever M2 coverage: extend the shadow tracer to builtins, or add pure list/constant demo programs to the corpus | **ruled 2026-12-15: B** (operator approved the recommendation; see D7) | pure demo programs join the corpus; L2.2 proceeds on them; the cost includes manifest rows, weave snapshot regen (30→32) and a parser-suite re-run |
| O5 | weave M3 command-surface expansion: digest of `.ai-work/structured-editors/weave-research-notes.md` (research agent, 2026-12-16) into `weave.md`'s M3 work items - the 10-command floor (incl. `clear` and the chain tier `insertMember`/`removeMember`), one effects semantic command (`install-handler`), the imports file tier, and the HUD as one transform table rendered three ways | **pending operator review** (2026-12-16) | no M3 work item starts before the review (PLAN.md §4); substrate recommendation: floor on `gleam_parser/transform.gleam`, morph's analysis-aware insert family only for well-typed slots (already a `gleam_cli` dependency; no new dependency edge) |
| — | LSP server home for weave M1 | **resolved by delegate**: `gleam_cli` (JS-only, bun — the runtime a VS Code adapter spawns; already depends on `eyg_parser` with the CST, `eyg_analysis`, `eyg_interpreter`; no new package, no new dependency, no escalation). The `packages/weave` split stays deferred; a separate package would be a new `gleam.toml` and needs an explicit operator flag. | revisit if the LSP outgrows `gleam_cli` |

## 9. Status board

| package | milestone plan | status | findings |
|---|---|---|---|
| trunk | `trunk.md` | complete 2026-12-15 (Review filled in) | `editors/perf/README.md` + trunk.md Review: repeatability answer, morph walk-closure finding |
| lever | `lever.md` | **complete 2026-12-15** (M0+M1+M2, Review filled in): L2.3 ambiguity rate measured (b864cc5e); O4 ruled **B** (D7 — pure demo programs join the corpus, c62f22fe/015432d0); L2.2 browser demonstration PASS on both demo programs + weave snapshot regen (1a288ecf); M3 parameterization/chooser named future work | `lever.md` Review: all 8 value constructors render; 25/30 corpus; no package resolution in browser scope; M1 provenance tracing tractable for the pure subset, browser-editable surface is pure record programs; L2.3: multi-edit ambiguity 0 (provenance pins the naive edit), ambiguity lives in shared use (R2) and value duplication (R3); traceable corpus surface is 2 gestures, so demo programs exhibit sharing; L2.2: constant lens + shared-scope edit demonstrated in the browser — one gesture changed both lists (R2 phenomenon without a chooser) |
| weave | `weave.md` | **complete 2026-12-15** (M0+M1+M2): M0 kill gate PASSED 30/30; M1 (LSP + type diagnostics + W1.3 measured LEARN + structural selection + VS Code adapter & inlay hints); M2 (W2.1 command-level up-then-down identity, 77 anchors; W2.2 wrap+abstract over the CST, 32-program corpus property; W2.3 document sync + transform commands + 15/15 stdio demo; source principles/pitfalls re-read at close, M2 signal recorded YES); corpus re-run over 32 programs in weave.md Review | `weave.md` Review: lossless CST in `gleam_parser`, span-slicing render; IR spans overlap + trailing-let empty span → top-down partition, orphan hoisting (lossless, nesting degraded); `ir->cst` deferred to M1; hermetic corpus snapshot; W1.3 single-pass `claim` build optimization ~2.5-2.9x JS, regression ceiling asserted; W1.1 `eyg lsp` pure protocol core + stdio shell, 7/7 stdio demo PASS on corpus incl. the checker's type mismatch; W1.4 selection = path algebra, anchored round trip 30/30, span-degradation quantified (68% own-start-reachable); W1.5 inlay hints (let defs + apply args) + zero-dependency adapter, end-to-end stdio demo 13/13; M2: up-then-down = identity YES at both layers (algebra 32/32 + command-level 77 anchors); wrap/abstract refuse rather than guess (M0 contract per result; reserved names refused, F4); document sync was the hidden prerequisite the M1 demos masked - closed in the extension; `split` stays the recorded commands.md gap; M3 secondary-edit analysis is what turns refusals into edits; M3 command-surface plan written 2026-12-16 (weave.md M3 section; O5 - operator review pending) |
| lattice | `lattice.md` | **complete 2026-12-15** (M0+M1+M2, Review filled in): M0 kill gate LEARN (32/32 representable, cell framework + 3 core editors + IR-only storage, 36 tests); M1 sugar editors + navigation property suite (40 tests) + headless demo over all 32 programs; M2 notation registry + three notations + layout sidecar - M2 signal: notation switch preserves selection and undo (suite 86 passed, gate.sh lattice PASS, 4decc9e9) | lattice.md: L0.1 findings F1 (destructuring round trip renames the base to `$` - stability holds, byte identity is morph's boundary) + F2 (whole-tree walk over-classifies; dispatch simulation is the accurate predicate); M0 kill-signal datum: no node needed hand-written per-node code (3 core editors pure structural, all 18 non-core constructors share one grammar-cell editor; corpus totality 32/32); L0.3 no-op-edit-is-the-identity holds over every lens of every representable program; M1/M2 findings: F5 (destructuring navigation gap - carve-out + pin in the property suite), F6 (`to_annotated` exceeds the JS stack on deep chains - coverage skips >200 depth with a printed skip, trigger recorded) |
| guide | `guide.md` | **complete 2026-12-15** (G0.1-G0.4): `USING.md` built around `04_record`; every instruction executed on this host (example build check + the three headless walkthroughs); VS Code/browser paths documented and marked not-executed (no VS Code/browser session on this host) | `USING.md` + guide.md Review: walkthrough evidence committed (lever EDIT DISCIPLINE PASS; weave 8 PASS; lattice 86 passed, `M1 DEMO small/04_record positions=9 lenses=3 errors=0`); guide findings: weave `selectNode` selects the innermost node (delivered behaviour asserted, not the ideal record span); lattice browser curated set excludes 04_record (headless is its demo evidence) |

## Review

- 2026-12-15, delegate (plan-revision, task `plan-revision`): PLAN.md revised
  to the expanded scope (D5, D6): M2 depth for lever/weave/lattice in scope,
  two additional prototypes at M0 depth (§6.5), editor usage guide; D3
  superseded for M2. §5 ordering updated for the mid-flight weave-m1
  exception; open operator decisions recorded in §8.1 (O1-O4 deferred with
  triggers, LSP home resolved to `gleam_cli`). Milestone plans: `lever.md` M2
  section, `weave.md` M2 section + headless-adapter note + layout resolution,
  `lattice.md` created (M0-M2). Committed before any M2/lattice/prototype
  work starts, per the plan-completeness rule.
- 2026-12-16, delegate (M3 digest, task n/a - operator support): the research
  agent's weave command-surface notes
  (`.ai-work/structured-editors/weave-research-notes.md`) are digested into
  `weave.md`'s new M3 work items (Review entry there records what the digest
  changed); `commands.md` gained a "planned expansion" section; O5 added to
  §8.1. Scope- and cost-changing, so it goes to the operator for review before
  any M3 work starts (§4); the IR-shape claims behind the floor were re-verified
  against this tree's `gleam_ir` before being written into the plan. No code
  touched; corpus file `small/04_record.eyg` restored (an editor experiment had
  been saved into it - the same class of incident as the 2026-12-15 lever
  breakage).