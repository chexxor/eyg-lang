# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

---
id: invariant.cli.test-suite
type: invariant
owner: human
status: current
verified_at: 2026-12-07
verify: "for p in aok standard eyg overlay json fs edit option http; do grep -q eyg_packages/$p/ entry.eyg || exit 1; done && grep -q 'eyg script entry.eyg' .github/workflows/test.yml"
confidence: high
sources: [entry.eyg, .github/workflows/test.yml]
supersedes: null
superseded_by: null
---

`eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`.
A failure is a broken package in this repository, so fix the package rather than
publishing around it. As of 2026-12-07 the run reports `149 passed, 0 failed` and takes
about 21 seconds, fetching hub references along the way - too slow and too networked for
a `verify` command, which the gate kills at 20 seconds. So this claim verifies the wiring
(entry.eyg imports all nine package suites, and CI runs the suite at
`.github/workflows/test.yml:180`); the counts themselves are read from the CI run.

---
id: invariant.cli.effect-surface
type: invariant
owner: human
status: current
verified_at: 2026-12-07
verify: "grep -q 'pub type Effect' packages/touch_grass/src/touch_grass/harness/computer.gleam"
confidence: high
sources: [packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/loam/src/loam/platform/computer.gleam]
supersedes: null
superseded_by: null
---

Everything an EYG program can do to the outside world is one of the constructors of
`touch_grass/harness/computer.Effect`. A new capability means a new constructor here,
which is a language change reviewed like one - not a helper hidden in a package.

---
id: invariant.world-model.project-local
type: invariant
owner: human
status: current
verified_at: 2026-12-07
verify: "grep -q 'pi-simple-world-model' .pi/settings.json && test -f docs/world/00-map.md"
confidence: high
sources: [.pi/settings.json, docs/world/00-map.md]
supersedes: null
superseded_by: null
---

The world model package is declared project-locally in `.pi/settings.json`, so a session
opened in this repository loads the `world_model` tool and injects `docs/world/00-map.md`
into its system prompt. The gate is `pi --world-model-check`, which lints, checks the
index and verifies every claim.
