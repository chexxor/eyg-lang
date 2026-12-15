# lattice — milestone plan

Level 2 of 3. Parent: `PLAN.md` §6.4. Work items map to goal tasks
`lattice-plan` (this document), `lattice-m0`, `lattice-m1`, `lattice-m2`.

## Scope

The third app: a keyboard-first, cell-based projectional editor in the MPS
tradition (source §3). The IR (`.eyg.json`) is the only truth; the notation
for each node is a *choice*, not a fixed rendering. Host: web (Gleam/Lustre
app, like lever) — the pure core stays host-agnostic so a TUI can be a second
consumer later (source principle 6); no TUI in this scope.

- **M0** (task `lattice-m0`, **KILL GATE**): cell framework + editors for the
  3 core IR nodes (`lambda`/`apply`/`let`), IR-only storage. Learn-or-kill:
  *is a cell tree expressible without per-node imperative code?* If the three
  core editors cannot be written as pure IR→cell-tree functions, **stop and
  report** (same rule as the other kill gates).
- **M1** (task `lattice-m1`): `Editable` sugar editors + zipper navigation
  with property tests. Learn-or-kill: *do all navigation invariants hold
  (up/down inverse, no dead ends)?*
- **M2** (task `lattice-m2`, added at plan-revision, PLAN.md D5): notation
  registry + 3 notations (text, table, diagram) + layout sidecar.
  Learn-or-kill: *does a notation switch preserve selection and undo
  correctly?*

Out of scope (PLAN.md D5, source §lattice milestones): M3 structural diff,
M4 three-way merge + TUI, workspace scale (module graph, imports,
cross-module navigation — source's "most expensive" hard problem; recorded as
the known gap, not built here).

## Layout decision (L1, recorded 2026-12-15)

`packages/lattice`, following the lever precedent: new package, web target,
one Lustre app over a pure core.

- **Dependencies are a subset of what the tree already uses**: `gleam_stdlib`,
  `eyg_ir`, `eyg_parser`, `morph`, `lustre`, `gleam_json`. No new external
  dependency → no escalation needed (PLAN.md §7). `gleeunit` as a
  dev-dependency is the repo-wide convention (verified 2026-12-15: present in
  gleam_ir, gleam_parser, gleam_analysis, morph, lever, website); open
  decision O1 covers only *using* it for a perf smoke harness, not its
  presence.
- **`morph` facts, verified against the tree 2026-12-15**
  (`packages/morph/src/morph/`): `editable.from_annotated` /
  `editable.to_annotated` are a bidirectional pair over
  `ir.Node(m) <-> Editable`; `Editable` = `Pattern` (Bind/Destructure) +
  `Expression` (Variable, Block, Call, Function, List, Record, Select, Case,
  …) + `Assignments`; `projection.gleam` carries `Projection`/`Focus`;
  `buffer.gleam` carries `Buffer`/`History` (projection + undo + analysis).
  `editable.from_annotated` **panics on bare `Cons`/`Extend`/`Overwrite`**
  (reachable IR states) — M0 must keep to IR states the corpus actually
  produces, and record any panic hit as a finding, not work around it
  silently.
- The source's "vendor morph" note is moot: morph is already in this tree
  (`packages/morph`, 34+ tests incl. navigation property tests from trunk).

## M0 work items (task `lattice-m0`, kill gate)

- **L0.1 — morph/IR coverage probe (pure, before any app code). DONE
  2026-12-15 (da76b246); see the coverage note below.** Run
  `editable.from_annotated` over the benchmark corpus IR; record which
  programs parse to `Editable` cleanly and which hit the bare-Cons/Extend/
  Overwrite panic paths. Output: a coverage note in the status board. This
  decides which corpus programs the M0 editors may be demonstrated on.
