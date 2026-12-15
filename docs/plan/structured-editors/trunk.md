# trunk — milestone plan

Level 2 of 3. Parent: `PLAN.md` §6.1. Work items map to goal tasks
`trunk-corpus`, `trunk-navigation`, `trunk-command-perf`.

## Scope

The shared trunk the three editors build on: benchmark corpus with selection,
navigation spec with property tests, command vocabulary, basic perf harness.
`morph` is extended, not forked. No user-study protocol at prototype depth.

## Layout decision (L1)

Effort assets live in a new top-level `editors/` directory:

| path | content |
|---|---|
| `editors/corpus/` | corpus programs (`.eyg` + `.eyg.json` pairs), manifest, selection harness |
| `editors/perf/` | perf harness |
| `docs/plan/structured-editors/navigation-spec.md` | navigation spec (T2) |
| `docs/plan/structured-editors/commands.md` | command vocabulary (T3) |

The editors themselves will be Gleam packages (`packages/lever`,
`packages/weave`, `packages/lattice`) — decided in their own milestone plans,
noted here so the corpus layout stays host-agnostic. Adding `editors/` to the
tree makes the tier-0 map stale; regenerate with
`node pi-simple-world-model/bin/world_map.mjs` in the same commit.

## T1 — benchmark corpus (task `trunk-corpus`)

First step: investigate how to convert `.eyg` text to `.eyg.json` IR with the
existing toolchain (CLI or `gleam_parser`); the corpus keeps both forms per
program (weave consumes text, lever/lattice consume IR).

- 30 programs: 12 small (~10 IR nodes), 10 medium (~200), 5 large (2–5k),
  3 realistic app-shaped. Manifest records id, size class, node count, and
  which features each exercises (match arms, records, lists, holes, imports).
- Selection harness: `editors/corpus/select.eyg` (EYG, per AGENTS.md prefer
  EYG over bash) filters manifest entries by size class and feature.
- Learn-or-kill: **does every corpus program load and type-check with
  `gleam_analysis`?** A program that cannot be represented is a finding — fix
  the corpus, not the analysis.
- Gates: none for data; `eyg script entry.eyg` if `eyg_packages/` touched;
  `bin/agent/gate.sh <pkg>` for any package touched.

## T2 — navigation spec + property tests (task `trunk-navigation`)

- Spec `navigation-spec.md`: screen order vs tree order; left/right/up/down
  over `morph`'s `Projection`; invariants: up-then-down = identity, no dead
  ends, no unreachable nodes, screen-order traversal visits every node
  exactly once. Includes the three 1988-study misconceptions (statement-as-
  list-element, adjacent-as-sibling, ignore-optional-placeholders) as
  property cases, per the source doc's recommendation.
- Property tests against current `morph` in `packages/morph/test/`. No new
  dependency (a `gleam.toml` dependency is an escalation): hand-rolled
  deterministic generator with fixed seeds.
- Learn-or-kill: **do the invariants hold on current `morph`?** Failures are
  findings; the spec records intended behaviour and morph gets extended to
  meet it.
- Gates: gleam-gate skill on `packages/morph` (format --check, build
  --warnings-as-errors, test).

## T3 — command vocabulary + perf harness (task `trunk-command-perf`)

- `commands.md`: the shared vocabulary — `selectParent`, `wrap`, `split`,
  `abstract`, `gotoHole` — with semantics over `Editable`. All three editors
  consume it; none reimplements it.
- Perf harness `editors/perf/`: baseline measurements on corpus programs —
  parse `.eyg`→IR, typecheck IR, render IR via `morph/lustre`. Wall time with
  `@measured` date, per AGENTS.md (no cost-measuring script exists yet; the
  harness IS that script for this effort).
- Learn-or-kill: **are measurements repeatable (runs within ~10%)?** If not,
  record why before any editor optimises against them.
- Gates: per touched package as above.

## Order

T1 → T2 → T3 (the harness selects corpus programs; T3 depends on T1). T2 is
independent of T1 and may interleave.

## Review

- 2026-12-15, delegate (self-review): no scope change beyond the confirmed
  goal, so no operator review needed per PLAN.md §4. Decisions: L1 layout
  (`editors/` top-level); corpus keeps `.eyg` + `.eyg.json` pairs;
  hand-rolled generators instead of a new test dependency (escalation
  avoided); 30 programs split 12/10/5/3.
- 2026-12-15, delegate (self-review, T3 close-out): `commands.md` committed
  (23d24675) — vocabulary mapped onto morph (selectParent = navigation.increase,
  abstract = transformation.assign, wrap = transformation.function/call/list/
  record, gotoHole = navigation.next_vacant); `split` recorded as a GAP, no
  morph equivalent. Perf harness delivered at `editors/perf/` (Gleam package,
  javascript target, path deps on gleam_parser/gleam_analysis/morph; its own
  FFI for timing, corpus IO and per-pass process isolation; README.md documents
  protocol and limitations). T1/T2/T3 all complete; trunk closes.

  **Learn-or-kill (T3): are measurements repeatable (runs within ~10%)?**
  Answer, recorded before any editor optimises against them:
  - Suite totals and most phases >= 0.05 ms repeat within ~5-10% across fresh
    processes on a quiet host; on the loaded host of 2026-12-15 (load avg 3-4)
    allocation-heavy phases vary 10-70% between passes (worst observed:
    `01_chain` parse 13-25 ms, `01_chain` editable 70% spread). CPU pinning
    does not remove it: it is V8 GC/JIT behaviour under repeated ~3000-node
    tree allocation plus external interference.
  - Phases faster than 0.05 ms (editable/render on small programs, walk
    per-step) are under the harness noise floor: excluded from the verdict,
    reported as numbers. Sub-ms editor budgets need another technique.
  - **Morph finding flagged to the operator**: screen-order walk closure is
    O(n^2) in the seen list and projection equality grows superlinearly with
    walk depth — the walk does not close within 500 steps on
    `large/04_big_list` (~10-40 ms per step as the seen list fills). Editors
    must not use seen-list dedup for full-document walks on large documents;
    this is a morph extension item for the editor phase, like F2.
  - Baselines worth remembering (pass medians, 2026-12-15, loaded host):
    parse ~0.1 ms (small) to ~15 ms (3k nodes); check ~0.1-1 ms (small/medium)
    to 15-50 ms (large) with `02_record` at ~210 ms (record-heavy inference,
    ~10x the other large programs); render 0.02-20 ms; navigation.next ~0.5-2
    microseconds per step.