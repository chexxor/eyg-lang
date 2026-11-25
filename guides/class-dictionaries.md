---
name: Class dictionaries
description: How the modula class-dictionary elaboration works - a class is a record type, an instance is a value, and a class name in a value position selects the dictionary by type. What the CLI can and cannot do with it today.
---

## Read this first

This page documents the class-dictionary functionality added on the `modula` branch.
It is experimental, in `packages/gleam_analysis/src/eyg/analysis/class_/`, and exactly
one command reaches it:

- **`eyg elaborate` runs the pass.** It takes a program and a class table as JSON, prints
  the dictionary selected for every class hole, then the rewritten program as IR JSON.
  Nothing else calls the pass: `eyg run`, `eyg eval` and `eyg check` never do, and a
  program that writes a class name where a dictionary belongs still fails in them, and
  has always failed, with an undefined-variable error.
- the pass is exercised by `gleam test` in `packages/gleam_analysis` (110 tests, no
  failures, 2026-11-23, on `javascript/bun` and in the erlang container) and in
  `packages/gleam_cli` (158 tests, no failures, same day), where
  `test/eyg/cli/class_holes_test.gleam` pins what `check`, `eval` and `run` still
  do with a class name. `aok` tests run surface EYG programs, so they cannot reach the
  pass either.
- there is no published package for this module and its path may move. `elaborate` is not
  in a published `eyg` binary yet: every `elaborate` output on this page was captured from
  a build of this branch with `cd packages/gleam_cli && gleam run --target javascript
  --module eyg_cli -- elaborate …`, shortened here to `eyg elaborate`.

So: every claim on this page about what the pass selects is pinned by a named test, and
the ones about selection are now also reproducible with a command you can type. The
commands below were each captured by running them.

Re-check who calls the pass:

```sh
grep -rn "import eyg/analysis/class_/elaborate" packages --include=*.gleam
```

Five hits: the pass' own test in the analysis package, the CLI's two non-test files
(`packages/gleam_cli/src/eyg/cli/elaborate.gleam` and its internal
`packages/gleam_cli/src/eyg/cli/internal/class_table.gleam`), and those two files' tests.
A wider `grep -rn "class_/elaborate" packages --include=*.gleam` prints 10 lines; the five
extra ones are comments in `packages/gleam_analysis` that point at the pass without calling
it.

## What is a class here

EYG already has the pieces. A class is an ordinary **record type**, an instance is an
ordinary **value** of that record, and passing a dictionary is ordinary function
application. Nothing new is needed for that half, and it works in today's language:

```eyg
// the class monoid(a) is the record type {empty: a, append: (a, a) -> a}
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let combine = (d, x, y) -> { d.append(x, y) }
combine(monoid_int, 3, 4)
```

The new functionality is the last line: writing **`monoid`** instead of `monoid_int`, and
having the *type of the values at that call site* choose which dictionary to use.

```eyg
combine(monoid, 3, 4)
```

`monoid` is an unbound identifier whose label is a declared class name. That spelling is
legal today and fails today (`variable undefined`), so it can only turn an existing
failure into a selection - it cannot change what a working program means.

## The naming convention, which is the index

For class `c` used at a type whose head constructor is `h`, the candidate is named
`c_h`. Heads are `int`, `string`, `binary`, `list`, `fun`, `promise`, `record` and `union`
(the last two suffixed with the class' labels), and `any` for a type with no other head -
so `c_any` is a class' blanket entry, one dictionary for every type the class has no exact
entry for. See `head_of` in
`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` and `head_name` in
`elaborate.gleam`; the names, including `promise` (a type carrying an effect row - what
`perform` gives you) and the sorted label order, are pinned by `head_naming_test`.

When both the exact entry and the blanket entry are in scope, the exact one fills the hole;
the blanket entry is only consulted when no exact entry is visible. The preference is
depth-blind: a blanket binding nearer to the hole does not hide an exact one further out,
because the scope the pass is given is one flat innermost-first list with nothing marking
where one scope ends and the next begins. Shadowing itself stays ordinary named scope - two
bindings of the *same* name, nearest wins - and a local instance still overrides the
table's (`an_exact_instance_hides_the_blanket_one_test`,
`an_exact_instance_wins_whichever_is_nearer_test`,
`a_nearer_binding_of_the_instance_name_wins_test`). Theorem 4 of
`notes/metatheory-class-dictionaries.md` argues that this leaves at most one candidate per
(class, head) in a scope, and states what the rule does not yet cover.

