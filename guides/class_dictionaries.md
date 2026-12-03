---
name: Class dictionaries
description: How the modula class-dictionary elaboration works - a class is a record type, an instance is a value, and a class name in a value position selects the dictionary by type. What the CLI can and cannot do with it today.
---

## Read this first

This page documents the class-dictionary functionality added on the `modula` branch.
It is experimental, in `packages/gleam_analysis/src/eyg/analysis/class_/`, and it is
opt-in: no command runs the pass unless it is given a class table with
`--classes <table>` (`--classes -` reads the table from stdin).

- **`eyg elaborate` is the command whose whole job is the pass.** It takes a program and a
  class table as JSON, prints the dictionary selected for every class hole, then the
  rewritten program as IR JSON. It always runs the pass; it has no other mode.
- **`eyg run`, `eyg eval`, `eyg check`, `eyg compile`, `eyg parse` and `eyg script` run the
  same pass when they are given a table with `--classes`, and never without it.** A program
  that writes a class name where a dictionary belongs still fails in them when the flag is
  absent, and has always failed, with an undefined-variable error - which is exactly what
  the `run`, `eval` and `check` fences on this page record.
- the pass is exercised by `gleam test` in `packages/gleam_analysis` and in
  `packages/gleam_cli`, where `test/eyg/cli/class_holes_test.gleam` pins what `check`,
  `eval` and `run` still do with a class name, and
  `test/eyg/cli/guide_fences_test.gleam` runs every example on this page. `aok` tests run
  surface EYG programs, so they cannot reach the pass either.
- there is no published package for this module and its path may move. `elaborate` is not
  in a published `eyg` binary yet: every `elaborate` result on this page was produced by a
  build of this branch with `cd packages/gleam_cli && gleam run --target javascript
  --runtime bun --module eyg_cli -- elaborate …`, shortened here to `eyg elaborate`.

So every selection this page states is a result a command printed, not a claim the page
asserts. See "How the examples are written" for the protocol.

Re-check who calls the pass:

```sh
grep -rn "import eyg/analysis/class_/elaborate" packages --include=*.gleam
```