- **L0.2 — cell model + 3 core editors (pure). DONE 2026-12-15; see the
  note below.** `Cell = Constant(text) |
  Property(lens) | Collection(child editors) | Child(editor)` plus
  `editor(ir.Node) -> Cell tree` for `lambda`, `apply`, `let`. Every editor
  is a pure function; no imperative per-node code (the M0 signal). Simple
  leaf variants (variables, integers, strings) get one shared grammar-cell
  editor; anything that would need hand-written code per node is a kill-signal
  datum, recorded.
- **L0.3 — IR-only storage. DONE 2026-12-15; see the note below.** Open
  `.eyg.json` via `eyg_ir` decode, render
  the cell tree, apply edits through one `update` function, re-render. No
  sidecar, no layout file: the document is the IR alone.
- **L0.4 — Lustre app shell + signal recording. DONE 2026-12-15; the kill
  gate is judged LEARN in the Review below.** Minimal app over L0.3
  (open, navigate the 3 core nodes, edit a value, see it re-render);
  demonstrate on the L0.1-covered corpus programs; record the learn-or-kill
  verdict in the Review below. Gate: `bin/agent/gate.sh lattice` PASS.

## M1 work items (task `lattice-m1`)

- **L1.1 — `Editable` sugar editors.** Cells over `morph.Editable` variants
  (Function/Block/Call/Record/List/Case), reusing `to_annotated` for
  edit→IR. The ~15-editor bound from the source pitfalls checklist applies.
- **L1.2 — zipper navigation with property tests.** Navigation over the
  projection (screen order), never the IR (source principle 3). Invariants
  from the trunk navigation spec (`navigation-spec.md`): up-then-down =
  identity, no dead ends, no unreachable nodes. Property tests, not examples.
  **O2 trigger:** if navigation needs morph walk-closure extensions, O2's
  deferral fires — escalate to the operator before building it.
- **L1.3 — buffer integration.** `morph.Buffer` for undo; the analysis rule
  "navigation preserves analysis; only edits invalidate it" (source
  principle 4) enforced and tested; analysis = `gleam_analysis` over the IR.
- **L1.4 — signal + demo.** Run the navigation property suite; record the
  verdict; demo on corpus programs from L0.1's covered set.

## M2 work items (task `lattice-m2`)

- **L2.1 — notation registry.** `Notation = { id, appliesTo, cellTree,
  defaultFor }`; notation is data, not code paths (source principle 2).
  Lookup by node path with a deterministic default.
- **L2.2 — 3 notations.** text (source-like sugar), table (records/lists as
  rows), diagram (case trees). **Notation determinism** (source hard problem
  1): every notation choice is persisted or deterministically derived, and
  the canonical-inverse rule for `extend` chains (which record literal gets
  printed?) is written down as a decision with rationale before L2.2 starts.
- **L2.3 — layout sidecar.** `.eyg.layout.json`: notations, collapse state.
  Disposable but versioned; **must not become load-bearing** — a program
  opens with its defaults when the sidecar is absent (source pitfall).
- **L2.4 — signal + demo.** Property test: switching notation preserves
  selection (same IR path) and undo (buffer unchanged by the switch); demo
  one program shown in all 3 notations on the corpus.

## Pitfalls checklist (source §lattice) — honoured, checked at close

- [ ] Don't rebuild MPS: ~15 editors, not 300 — scope ruthlessly (L1.1).
- [ ] Notation change is explicit and undoable, never implicit (L2.4 test).
- [ ] Workspace resolution is not editing — two subsystems; workspace work
      stays out of scope entirely (no conflation by omission).
- [ ] No private diff format — moot while M3 is out of scope; revisit when
      structural diff is proposed.
- [ ] Sidecar never load-bearing (L2.3).
- [ ] Not keyboard-only: icons/menus alongside keys, both through one
      `update` (L0.4, principle 6).

## Principles (source §lattice, carried verbatim as acceptance criteria)

