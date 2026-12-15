# Using the structured editors

Why this document exists: the three structured editors for EYG (lever,
weave, lattice - see `PLAN.md` §1) are delivered, each with a findings page
in this directory, but none had a user-facing "how do I actually drive
this" document. This guide is that document. It is built around one small,
realistic example program, and every instruction in it was executed on the
host noted below; paths that were not executed here are marked as such.

Observed 2026-12-15 on the `feat/structured-editors` worktree
(`/home/chexxor/Git/eyg-structured-editors`). Toolchain: the repository's
gleam builds (javascript target; `bun` runtime for tests), the host's
globally installed playwright (lever's headless demo), `python3 -m
http.server`. VS Code is not installed on this host.

## The example program

`editors/corpus/small/04_record.eyg`:

```eyg
// small 04: record literal and field access.
let person = {name: "Alice", age: 30}
let name = person.name
{name}
```

Small and realistic: a person record, a field access, a record literal as
the result. It is also lever's edit-demo program (`demo/edit.cjs` defaults
to it), so the lever walkthrough below is the existing harness.

The build check, with the in-repo dev CLI (the code this effort delivered,
not a published CLI):

```sh
cd packages/gleam_cli
gleam run --target javascript --runtime bun -- check \
  ../../editors/corpus/small/04_record.eyg
```

Observed 2026-12-15 - exit 0:

```
{name: String}
```

## 1. lever - the output-directed editor

What it is: EYG IR values render in a browser as interactive widgets; an
edit on a value synthesizes the IR edit that makes it true (provenance
tracing, preview before apply, one gesture = one undo). Pure core, browser
shell. Findings: `lever.md`.

### Run it (browser; manual path)

```sh
cd packages/lever
gleam build --target javascript
python3 -m http.server 8124 &
# open http://127.0.0.1:8124/index.html
```

In the browser: select a corpus program, see its value rendered as widgets
next to the code pane; click an editable leaf, type a replacement, confirm
the preview, apply, undo.

### Headless walkthrough on 04_record (executed)

With the server above running, from `packages/lever`:

```sh
NODE_PATH="$(npm root -g)" node demo/edit.cjs
# defaults: program 04_record, replace "Alice" with "Bob"
```

The harness drives headless Chromium through one full edit gesture: select
04_record, click an editable leaf, type a replacement, confirm the preview,
apply, undo. It exits non-zero if any step of the discipline (preview before
apply, one undo) did not hold. Observed 2026-12-15 - exit 0:

```
[selected] 04_record canvas="name\"Alice\""
[clicked-leaf] editor prefilled="Alice"
[preview] before={name: "Alice"}  after={name: "Bob"}
[applied] canvas="name\"Bob\""
[undo-visible] true
[undone] canvas="name\"Alice\""

console errors: none

EDIT DISCIPLINE: PASS
```

A corpus-wide sweep (every program, one TSV line each: id / status / widget
/ result) is `node demo/sweep.cjs http://127.0.0.1:8124/index.html`.
Observed 2026-12-15 - exit 0: `27/32 programs rendered; console errors:
none`. The five non-rendered are the recorded browser-scope boundaries:
`09_hole` (parse-only by construction) and `10_extern` (externals), and the
three realistic programs that import `eyg_packages/standard` - the browser
scope has no package resolution (lever.md Review records this boundary).

## 2. weave - structural editing over text

What it is: `.eyg` text stays the document; structure is an affordance
layer served by one LSP server (`eyg lsp`): diagnostics, inlay hints,
structural selection (expand/shrink), transformation commands. The VS Code
adapter (`packages/vscode-eyg/extension.js`) is thin by design - it spawns
the server and routes its answers; the logic lives server-side and in
`packages/vscode-eyg/src/`. Findings: `weave.md`.

### VS Code path (documented; NOT executed on this host - no VS Code)

```sh
code --new-window \
  --extensionDevelopmentPath="$PWD/packages/vscode-eyg" \
  editors/corpus/small/04_record.eyg
```

The extension spawns `eyg lsp` (configurable via `eyg.serverPath` /
`eyg.serverArgs`), publishes diagnostics, shows inlay hints, and binds the
structural-selection commands. It needs an `eyg` binary on PATH, or
`eyg.serverPath` pointing at the built CLI.

### Headless walkthrough on 04_record (executed)

```sh
cd packages/gleam_cli
gleam build --target javascript
node demo/lsp_guide_demo.cjs
```

This drives the real `eyg lsp` server through the adapter's OWN modules -
framing, LspClient, offsets, SelectionController - exactly the stack
`extension.js` runs at runtime. The walkthrough: open the clean example ->
empty diagnostics; break it the way a programmer would (the field-access
typo `person.name` -> `person.nma`) -> one positioned error; repair -> the
diagnostic clears; inlay hints; structural selection. Observed 2026-12-15 -
exit 0, all PASS:

```
PASS  initialize advertises the inlay hint provider
PASS  the clean example publishes an empty diagnostics list
PASS  the typo publishes one positioned error diagnostic
      [{"range":{"start":{"line":2,"character":11},"end":{"line":2,"character":21}},"severity":1,"source":"eyg","message":"missing row 'nma'"}]
PASS  repairing the typo clears the diagnostics
PASS  inlay hints: 9 hints, every one labelled ": <type>" at a position
PASS  selectNode on the record literal selects the innermost node, covering the cursor inside the record
      [{"start":{"line":1,"character":14},"end":{"line":1,"character":18}}]
PASS  selectParent grows the selection outward (no dead end: every step widens it)
      [{"start":{"line":1,"character":14},"end":{"line":1,"character":18}},
       {"start":{"line":1,"character":13},"end":{"line":1,"character":19}}]
PASS  no error was reported along the way
PASS  server exits after shutdown and exit
weave guide walkthrough (04_record): PASS
```

(The inlay-hint check prints its full 9-hint JSON as a detail line; omitted
here for length, reproducible by running the command. The two `let`
bindings, the record fields and the field access all carry inferred-type
hints, e.g. `: {name: String, age: Integer}` at `person`.)

Reading the selection steps: with the cursor inside the record literal (line
1, on `name`), expand-selection selects the innermost node there - the
field key, characters 14-18; the next expand grows it outward (characters
13-19). Spans can degrade relative to the IR node's ideal span (weave.md
Review records the degradation measurement); what the walkthrough guarantees
is outward growth with no dead ends, which is the navigation invariant.