Six hits, and only two of them are non-test code: `packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam`
(the pass' only call site, line 122) and `packages/gleam_cli/src/eyg/cli/internal/class_table.gleam`
(the JSON reader it uses). The other four are tests - the pass' own test in the analysis
package, the corpus harness in that package, and the CLI's two test files. `eyg/cli/elaborate.gleam`
itself calls the pass through `opt_in.elaborate_tree`, which is why it does not appear in this
grep: the wiring lives in one module so the commands cannot disagree about it.

A wider `grep -rn "class_/elaborate" packages --include=*.gleam` prints 13 lines across nine
files; the seven extra lines are comments in `packages/gleam_analysis` source and tests that
point at the pass without calling it.

## How the examples are written

Every `eyg` fence on this page is a program, and the fence records what happened when it
was run. The gate that checks this is
`packages/gleam_cli/test/eyg/cli/guide_fences_test.gleam`; it reads this file and
`guides/syntax.md`, takes each fence, and executes it. A fence on this page begins with one
of four mode lines:

| mode | what the gate runs | what the fence records |
| --- | --- | --- |
| `// run` | `eyg/cli/run.execute` on the fence's program | `// -> <line>` for each line the program printed, in order |
| `// eval` | `eyg/cli/eval.execute`, which prints the value of the last expression | the same |
| `// check` | `eyg/cli/check.execute`, which type-checks and prints the inferred type | the same |
| `// elaborate` | `eyg/cli/elaborate.execute` against the class table in the nearest preceding `json` fence | `// -> <class> <head> -> <instance>`, one line per hole; the trailing IR JSON is left out because the CLI's own elaborate tests pin it byte for byte |

An `elaborate` fence also names the command that produced it in a `// needs:` line, because
a class hole needs a table the other commands never see. `run`, `eval` and `check` are in
the table on purpose: this page claims they do *not* run the pass, and a claim about what a
command does is only worth printing if something runs that command.

A fence that fails records `// error: <needle>` instead, and the gate checks that the
command's report really contains that needle. A fence with no mode line, or with no
recorded result, fails the gate. That is the point: nothing on this page can become
"imagine this prints ...".

A mode line may name the opt-in flag the fence was run with, written inline: `// run
--classes []`. A fence that names it is run with `--classes`, one that does not is run
without it - the same switch a reader gets at the command line. `guides/syntax.md` is a
tour written in fragments, so there only fences that carry a mode line are executed;
here, as always, every fence must have one.

At this revision `gleam test --target javascript --runtime bun` in `packages/gleam_cli`
prints `173 passed, no failures` and exits 0, and that line is the whole gate: 21 fences
on this page, 21 mode lines, 30 recorded outputs, 6 recorded errors, 8 `// needs:` lines,
plus 2 fences in `guides/syntax.md` - 2 mode lines, 2 recorded outputs, 1 recorded error.

## What is a class here

EYG already has the pieces. A class is an ordinary **record type**, an instance is an
ordinary **value** of that record, and passing a dictionary is ordinary function
application. Nothing new is needed for that half, and it works in today's language:

```eyg
// eval
// the class monoid(a) is the record type {empty: a, append: (a, a) -> a}
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let combine = (d, x, y) -> { d.append(x, y) }
combine(monoid_int, 3, 4)
// -> 7
```

The new functionality is the last line: writing **`monoid`** instead of `monoid_int`, and
having the *type of the values at that call site* choose which dictionary to use.

```eyg
// eval
let combine = (d, x, y) -> { d.append(x, y) }
combine(monoid, 3, 4)
// error: variable undefined: monoid
```

`monoid` is an unbound identifier whose label is a declared class name. That spelling is
legal today and fails today (`variable undefined`), so it can only turn an existing
failure into a selection - it cannot change what a working program means.

## Why this is worth having: `add` over three kinds of number

Adding is the same shape in three places, and EYG has no way to name the shape. Without
dictionaries, every call site must say which addition it means:

```eyg
// run
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_record_imag_real = {add: (a, b) -> { {real: !int_add(a.real, b.real), imag: !int_add(a.imag, b.imag)} }}
let add_record_x_y = {add: (a, b) -> { {x: !int_add(a.x, b.x), y: !int_add(a.y, b.y)} }}
let total = (d, x, y) -> { d.add(x, y) }
let show_pair = (p) -> { !string_append(!int_to_string(p.real), !string_append(",", !int_to_string(p.imag))) }
let show_point = (p) -> { !string_append(!int_to_string(p.x), !string_append(",", !int_to_string(p.y))) }
perform StandardOut(
  !string_append(!int_to_string(total(add_int, 3, 4)),
    !string_append("\n",
      !string_append(!string_append(show_pair(total(add_record_imag_real, {real: 1, imag: 2}, {real: 10, imag: 3})), "\n"),
        show_point(total(add_record_x_y, {x: 1, y: 2}, {x: 3, y: 4})))))
)
// -> 7
// -> 11,5
// -> 4,6
```

`total` is the shared call site, and each use site names its instance. A new type means
either editing every use site or writing a wrapper. Say the class instead, and the type at
the hole picks the dictionary. The class `add(a)` is the record type
`{add: (a, a) -> a}`; a class has no surface syntax, so it is passed as data - the
`add` table used by every `elaborate` fence below:

```json
[{
  "label": "add",
  "parameter": 1,
  "tail": 2,
  "fields": [
    ["add", ["fun", ["var", 1], "empty", ["fun", ["var", 1], "empty", ["var", 1]]]]
  ]
}]
```

The same program, with the instance names replaced by the class name:

```eyg
// elaborate
// needs: eyg elaborate --table add.json add_three_numbers.eyg
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_record_imag_real = {add: (a, b) -> { {real: !int_add(a.real, b.real), imag: !int_add(a.imag, b.imag)} }}
let add_record_x_y = {add: (a, b) -> { {x: !int_add(a.x, b.x), y: !int_add(a.y, b.y)} }}
let total = (d, x, y) -> { d.add(x, y) }
let show_pair = (p) -> { !string_append(!int_to_string(p.real), !string_append(",", !int_to_string(p.imag))) }
let show_point = (p) -> { !string_append(!int_to_string(p.x), !string_append(",", !int_to_string(p.y))) }
perform StandardOut(
  !string_append(!int_to_string(total(add, 3, 4)),
    !string_append("\n",
      !string_append(!string_append(show_pair(total(add, {real: 1, imag: 2}, {real: 10, imag: 3})), "\n"),
        show_point(total(add, {x: 1, y: 2}, {x: 3, y: 4})))))
)
// -> add int -> add_int
// -> add record_imag_real -> add_record_imag_real
// -> add record_x_y -> add_record_x_y
```

One call site, three types, three dictionaries, and nothing in the source names an
instance. Add `add_record_a_b` to the scope and a new type works at the same call site.

Every `elaborate` fence on this page is a program that will not run as written: `add` is
an unbound name, and only the pass turns it into one of the bindings in scope. The fences
below are run without `--classes`, so the pass never sees them and each fails on `add`
exactly as it fails on any undefined name; `elaborate` is not in a released binary either.
These two fences record that, and the gate runs them:

```eyg
// run
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add, 3, 4)))
// error: variable undefined: add
```

```eyg
// check
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add, 3, 4)))
// error: missing variable 'add'
```

## The same fold, over three kinds of number

A fold is where the shape really pays: the function is written once, and every element type
it is applied to needs a different `add`. The fold below is `sum(d, xs, zero)` - one function,
three calls, three different `d`s.

The version that runs today names the instance at every call site: `add_int` for the list of
integers, `add_record_imag_real` for the list of complex numbers, `add_record_x_y` for the
list of vectors. All three call sites read the same: `sum(<dictionary>, xs, zero)`. Measured
by `eyg run`:

```eyg
// run
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_record_imag_real = {add: (a, b) -> { {real: !int_add(a.real, b.real), imag: !int_add(a.imag, b.imag)} }}
let add_record_x_y = {add: (a, b) -> { {x: !int_add(a.x, b.x), y: !int_add(a.y, b.y)} }}
let sum = (d, xs, zero) -> { !list_fold(xs, zero, d.add) }
let show_pair = (p) -> { !string_append(!int_to_string(p.real), !string_append(",", !int_to_string(p.imag))) }
let show_point = (p) -> { !string_append(!int_to_string(p.x), !string_append(",", !int_to_string(p.y))) }
perform StandardOut(
  !string_append(!int_to_string(sum(add_int, [1, 2, 3], 0)),
    !string_append("\n",
      !string_append(show_pair(sum(add_record_imag_real, [{real: 1, imag: 2}, {real: 10, imag: 3}], {real: 0, imag: 0})),
        !string_append("\n", show_point(sum(add_record_x_y, [{x: 1, y: 2}, {x: 3, y: 4}], {x: 0, y: 0}))))))
)
// -> 6
// -> 11,5
// -> 4,6
```

Add a fourth number type and every `sum` call site has to be edited, or wrapped, because the
dictionary is a name the author carries in their head. Say the class instead - the same table
as the `add` table above - and each `sum` site just writes `add`:

```eyg
// elaborate
// needs: eyg elaborate --table add.json add_fold_three_types.eyg
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_record_imag_real = {add: (a, b) -> { {real: !int_add(a.real, b.real), imag: !int_add(a.imag, b.imag)} }}
let add_record_x_y = {add: (a, b) -> { {x: !int_add(a.x, b.x), y: !int_add(a.y, b.y)} }}
let sum = (d, xs, zero) -> { !list_fold(xs, zero, d.add) }
let show_pair = (p) -> { !string_append(!int_to_string(p.real), !string_append(",", !int_to_string(p.imag))) }
let show_point = (p) -> { !string_append(!int_to_string(p.x), !string_append(",", !int_to_string(p.y))) }
perform StandardOut(
  !string_append(!int_to_string(sum(add, [1, 2, 3], 0)),
    !string_append("\n",
      !string_append(show_pair(sum(add, [{real: 1, imag: 2}, {real: 10, imag: 3}], {real: 0, imag: 0})),
        !string_append("\n", show_point(sum(add, [{x: 1, y: 2}, {x: 3, y: 4}], {x: 0, y: 0}))))))
)
// -> add int -> add_int
// -> add record_imag_real -> add_record_imag_real
// -> add record_x_y -> add_record_x_y
```

Three holes, three heads, three dictionaries - `int`, `record_imag_real`, `record_x_y` - and
the source contains no instance name. The fold itself never mentions a type.

## The naming convention, which is the index

For class `c` used at a type whose head constructor is `h`, the candidate is named
`c_h`. Heads are `int`, `string`, `binary`, `list`, `fun`, `promise`, `record` and `union`
(the last two suffixed with the class' labels), and `any` for a type with no other head -
so `c_any` is a class' blanket entry, one dictionary for every type the class has no exact
entry for. In the mirror the same nine cases are `intHead`, `stringHead`, `binaryHead`, `listHead`,
`funHead`, `promiseHead`, `recordHead`, `unionHead` and `openHead` (`Theorems.lean:329`);
`any` is `openHead`, the fall-through in `head_of` for a type whose head is none of the seven. See `head_of` in
`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` and `head_name` in
`elaborate.gleam`; the names, including `promise` (a type carrying an effect row - what
`perform` gives you) and the sorted label order, are pinned by `head_naming_test`.

The blanket entry is consulted only when no exact entry is visible:

```eyg
// elaborate
// needs: eyg elaborate --table add.json add_exact_wins.eyg
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_any = {add: (a, b) -> { a }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add, 3, 4)))
// -> add int -> add_int
```

```eyg
// elaborate
// needs: eyg elaborate --table add.json add_blanket.eyg
let add_any = {add: (a, b) -> { a }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add, {q: 1}, {q: 2}).q))
// -> add record_q -> add_any
```

Both fences above elaborate against the `add` table shown earlier. The second is the
blanket entry doing the work: the type at the hole is `{q: Int}`, there is no
`add_record_q` in scope, and `add_any` answers for it. Elaboration rewrites the hole to
the chosen binding, so the rewritten program - the one `eyg run` can run - is:

```eyg
// run
let add_any = {add: (a, b) -> { a }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add_any, {q: 1}, {q: 2}).q))
// -> 1
```

The preference is depth-blind: a blanket binding nearer to the hole does not hide an exact
one further out, because the scope the pass is given is one flat innermost-first list with
nothing marking where one scope ends and the next begins. Shadowing itself stays ordinary
named scope - two bindings of the *same* name, nearest wins - and a local instance still
overrides the table's (`an_exact_instance_hides_the_blanket_one_test`,
`an_exact_instance_wins_whichever_is_nearer_test`,
`a_nearer_binding_of_the_instance_name_wins_test`). Theorem 4 of
`notes/metatheory-class-dictionaries.md` argues that this leaves at most one candidate per
(class, head) in a scope, and states what the rule does not yet cover.

The name is an **index, not a test**. `record_x_y` is the name of both `{x: Int, y: Int}`
and `{x_y: Int}`, since labels may contain `_`. A dictionary under a colliding name that
is not a value of the class at the real type is refused:

```eyg
// elaborate
// needs: eyg elaborate --table add.json add_name_collision.eyg
let add_int = {add: (a, b) -> { !int_add(a, b) }}
let add_record_x_y = {add: (a, b) -> { {x_y: !int_add(a.x_y, b.x_y)} }}
let total = (d, x, y) -> { d.add(x, y) }
perform StandardOut(!int_to_string(total(add, {x: 1, y: 2}, {x: 3, y: 4}).x))
// error: 'add_record_x_y' is not a value of class 'add': missing row 'x_y'
```

The head of `{x: Int, y: Int}` is `record_x_y`, the name matches, and the fit is still
re-decided by unifying the class row with the value type the program pins at the hole.
(`a_colliding_instance_name_is_refused_by_the_row_check_test` pins the same mechanism with
a generated program.) Field order never matters: the index sorts labels, and a wider
record is accepted wherever a narrower one was expected, so a dictionary may carry extra
fields (`wider_dictionary_test`, `wider_dictionaries_are_accepted_test`).

## Rendering, so a call site never names a type

The class `{render: (a) -> String}` turns `show` into one call site for values of many
types:

```json
[{
  "label": "render",
  "parameter": 1,
  "tail": 2,
  "fields": [["render", ["fun", ["var", 1], "empty", "string"]]]
}]
```

```eyg
// run
let render_int = {render: (x) -> { !int_to_string(x) }}
let render_string = {render: (x) -> { x }}
let render_binary = {render: (x) -> { !int_to_string(!binary_size(x)) }}
let line = (d, x) -> { !string_append(d.render(x), "\n") }
perform StandardOut(
  !string_append(line(render_int, 42),
    !string_append(line(render_string, "hello"),
      line(render_binary, !string_to_binary("hello")))))
// -> 42
// -> hello
// -> 5
```

```eyg
// elaborate
// needs: eyg elaborate --table render.json render_three_types.eyg
let render_int = {render: (x) -> { !int_to_string(x) }}
let render_string = {render: (x) -> { x }}
let render_binary = {render: (x) -> { !int_to_string(!binary_size(x)) }}
let line = (d, x) -> { !string_append(d.render(x), "\n") }
perform StandardOut(
  !string_append(line(render, 42),
    !string_append(line(render, "hello"),
      line(render, !string_to_binary("hello")))))
// -> render int -> render_int
// -> render string -> render_string
// -> render binary -> render_binary
```

`render binary -> render_binary` is the useful half of this: `!int_to_string` and
`!binary_size` are builtins, not dictionaries, so the program that prints an integer and
the program that prints a binary's byte count look identical at the call site.

## Example 1: one call site, behaviour chosen by type

The program combines values of three different types. Today, because types are not values,
there is nothing to dispatch on: the author names an instance at every use site, and a
shared call site cannot exist.

The version that runs now:

```eyg
// run
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let monoid_record_text = {empty: {text: ""}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}
let combine = (d, x, y) -> { d.append(x, y) }
let n = combine(monoid_int, 3, 4)
let title = combine(monoid_string, "sum: ", "total")
let doc = combine(monoid_record_text, {text: "<p>"}, {text: "</p>"})
perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))
// -> 7sum: total<p></p>
```

Three call sites, three instance names, and the author has to keep the instance table in
their head. With class holes the same program reads:

```json
[{
  "label": "monoid",
  "parameter": 1,
  "tail": 2,
  "fields": [
    ["empty", ["var", 1]],
    ["append", ["fun", ["var", 1], "empty", ["fun", ["var", 1], "empty", ["var", 1]]]]
  ]
}]
```

```eyg
// elaborate
// needs: eyg elaborate --table monoid.json example_1.eyg
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let monoid_record_text = {empty: {text: ""}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}
let combine = (d, x, y) -> { d.append(x, y) }
let n = combine(monoid, 3, 4)
let title = combine(monoid, "sum: ", "total")
let doc = combine(monoid, {text: "<p>"}, {text: "</p>"})
perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))
// -> monoid int -> monoid_int
// -> monoid string -> monoid_string
// -> monoid record_text -> monoid_record_text
```

The use sites never name an instance, so the same source works for a new type as soon as
an instance for it is in scope, and the instances can live in another module without the
call sites importing their names.

The three lines are one per hole, in the order the pass walks the program, spelled
`<class> <head> -> <instance>`. The line after them - not recorded, because the CLI's
elaborate tests pin it - is the rewritten program as IR JSON, one line, exactly what
`eyg parse` writes for a program. For this fence's program that JSON is 2,405 bytes, and
it is byte-identical to `eyg parse` of the same program written with every instance named
by hand (the "runs now" fence above); that equality is pinned by
`the_rewrite_is_the_program_written_by_hand_test` in
`packages/gleam_cli/test/eyg/cli/elaborate_test.gleam`, which also requires the class name
to be gone from what the command prints.

### Instances the program does not have in scope

The same JSON array may hold a second kind of entry, and it is the whole cross-module
story: an object with `name` and `content` instead of `label` and `fields` says that the
instance called `name` is the **entry value** of the published module whose content
identifier is `content`.

```json
[{"name": "monoid_int", "content": "b6gqdc..."}]
```

Such a table is appended to the class entries, and a hole filled from it prints with the
module spelled after the instance - `monoid int -> monoid_int #<cid>` - and the rewritten
program *references* that module rather than naming a binding of the program: the hole
becomes an existing `Reference` node, so there is no new IR form and no new syntax. The
command asks the hub for that module's type, so the published dictionary is checked
against the class row before anything is rewritten, and only a content identifier is
accepted - a `@package` name is not, because it does not name one version. Nothing is
recorded here because it needs a hub to publish against; the behaviour is pinned by
`a_table_can_name_an_instance_in_another_module_test`,
`an_instance_without_a_content_id_is_rejected_test` and
`a_content_id_that_is_not_one_is_rejected_test` in
`packages/gleam_cli/test/eyg/cli/internal/class_table_test.gleam`, and by
`a_selection_line_names_the_module_a_dictionary_came_from_test` in
`packages/gleam_cli/test/eyg/cli/elaborate_test.gleam`.

Every other command still fails on the class name, exactly as it always did:

```eyg
// run
let sum_pair = (d, x, y) -> { d.append(x, y) }
perform StandardOut(sum_pair(monoid, 1, 2))
// error: variable undefined: monoid
```

(`eyg check` words the same failure `error: missing variable 'monoid'` with hint `check
'monoid' is defined`.) Both halves of that - the failure elsewhere and the selection here -
are pinned by `packages/gleam_cli/test/eyg/cli/class_holes_test.gleam`.

## Example 2: a test double that no call site has to know about

The program renders values, and a test wants different rendering for `Int` below a certain
point without editing any call site or any signature.

The version that runs now, where the mock has to be named at every call site:

```eyg
// run
let showable_int = {show: (x) -> { !int_to_string(x) }}
let showable_string = {show: (x) -> { x }}
let report = (d, x) -> { d.show(x) }
let mock_int = {show: (x) -> { "N/A" }}
perform StandardOut(!string_append(!string_append(report(showable_int, 42), "!"), report(mock_int, 42)))
// -> 42!N/A
```

With class holes, the mock is a nearer definition of the *instance name*, and no call site
changes:

```json
[{
  "label": "showable",
  "parameter": 1,
  "tail": 2,
  "fields": [["show", ["fun", ["var", 1], "empty", "string"]]]
}]
```

```eyg
// elaborate
// needs: eyg elaborate --table showable.json example_2.eyg
let showable_int = {show: (x) -> { !int_to_string(x) }}
let showable_string = {show: (x) -> { x }}
let report = (d, x) -> { d.show(x) }
let _ = perform StandardOut(report(showable, 42))
let showable_int = {show: (x) -> { "N/A" }}
perform StandardOut(report(showable, 42))
// -> showable int -> showable_int
// -> showable int -> showable_int
```

Both holes name `showable_int`, and for the second hole the pass uses and type-checks
**the nearer definition**, because scope is searched innermost-first - the same order
inference uses to resolve an ordinary variable (`contextual.gleam:323`). Pinned by
`the_guide_programs_select_as_documented_test`,
`a_nearer_binding_of_the_instance_name_wins_test` and
`a_later_definition_of_the_instance_name_wins_test`. What the command then prints is the
980-byte IR JSON of the program with `showable_int` written at both use sites; `cmp`
against `eyg parse` of that program reports no difference. That is the one mechanism for
local override, test double and capability injection, and it does not leak to earlier use
sites.

## What the pass does, exactly

1. Infer the program as usual. A class name at a use site gets a fresh type variable and
   the ordinary `variable undefined` reason - inference keeps going.
2. For each such hole, unify the class' record row with that variable, with the class
   parameter pinned to a known variable. The value arguments at the call site then pin the
   parameter to a real type.
3. Read that type's head constructor, look up `c_h` and `c_any` in scope (innermost-first,
   and an exact `c_h` hides `c_any`), and check the candidate is a value of the class row at
   that type.
