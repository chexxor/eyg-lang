# lattice

The projectional workbench (milestone plan:
`docs/plan/structured-editors/lattice.md`). The IR (`.eyg.json`) is the only
truth; the notation for each node is a choice, not a fixed rendering. Cells
over morph `Editable`/`Projection`, keyboard-first, web host (like lever),
pure core so a TUI can be a second consumer later.

**Status: M0** — cell framework + editors for the 3 core IR nodes
(`lambda`/`apply`/`let`), IR-only storage. The M0 kill signal: *is a cell
tree expressible without per-node imperative code?*

## Layout

| path | content |
|---|---|
| `src/lattice/coverage.gleam` | pure probe: which corpus IRs `morph.editable.from_annotated` can represent (L0.1) |
| `src/lattice/cell.gleam` | the cell model + the 3 core editors (L0.2) |
| `generate/corpus_ir_snapshot.sh` | regenerates the embedded corpus-IR snapshot from `editors/corpus` (needs an absolute `EYG` path) |
| `test/lattice/corpus_ir_snapshot.gleam` | GENERATED - the benchmark corpus as dag_json documents |

## Gate

`bin/agent/gate.sh lattice` (javascript target). The corpus snapshot is
regenerated after any corpus change - the coverage probe is only as fresh as
its snapshot.