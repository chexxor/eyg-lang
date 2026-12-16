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
analysis, navigation keeps it). The CLI TUI binds the family today
(`packages/gleam_cli/src/eyg/cli/tui/state.gleam`: `v` insert_variable,
`c` call_function, `r` create_record, `m` insert_case, ...); none of the three
structured editors binds it at M0–M2 depth.

## Planned expansion (weave M3 — pending operator review, O5)

The plan of record is `weave.md` §"M3 work items"; this section records only
the vocabulary delta. The research digest (2026-12-16) adds:

| command | tier | semantics |
|---|---|---|
| `clear` | node | replace the selected node with `Vacant` — always legal (Vacant fits any slot); the repair half of a monotonic surface |
| `wrap` (kind picker) | node | one command, kinds `lambda`/`let`/`apply`/`match`, ordered by the type shadow; generalizes the shipped `wrap`/`abstract` requests |
| `insertSibling` | node | insert `Vacant` at the screen-order position (not tree order) among siblings |
| `moveUp` / `moveDown` | node | dependency-aware sibling reorder; deferrable |
| `insertMember` / `removeMember` | chain | dispatch on the innermost chain kind — `cons`/`empty` (list), `extend`/`empty` (record), `case`/`no_cases` (match), nested `apply` spines (arguments); the generic "add/remove a field, element, arm, argument" |
| `install-handler` | semantic | install a handler for an unhandled effect sourced from the enclosing function's inferred type; the only effects command (`perform`/`handle` are IR leaves, so effects need zero structural commands) |
| import resolution / add-import snippet | file | `DefinitionProvider` on import paths; snippet at a `Vacant` — file tier, never unified with the node/chain tiers (different undo scopes) |

Two host-binding consequences, recorded here because this document owns
bindings: expand/shrink moves to the host's `registerSelectionRangeProvider`
(the hand-rolled `expandSelection` command is retired from the adapter; the
server keeps the request for headless hosts), and the HUD is one
`applicable(node)` transform table rendered three ways — CodeActionProvider
(canonical), keybindings, inlay-hint label parts. A field rename is not a
command: `extend`/`select`/`overwrite` carry a label, so it is ordinary text
editing. Commands explicitly not added: structural copy/paste (needs the
capture check), rename (the text editor does it), split/join/case-split
(compositions — `abstract` already is extract-to-let).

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