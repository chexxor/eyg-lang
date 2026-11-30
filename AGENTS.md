# EYG language

The [README](./README.md) file contains top level description of the project.
If anything is unclear about purpose then add updates to this file when making proposals.

Always read the [CONTRIBUTING](./CONTRIBUTING.md) guide, it explains how to set up local development and work in the repository.

## Start of a session: the world model

[`docs/world/`](./docs/world) is this project's world model. The `pi-simple-world-model`
package declared in [`.pi/settings.json`](./.pi/settings.json) injects
[`docs/world/00-map.md`](./docs/world/00-map.md) into the system prompt and registers the
`world_model` tool, which returns claim records (`id | status | verified_at | verify |
sources`) rather than prose. Use `world_model` with `action=claims` before acting on a claim
from `docs/world/`, and `action=verify` to run that claim's command; act only when it exits
0, otherwise the claim is stale and the code is right.

To check or repair the model:

- gate (lint, index freshness, every claim): `pi --world-model-check`
- lint only: `node ../pi-eyg-codemode/pi-simple-world-model/bin/world_lint.mjs`
- regenerate the index: `node ../pi-eyg-codemode/pi-simple-world-model/bin/world_map.mjs`

The package lives in a sibling checkout, `~/Git/pi-eyg-codemode/pi-simple-world-model` (the
workspace formerly named `pi-eyg-expressions`).
The map's generated footer names `npm run world`, `world:lint` and `world:map`: this
repository has no root `package.json`, so those are the package's commands, not ours; the
commands above are the real ones. A change that makes a claim false updates that claim's
`verify` and `sources` in the same commit, and the index is regenerated with it.

## Writing EYG

When writing eyg code read the [syntax guide](./guides/syntax.md).
To start exploring the codebase read the [explore the filesystem guide](./guides/explore_the_file_system.md).

EYG programs can only interact with the outside world through effects and each runtime has different effects.
The effects available to the CLI are implemented [here](./packages/loam/src/loam/platform/computer.gleam).
When asked to implement features avoid adding new effect.
If a feature cannot be implemented without new effects then a new effect can be created.
Ensure that the rational for new effects is explained and that the new effect is general and useful in other situations.

Prefer writing EYG over bash, it is safer.
EYG does not have an effect to run shell commands.
Resort to bash only when shell commands are needed.

For small CLI snippets prefer `eyg run -c '<code>'`, `eyg eval -c '<code>'` over creating throwaway files.

`RelativeReferences` can be encoded to get a content identifier.
However this cannot be referenced or published as it's evaluated value is not constant.

A `@name` reference resolves to the latest published version of a package.
For reproducible scripts use the pinned forms described in the
[syntax guide](./guides/syntax.md#named-packages):

## EYG packages

All code written into `eyg_packages` must be completly tested.
Ensure that the whole suite of tests still pass by running `entry.eyg` from the top level of the repository.

## Notes

DO NOT save memories, keep notes instead.

Notes are recorded in the `notes` directory.

Refer to relevant notes when working to not repeat issues.
Write notes for design decisions when a trade-off has been made.
Keep notes concise, do not duplicate documentation.
Notes should only be written when stuff is not clear in the code or documentation.

Remove notes when they are no longer relevant.
Prefer adding tests or checks that remain fresh rather than writing notes that can go stale.

Notes should contain `name:` `description:` and `date:` in frontmatter.

One note is load-bearing rather than disposable:
[`notes/metatheory-class-dictionaries.md`](./notes/metatheory-class-dictionaries.md) is the
normative rule source that the Lean mirror in `formal/lean/Theorems.lean` cites by line, and
`formal/lean/check.sh` re-reads those exact lines on every gate run. A missing note fails the
gate outright, and re-flowing a cited rule line fails it too, because the citations in the Lean
file, [`guides/understanding_the_formal_proof.md`](./guides/understanding_the_formal_proof.md),
`formal/README.md` and `notes/formal-proof-plan.md` are line numbers into it. Treat such notes as
an interface: keep the "remove notes" rule for ordinary notes, and re-derive the citations in the
same commit when a load-bearing one changes shape.
