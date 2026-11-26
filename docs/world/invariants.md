# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

---
id: invariant.cli.test-suite
type: invariant
owner: human
status: current
verified_at: 2026-11-26
verify: "eyg script entry.eyg | grep -qE '^[0-9]+ passed, 0 failed$'"
confidence: high
sources: [entry.eyg]
supersedes: null
superseded_by: null
---

`eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`.
A failure is a broken package in this repository, so fix the package rather than
publishing around it. The suite takes about five seconds, so it is an event, not a loop.

---
id: invariant.cli.effect-surface
type: invariant
owner: human
status: current
verified_at: 2026-11-26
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
verified_at: 2026-11-26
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