1. One tree, many projections, zero exceptions.
2. Notation is data, not code paths.
3. Screen order is the navigation truth; tree order is the semantics.
4. Navigation preserves analysis; only edits invalidate it.
5. Every version is expressible as a set of edits over a shared-with-holes
   base. (M3/M4 concern; recorded so M0-M2 do not paint into a corner.)
6. No action is mouse-only or key-only; both paths go through one `update`.

## Order

L0.1 → L0.2 → L0.3 → L0.4 (kill gate) → Review → L1.1-L1.4 → Review →
L2.1-L2.4 → Review. No work item starts before this plan is reviewed and the
previous milestone's Review entry exists (PLAN.md §4). lattice starts only
after weave-m2 per PLAN.md §5.

## L0.1 coverage note (2026-12-15)

**All 32 benchmark corpus programs are representable by
`morph.editable.from_annotated`** - no bare `Cons`/`Extend`/`Overwrite` in
dispatch position anywhere in the corpus IR. The M0 demo surface is the whole
corpus (for the representability question; the 3 core editors' own demo
surface is decided by L0.2's kill signal).

Method: `packages/lattice/src/lattice/coverage.gleam` simulates
`from_annotated`'s dispatch (arm order and patterns copied from the real
arms, with the simplifications argued in the module comment); the snapshot
(`test/lattice/corpus_ir_snapshot.gleam`, generated by
`generate/corpus_ir_snapshot.sh` from `eyg parse`) is decoded and classified;
`coverage_test.gleam` then runs the REAL `from_annotated` on every
representable program, so a misclassification crashes the suite. Evidence:
`coverage: 32 representable, 0 bare`; 6 tests, no failures.

Two findings, recorded not worked around:

- **F1 - the destructuring round trip renames the base to `$`.**
  `to_annotated`'s `pattern_to_annotated` (editable.gleam:273) hardcodes
  `ir.Variable("$")` as the destructuring base and returns `#("$", exp)`, so
  `let person = {...}; let name = person.name` round-trips with `person`
  renamed to `$` - the byte identity fails for the destructuring programs
  (small/04_record first hit; medium/03_record_pipeline and small/
  10_destructure have the same shape). The representation is nonetheless
  STABLE: `from_annotated (to_annotated (from_annotated t)) ==
  from_annotated t` holds over all 32 programs (a test). M1's edit->IR path
  relies on stability; byte identity is morph's recorded boundary. Fixing
  morph (store the base in `Destructure`) is a trunk decision, flagged not
  taken.
- **F2 - a naive whole-tree walk over-classifies.** The first draft of the
  probe flagged 22 programs as bare: a walk that flags ANY bare trivium node
  counts the legitimate chain heads (`Extend("x")` of
  `Apply(Apply(Extend("x"), 3), base)`) - which the chain patterns consume
  and `from_annotated` never dispatches - and the degrading residues
  (`gather_extends`'s non-Empty residue becomes a `Variable`, its
  commented-out panic showing it was once meant to panic). The dispatch
  simulation is the accurate predicate; the round-trip/stability tests are
  its alarm. Recorded so the next probe does not redo the wrong walk.

## L0.2 note (2026-12-15)

Cell model + the 3 core editors are done and pure. New module
`packages/lattice/src/lattice/cell.gleam`:

- `Cell = Constant(text) | Property(lens) | Collection(children) | Child(child)`
  - the plan's four constructors, one role each.
- `Lens(path, kind, current)`: `path` is the chain of CHILD indices from the
  root in `ir.children` order (`Lambda`->[body], `Apply`->[func, argument],
  `Let`->[definition, body]) - the same convention as the trunk navigation
  spec and weave's selection algebra, so L0.3's update walks it back down with
  the same steps. `kind` is the literal shape (IntKind/StrKind/VarKind, capped
  at the M0 set); `current` is the value as text to prefill the editor.
- `editor(ir.Node) -> Cell` is the ONLY dispatch. The three core constructors
  (`lambda`, `apply`, `let`) get structural editors; every other node goes
  through the shared grammar-cell editor.