The name is an **index, not a test**. `record_x_y` is the name of both `{x: Int, y: Int}`
and `{x_y: Int}`, since labels may contain `_`. If a dictionary under a colliding name is
not a value of the class at the real type, the pass refuses it with `NotAMember`
(`a_colliding_instance_name_is_refused_by_the_row_check_test`). Eligibility is always
re-decided by unifying the class row with the value type the program pins at the hole.

Field order never matters: the index sorts labels, and a wider record is accepted
wherever a narrower one was expected, so a dictionary may carry extra fields
(`wider_dictionary_test`, `wider_dictionaries_are_accepted_test`).

## Example 1: one call site, behaviour chosen by type

The program combines values of three different types. Today, because types are not values,
there is nothing to dispatch on: the author names an instance at every use site, and a
shared call site cannot exist.

Today's version - runs now:

```sh
$ eyg run -c 'let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let monoid_record_text = {empty: {text: ""}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}
let combine = (d, x, y) -> { d.append(x, y) }
let n = combine(monoid_int, 3, 4)
let title = combine(monoid_string, "sum: ", "total")
let doc = combine(monoid_record_text, {text: "<p>"}, {text: "</p>"})
perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))'
7sum: total<p></p>
```

Three call sites, three instance names, and the author has to keep the instance table
in their head. With class holes the same program reads:

```eyg
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let monoid_string = {empty: "", append: (a, b) -> { !string_append(a, b) }}
let monoid_record_text = {empty: {text: ""}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}
let combine = (d, x, y) -> { d.append(x, y) }
let n = combine(monoid, 3, 4)
let title = combine(monoid, "sum: ", "total")
let doc = combine(monoid, {text: "<p>"}, {text: "</p>"})
perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))
```

The use sites never name an instance, so the same source works for a new type as soon as
an instance for it is in scope, and the instances can live in another module without the
call sites importing their names.

What the pass does with it (pinned by
`the_guide_programs_select_as_documented_test` in
`test/eyg/analysis/class_/elaborate_test.gleam`):

| use site | head | selected |
| --- | --- | --- |
| `combine(monoid, 3, 4)` | `int` | `monoid_int` |
| `combine(monoid, "sum: ", "total")` | `string` | `monoid_string` |
| `combine(monoid, {text: "<p>"}, {text: "</p>"})` | `record_text` | `monoid_record_text` |

### Running it, with the class table as data

