---
id: guide.compilation-pipeline
type: entity
owner: delegate
status: current
verified_at: 2026-12-08
verify: "test -f guides/compilation_pipeline.md && grep -c '^```mermaid' guides/compilation_pipeline.md | grep -qx 4 && grep -oE '(packages|spec|notes|guides|docs)/[A-Za-z0-9_./-]+\.(gleam|md|json)' guides/compilation_pipeline.md | sort -u | xargs -r -I{} test -f {}"
confidence: high
sources: [guides/compilation_pipeline.md, packages/gleam_cli/src/eyg_cli.gleam, packages/loam/src/loam/source.gleam, packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam, packages/gleam_parser/src/eyg/parser.gleam]
supersedes: null
superseded_by: null
---

# guide.compilation-pipeline

`guides/compilation_pipeline.md` is the end-to-end map of how an EYG program reaches a result:
argv → read source → parse (dag-json tried before the text parser) → optional class-dictionary
elaboration → optional inference → run, eval or compile. Each stage in the guide names the file
that implements it, and the guide's verify command fails if a named path stops existing or the
diagram count changes.

Two facts the guide rests on, both re-checkable:

- Running does not type-check. `run`, `eval` and `script` never call inference; `check` does, and
  the elaboration pass runs its own inference over the class holes.
- `--classes <table>` is the only dialect switch, and it is read in exactly one place:
  `packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam`. The `"""` string blocks are lexed only
  when that flag is present.

## Not this

Not the description of the representation itself - that is `formal.ir-mirror` and
`guides/ir.md`. Not the contract a second runtime must keep, which is
`guides/ir_backends.md`. Not the effect surface: see `cli.effect-surface`.
