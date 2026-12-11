---
id: ADR-000-world-model
type: adr
owner: human
status: accepted
verified_at: 2026-12-10
verify: "test -d docs/world/entities && test -f docs/world/roster.yaml"
confidence: high
sources: [docs/world/00-map.md, docs/world/invariants.md, docs/world/roster.yaml]
supersedes: null
superseded_by: null
---

# ADR-000: a cited world model, loaded through a project-local package

## Context

Sessions start in this repository with no memory of the last one. The facts that survive -
where the effects live, which suites `entry.eyg` runs, that the package needs
`eyg script entry.eyg` to stay green - are rediscovered from `AGENTS.md` and the tree on
every start, and a stale assumption is only caught after it has been acted on.

## Decision

`docs/world/` holds markdown with front matter, where every claim carries a shell command
that re-derives it from source. The reader and the gate are the `pi-simple-world-model`
package, loaded project-locally through `.pi/settings.json` rather than vendored: one copy,
one owner, no drift to reconcile. The `.pi/settings.json` file is a per-developer choice and
is deliberately not shipped in this tree: its package path points outside the repository, so
a committed copy would be machine-local. Developers who want the gate enable it in their own
`.pi/settings.json`. The port log behind this decision
(`notes/porting-modula-world-model.md`) stays local to `error-reporting-p0`.

On session start the package injects `docs/world/00-map.md` into the system prompt and
registers the `world_model` tool, so the layout is loaded instead of rediscovered.
`pi --world-model-check` is the gate: lint, index freshness, then every claim.

## Alternatives rejected

- Vendoring the package as `pi-simple-world-model/` in this tree: a second copy with its
  own release cadence, which is exactly the drift the package's own ADR warns about.
- A prose-only `docs/` page: nothing fails when it goes stale, so it goes stale.

## Consequences

+ The map is in front of the agent on every start; a claim that no longer holds fails
  `verify` instead of misleading the next session.
+ Upgrading the package is one path edit, not a re-copy.
- The gate depends on a sibling checkout of `pi-simple-world-model`, declared per developer
  rather than committed; a clone without it loads no world model, and the tree stays honest
  about it - no claim asserts the declaration.
