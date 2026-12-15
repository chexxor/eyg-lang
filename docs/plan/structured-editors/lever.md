# lever — milestone plan

Level 2 of 3. Parent: `PLAN.md` §6.2. Work items map to goal tasks
`lever-plan` (this document), `lever-m0`, `lever-m1`.

## Scope

The output-directed editor: EYG IR values rendered in a browser become
handles; a pointer/field edit synthesizes the IR edit that makes it true.

- **M0** (task `lever-m0`): render EYG IR values as interactive widgets in
  the browser; no editing. Learn-or-kill: *can every `gleam_ir` value be
  rendered generically?*
- **M1** (task `lever-m1`): provenance tracing — drag/field edits patch
  constants, then record-field and list-element lenses; preview before
  apply; one gesture = one undo. Learn-or-kill: *is provenance tracing
  through `apply`/`let` tractable?* — answered YES for the pure subset
  (Review below).
- **M2** (task `lever-m2`, added at plan-revision, PLAN.md D5): demonstrate
  the list/constant lenses in the browser on the corpus and log the
  ambiguity rate. Learn-or-kill: *how often is the naive edit ambiguous?*

Out of scope (PLAN.md D5): parameterization and the ambiguity chooser
(source M3), effect gating beyond a minimal freshness gate (source M4),
user studies.

## Layout decision (L1)

- `packages/lever`: a Gleam package with `target = javascript`, following
  the `packages/website` pattern (`gleam dev` serves it). Pure core never
  touches I/O (decision D4); the app shell and corpus loading are the shell.
- Core modules: `lever/value.gleam` (Value → widget model, pure),
  `lever/provenance.gleam` (value ↔ IR node paths), `lever/lens.gleam`
  (bidirectional lenses, ≤4 kinds), `lever/synth.gleam` (edit synthesis +
  diff), `lever/app.gleam` (host shell: canvas + code pane).
