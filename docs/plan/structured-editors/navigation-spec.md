# Navigation spec (trunk T2)

Level 2 artifact under `docs/plan/structured-editors/`. The model is
`packages/morph`; every invariant below names the test that checks it.
Where this spec and the morph code disagree, the code is right and this
spec is the bug (AGENTS.md rule) — fix the spec in the same commit.

## 1. The model

- **Document**: an `Editable` tree — morph's editing view over the EYG IR
  (multi-arg lambdas, destructuring patterns, record sugar).
- **Position**: a *projection*, `#(focus, zoom)`. The focus is the node the
  cursor is on: `Exp` | `FnParam` | `Assign` | `Label` | `Select` | `Match`.
  The zoom is the list of "break" frames holding the context around it.
- **Path**: `projection.path` encodes a position as `List(Int)`;
  `projection.focus_at(document, path)` reconstructs the projection. A
  position is only a *position* if the round trip holds (invariant I2).

## 2. Screen order versus tree order

Tree order is the order of children inside an `Editable` node. Screen order
is the order a reader scans the rendered code:

- a block renders assignments top-to-bottom, then the tail expression;
- a call `f(a, b)` renders the function first, then each argument;
- a record `{x: 1, y: 2}` renders label and value pairs left to right;
- a selection `user.name` renders the receiver `user` before the field —
  the EYG war story: the IR is `Select("name", user)`, so tree order and
  screen order differ, and navigation must follow the screen.

`navigation.next`/`previous` traverse in **screen order**: `next` first
descends to the leftmost/deepest screen position (`do_first`), then advances
through one frame at a time until it finds a following sibling; `do_last`
mirrors it. `move_up`/`move_down` move between statements or match branches
at the same structural height; `move_left`/`move_right` descend into and
ascend out of structures, and move between pattern pieces.

## 3. Commands

| command | meaning | totality |
|---|---|---|
| `first(exp)` | starting projection of a document | total |
| `next` / `previous` | screen-order step | total; fixed point at the ends (I6) |
| `move_up` / `move_down` | previous / next statement or branch | `Result`; recurses through `step` (I3) |
| `move_right` / `move_left` | into / out of a structure; within patterns | see finding F1 — two branches panic today |
| `increase` / `decrease` | up toward the parent / down into the first child (counter-intuitive names; `increase` = `step` removes one zoom frame) | partial |
| `next_vacant` | jump to the next hole | `Error(Nil)` when there is none |

## 4. Invariants and their tests

| id | invariant | test |
|---|---|---|
| I1 | `previous(next(P)) == P` for every leaf reached from `first` | `property_test.gleam: left_right_returns_to_starting_projection_test` (existing) |
| I2 | `focus_at(doc, path(P)) == P` (path round trip) | `property_test.gleam: following_path_gets_same_projection_test` (existing) |
| I3 | `move_up`/`move_down` are inverses wherever both are defined, for top-level `Assign` focuses (see F2) | `navigation_properties_test.gleam` (new) |
| I4 | the screen-order walk visits each path at most once (no duplicate paths) | `navigation_properties_test.gleam` (new) |
| I5 | `move_left`/`move_right` never panic on the corpus programs | `navigation_properties_test.gleam` (new — a panic fails the test run) |
| I6 | ~~`next` is a fixed point at the end of the walk~~ — recorded as finding F3 instead | finding F3 |
| I7 | every `Exp` leaf has a type from `eyg_analysis` | `property_test.gleam: every_expression_has_a_type_test` (existing) |

The test programs are hermetic string constants mirroring the benchmark
corpus (`editors/corpus/`), including the constructs the corpus adds over
the original six: holes (`todo`), infix operators, nested blocks, record
overwrite, list spread, function-form match, destructuring parameters,
extern declarations.

## 5. Findings

First property run: 2026-12-15, `gleam test` in `packages/morph`, eight
corpus-mirroring programs. Three findings, all recorded here per trunk.md's
learn-or-kill rule.

**(F1) `move_left`/`move_right` panicked at structural limits — fixed.**
`move_left` had `panic as "too high to move left"` and
`panic as "all ready left"`; `move_right` had `panic as "too high to move
right"`. The corpus walk reaches all three. Fixed in the same commit by
returning the projection unchanged with an echo diagnostic, matching the
existing `cant move left` fallback. The editors bind these to keys, so a
panic would crash an editor session; unchanged-return is the honest
behaviour at a boundary. No existing test depended on the panics.

**(F2) `move_up`/`move_down` conflate granularity and cross block
boundaries.** Two observed behaviours: (a) the round trip can come back at
`AssignStatement` where the walk started at `AssignPattern` — same
statement, different focus granularity; the I3 test demotes statement focus
to pattern focus before comparing. (b) `move_up` from an assignment nested
in a block value jumps to the *enclosing* statement, so `move_down` cannot
return to the nested one. I3 is therefore asserted for top-level `Assign`
focuses only; nested positions rely on I1 (`next`/`previous`) for round-trip
guarantees. Fixing nested up/down is a morph design change deferred to the
editor phase — flagged for the operator when lever's keymap needs it.

**(F3) the screen-order walk does not end at a fixed point.** On the hole
program, `next` from the last visited position revisits an earlier
projection (the lambda parameter) instead of staying put; the walk
terminates on that revisit, which is why `walk_leaves` deduplicates by
projection. "Visits every node exactly once" is true for paths (I4) but the
traversal graph has a back-edge at the end. Any editor that binds a
"next" key must decide what to show at that revisit point.

**(F4) `handle` is a reserved word.** `let handle = ...` is a parse error
("expected a name or `{` to destructure"); the syntax guide's function-form
match example uses `handle_result` for that reason. Corpus programs must
not use effect-handler vocabulary as binding names.

## 6. The 1988 selection-semantics misconceptions

Statement-as-list-element, adjacent-as-sibling and ignore-optional-
placeholders govern what happens when a *command* (extend/wrap) meets a
position it did not expect — they are properties of the command vocabulary
(trunk T3), not of navigation. They are parked here as a pointer and will be
encoded as tests when `commands.md` lands.