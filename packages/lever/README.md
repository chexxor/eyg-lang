# lever

The output-directed editor (milestone plan:
`docs/plan/structured-editors/lever.md`). EYG IR values rendered in a
browser become handles; an edit on a value synthesizes the IR edit that
makes it true.

**Status: M0** — values render as widgets next to a code pane; no editing
yet. M1 adds provenance tracing and constant/record/list lenses.

## Layout

| path | content |
|---|---|
| `src/lever/app.gleam` | Lustre MVU shell: load the corpus, evaluate, render |
| `src/lever/model.gleam` | shared `Model` / `Msg` (app and view import it, not each other) |
| `src/lever/run.gleam` | pure pipeline: `.eyg` text -> IR -> interpreter value |
| `src/lever/value.gleam` | pure value -> `Widget` model + `to_text` |
| `src/lever/view.gleam` | `Widget` -> HTML; canvas + code pane |
| `src/lever/corpus.gleam` | manifest parsing + fetch |
| `src/lever/http.gleam` / `http_ffi.mjs` | fetch FFI |
| `corpus` | symlink to `editors/corpus/` (the benchmark corpus) |
| `demo/sweep.cjs` | headless-Chromium corpus demonstration harness |

The core (`run`, `value`) is pure; the shell (`app`, `view`, `corpus`,
`http`) is the only part that touches I/O (decision D4 in `PLAN.md`).

## Run the demo

```sh
gleam build --target javascript
python3 -m http.server 8123 &      # serves index.html + build/ + corpus/
# open http://127.0.0.1:8123/index.html
```

`index.html` imports `build/dev/javascript/lever/lever/app.mjs` as an ES
module; the gleam javascript build emits plain ES modules, so no bundler
is needed.

## Demonstrate on the corpus (headless)

```sh
gleam build --target javascript
python3 -m http.server 8123 &
NODE_PATH="$(npm root -g)" node demo/sweep.cjs http://127.0.0.1:8123/index.html
```

`sweep.cjs` selects every corpus program and prints a TSV of
`id / status / widget / result`. It uses the host's globally installed
playwright, so `gleam.toml` gains no dependency.

## Gate

```sh
bin/agent/gate.sh lever
```

javascript target: `gleam format --check src test`,
`gleam build --target javascript --warnings-as-errors`,
`gleam test --target javascript --runtime bun`.