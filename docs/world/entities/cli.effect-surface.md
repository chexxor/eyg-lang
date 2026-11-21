---
id: cli.effect-surface
type: entity
owner: human
status: current
verified_at: 2026-11-21
verify: "grep -c '^  [A-Z][A-Za-z]*' packages/touch_grass/src/touch_grass/harness/computer.gleam | grep -qx 22"
confidence: high
sources: [packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/loam/src/loam/platform/computer.gleam, guides/cli_effects_reference.md]
supersedes: null
superseded_by: null
---

# cli.effect-surface

The effects available to a program run by the CLI: filesystem, `Fetch`, `Env`, `Now`,
`Random`, `Sleep`, `Exit`, the standard streams, crypto and `EygParse`. The constructors
live in `packages/touch_grass/src/touch_grass/harness/computer.gleam`; the Loam harness in
`packages/loam/src/loam/platform/computer.gleam` maps each one onto a host effect without
running it. `guides/cli_effects_reference.md` documents them for users.

Adding a feature normally means composing these, not adding an effect. When a new effect
is unavoidable, say why, keep it general, and change both files plus the user guide.

## Not this

Not the place to learn effect syntax or to find runtime-specific effects: the overlay
harnesses and each embedding host define their own. It does not carry the policy gate
either - that is `packages/gleam_cli/src/eyg/cli/policy_runner.gleam`.