There is no surface syntax for declaring a class, so `eyg elaborate` takes the class
table as JSON, mirroring the constructors of `eyg/analysis/type_/isomorphic`: a class is
`label`, `parameter` (the index of the quantified variable standing for the type the class
is about), `tail` (the index of the row's open tail) and `fields`, each a label and a
type. `monoid.json`:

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

The program with holes then elaborates, and says what it chose:

```sh
$ eyg elaborate --table monoid.json ex1.eyg
monoid int -> monoid_int
monoid string -> monoid_string
monoid record_text -> monoid_record_text
{"0":"l","l":"monoid_int","t":{"0":"l","l":"monoid_string","t":{"0":"l","l":"monoid_record
```

The three lines are one per hole, in the order the pass walks the program, spelled
`<class> <head> -> <instance>`. The line after them is the rewritten program as IR JSON,
one line, exactly what `eyg parse` writes for a program (2,405 bytes; cut at 96 here).

That last claim is checkable rather than asserted: what the pass prints for the hole
program is byte-identical to what `eyg parse` prints for the same program written with
every instance named by hand (`ex1_named.eyg` — the "runs now" program above with
`monoid_int`, `monoid_string` and `monoid_record_text` at the use sites):

```sh
$ eyg elaborate --table monoid.json ex1.eyg | tail -1 > rewritten.json
$ eyg parse ex1_named.eyg > by_hand.json
$ cmp rewritten.json by_hand.json && echo identical
identical
```

`the_rewrite_is_the_program_written_by_hand_test` in
`packages/gleam_cli/test/eyg/cli/elaborate_test.gleam` pins it the same way, and also
requires the class name to be gone from what the command prints.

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
pinned to a guide run here because it needs a hub to publish against; the behaviour is
pinned by `a_table_can_name_an_instance_in_another_module_test`,
`an_instance_without_a_content_id_is_rejected_test` and
`a_content_id_that_is_not_one_is_rejected_test` in
`packages/gleam_cli/test/eyg/cli/internal/class_table_test.gleam`, and by
`a_selection_line_names_the_module_a_dictionary_came_from_test` in
`packages/gleam_cli/test/eyg/cli/elaborate_test.gleam`.

Every other command still fails on the class name, exactly as it always did:

```sh
$ eyg check -c 'let sum_pair = (d, x, y) -> { d.append(x, y) }
sum_pair(monoid, 1, 2)'
error: missing variable 'monoid'
hint: check 'monoid' is defined

 2 | sum_pair(monoid, 1, 2)
              ^^^^^^
```

(`eyg run` and `eyg eval` word the same failure `error: variable undefined: monoid` with
hint `check the variable name or add a `let` binding before it is used`.) Both halves of
that — the failure elsewhere and the selection here — are pinned by
`packages/gleam_cli/test/eyg/cli/class_holes_test.gleam`.

## Example 2: a test double that no call site has to know about

The program renders values, and a test wants different rendering for `Int` below a
certain point without editing any call site or any signature.

Today's version - runs now, and the mock has to be renamed everywhere it is used:

```sh
$ eyg run -c 'let showable_int = {show: (x) -> { !int_to_string(x) }}
let showable_string = {show: (x) -> { x }}
let report = (d, x) -> { d.show(x) }
let mock_int = {show: (x) -> { "N/A" }}
perform StandardOut(!string_append(!string_append(report(showable_int, 42), "!"), report(mock_int, 42)))'
42!N/A
```

`report` did not need changing, but every call site under the mock had to. With class
holes, the mock is a nearer definition of the *instance name*, and no call site changes:

```eyg
let showable_int = {show: (x) -> { !int_to_string(x) }}
let showable_string = {show: (x) -> { x }}
let report = (d, x) -> { d.show(x) }
let _ = perform StandardOut(report(showable, 42))
let showable_int = {show: (x) -> { "N/A" }}
perform StandardOut(report(showable, 42))
```

The pass picks `showable_int` at both holes, and for the second hole it uses and type-checks
**the nearer definition**, because scope is searched innermost-first - the same order
inference uses to resolve an ordinary variable (`contextual.gleam:323`). Pinned by
`the_guide_programs_select_as_documented_test`,
`a_nearer_binding_of_the_instance_name_wins_test` and
`a_later_definition_of_the_instance_name_wins_test`. That is the one mechanism for local
override, test double and capability injection; it does not leak to earlier use sites.

The command says the same thing:

```json
// showable.json
[{
  "label": "showable",
  "parameter": 1,
  "tail": 2,
  "fields": [["show", ["fun", ["var", 1], "empty", "string"]]]
}]
```

```sh
$ eyg elaborate --table showable.json ex2.eyg
showable int -> showable_int
showable int -> showable_int
{"0":"l","l":"showable_int","t":{"0":"l","l":"showable_string","t":{"0":"l","l":"report","t":{"0
```

Both holes name `showable_int`, and what the command prints is the 980-byte IR JSON of
the program with `showable_int` written at both use sites: `cmp` against
`eyg parse ex2_named.eyg` reports no difference.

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
fields do not agree at one type) read exactly that way
(`missing_field_test`, `not_a_member_test`).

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

- `todo` is textual syntax for the vacant node: `eyg eval -c 'todo'` reports
  `error: tried to run a todo`. It is a placeholder for *any* value, not a dictionary.
- `vacant` has no textual syntax: `eyg eval -c 'vacant'` reports
  `error: variable undefined: vacant`, because the word is an ordinary identifier.
- A class hole is an unbound identifier **whose label is a declared class name**, in a
  value position. Nothing about `todo` or `vacant` is involved in selection.

## Limits, stated rather than hidden

| limit | what happens | where |
| --- | --- | --- |
| The pass runs only under `eyg elaborate`. | `variable undefined` / `missing variable` as always in `run`, `eval`, `check`. | `packages/gleam_cli/test/eyg/cli/class_holes_test.gleam` |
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

```sh
$ eyg run -c 'let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {sum: 1, ..coll}
perform StandardOut(!int_to_string(sub.sum))'
error: missing record field: sum
hint: check the record contains this field before selecting or overwriting it
```

```sh
$ eyg run -c 'let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {empty: coll.empty, append: coll.append, sum: 1}
let use = (d) -> { !int_add(d.empty, d.sum) }
perform StandardOut(!int_to_string(use(sub)))'
1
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
- [`understanding_the_formal_proof.md`](./understanding_the_formal_proof.md) - how to read the
  proof of the rules above: the layer map, which properties are proved at which layer, how the
  Lean file is built for someone who does not write tactics, and where the proof stops. The
  proof directory itself is [`formal/README.md`](../formal/README.md).