## 3. lattice - the projectional workbench

What it is: the IR is the only truth; each node's notation is a choice
(text, table, diagram). Cells over morph `Editable`/`Projection`,
keyboard-first, pure core, web shell. Findings: `lattice.md`.

### Headless walkthrough on 04_record (executed)

```sh
cd packages/lattice
gleam build --target javascript
gleam test --target javascript --runtime bun
```

The M1 demo test drives the whole workbench cycle - open, render,
screen-order walk, check, one edit, undo - over all 32 corpus programs,
04_record included; the M2 signal test pins that a notation switch preserves
selection and undo. Observed 2026-12-15 - exit 0:

```
M1 DEMO small/04_record positions=9 lenses=3 errors=0
... (one such line per corpus program, 32 total)
86 passed, no failures
```

Reading the line: the example's cell tree has 9 leaf positions in screen
order, 3 edit lenses, and the real analysis reports 0 errors after check.
The coverage test also reports `small/04_record: representable`.

### Browser path (documented; manual)

```sh
cd packages/lattice
gleam build --target javascript
python3 -m http.server 8125 &
# open http://127.0.0.1:8125/index.html
```

The app ships a curated 4-program demo set (01_arith, 03_identity,
06_let_block, 07_two_arg - `src/lattice/corpus.gleam`): navigate the cell
tree, edit constants and properties, switch notation (text/table/diagram),
undo. Two boundaries, both recorded in `lattice.md`: 04_record is
representable and headlessly demonstrated (above) but is not in the browser
app's curated list - adding it is a one-line corpus change, out of scope
for this guide; and lattice has no headless-browser harness, so the
headless test run above is its demonstration evidence.

## Boundaries

- Executed on this host, 2026-12-15: the example's build check; all three
  headless walkthroughs (lever `demo/edit.cjs`, weave
  `demo/lsp_guide_demo.cjs`, lattice `gleam test`). NOT executed: the two
  browser sessions and the VS Code adapter session - no human browser and
  no VS Code on this host; their commands are documented and the harnesses
  exist.
- `check` uses the in-repo dev CLI; a published `eyg` CLI may differ.
- `packages/gleam_cli/demo/lsp_guide_demo.cjs` was added for this guide: a
  demo harness, not a package dependency (no `gleam.toml` change, outside
  `src/` and `test/`).

## Deeper

- `PLAN.md` - the effort plan: scope, ordering, decisions, status board.
- `lever.md`, `weave.md`, `lattice.md` - milestone plans, findings, Review
  sections (the learn-or-kill signals and their outcomes).
- `commands.md`, `navigation-spec.md` - the shared command vocabulary and
  the navigation invariants all three editors honour.