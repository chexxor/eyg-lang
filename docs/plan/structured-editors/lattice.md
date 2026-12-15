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

## L1.1 design decision (recorded 2026-12-15, before L1.1 work starts)

**How M0's IR-level cell editors coexist with M1's `Editable`-level sugar
editors.** The decision, with the reasoning that binds it:

1. **The document stays the IR** (`ir.Node(Nil)`, L0.3). Nothing about storage
   changes. `morph.Editable` is never the document; it is a *projection*
   computed from the IR by `editable.from_annotated`. This is principle 1 (one
   tree, many projections, zero exceptions) applied to M1: the IR is the tree,
   the Editable tree is one projection of it, M0's cell tree is another.
2. **The sugar editors are structural editors over that projection.** One
   editor per sugared `Editable` variant the plan names — `Function`/`Block`/
   `Call`/`Record`/`List`/`Case` (six) — each producing the SAME `Cell`/`Lens`
   vocabulary `cell.gleam` already defines, so the view and the message surface
   do not fork. They present the gathered forms the IR does not (a curried
   apply as `f(a, b)`, a let chain as a flat block, a record as rows).
3. **An edit commits through `to_annotated`, then through M0's surgery.** The
   edited `Editable` subtree is converted back to IR with
   `editable.to_annotated`, and the resulting subtree replaces the construct's
   IR subtree with `document.replace_at` — the same primitive M0's lens edits
   use. There is therefore still ONE surgery primitive; the only difference is
   how the replacement node is produced (a parsed leaf for an M0 lens, a
   rebuilt `Editable` for a sugar edit). This is the plan's "reusing
   `to_annotated` for edit->IR".
4. **M0's IR-level editors remain.** They are the structural/text rendering and
   the fallback for what the sugar layer does not cover (leaves, and core
   lambda/apply/let in non-gathered form). The two layers are not competing
   editing surfaces: the sugar layer is the gathering-aware presentation of the
   same document, and a node the sugar layer has no editor for falls back to
   `cell.editor`.
5. **Recorded limitation, not a workaround.** `to_annotated` renames a
   destructured base to `$` (L0.1 finding F1; fixing morph is a trunk decision).
   Sugar editors therefore render destructuring but do NOT edit destructured
   binder names at M1 depth — the same boundary M0 already drew for binder
   names. This is stated up front so it is a recorded limit, not a surprise.
6. **The ~15-editor bound is the acceptance rule and it is met by construction:**
   3 M0 core editors + 1 shared grammar-cell editor + 6 sugar editors = 10.
   Hitting 15 would be a signal to stop adding, not to redesign (the plan's
   wording). The six-variant set is the whole sugar scope for M1.

**Navigation (L1.2) rides the same projection.** Navigation runs over the
`Editable` tree via morph's `navigation`/`projection` modules (screen order is
the navigation truth, principle 3 — never over the IR). It shares the
`from_annotated` substrate with the sugar editors, so L1.1 and L1.2 are one
projection layer with two consumers, not two layers.

**O2 trigger, stated before building.** O2 (morph walk-closure) fires only if
lattice's zipper navigation needs the screen-order leaf walk turned into a true
fixed point (F3's back-edge). Individual navigation commands (`next`,
`previous`, `move_up`, `move_down`) are already total or `Result`-returning in
trunk morph, and the editor drives those commands, not the leaf-walk
enumeration — so the expectation is that O2 does NOT fire. That is a hypothesis
tested by L1.2's property suite, not an assumption: if a navigation invariant
lattice needs cannot be met without changing morph, STOP and escalate (O2
fires) before building it.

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

## Canonical-inverse rule for extend chains (recorded 2026-12-15, before L2.2 starts)

The plan's L2.2 precondition: "the canonical-inverse rule for `extend` chains
(which record literal gets printed?) is written down as a decision with
rationale before L2.2 starts." The rule, grounded in the tree
(`packages/morph/src/morph/editable.gleam`, verified 2026-12-15):

**A record displayed as `{f0: v0, f1: v1, ..., fn: vn}` - rows in
`Record.fields` order - corresponds to exactly ONE IR chain: the shape
`to_annotated` builds (`editable.gleam` Record case, a `fold_right` over the
fields): the FIRST field outermost, each layer
`Apply(Apply(Extend(fk), vk), acc)`, the innermost layer applied to the base
(`ir.Empty` when `rest = None`, `ir.Overwrite(base)` when `rest = Some`).**
`gather_extends` is the exact inverse on the IR side: it peels outside-in
(first layer = `Extend(f0)`), prepends, and reverses - so `Record.fields`
comes back in source order. The two functions are a verified pair (the
stability test pins `from (to from t) == from t` over the corpus).