- Precedent found 2026-12-15: `packages/website` already evaluates EYG in
  the browser and renders `eyg_interpreter` Values as HTML
  (`src/website/components/output.gleam`, editor route). lever M0 extends
  that pattern to widgets with provenance hooks; the website is reference
  code to read, not to edit (it is not this effort's package).
- Dependencies in `packages/lever/gleam.toml` are a subset of what
  `website`/`morph` already use (eyg_ir, eyg_interpreter, eyg_parser,
  lustre, gleam_json, morph) — no new external packages, so no escalation
  on the dependency rule. Test setup follows the `morph` precedent
  (gleeunit dev-dependency); flagged for operator ratification together
  with the open `editors/perf` gleeunit question.

## M0 work items (task `lever-m0`)

- **L0.1** package skeleton: `gleam.toml` (javascript target, deps above),
  entry module, empty test file so `gleam test` has something to run.
  Gate: `bin/agent/gate.sh lever` (format --check, build
  --warnings-as-errors, test).
- **L0.2** value → widget model (pure): `render(v) -> Widget` covering all
  eight `eyg_interpreter` Value constructors: Integer → numeric field,
  String → text field, Binary → byte display, LinkedList → stack of rows,
  Record → form, Tagged → tabbed switcher, Closure → inert lambda chip,
  Partial → placeholder. The widget model is data (no Lustre), so the core
  stays testable without a browser.
  **Learn-or-kill signal M0: can every `gleam_ir` value be rendered
  generically?** Record a per-constructor verdict. Closure/Partial are
  expected to render but not be editable handles — that is a finding, not
  a failure; the signal fails only if a constructor cannot be rendered at
  all.
- **L0.3** evaluation wiring: run a corpus program through
  `eyg_interpreter` in the browser (the website editor route is the model)
  and expose the result Value to the widget model. No provenance yet.
- **L0.4** host shell: Lustre app with canvas (widgets) **and code pane**
  (source/IR view via `morph/lustre`) always both visible — pitfall 1.
  Corpus selection reads `editors/corpus/` (manifest + program files);
  investigate how a `gleam dev`-served package reaches files outside its
  own directory (symlink, copy step, or embedded fixtures) — decision
  recorded here when made.
- **L0.5** corpus demonstration + evidence: render all 12 small and 10
  medium programs; sample the large ones (`04_big_list`, `02_record`) and
  record render cost against the trunk baselines (trunk.md Review).
  Evidence: commands run plus observed output, or the browser harness.
- M0 gates: `bin/agent/gate.sh lever` PASS; `bin/agent/audit.sh` exit 0;
  `eyg script entry.eyg` only if `eyg_packages/` changes (it should not).

## M1 work items (task `lever-m1`)

- **L1.1** provenance investigation + trace mode. First question: does
  `eyg_interpreter` expose anything value→node-path? (It is expected not
  to — the source doc calls provenance "the core research component".)
  Build a trace mode for pure expressions that records, for each produced
  value, the IR node path (field index, cons position, match branch,
  application) that produced it. Pitfall 2: never trace through an
  optimizing evaluation — confirm which evaluation path the browser
  interpreter uses; if any optimization exists, keep a shadow trace of the
  unoptimized pass instead.
- **L1.2** constant lens: `put(old, new, provenance) -> Edit` patching the
  literal at the provenance path; re-evaluate; code pane updates. Preview:
  the diff of the IR node before/after (plus source text where derivable)
  is shown before apply — pitfall 5, principle 2. One gesture = one undo.
- **L1.3** record-field and list-element lenses: field-index and
  cons-position paths, same preview/apply discipline. Lens kinds capped at
  four (constant, record field, list element, one reserved slot) —
  pitfall 4, no general lens library.
- **L1.4** degradation: when no minimal edit exists (hard problem 2), the
  widget reports "the code that made this" — highlight the provenance path
  — rather than guessing (principle 5: say exactly why, in terms of the
  code).
- **L1.5** minimal effect freshness gate: drags inside a pure subexpression
  are live; an effectful result is frozen with an explicit re-run
  affordance (pitfalls 3 and 6: pure expressions plus exactly one effectful
  demo program, not the full effect system).
- **L1.6** corpus demonstration + evidence: at least three corpus tasks —
  change a record field value, edit a list element, change a constant that
  feeds a computed output — with recorded commands/output; log any observed
  ambiguity (feeds the later M3 decision).
- **Learn-or-kill signal M1: is provenance tracing through `apply`/`let`
  tractable?** Record which constructors trace cleanly, and where the side
  table becomes ambiguous or incomplete.
- M1 gates: `bin/agent/gate.sh lever` PASS including pure-core tests for
  lens/synth/provenance (hand-rolled cases, no new dependency);
  `bin/agent/audit.sh` exit 0.

## M2 work items (task `lever-m2`)

The source places record/list lenses at M2; this effort built them at M1
(L1.3) and closed M1 with them unit-tested but browser-undemonstrated
(Review, M1 close-out finding). M2 is demonstration plus the source's
signal, not new lens code:

- **L2.1** coverage decision (open decision O4, PLAN.md §8.1): extend the
  shadow tracer to builtins, or add pure list/constant demo programs to the
  corpus, so the list and constant lenses get a browser demonstration.
  Decide at start and record here; the choice trades tracer scope against
  corpus scope. **Ruled 2026-12-15 — B (operator approved the
  recommendation; PLAN.md D7).** Pure demo programs join the benchmark
  corpus. Consequences, recorded: two programs — a pure list program with a
  shared let-bound use (the L2.3 finding: that is where the naive edit is
  ambiguous) and a numeric-record program for the constant lens; manifest
  rows for both; the weave corpus snapshot regenerated (30→32 programs)
  with the parser round-trip and selection suites re-run; the corpus range
  deviation (32 > 20-30) recorded as D7. The tracer needs zero changes
  (pure list literals already trace, `provenance_test.gleam:41`).
- **L2.2** browser demonstration of the list-element and constant lenses on
  the corpus (or the demo programs L2.1 chooses), same edit discipline as
  M1: preview before/after, apply, one undo (pitfall 5). Evidence: commands
  plus observed output (headless Chromium harness, as M1). **Next: on the
  two programs L2.1 ruled (B).**
  **Done 2026-12-15**, on the two programs L2.1 ruled (B). Both demos ran
  against the built app (`gleam build --target javascript`) served on
  `127.0.0.1:8124` through the `corpus` symlink — the 32-row manifest lists
  both programs — in headless Chromium, zero console errors in both runs:
  - **Constant lens** — `NODE_PATH="$(npm root -g)" node demo/edit.cjs
    http://127.0.0.1:8124/index.html 14_numeric_record 9 3`:
    `[selected] canvas="x3y4"`, `[clicked-leaf] prefill="3"`,
    `[preview] before={x: 3, y: 4} after={x: 9, y: 4}`,
    `[applied] canvas="x9y4"`, `[undo-visible] true`,
    `[undone] canvas="x3y4"` — **EDIT DISCIPLINE: PASS**.
  - **Shared-scope list edit** — new `demo/shared_edit.cjs`:
    `[selected] leaves=6 canvas="first123second123"` (every element of the
    shared let-bound list renders in BOTH record fields),
    `[clicked-leaf] prefill="1"` (the `1` in the FIRST list),
    `[preview] before={first: [1, 2, 3], second: [1, 2, 3]} after={first: [9, 2, 3], second: [9, 2, 3]}`,
    `[applied] canvas="first923second923"` — **one edit changed both lists**,
    `[undone] canvas="first123second123"` — **SHARED EDIT DISCIPLINE: PASS**.
    The M3 "apply to all occurrences" shape, resolved by the trace without a
    chooser: provenance pins the gesture to the shared traced node (R2 of
    L2.3), so the naive edit IS the all-occurrences edit.
  This closes the M1 close-out finding ("unit-tested but
  browser-undemonstrated") for both lenses.
- **L2.3** ambiguity rate (source §lever M2 signal): for naive edits on at
  least three corpus programs, count how often more than one minimal edit
  satisfies the gesture (ambiguous provenance), and log the rate. No chooser
  UI (that is M3) — the rate is the finding.
  **Done 2026-12-15**, ahead of L2.1's ruling on purpose: the measurement is
  stable under every O4 outcome (the ruling changes L2.2's demo target, not
  the measurement's method), and the goal asks for concrete steps while a
  decision waits. `lever/ambiguity.gleam` (pure) + 9 tests; suite 43 passed;
  `gate.sh lever` PASS. A gesture is a click on an editable leaf with a
  replacement constant; the candidate edit space is every traced leaf path
  (single-node `patch.replace_at` — the lens's whole edit space); satisfaction
  is empirical: apply, re-trace, walk the gesture's structural route to its
  leaf. Rates over 7 programs (the 3 traceable corpus programs + 5 designed
  probes; 14 gestures):
  - **R1 multi-edit ambiguity (the plan's wording): 0 everywhere.** Every
    gesture is satisfied by exactly one path — its own origin. Provenance
    pins the naive edit on the whole measured surface (the invariant
    `pinned + multi_edit_ambiguous == gestures` is a test).
  - **R2 scope ambiguity: 0 on the corpus; 2/2, 2/3, 2/2 on the sharing
    probes.** Where a let-bound value feeds two positions (a variable
    inherits its definition's origin), the naive edit patches the shared
    node: one edit, every occurrence — the gesture cannot say "only this
    one". This is the phenomenon this tracer's provenance actually produces,
    and the M3 chooser's "apply to all occurrences" question.
  - **R3 value duplication: 1 probe each for record literals and list
    elements** (`{a: 5, b: 5}`, `[1, 2, 2]`): per-position gestures are
    pinned, but a value-based reading ("change the 5") multiplies — also M3.

  **Finding for O4: the corpus's editable surface is too thin to measure the
  rate on alone.** The whole traceable corpus is `04_record` and
  `10_destructure` — one gesture each (03_identity's lambda application
  freezes via Computed, L1.4; 09_hole is refused; every other program uses
  builtins, imports or externs and falls to the freshness gate). The rate is
  only measurable on programs with shared use or duplicated values, which
  the corpus does not contain. Whichever way O4 is ruled, the demo programs
  should exhibit sharing: that is where the naive edit is ambiguous, and a
  demo that avoids it would demonstrate the uninteresting case.
- M2 gates: `bin/agent/gate.sh lever` PASS; `bin/agent/audit.sh` exit 0;
  Review entry plus findings updated (PLAN.md D6: no close on assertion).

## Pitfalls checklist (source §1) — honoured, checked at close

1. Canvas is never the only surface — L0.4; verified at M0 close.
2. No tracing through an optimizing evaluation — L1.1.
3. No effect re-runs on drag — L1.5.
4. ≤4 lens kinds — L1.3.
5. Inferred edits always shown as a diff before apply — L1.2/L1.3.
6. Pure expressions plus one effectful demo, not the full effect system —
   L1.5.

Principles 3–6 (canvas is a view, never a parallel model; synthetic edits
respect scope/capture/types; failure explains itself; text and pointer
edits compose) are design constraints on L0–L1; the two that produce
observable artefacts (diff-before-apply, failure-explains-itself) are
L1.2 and L1.4. Scope/capture/type-respecting synthesis is bounded to the
constant/record/list lenses of M1 — alpha-renaming and parameterization
are M3 and out of scope here; the plan says so rather than pretending.

## Order

L0.1 → L0.2 → L0.3 → L0.4 → L0.5 → M0 review → L1.1 → L1.2 → L1.3 →
L1.4/L1.5 → L1.6 → M1 review → L2.1 → L2.2 → L2.3 → M2 review. lever closes
(all three milestones demonstrated, findings document written, plan Review
updated) before weave-m2 starts (PLAN.md §5; weave-m1 was in flight at the
scope expansion and completes first).

## Review

- 2026-12-15, delegate (self-review per PLAN.md §4): no scope change
  beyond the confirmed goal, so no operator review needed. Decisions:
  L1 layout (`packages/lever`, javascript target, website pattern);
  widget model as pure data with a Lustre shell; dependencies restricted to
  what website/morph already use; gleeunit dev-dep per morph precedent,
  flagged for operator ratification with the open perf-harness question;
  M1 bounded to constant/record/list lenses (parameterization deferred to
  a future M3, consistent with D3 prototype depth).
- 2026-12-15, delegate (M0 close-out): **M0 learn-or-kill signal — *can
  every `gleam_ir` value be rendered generically?* — answered YES.** All
  eight `eyg/interpreter/value` constructors render through
  `lever/value.from_value` (Number/Text/Bytes/Rows/Form/Tagged plus
  `Inert` for Closure and Partial). Closure and Partial render as inert
  chips, not editable handles; that is the expected M0 boundary, not a
  failure — the signal only fails if a constructor cannot render at all,
  and none does. Evidence: 9 unit tests in `test/lever/value_test.gleam`
  (one per constructor + record-field sort + `to_text`).

  **Corpus demonstration** (`demo/sweep.cjs`, headless Chromium, zero
  console errors): **25/30 programs render.** The 5 that do not are all
  explained, and two are M0 findings:
  - `09_hole` — parse-only by design (a hole has no value); eval-failed
    is correct.
  - `10_extern` — an `extern` declaration needs a runtime loader the empty
    browser scope does not have.
  - `01_team_report`, `02_log_analyzer`, `03_task_tracker` (realistic) —
    these `import "eyg_packages/standard"`; the browser evaluation path
    uses an empty scope and does not resolve package imports. **Finding:
    M0 evaluation has no package resolution.** M1+ must add a hub/cache or
    embed the standard library if realistic programs are to render.
  - Widget coverage: corpus top-level results are mostly `Number` and
    `Form`; `Rows`, `Tagged` and `Bytes` are exercised by unit tests but
    not by any corpus top-level result. **Finding: the corpus does not
    exercise the list/tagged/bytes widgets end-to-end** — worth a corpus
    addition or an M1 demo program.

  **Large-program latency** (click→result wall time in the browser,
  including fetch + parse + eval + widget + DOM patch, `@measured
  2026-12-15`, loaded host): `02_record` 112 ms, `04_big_list` 124 ms,
  `01_chain` 146 ms, `03_tower` 151 ms on ~2400–3200-object programs.
  Against the trunk baselines (trunk.md Review: parse ~15 ms, morph render
  ≤20 ms at 3k nodes), lever's value pipeline is dominated by interpreter
  evaluation plus fetch plus DOM patching, not by widget rendering — the
  render phase itself stays small. Sub-16 ms drag feedback (source §1
  latency) will need the cached value graph or incremental evaluation the
  source doc describes; M0 does not attempt it.

  **Gates:** `bin/agent/gate.sh lever` PASS (format --check, build
  --warnings-as-errors, `gleam test --target javascript --runtime bun`,
  10 passed); `bin/agent/audit.sh` exit 0. `eyg_packages/` untouched, so
  `entry.eyg` not re-run for this package.

  M0 complete. Next: M1 (L1.1 provenance investigation).

- 2026-12-15, delegate (L1.1 provenance investigation): **the interpreter
  exposes no value->node-path side table.** `eyg_interpreter` is a CEK
  machine (`state.gleam`): `eval`/`apply`/`call` thread a `meta` span for
  diagnostics but the produced `Value` carries no provenance, and the only
  `Trace` is for stack traces. This confirms the source doc: provenance is
  "the core research component" and must be built.

  **Decision (L1.1): a lever-local shadow tracer, not an interpreter
  change.** `eyg_interpreter`'s `Value(m, context)` is shared by the CLI,
  website, morph and overlay; adding provenance to it is a breaking change
  to a package every host builds, for a feature only lever needs. So
  `lever/provenance.gleam` is a pure evaluator over the **pure IR subset**
  (let, lambda, apply, variable, integer/string/binary literals, record
  construction via Empty/Extend/Overwrite, list construction via Tail/Cons,
  select, tag, case/NoCases) that returns the value *and* a provenance
  mapping each value leaf to the IR node that produced it. Rationale:
  - zero risk to shared packages (no gleam-gate ripple, no snapshot
    review);
  - M1's lenses (constant, record field, list element) are all pure;
  - the source doc explicitly endorses a "shadow trace mode";
  - programs that need builtins or effects fall through to the freshness
    gate (L1.5): the real interpreter renders them, editing is refused with
    "the code that made this" (L1.4).

  **Divergence control:** for every pure corpus program a property test
  asserts the shadow tracer's value equals the real interpreter's value, so
  the canvas can show the traced value without drifting from M0.

  **Honest scope:** the tracer is not an optimizing evaluator (pitfall 2 is
  satisfied by construction - it is the only evaluator for traced programs,
  and a shadow of the unoptimized path for the rest). Builtins are out of
  scope at M1: a value whose origin is a builtin call is "computed",
  editable only where a record/list leaf inside it is a literal. The
  learn-or-kill signal (is tracing through apply/let tractable?) is
  answered by what this tracer covers and where it stops.

- 2026-12-15, delegate (M1 close-out): **M1 learn-or-kill signal — *is
  provenance tracing through `apply`/`let` tractable?* — answered YES for the
  pure subset, with named boundaries.** `let`, `apply`, variables, literals,
  record construction (Empty/Extend/Overwrite), list construction (Cons/Tail),
  select, tag and case all trace to IR paths that `patch.replace_at` walks back
  down exactly: the divergence-control cross-check (7 pure programs, tracer vs
  the real interpreter, all agree — including destructuring and lists) and the
  patch integration tests (parse -> trace -> patch -> re-evaluate) prove the
  paths and the descent agree. Where tracing stops, and what happens there:
  - **lambda bodies** are `Computed` (the body's IR path is relative to the
    definition site, not the application site), so a value produced by applying
    a closure is read-only — demonstrated on `03_identity` (frozen region with
    the reason, L1.4);
  - **builtins, effects, references, holes** are `Unsupported`: the whole trace
    is refused, `editable` is None, and the canvas shows the real
    interpreter's value with no editing affordance — the freshness gate
    (L1.5), demonstrated on `01_arith`.

  **What was built (L1.2-L1.6).** `patch.gleam` (constant lens: `replace_at`
  walks a provenance path and swaps the literal; `edit` wraps before/after for
  preview/undo). `handle.gleam` rebuilds the widget tree from a `Traced` value,
  walking value and `Origin` in lockstep: traced literal leaves become editable
  handles, record fields / list elements / tag payloads recurse, computed
  regions freeze with a reason. The app (`model`/`app`/`view`) wires the flow:
  click a leaf -> controlled editor prefilled with the current literal ->
  submit synthesizes the patch and **previews the program's value before/after**
  -> apply patches the tree, re-evaluates, re-traces and pushes **one undo
  entry** -> undo restores the previous tree. Pitfall 5 honoured: no edit is
  applied without a preview. Lens kinds stay within the M1 cap (constant,
  record field, list element) — no general lens library (pitfall 4).

  **Corpus demonstration (L1.6)** — `demo/edit.cjs` and `demo/readonly.cjs`
  (headless Chromium, host playwright, `gleam.toml` unchanged), run against the
  served app (`gleam build --target javascript` + `python3 -m http.server
  8124`), `@measured 2026-12-15`:
  - `04_record` record-field edit — **EDIT DISCIPLINE: PASS**, zero console
    errors: clicked the `name` leaf (editor prefilled `Alice`), typed `Bob`,
    preview showed `before={name: "Alice"}  after={name: "Bob"}`, apply changed
    the canvas to `name "Bob"`, an undo affordance appeared, undo restored
    `name "Alice"`.
  - `01_arith` (builtins) — **READ-ONLY: PASS**: canvas `16`, 0 editable leaves
    (freshness gate).
  - `03_identity` (lambda application) — **READ-ONLY: PASS**: canvas `42`, 0
    editable leaves, 1 frozen region with the reason (degrade).

  **Finding — the browser-editable corpus surface at M1 depth is pure record
  programs.** The corpus's list and constant programs all use builtins
  (`!int_add`, `!list_pop`, `!int_divide`), so the tracer refuses them and they
  render read-only; the only pure programs with editable leaves are record-based
  (`04_record`, `10_destructure`, `02_record`). The constant and list lenses
  are implemented and covered by unit tests (`patch_test`, `handle_test`) but
  are not browser-demonstrated on the corpus. This feeds a later decision:
  extend the tracer to builtins, or add pure list/constant demo programs to the
  corpus, if fuller browser coverage is wanted (operator call, not taken here).

  **Gates:** `bin/agent/gate.sh lever` PASS (format --check,
  build --warnings-as-errors, `gleam test --target javascript --runtime bun`,
  34 core tests); `bin/agent/audit.sh` exit 0 (pre-existing warnings only).
  `eyg_packages/` untouched, so `entry.eyg` not re-run for this package.

  M1 complete. lever is done: both milestones demonstrated, findings recorded.
  Next: weave (PLAN.md §5) — starts only now that lever is closed.

- 2026-12-15, delegate (plan-revision, task `plan-revision`): M2 section
  added (PLAN.md D5). The source's M2 lens work is already built (M1 L1.3);
  M2 is the browser demonstration of the list/constant lenses (closing the M1
  coverage finding) plus the ambiguity-rate signal, with the tracer-vs-corpus
  coverage decision (O4) deferred to L2.1 start. No new dependencies, so no
  escalation. M2 gate per PLAN.md D6.
- 2026-12-15, delegate (M2 close-out): **M2 learn-or-kill signal — "How
  often is the naive edit ambiguous? Log a rate" — recorded (L2.3).** R1
  multi-edit ambiguity 0% over 14 gestures (provenance pins the naive edit;
  `pinned + multi_edit_ambiguous == gestures` is a test); R2 scope ambiguity
  0% on the 30-program corpus but the sharing probes' real shape (2/2, 2/3,
  2/2); R3 value duplication 1 probe each for record/list. L2.2 then showed
  the R2 phenomenon in the browser: one gesture on `13_shared_list` changed
  both lists, because the trace pins the edit to the shared node. The rate is
  the finding; the chooser that would mediate it is M3, out of scope (D3).

  **Source §lever principles, re-read and confirmed honoured:**
  1. *Every visual affordance reverse-mappable to a node path* — every leaf
     carries an `At(path)` origin; anything the tracer cannot pin renders
     Frozen with a reason and is never an affordance (L1.4, tests).
  2. *Preview before apply; apply must be one undo* — both M2 demos show the
     preview before apply, and one undo click restores the tree (undo is one
     entry per gesture, `confirm`/`undo` in `app.gleam`).
  3. *The canvas is a view of the program, never a parallel model* — the
     canvas renders the handle tree derived from the IR tree; an edit patches
     the IR tree itself, then re-traces and re-evaluates; the code pane keeps
     the source beside it.
  4. *Synthetic edits respect scope, capture, types* — replacements are
     typed IR literals synthesized by the lens; bounded to constant/record/
     list lenses; alpha-rename and parameterization are M3 and the plan says
     so rather than pretending (see the note under the pitfalls checklist).
  5. *When inference fails, say exactly why* — Frozen regions name the
     reason; patch/manifest/evaluation failures render in the failure panel
     (`describe_patch_error` and friends).
  6. *Text and pointer edits compose* — lever's pointer edits mutate the
     canonical IR document; the corpus file and the code pane are the same
     document, not a second surface. The composition claim is bounded as the
     plan records: lever is the pointer-editing surface over canonical IR.

  **Source §1 pitfalls, re-read against the checklist above:** all six
  honoured — code pane beside the canvas (L0.4, M0 close); shadow tracer,
  not an optimizing interpreter (L1.1); freshness gate, no effect re-runs
  (L1.5); three lens kinds ≤ 4 (L1.3); diff before apply, re-demonstrated in
  both M2 demos; pure expressions plus the corpus's one effectful demo tier
  (L1.5). No pitfall was tripped at M2, and none is newly at risk: the M2
  work added no lens kinds, no effect surface and no tracing change.

  **M2 gate evidence.** `bin/agent/gate.sh lever` PASS (javascript target,
  45 tests); the corpus extension re-gated the parser: `bin/agent/gate.sh
  gleam_parser` PASS (beam + javascript, 215 tests each, round-trip 32/32,
  selection 32/32); EYG suite 158/0 in both gate runs (the baseline diff
  touches `eyg_packages/`, so the gate ran it); `bin/agent/audit.sh` exit 0
  (this session); demo commands plus observed output recorded under L2.2.
  **lever is complete**: M0/M1/M2 all demonstrated, findings document
  (ambiguity.gleam + this Review) written, M3 parameterization and the
  chooser remain named future work, not silent gaps.