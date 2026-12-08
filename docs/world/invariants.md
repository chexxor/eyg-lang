# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

---
id: invariant.cli.test-suite
type: invariant
owner: human
status: current
verified_at: 2026-12-08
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
verified_at: 2026-12-08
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
verified_at: 2026-12-08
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

---
id: invariant.manifest-outside-the-term
type: invariant
owner: human
status: current
verified_at: 2026-12-08
verify: "grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && ! grep -qE '(Rewrite|Substitution|Manifest|Foreign|Guard)\(' packages/gleam_ir/src/eyg/ir/tree.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/gleam_ir/src/eyg/ir/car.gleam, docs/world/decisions/ADR-004-performance-ffi.md, notes/ffi-backlog.md]
supersedes: null
superseded_by: null
---

The performance manifest is not part of the document. A fast body may replace a definition only
through a record held beside the module's CID; no rewrite, substitution or foreign call may appear
in the IR term, because the term is the address.

The verify command checks two things at once: `Expression(m)` still has a builtin node carrying only
a label (`packages/gleam_ir/src/eyg/ir/tree.gleam:42`), and no rewrite-shaped constructor - `Rewrite`,
`Substitution`, `Manifest`, `Foreign`, `Guard` - has been added to it. `cid.from_tree` hashes the term
block and nothing else (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`), so a rewrite inside the term
would change the address of every program that uses it.

What the claim does **not** say: that a manifest exists as data. Today the only host bodies are string
literals in `packages/gleam_compiler/src/eyg/compiler/js.gleam`, and the CAR header has no field for
one - it is `Header(version: Int, roots: List(v1.Cid))` (`packages/gleam_ir/src/eyg/ir/car.gleam:15-21`),
which is the whole CARv1 header. The invariant is a fence on the IR, and it is checkable now because
the grant it would attach to (`cli.ffi-declaration`) exists. Where the manifest itself lives is still
open: `notes/ffi-presentation-manifest-container.md`.
