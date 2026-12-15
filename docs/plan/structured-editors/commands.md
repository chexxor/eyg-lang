# Command vocabulary (trunk T3)

Level 2 artifact under `docs/plan/structured-editors/`. The shared command
vocabulary the three editors consume — one semantics per command, implemented
on `packages/morph`, bound differently per host (keys in lattice, pointer
gestures in lever, LSP requests in weave). Where a command has no morph
equivalent yet, the gap is recorded; the editors do not reimplement morph.

All commands operate on a projection `#(focus, zoom)` and return either a new
projection, a function that still needs a name/pattern argument (the
`Ok(fn(name) { ... })` shape in morph), or `Error(Nil)` when the command does
not apply at the cursor.

## Core navigation-adjacent commands

| command | morph implementation | semantics |
|---|---|---|
| `selectParent` | `navigation.increase` | move to the parent frame (one zoom level toward the root); `Error` at the root |
| `selectFirstChild` | `navigation.decrease`, `projection.zoom_in` | descend into the first child |
| `gotoHole` | `navigation.next_vacant` | jump to the next `Vacant` in screen order; `Error(Nil)` when there is none; loops back at the top |
| `nextSibling` / `prevSibling` | `navigation.next` / `previous` at statement granularity | screen-order step (see navigation-spec.md I1) |

Note: `increase` moves **up** (toward the root) and `decrease` moves **down**
(into children) — the names are counter-intuitive; navigation-spec.md §3
records the corrected wording.

## Structure commands

| command | morph implementation | semantics |
|---|---|---|
| `abstract` (extract let) | `transformation.assign` | bind the focused expression to a new `let`, leave a `Vacant` in its place; the returned function takes the pattern/name |
| `wrap` (lambda) | `transformation.function` | wrap the focus in a function, adding one parameter |
| `wrap` (call slot) | `transformation.call` | wrap the focus in an application with a `Vacant` callee/argument slot |
| `wrap` (list) | `transformation.list` | wrap the focus as a list item |
| `wrap` (record) | `transformation.record` | wrap the focus as a record field |
| `extend` | `transformation.extend`, `action.extend_before`, `action.extend_after` | grow the focused collection/record with one slot |
| `delete` | `transformation.delete` | remove the focused node, moving to a neighbour |
| `split` | **gap** — no morph equivalent | splitting a list/record at the cursor is not implemented; nearest are `transformation.extend` + `delete`. Recorded as a gap: if an editor needs `split` it composes extend+delete or morph gains a real implementation |

## Insert commands (analysis-aware)

`action.gleam` provides the insert family used by the command palette:
`insert_variable`, `call_function`, `make_record`, `make_empty_record`,
`overwrite_record`, `select_field`, `make_tagged`, `make_case`,
`make_open_case`, `perform`, `insert_builtin`, `insert_named_reference`.
These take the current analysis so the inserted node is well-typed — the
editors must keep analysis fresh after edits (morph's buffer rule: edits clear
analysis, navigation keeps it).

## Host bindings

- **lattice** (keyboard-first): keys bind the core commands; icons/menus bind
  the same vocabulary (EYG's lesson: keys alone are not discoverable).
- **lever** (pointer-first): pointer gestures invoke the same commands; every
  affordance reverse-maps to a node path.
- **weave** (LSP): the vocabulary becomes `eyg/` custom requests
  (`eyg/selectParent`, `eyg/wrap`, `eyg/abstract`, `eyg/gotoHole`, ...);
  adapters stay thin (~400 lines each, source plan §2).

## Reserved-word trap

Effect-handler vocabulary (`handle`, `perform`, `extern`) is reserved: these
words cannot be binding names (finding F4 in navigation-spec.md). Command
palettes that propose names must filter them.