4. Rewrite the hole to the chosen binding and **run inference again**. The pass only accepts
   a rewrite when the rewritten program type-checks with no errors at all
   (`accepted_programs_still_type_check_test`).

The result is an ordinary EYG program: the class name is gone, the hole now names a binding
the program already has, and no new label is invented anywhere
(`nothing_is_invented_for_generated_programs_test`). That is why this needs no hygiene
machinery - see `notes/macros-and-limits.md` for why a macro system would.

A class table entry is checked before use: its dictionary type must be a record row, its
parameter must occur in that row, and the parameter index must not double as a row tail
(`an_ill_formed_class_entry_is_reported_test`). Otherwise the pass says so rather than
answering a question it cannot ask.

## Every report, as it renders

`debug.render_reason` and `debug.hint` in
`packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam` are what a CLI would
print; `dictionary_reasons_test` and `the_class_pass_reasons_are_honest_test` pin these
strings.

Two vocabularies name the same events, and they are not the same type. The table below is
`type_/binding/error.gleam#Reason`, the type error the second inference pass reports. The
class pass's own outcome is `class_/elaborate.gleam#Failure`, and the corpus line printed by
`check_corpus.sh` names those constructors in lower case: `missing` is the `Failure` for a
hole with no candidate, whose *reason* is `MissingDictionary`; `ambiguous`,
`class_ill_formed`, `class_mismatch`, `not_a_member` and `undetermined` likewise; `unresolved`
means the rewritten program still fails to type-check; `ok` means a rewrite was accepted. The
mirror adds two constructors the Gleam pass does not have, `stuck` and `malformed` (obligations
3 and 1).

