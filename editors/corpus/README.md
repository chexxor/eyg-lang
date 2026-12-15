# Structured-editors benchmark corpus

32 EYG programs shared by the three editor experiments (see
`docs/plan/structured-editors/PLAN.md`). Every program is validated with the
in-repo toolchain; sizes are measured IR object counts
(`eyg parse <file> | jq '[.. | objects] | length'`).

## Layout

| path | class | measured size | contents |
|---|---|---|---|
| `small/` | small | 8-31 objects | 14 programs: one construct each (arith, strings, records, lists, holes, infix, tags) plus the two lever-M2 demo programs (shared let-bound list, numeric record; see lever.md L2.1) |
| `medium/` | medium | 41-135 objects | 10 programs: folds, nested match, records, recursion, binary ops, externs |
| `large/` | large | 2411-3247 objects | 5 generated programs: let chains, big record, match tower, big list, function zoo |
| `realistic/` | realistic | 141-207 objects | 3 app-shaped programs importing `eyg_packages/standard` |
| `manifest.tsv` | | | `id <tab> class <tab> ir_objects <tab> features` |
| `select.eyg` | | | selection harness (EYG, run with `eyg script`) |
| `generate/` | | | `generate_large.eyg` (EYG) and `make_manifest.sh` (bash+jq) |

## Selecting programs

From anywhere (manifest path resolves relative to `select.eyg`):

```sh
eyg script editors/corpus/select.eyg medium          # all medium programs
eyg script editors/corpus/select.eyg large folds     # class + exact feature
eyg script editors/corpus/select.eyg "" holes        # any class, feature holes
```

Exit code is the match count. Features are exact words from the manifest's
fourth column (`match`, `records`, `lists`, `folds`, `holes`, `imports`,
`externs`, `large`, ...).

## Validation status

- 31 of 32 programs pass `eyg check` (type-check) and `eyg parse`.
- `small/09_hole.eyg` is **parse-only by design**: it contains `todo`, and
  the checker reports "code incomplete" for any program with a hole. Its IR
  carries the `Vacant` node the editors need.
- The three `realistic/` programs additionally evaluate correctly
  (`eyg eval`): report totals, log counts and task states were checked by
  hand on 2026-12-15. The two lever-M2 demo programs (`small/13_shared_list`,
  `small/14_numeric_record`) were also evaluated on 2026-12-15
  (`{first: [1,2,3], second: [1,2,3]}` and `{x: 3, y: 4}`).
- The corpus grew 30 -> 32 on 2026-12-15 (operator decision O4 ruled B,
  deviation from the goal's 20-30 range recorded as PLAN.md D7); the weave
  corpus snapshot and parser suite were re-run over the new size (weave.md
  Review entry, 2026-12-15).

## Regenerating

```sh
# large programs (run from editors/corpus):
eyg run generate/generate_large.eyg        # writes large/*.eyg

# manifest (run from the repository root):
EYG=<path-to-eyg> editors/corpus/generate/make_manifest.sh
```

## Toolchain note

Programs are validated with the **in-repo** CLI
(`packages/gleam_cli/dist/eyg-dev`, built by `packages/gleam_cli/bin/compile`).
The prebuilt `eyg` v0.1.0 predates infix operator declarations, so
`small/11_infix.eyg` only parses with the in-repo parser. File effects
(`ReadFile`, `WriteFile`, `MakeDirectory`) resolve relative paths against
the source file's directory, not the working directory.