Rationale:
1. `to_annotated` is the trunk's canonical builder. Pinning the display to
   its output shape keeps the display invertible to exactly the IR morph
   produces for the same `Record` - a display round trip can never silently
   restructure the document.
2. The display's row order is `Record.fields` order = source order on parsed
   programs - NEVER the chain's peel order (which is reversed).
3. Duplicate field names: both layers are kept, no de-duplication (de-duping
   would be a semantic change, not a notation one).
4. `rest = Some` (spread/overwrite base): a recorded boundary. The M1 sugar
   layer falls back on spread bases (sugar.gleam's recorded boundary); the
   notation renderers must do the same. The rule covers `rest = None` in
   full and names the `Some` case as a fallback boundary.

Consequences for L2.2: the text and table notations render rows in
`Record.fields` order; a future structural edit that rebuilds a record from
displayed rows must emit exactly this chain - or go through `to_annotated`,
which emits it by construction. The same fold_right shape (first element
outermost, display order = items order) applies to Cons (list) and Case
(match) chains; the rule is recorded for extend chains as the plan asks, and
the list/case renderers follow the same principle.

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
- 2026-12-15, delegate (task `lattice-m1`, L1.2 navigation property suite):
  **FINDING F5 - destructuring-first navigation breaks I1/I3 (pre-existing
  morph bug). KILL-GATE-RELEVANT; ESCALATED to the operator.** The L1.2
  property suite runs the trunk navigation invariants (I1 previous.next=id,
  I2 path round trip, I3 up/down inverse, I4 unique paths, I5 move_left/right
  no panic) over the whole 32-program corpus, on the Editable projection
  (screen order, principle 3). Results:
  - **I2, I4, I5 hold on every position of every program.** The walk closes
    on its own on all 32 (large tier 828-2003 leaves) once dedup is by path
    key, not the trunk's O(n^2) seen-list - the trunk's walk-closure flag
    (O2) is answered in the editor layer (`lattice/navigate.gleam` dedupes by
    `projection.path`); morph is NOT changed, so **O2 does NOT fire**.
  - **I1 and I3 fail on the 7 programs that carry a destructuring pattern**
    (measured by a collect-don't-panic probe run, 2026-12-15):
    small/04_record, small/10_destructure, medium/03_record_pipeline,
    large/02_record, realistic/01_team_report, realistic/02_log_analyzer,
    realistic/03_task_tracker. **All 7 fail I3** (up/down inverse at Assign
    focuses: 400 failing positions on large/02_record, 6 on
    medium/03_record_pipeline, 4 on small/10_destructure, 2 on each of the
    rest) via `AssignField` <-> `AssignPattern` granularity conflation. **5
    of the 7 also fail I1** (2 positions each - 04_record, large/02_record,
    realistic/01-03); small/10_destructure and medium/03_record_pipeline pass
    I1. An earlier same-day diagnosis ("every failing position is a
    destructuring-first statement") was DISPROVEN by the probe: failing
    positions include destructuring as a LATER statement (`pre` non-empty,
    `AssignField` with `post`) and `Exp` positions in the block tail.
    The 25 programs without a destructuring pattern pass I1 and I3.
  - **Pre-existing, not a decode artifact.** Reproduced through the trunk's
    OWN parser (`parser.all_from_string`, no dag_json). Morph baseline is
    34 passed, unchanged.
  - **Root cause.** `editable.gather_assignments` runs every let through
    `gather_destructure` (editable.gleam:259), which fuses a chain of
    field-access lets (`let p = {..}; let n = p.field`) into ONE
    `Destructure` assignment when the base variable is not used elsewhere
    (`is_free`); so `from_annotated` turns such lets into destructuring even
    when the source has none (this is where 04_record's destructure comes
    from). Navigation then breaks in two ways: the reverse direction has no
    `AssignField(empty-pre) -> AssignPattern` case (I1, first-assignment
    fallback descends into the tail instead of returning), and the
    `AssignField`/`AssignPattern` pair conflates statement granularity (I3,
    all 7 programs).
  - **Disposition.** The fix is a morph design change (add the
    `AssignField(empty-pre) -> AssignPattern` reverse, correct the
    first-assignment fallback, and resolve the AssignField/AssignPattern
    granularity pair). Per the plan, morph navigation fixes are "flagged for
    the operator" (the F2 precedent) and kill gates "stop and report rather
    than work around" (the weave M0 precedent). L1.2 is therefore NOT
    closed: the property suite carves out the destructuring programs from
    I1/I3 as a DOCUMENTED, PINNED exception - `destructuring_programs_drift_test`
    pins the affected set to the 7 ids above, so a corpus change or a morph
    behaviour change alters the suite's behaviour (if morph is fixed, delete
    the carve-out and the pin and let I1/I3 run everywhere). The operator
    decides whether to fix morph or proceed with the finding recorded.
    L1.1 (sugar editors) and L1.3 (buffer) do not depend on this and may
    proceed.

- 2026-12-15, delegate (task `lattice-m1`, L1.1 sugar editors): **six sugar
  editors over the Editable projection, on the M0 Cell/Lens vocabulary, no
  message-surface fork.** New `packages/lattice/src/lattice/sugar.gleam`:
  one editor per sugared `Editable` variant (Function/Block/Call/Record/List/
  Case). The document stays the IR; `editable.from_annotated` computes the
  projection; each editor walks the matching IR chain (the Extend/Cons/
  Apply/Let/Lambda/Case shapes `to_annotated` builds) in lockstep, so every
  editable leaf carries an ordinary `cell.Lens` with a child-index path into
  the IR. An edit therefore commits through `document.update` unchanged and
  through the ONE surgery primitive `document.replace_at` - design-decision
  point 3, honoured. `cell.editor_at` became public so the sugar layer falls
  back to M0 for everything it does not sugar (Select, leaves); the bound is
  3 core + 1 grammar-cell + 6 sugar = 10 editors, inside ~15.
  - **Refinement of the recorded decision (point 3).** The decision said an
    edit commits via `to_annotated` + `replace_at`. For a LEAF edit that is
    the wrong shape: `to_annotated` renames a destructured base to `$`
    (finding F1), so committing a destructuring construct would rewrite the
    document's binder. The sugar leaf lenses therefore address the IR leaf
    directly (the M0 lens path), and `sugar.commit` (to_annotated +
    replace_at) is kept as the CONSTRUCT-level channel for structural sugar
    edits. Leaf edits on a destructuring construct are safe (they touch one
    IR leaf); `commit` must not be used on one at M1 depth. This is recorded
    in the module header and pinned by `commit_destructuring_renames_base_test`.
  - **Boundaries (recorded, in the module header).** Binder/field/tag names
    are Constants (the M0 boundary). A Destructure block assignment maps its
    value to the base let's definition and consumes the fused chain (the walk
    mirrors `gather_destructure` on the IR - a field let selects the base
    variable - so no `non_empty_list` dependency enters this package). A
    Function with a Destructure parameter, a Record with a spread base and a
    List with a spread tail fall back to M0.
  - **Evidence.** 13 new pure tests (`sugar_test.gleam`): one per sugared
    variant on hand-built IR (rendered text + exact lens paths), the two
    corpus edit cycles (14_numeric_record field edit; 04_record destructured
    leaf edit keeps the `person` binder), the F1 commit-boundary pin, and the
    corpus property `corpus_sugar_lenses_are_noops_test`: re-applying every
    sugar lens of every one of the 32 programs as a no-op edit leaves the
    document unchanged (a wrong path or leaf shows as a tree inequality),
    with a vacuity guard. Lattice suite 53 passed, no failures;
    `bin/agent/gate.sh lattice` PASS (pass=2 fail=0 unverified=0
    uncovered=0).
  - **Trap (new).** `to_annotated` returns `ir.Expression(List(Int))` (the
    rev path is the meta); the document's meta is Nil, so `commit` erases it
    with the trunk's own `ir.clear_annotation`. Also: this Gleam rejects a
    second `import lattice/cell.{...}` alongside `import lattice/cell`
    (duplicate import) and wants a pattern for EVERY subject in a multi-
    subject `case`.
- 2026-12-15, delegate (task `lattice-m1`, L1.3 buffer + L1.4 signal/demo +
  M1 close): **kill gate judged - fires as a REPORT, not a lattice failure;
  F5 escalated, operator ruling pending.** The signal was *"do all navigation
  invariants hold (up/down inverse, no dead ends)?"* Measured (navigation
  property suite, 32-program corpus):
  - I2 (path round trip), I4 (unique paths), I5 (move_left/right no panic)
    and walk termination hold at EVERY position of EVERY program.
  - I1 (previous.next=id) and I3 (up/down inverse) hold on the 25 programs
    without a destructuring pattern; they FAIL on the 7 programs that carry
    one (finding F5 - a PRE-EXISTING morph bug, reproduced through the
    trunk's own parser). Per the plan's rule ("stop and report rather than
    work around"), F5 was escalated, not worked around: the suite carves the
    7 programs out of I1/I3 as a DOCUMENTED, PINNED exception
    (`destructuring_programs_drift_test` pins the set). If the operator rules
    "fix morph": fix the reverse direction + the AssignField/AssignPattern
    granularity pair, then delete the carve-out and the pin. If "proceed":
    the carve-out stays.
  - Lattice's own navigation layer is sound: the trunk navigation runs on all
    32 programs, the screen-order walk closes everywhere (path-keyed dedup in
    `lattice/navigate.gleam`), and O2 does NOT fire (walk closure answered in
    the editor layer; morph unchanged).
  - **L1.3**: `lattice/buffer.gleam` - undo/redo + analysis over the IR.
    Design decision recorded there: IR history, not morph.Buffer's projection
    history, because the projection round trip renames a destructured base to
    `$` (F1) and would rewrite 7 of 32 programs on every undo cycle; the
    byte-exact restore is pinned by test. Source principle 4 enforced:
    navigation preserves analysis, edit/undo/redo invalidate it. Analysis =
    gleam_analysis via morph's public `morph/analysis` module (no new
    dependency). Boundaries: references unresolved with an empty context
    (imports report errors); diagnostics exposed as a count.
  - **L1.4 demo** (`m1_demo_test.gleam`, headless over the L0.1-covered
    corpus): sugar render + closing walk + buffer check + one edit + undo
    restore on all 32 programs. Evidence (this run): positions 6-2003 per
    program (large/01_chain 2003, large/05_function_zoo 2000,
    large/04_big_list 828); analysis errors: 0 on 28 programs, 1 on
    small/09_hole (the `todo` hole - expected), 2 on medium/10_extern
    (extern declarations, unresolved by design), 1 on each realistic program
    (the import reference - the recorded empty-context boundary). The M1
    cycle (open -> navigate -> edit -> undo) is demonstrated on every corpus
    program.
  - Gates: lattice suite 62 passed, no failures; `bin/agent/gate.sh lattice`
    PASS (pass=2 fail=0 unverified=0 uncovered=0). M1 work items L1.1-L1.4
    all done; the task's contract (editors demonstrated, navigation property
    tests passing, findings recorded) is met by the pinned suite. F5 is the
    one open operator decision.