| reason | message | hint |
| --- | --- | --- |
| `MissingDictionary` | `missing dictionary 'monoid_int'` | `define 'monoid_int' in scope, or 'monoid_any' for one that fits every type` |
| `AmbiguousDictionary` | `more than one dictionary for class 'monoid' at 'int': monoid_any, monoid_int` | `only one of monoid_any, monoid_int can be in scope at this use site: keep one and rename or delete the others, noting that a nearer binding only stands aside a farther one of the same name` |
| `UndeterminedDictionary` | `the dictionary for class 'monoid' cannot be chosen yet` | `the value type the class is used at is not known at this use site, so no dictionary can be picked here` |
| `DictionaryMismatch` | `class 'monoid' is used at a type that is not of the class' shape: <reason>` | `the value a class names must be used as a record with the class' fields` |
| `DictionaryNotAMember` | `'monoid_int' is not a value of class 'monoid': <reason>` | `an instance must be a record with the class' fields, all at one value type` |
| `IllFormedClass` | `class 'monoid' is not usable as declared: its parameter does not occur in the row` | `a class row must be a record row that mentions its parameter, and that parameter index must not be used as a row tail` |
| `AnnotatedTreeMismatch` | `a node of the program has no inference annotation to go with it` | `inference annotates every node of the program it returns; report this to the tool's maintainers` |