- The 3 core editors decompose structurally - one cell per child, no chain
  gathering. A right-nested let chain renders as a flat block for free; a
  curried apply renders as nested `f(a)(b)` calls (`!int_add(x)(3)`). Gathering
  a chain into `f(a, b)` / a flat block is a NOTATION decision for M2's text
  notation, not part of the M0 structural default - recorded, not deferred.
- Simple leaves (Variable/Integer/String) are editable Properties; the rest of
  the leaf set renders as Constants. ALL leaves go through the one grammar-cell
  editor.

**Kill-signal datum:** no node needed hand-written per-node code. The three
core editors are pure structural functions, and all 18 non-core constructors
are one line each of the shared grammar editor (3 editable, 15 Constant).
The M0 signal - *is a cell tree expressible without per-node imperative code?*
- is answered YES by construction; the verdict is recorded at L0.4.

Tests (`test/lattice/cell_test.gleam`, 12 pure tests): the three core editors'
projections; the grammar cell's editable leaves and kinds; child-index path
threading (`Let("x", Lambda("y", Apply(Variable("y"), Integer(7))),
Variable("x"))` puts its leaves at `[0,0,0]`, `[0,0,1]`, `[1]`); and two
corpus-wide checks - `editor` is total and non-empty on all 32 representable
programs, and every Property lens path resolves back to the IR (never runs off
the tree). Evidence: `18 passed, no failures` (6 coverage + 12 cell);`bin/agent/gate.sh lattice`
PASS (javascript target, `== lattice targets: javascript`, 18 lattice tests +
EYG suite, pass=2 fail=0 unverified=0 uncovered=0).

Boundaries recorded (not kill signals):
- Binder/definition NAMES are Constants at M0 depth. The child-index path only
  reaches children, so renaming a lambda's parameter or a let's binding is a
  field edit, deferred to M1's sugar editors (which work over morph
  `Editable`/`Pattern`, where the name is data).
- The `to_text` projection is the M0 structural notation; M2's text notation
  will be the source-like rendering, and gathering lives there.

Toolchain trap hit (new): `gleam format` split a leading `not` operator onto
its own line (`not\nstring.is_empty(...)`), and the parser then read `not` as
an unknown variable - a format-mangles-an-operator instance of the known
"format can mangle code" trap. Fix: spell negation with a `case`, never a
leading `not` at a line break. Recorded in lattice.md so the next editor
does not re-hit it.

## L0.3 note (2026-12-15)

IR-only storage is done and pure. New module
`packages/lattice/src/lattice/document.gleam`:

- The document IS the IR. No sidecar, no layout file. The cycle the plan
  asks for lives in two modules: `document.open` decodes a `.eyg.json`
  (the same `dag_json` path `coverage.decode` proved) to an `ir.Node(Nil)`;
  `cell.editor` renders it; `document.update` edits it; `cell.editor`
  re-renders.
- `update(node, lens, new_text)` is the ONE edit channel (source principle
  6). It parses `new_text` as the lens's literal kind, then replaces the
  node at the lens's child-index path. An integer must parse; a string is
  taken as written; a variable name may not be empty.
- `replace_at(node, path, replacement)` is the surgery primitive: it walks
  the child-index path down (the `ir.children` order `cell.gleam` builds)
  and rebuilds each ancestor, so an edit never touches anything the path
  does not name. Mirrors lever's `patch.replace_at` over child indices
  rather than typed steps.

Tests (`test/lattice/document_test.gleam`, 11 pure): open decodes; the
integer/variable/string edits land at their paths; a non-integer and an
empty variable name are refused with `InvalidValue`; an empty path replaces
the root; a sibling is untouched by an edit; a concrete 01_arith edit shows
`let x = 9`.