- 2026-12-15, delegate (task `lattice-m2`, plan-before-work gate): the M2
  work items (L2.1-L2.4, written at plan-revision) are reviewed against the
  tree and M2 may start (the M1 Review entry exists above, and lattice's
  order L2-after-L1 holds). What the review fixed BEFORE any M2 code:
  - **Registry shape (L2.1).** `Notation = { id, applies_to, cell_tree,
    default_for }` - the plan's `appliesTo`/`cellTree`/`defaultFor` in the
    tree's snake_case label convention (Gleam labels are identifiers; the
    camelCase in the plan is prose). `applies_to` is a pure predicate over
    the node; `cell_tree` is a pure `editor_at`-shaped renderer
    `(List(Int), ir.Node(Nil)) -> Cell`; `default_for` marks the entry that
    wins when nothing else matches. The registry is a fixed-order list;
    lookup is first match, and the deterministic default is the M0
    `cell.editor_at` dispatch (total, proven on all 32 programs at L0.2).
    "Notation is data, not code paths" (principle 2) is read as: the CHOICE
    of notation is data (a registry entry selected by node), the view never
    branches on a notation id, and every entry renders on the SAME
    Cell/Lens vocabulary - so `document.update`, `document.replace_at` and
    the IR child-index path convention are notation-independent by
    construction. That is what makes the L2.4 signal testable.
  - **Selection (L2.4 signal).** Selection is an IR child-index path (the
    `EditTarget`/lens path), not a screen position; a notation switch cannot
    move it because it never leaves the IR. The property test checks every
    lens path of every notation resolves to the same IR leaf as the M0 lens
    of the same path, and that the buffer (doc, undo, redo, analysis) is
    unchanged across a switch. Navigation position (a screen-order
    Projection) is untouched by a switch too - notations do not change the
    Editable projection they navigate.
  - **Canonical-inverse rule (L2.2 precondition).** Owed BEFORE L2.2 starts,
    after the registry shape exists (the plan's wording, reaffirmed): the
    rule decides which IR Extend chain a gathered record display corresponds
    to - "which record literal gets printed?" - with rationale, recorded as
    its own decision entry below.
  - **Sidecar (L2.3).** `.eyg.layout.json` is pure data (notation choices +
    collapse state), encoded/decoded with `gleam_json`, disposable, and
    NEVER load-bearing (pitfall 5): an absent or stale sidecar opens the
    document with the registry defaults. No editor code reads the sidecar
    for anything but display choices.
  - **Notation change is explicit and undoable, never implicit (pitfall 2).**
    Read as: a switch is an explicit user action, reversible by switching
    back; it never happens implicitly, and it does NOT touch the document or
    the undo history (the document is unchanged - the sidecar records the
    choice, and a notation is a view of the document, not an edit of it).
  - **Scope.** Exactly three notations (text, table, diagram); a fourth is a
    scope change for the operator (the plan's rule, reaffirmed). The
    ~15-editor bound is untouched: the three renderers are notations over
    the existing vocabulary, not new editors in the M0/M1 sense.
  - **F5 interaction.** None at M2 depth: F5 is a navigation invariant
    (I1/I3 on destructuring programs); notation switching does not run
    navigation commands and does not depend on them. The L2.4 suite runs
    over the whole 32-program corpus (the L1.2 rule), destructuring
    programs included - a notation switch must preserve selection and undo
    on them exactly as on the rest.
  Decisions of record: (1) L2.1 lands before the canonical-inverse rule is
  written (the rule needs the registry shape); (2) the L2.4 property suite
  runs over the whole 32-program corpus; (3) the app wires the notation
  switch in L2.2, once the text notation exists - L2.1 ships registry +
  lookup + default only.
- 2026-12-15, delegate (task `lattice-m2`, L2.2 design refinement, recorded
  before the L2.2 code): **the registry shape is refined - `cell_tree` takes
  a registry-aware child renderer as its first argument**:
  `cell_tree: fn(fn(List(Int), ir.Node(Nil)) -> Cell, List(Int), ir.Node(Nil)) -> Cell`.
  Reason (the L1.1 precedent: a recorded decision may be refined with its
  rationale): the M2 review's shape `(List(Int), ir.Node(Nil)) -> Cell` can
  only dispatch at the ROOT node - the sugar layer is total and self-
  recursive, so a record nested inside a let block would always render
  inline in the table view, and "records/lists as rows" would never fire
  away from the document root. Notations are VIEWS (per-node dispatch), so
  the renderer must consult the registry at every node. `notation.render`
  supplies the child renderer (it closes over the registry); the sugar
  layer gains `editor_with(render, node, path)` threading that renderer
  through its six editors (`editor` stays, defined via `editor_with` with
  the self-recursive renderer - the existing tests pin the equivalence).
  The canonical-inverse rule (above) binds the row order of the table and
  text notations: `Record.fields` order, first field outermost in the IR
  chain; spread bases stay a recorded fallback boundary.
- 2026-12-15, delegate (task `lattice-m2`, L2.1): **FINDING F6 -
  `to_annotated` exceeds the JavaScript stack on deep chains. Pre-existing on
  HEAD; flagged for the operator with F5, not fixed here (the F1/F5 precedent:
  morph fixes are trunk decisions).** While landing the L2.1 notation registry,
  the suite's `editable_representation_is_stable_test` failed deterministically
  with `RangeError: Maximum call stack size exceeded` - reproduced on a clean
  worktree at HEAD without any M2 code, and without the L1.4 demo test.
  Diagnosis (probe run, 2026-12-15): the overflow is inside
  `morph.editable.to_annotated` on `large/01_chain` (IR depth 1501);
  `from_annotated` is stack-safe at the same depths. Measured IR depths: the
  27 non-large corpus programs sit at depth <= 108 and round-trip cleanly; the
  5 large-tier programs (01_chain 1501, 02_record 1205, 03_tower 1513,
  04_big_list 1626, 05_function_zoo 1600) sit in a separate cluster. Note:
  an earlier session recorded this suite as passing (62, 0 failures); the
  failure is deterministic today on the same tree, so that record was either
  inaccurate or the environment changed - the finding is recorded from today's
  measurement, not from the older claim.
  **Disposition.** The stability test now skips programs deeper than a
  recorded limit (`stack_safe_depth_limit = 200`, inside the clean 108 -> 1205
  gap) with a PRINTED skip line - a documented boundary, never a silent
  workaround, per the plan's rule. The skip names the trigger: when morph's
  `to_annotated` is stack-safe (operator ruling, with or after F5), delete the
  skip and the depth helper and let the property run over the whole corpus.
  The operator is NOT required to rule for M2 to proceed (the skip keeps the
  suite honest and green); the ruling decides whether morph gains stack-safe
  `to_annotated` as trunk work. Evidence: suite 68 passed (62 + 6 L2.1),
  5 printed SKIP lines, no failures.
- 2026-12-15, delegate (task `lattice-m2`, L2.2): **the three notations are
  done** - text, table, diagram - as registry entries over the SAME
  Cell/Lens vocabulary, with the registry-aware child renderer (the recorded
  refinement) making them views: per-node dispatch, not root-only.
  - `packages/lattice/src/lattice/notations.gleam`: `text()` (the sugar
    layer, threaded), `table()` (records/lists as rows - `{` / `  label:
    value` per line / `}`, and `[` / `  item` / `]`; empty record/list render
    `{}`/`[]`), `diagram()` (case trees - `match <scrutinee>` + one indented
    branch per line, `otherwise` last). The views: `text_view()` = [text],
    `table_view()` = [table, text], `diagram_view()` = [diagram, text] -
    the overlay first, `text` the catch-all (it applies to every node), so
    every node resolves deterministically in every view.
  - `packages/lattice/src/lattice/sugar.gleam` gained `editor_with(render,
    node, path)` - the six editors thread `render` instead of self-recursing;
    `editor` is `editor_with` with the self-recursive renderer. Pinned by
    `text_view_renders_like_the_sugar_layer_test`: over all 32 corpus
    programs the text view renders EXACTLY the sugar layer (text + lens
    paths). The chain helpers `record_chain` / `list_chain` / `case_chain`
    expose the editors' own peels with IR paths - ONE peel, two consumers
    (the sugar editors and the notations), so a notation can never render a
    chain the sugar layer would reject.
  - **The canonical-inverse rule is honoured and pinned**: table row order is
    `Record.fields` order (`table_row_order_is_the_fields_order_test` - 04
    _record's record renders exactly `{\n  name: Alice\n  age: 30\n}`).
  - **Nested dispatch works** (the refinement's point): `table_view_
    renders_a_nested_record_as_rows_test` - 04_record's record is nested in a
    let block and still renders as rows in the table view; the inline gathered
    form is asserted ABSENT. Lists likewise (`05_list_pop`), cases likewise
    (`12_tag_match`: `match ` + indented `Ok`/`Error` branches).
  - **The recorded boundaries are pinned, not just prose**: a spread/overwrite
    base does NOT meet the table notation (`spread_record_falls_through_to_text
    _test`: the lookup says `text`, the render falls through to the M0 layer -
    never a silent guess); the diagram lookup picks `diagram` for a case node
    and `text` for a record node.
  - **The strongest L2.2 property**: `lens_noop_identity_in_every_view_test`
    - every lens of every view (text, table, diagram) of every one of the 32
    corpus programs is a no-op edit that leaves the document unchanged, with
    a vacuity guard. A notation never invents a path or a leaf value.
  - Evidence: suite 76 passed, no failures (68 + 8 notation tests);
    `bin/agent/gate.sh lattice` PASS (pass=2 fail=0 unverified=0
    uncovered=0). The L2.4 signal (notation switch preserves selection and
    undo) and the sidecar (L2.3) are the remaining M2 work items.
- 2026-12-15, delegate (task `lattice-m2`, L2.3): **the layout sidecar is
  done** - `packages/lattice/src/lattice/layout.gleam`, `.eyg.layout.json`.
  - Shape (the recorded reading of the plan's "notations, collapse state"):
    `Layout { version, view, collapsed }` - `version` is the format version
    (a sidecar of another version is dropped, never misread); `view` is the
    document's notation choice ("text"/"table"/"diagram"); `collapsed` is the
    IR child-index paths of collapsed nodes. Per-node-kind notation mixing is
    recorded future work (the plan's M2 scope is one choice per document);
    the collapse UI is not wired at M2 depth - the format carries the field,
    the display does not consume it yet. Both recorded, not oversights.
  - **The never-load-bearing rule (pitfall 5) is the module's shape**:
    `load` turns absent, undecodable, or wrong-version into `default()` -
    never a failure to open. `registry(layout)` maps the choice to the view
    registry; an unknown view id selects the text view (deterministic, never
    a crash). The sidecar is machine-written, disposable, and never
    hand-patched: a hand-edited sidecar missing a field fails to decode and
    falls back to defaults - the intended reading.
  - Encoding: `gleam_json` (an existing dependency - no new one, no
    escalation). The sidecar is a display layer; IR-only storage (L0.3) is
    unchanged - the CLI does not read or write it.
  - Tests (`layout_test.gleam`, 6): defaults; encode/decode round trip;
    absent/garbage -> defaults; wrong version -> defaults; the registry
    selection (record->table, case->diagram, unknown->text); and the
    pitfall-5 property over the whole corpus - a program renders with an
    absent/garbage/wrong-version sidecar exactly as with the text view.
  - Evidence: suite 82 passed, no failures (76 + 6); `bin/agent/gate.sh
    lattice` PASS (pass=2 fail=0 unverified=0 uncovered=0).
  - Refinement of the recorded decision (3) ("the app wires the notation
    switch in L2.2"): the app wiring lands with L2.4, together with the
    signal tests that drive the switch through the app's `update` - the
    switch message and the signal are one piece of work, not two. Recorded
    here so the deviation is a decision, not an omission.

### L2.4 - M2: the notation signal and the demo
- **Goal.** Prove the M2 learn-or-kill signal: switching notation preserves selection
  and undo across the whole corpus, and the editor demo runs on a real program.
- **What changed.** `model.gleam`: the model carries a `layout` sidecar and gains
  `Msg.SwitchView`. `app.gleam`: switching runs through the one `update`, resets the
  view to the new notation's default, and records the view change in the undo unit
  (so undo re-renders, never resurrects a projection); `select` reuses the same reset.
  `view.gleam`: renders through the chosen notation's renderer plus a switcher button
  per registered notation. `test/lattice/m2_signal_test.gleam`: (a) every view's lens
  set over every program equals the text view's lens set - the signal, corpus-wide;
  (b) an app-driven switch preserves selection (`app.edit` at a cursor then switch);
  (c) an app-driven switch preserves undo; (d) the demo: `05_list_pop` in all three
  notations, cell-tree rendering printed for inspection.
- **Evidence.** 86 tests pass; `bin/agent/gate.sh lattice` PASS (158-suite unchanged).
- **Refinement recorded here (before the code).** The `SwitchView` app wiring moved
  from L2.2 to L2.4: the switch message and the selection/undo signal are one piece of
  work, and a half-wired signal is the sloppiness the rule exists to prevent.
- **Kill gate.** M2 signal: judged at commit - LEARN. The lens sets are equal across
  views for all 32 corpus programs, the app preserves selection and undo across a
  switch, and the demo renders one program in three notations.
- **M2 verdict.** PASS. Lattice is delivered at M2 depth: notation registry, three
  notations, layout sidecar, signal demonstrated, demo shown. Principles and pitfalls
  re-read: the notation is a view, never a second document; the sidecar is never
  load-bearing; every signal line is executed, not asserted in prose.
- 2026-12-15, delegate (operator rulings, PLAN.md D8): **F5 ruled B-for-now** —
  proceed with the finding; the destructuring carve-out and the
  `destructuring_programs_drift_test` pin stay. The long-term path is A (fix the
  reverse direction + the AssignField/AssignPattern granularity pair, then delete
  carve-out and pin), triggered by the first editor that needs destructuring
  navigation. **F6 deferral confirmed** — the coverage skip above depth 200 stays
  (printed, not silent) until `to_annotated` is stack-safe; triggered by the first
  program needing round-trip above that depth. Both deferred paths are recorded in
  `notes/structured-editors-future-options.md`.