The inner `<reason>` is an ordinary type error, so `missing row 'empty'` (a dictionary
missing a field) and `type mismatch given: String expected: Integer` (a dictionary whose
fields do not agree at one type) read exactly that way - the collision fence above prints
one of them verbatim. (`missing_field_test`, `not_a_member_test`.)

`AmbiguousDictionary` is not reachable from a program today: an exact entry hides the
blanket entry, and a class has exactly one entry name per head, so no scope can offer two
candidates for one hole. The report is kept for the case that can produce two - class
tables coming from separate modules, where nothing yet says which module's entry wins - and
its text should be revisited when that rule exists. What is pinned instead is specificity
itself, and the fact that specificity is a commitment rather than a search: when the exact
entry does not fit, the pass says so even if a working blanket entry sits beside it
(`an_exact_instance_hides_the_blanket_one_test`,
`a_broken_exact_instance_is_not_rescued_by_the_blanket_test`). The same discipline applies
across the local/table boundary - a named local dictionary that does not fit is fatal, the
pass does not quietly fall back to the table, because a fallback would make the message
name a dictionary the program never asked for
(`a_broken_local_does_not_fall_back_to_the_table_test`).

## Holes, `todo` and `vacant` are different things

- `todo` is textual syntax for the vacant node:

  ```eyg
  // eval
  todo
  // error: tried to run a todo
  ```

  It is a placeholder for *any* value, not a dictionary.