**The corpus property (the L0.3 evidence): a no-op edit is the identity.**
For every lens of every representable program, re-applying the lens's own
current text through `update` succeeds AND leaves the rendered projection
unchanged - and every lens path still resolves afterwards. If a path pointed
anywhere but its own node, the projection would move. This is the strongest
safe check of the path surgery without relying on structural IR equality
(`Reference`/`Cid` Eq is not assumed). Evidence: `29 passed, no failures`
(6 coverage + 12 cell + 11 document); `bin/agent/gate.sh lattice` PASS
(javascript, pass=2 fail=0 unverified=0 uncovered=0).

Boundaries recorded (not kill signals):
- String/variable edits take the text as written - no quote handling, no
  identifier validation beyond non-empty. Name hygiene is M1 sugar territory.
- `update` refuses a path that runs off the tree (`PathMismatch`) rather
  than guessing; for a lens `cell.editor` built from the same node this
  should be unreachable, guarded anyway.

## L0.4 note (2026-12-15)

The Lustre app shell is done and the kill gate is judged (Review below).

New modules:
- `src/lattice/model.gleam` - the app state: the selected program, the IR
  document (`node`), a failure, the leaf being edited, the undo stack.
- `src/lattice/app.gleam` - `init`, the ONE `update` function, `main`. Every
  message - mouse (click a leaf, pick a program) and key (type, submit,
  cancel) - goes through the single `update` (source principle 6). Edits are
  explicit, so they apply directly with one undo entry (lever's pitfall 5,
  inferred edits, does not arise here; recorded).
- `src/lattice/view.gleam` - the projection as a page: a program list, the
  cell tree rendered by ONE recursive `render_cell` function (Constant ->
  text, Property -> an editor button, Collection/Child -> recurse), and the
  editor panel. The view carries no per-node code either - the M0 signal
  holds in the view too.
- `src/lattice/corpus.gleam` - the curated 4-program demo corpus embedded for
  the app (generated from the verified snapshot entries: let chain, lambda +
  apply, let inside a lambda, two-arg lambda). The coverage probe still uses
  the full 32-program test snapshot; the two serve different purposes and
  the overlap is recorded, not a drift risk.
- `index.html` - the browser wiring, following lever's (imports
  `build/dev/javascript/lattice/lattice/app.mjs`).

The demonstration is headless (`test/lattice/app_test.gleam`, 7 tests):
`update` is pure, so the tests drive the app's REAL message path over the
corpus programs - that is the "demonstrate on corpus programs" evidence:
init selects and decodes the first program; every embedded program opens to
a non-empty projection; lambda, apply and let appear in their projections;
the full edit cycle on 01_arith (click leaf -> type -> apply -> re-render
shows `let x = 9` -> one undo entry -> undo restores exactly); the edit cycle
on 03_identity (a leaf under a lambda and an apply); an invalid edit is
refused with a reason, the document untouched, no undo entry; cancel closes
the editor without editing.

Evidence: `36 passed, no failures` (6 coverage + 12 cell + 11 document + 7
app); `bin/agent/gate.sh lattice` PASS (javascript, pass=2 fail=0
unverified=0 uncovered=0, 36 lattice + 158 EYG suite).

Recorded boundary: the app demo is headless (it drives `update`); the browser
shell compiles and is wired through index.html, but M0 does not run a
headless-browser harness (lever's M2 had one). A lattice browser demo is
deferred to a later milestone if the operator wants one - the pure core is
the M0 evidence.

## Review

- 2026-12-15, delegate (task `plan-revision`, goal expansion D5): created
  with M0-M2 scope. Layout decision (L1) verified against the tree the same
  day: morph present with bidirectional `from_annotated`/`to_annotated`,
  Projection/Focus and Buffer/History modules, gleeunit dev-dep universal in
  the repo; dependency subset introduces no new external dependency and no
  escalation. M3/M4 and workspace scale recorded out of scope with reasons.
  Reviewed by delegate before any lattice work item starts; kill-gate rule
  (M0 signal) stated up front, same form as weave M0.
- 2026-12-15, delegate (task `lattice-plan`, plan-before-work gate): the
  plan is reviewed and lattice may start (weave closed at 1df7c74b, so the
  PLAN.md §5 order holds). Re-verified the plan's claims against the tree
  today, after weave closed:
  - `editable.from_annotated` / `to_annotated` are the bidirectional pair
    (`packages/morph/src/morph/editable.gleam:92` / `:297`); the panic claim
    is exact - bare `Cons`/`Extend`/`Overwrite` panic at `editable.gleam`
    lines 105/113/120 (each prints its name first). L0.1's coverage probe
    therefore has a precise target: run every corpus IR through
    `from_annotated` and record which programs stay off those three paths.
  - `projection.gleam` (Projection/Focus) and `buffer.gleam` (Buffer/
    History) exist as the plan claims; morph's test dir carries the trunk
    property tests L1.2 extends rather than reinvents.
  - Dependency subset confirmed against `packages/lever/gleam.toml` and
    `packages/website/gleam.toml`: `eyg_ir`, `eyg_parser`, `morph`, `lustre`,
    `gleam_json`, `gleam_stdlib` are all already used in-tree. The new
    `packages/lattice/gleam.toml` adds no external dependency, so the PLAN.md
    §7 escalation ("new gleam.toml dependencies") is not triggered - the same
    reading the lever precedent was built on. Recorded here so the M0 gate
    does not re-litigate it.
  - Notation scope is limited as the task requires: exactly three notations
    (text, table, diagram) at L2.2; the canonical-inverse rule for extend
    chains is a recorded decision owed BEFORE L2.2 starts (not now - it needs
    the L2.1 registry shape in hand); the sidecar is disposable and may never
    become load-bearing (L2.3 + pitfall 5). Nothing beyond these three
    notations is in scope; a fourth is a scope change for the operator.
  - The ~15-editor bound (pitfall 1) is carried as L1.1's acceptance rule:
    the three M0 core editors plus the shared grammar-cell editor plus the
    L1.1 sugar set must fit the bound; hitting it is a signal to stop adding,
    not to redesign.
  Decisions of record from this review: (1) L0.1 runs BEFORE any app code -
  the coverage probe decides the demo surface, so the kill gate is judged on
  programs morph can actually represent; (2) any panic hit during L0.1 is a
  recorded finding, never a silent workaround (the plan's rule, reaffirmed);
  (3) the M0 kill signal stays "is a cell tree expressible without per-node
  imperative code?" - if the three core editors need hand-written per-node
  code, stop and report.
- 2026-12-15, delegate (task `lattice-m0`, M0 close-out): **kill gate
  judged - LEARN (YES).** The signal was *"is a cell tree expressible
  without per-node imperative code?"* It is, and the evidence is threefold:
  - L0.2: the three core editors (`lambda`/`apply`/`let`) are pure
    structural functions and all 18 non-core constructors go through ONE
    shared grammar-cell editor. No node needed hand-written per-node code.
    The corpus-wide totality test (`editor` total and non-empty on all 32
    representable programs; every Property lens path resolves) proves the
    dispatch is total.
  - L0.3: IR-only storage - the document is the IR alone, no sidecar. The
    one edit channel (`document.update`) and the path surgery are correct
    under the strongest safe property: a no-op edit is the identity over
    every lens of every representable program.
  - L0.4: the app shell drives the full cycle (open -> navigate -> edit ->
    re-render -> undo) headlessly over the corpus programs, with one
    `update` for mouse and key (principle 6); the view is one recursive
    function too.
  The kill gate does NOT fire - no stop-and-report condition arose at any
  work item. M0 is complete. Gates: `bin/agent/gate.sh lattice` PASS on
  every run (latest: 36 lattice + 158 EYG suite, pass=2 fail=0 unverified=0
  uncovered=0); `bin/agent/audit.sh` exit 0 (run at close). Principles 1-6
  and the pitfalls checklist are re-read and honoured at the M1/M2 close,
  not here (M0 touches the cell framework, not notation or workspace).