- `vacant` has no textual syntax; the word is an ordinary identifier:

  ```eyg
  // eval
  vacant
  // error: variable undefined: vacant
  ```

- A class hole is an unbound identifier **whose label is a declared class name**, in a
  value position. Nothing about `todo` or `vacant` is involved in selection.

## Limits, stated rather than hidden

| limit | what happens | where |
| --- | --- | --- |
| A class hole needs the class table. | Without `--classes` the hole is not a hole: `variable undefined` / `missing variable` as always in `run`, `eval`, `check`, `compile`, `parse` and `script`. | `packages/gleam_cli/test/eyg/cli/class_holes_test.gleam` |
| The class table is JSON, not source. | A class the caller did not put in the table is not a hole: its name stays an undefined variable. | `packages/gleam_cli/src/eyg/cli/internal/class_table.gleam` |
| A class label declared twice is refused. | `class entry 1 'monoid' repeats class 'monoid' declared at entry 0`, exit 1, whichever order the two entries are written in. `hole` looks a hole's label up with `list.find`, so without the rule the table decides which rows a use site is checked against by array position: measured, `[{plain monoid}, {monoid with an extra field}]` selected `monoid_int` and the reverse order failed with `missing row 'extra'`. | `packages/gleam_cli/src/eyg/cli/internal/class_table.gleam`, `a_class_label_declared_twice_is_rejected_test`, `the_repeated_label_names_both_entries_test` |
| An instance entry under a name the naming convention cannot reach is inert. | `candidates` only ever asks for `c_h` and `c_any`, so a table entry named `monoid_extra` - resolvable in the reference table handed to inference - neither fills a hole nor joins the candidates: measured, `error: missing dictionary 'monoid_int'` with hint `define 'monoid_int' in scope, or 'monoid_any' for one that fits every type`, exit 1, so the report names the dictionary the convention asks for rather than the entry the table offered. Odd names are not refused, so the decoder does not have to know how a head is spelled. | `packages/gleam_cli/src/eyg/cli/internal/class_table.gleam`, `an_instance_entry_no_head_can_reach_is_never_consulted_test`, `an_unreachable_instance_name_does_not_make_a_hole_ambiguous_test` |
| A class table names a published instance by content id. | The command fetches that module's type from the hub, so a dictionary published by another module is selected and the hole becomes a `Reference`; a program that `import`s a module is still inferred without `eyg check`'s lookup loop, and `@package` names are not accepted in the table. | `packages/gleam_cli/src/eyg/cli/elaborate.gleam`, `a_table_can_name_an_instance_in_another_module_test` |
| A hole inside a generic function whose caller picks the type | `UndeterminedDictionary`: reported, not lifted into an implicit parameter | `a_constraint_inside_a_generic_function_is_undetermined_test` |
| Only one level of selection | a constraint inside a dictionary's own field types is not solved | `notes/metatheory-class-dictionaries.md` "Not proved" |
| No module owns a class | instances are in-scope bindings; the ownership half of coherence is not checked | same note |
| If any hole fails, nothing is rewritten | every unsolvable hole gets its own report, in the order the program is walked, but the pass will not insert a partial selection set | `every_unsolvable_hole_is_reported_test`, `one_outcome_per_hole_test`, `a_failing_hole_leaves_the_others_alone_test` |
| Laws are not checked | `{empty: 0, append: (a, b) -> { a }}` is a legal `monoid` value: the row constrains shape and types, never equations | `notes/classes-as-records.md` "Laws, two tiers" |
| Associated types and `f : Type -> Type` | not expressible; the type language has one kind | `notes/classes-as-records.md` "Associated types" |

Composition of classes is ordinary record extension at the value level. Note that `..`
overwrites, it cannot add a field, so build a wider dictionary field by field:

```eyg
// run
let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {sum: 1, ..coll}
perform StandardOut(!int_to_string(sub.sum))
// error: missing record field: sum
```

```eyg
// run
let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {empty: coll.empty, append: coll.append, sum: 1}
let use = (d) -> { !int_add(d.empty, d.sum) }
perform StandardOut(!int_to_string(use(sub)))
// -> 1
```

## Reading

- `notes/classes-as-records.md` - the design record: what EYG can express today, what each
  piece costs, and the decisions behind this shape.
- `notes/metatheory-class-dictionaries.md` - the same rules in sequent form, with progress,
  preservation, determinism, coherence, hygiene and termination, and what is not proved.
- `notes/macros-and-limits.md` - why none of this needs a macro system, and the verified
  limits of EYG that bound the answer.
- `notes/formal-proof-plan.md` - the measured plan for proving the rules above with a
  prover: which tool was picked, the facts measured about each candidate, the encoding that
  mirrors this pass, and what has *not* been checked yet.
- [`understanding_the_formal_proof.md`](./understanding_the_formal_proof.md) - how to read
  the proof of the rules above: the layer map, which properties are proved at which layer,
  how the Lean file is built for someone who does not write tactics, and where the proof
  stops. The proof directory itself is [`formal/README.md`](../formal/README.md).
