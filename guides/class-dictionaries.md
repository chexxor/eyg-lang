---
name: Class dictionaries
description: How the modula class-dictionary elaboration works - a class is a record type, an instance is a value, and a class name in a value position selects the dictionary by type. What the CLI can and cannot do with it today.
---

## Read this first

This page documents the class-dictionary functionality added on the `modula` branch.
It is experimental, library-only code in `packages/gleam_analysis/src/eyg/analysis/class_/`:

- **nothing in the CLI runs the elaboration pass.** `eyg run`, `eyg eval` and `eyg check`
  never call it. A program that writes a class name where a dictionary belongs still fails,
  and has always failed, with an undefined-variable error.
- the pass is exercised by `gleam test` in `packages/gleam_analysis`
  (98 tests, no failures, 2026-11-22). `aok` tests run surface EYG programs, so they
  cannot reach the pass either.
- there is no published package for this module and its path may move.

So: everything on this page that says "the pass selects X" is pinned by a named test,
not by a command you can type. The commands below are the parts that *are* reachable
today, and each output was captured by running it.

Re-check that the pass is unreachable:

```sh
grep -rn "class_/elaborate" packages --include=*.gleam
```

Only `test/` files import it.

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
a blanket instance for every type. See `head_of` in
`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` and `head_name` in
`elaborate.gleam`; the names, including `promise` (a type carrying an effect row - what
`perform` gives you) and the sorted label order, are pinned by `head_naming_test`.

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

Running it through the CLI today still fails:

```
error: missing variable 'monoid'
hint: check 'monoid' is defined
```

(`eyg run` and `eyg eval` word the same failure `error: variable undefined: monoid` with
hint `check the variable name or add a `let` binding before it is used`.)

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

## What the pass does, exactly

1. Infer the program as usual. A class name at a use site gets a fresh type variable and
   the ordinary `variable undefined` reason - inference keeps going.
2. For each such hole, unify the class' record row with that variable, with the class
   parameter pinned to a known variable. The value arguments at the call site then pin the
   parameter to a real type.
3. Read that type's head constructor, look up `c_h` and `c_any` in scope (innermost-first),
   and check the candidate is a value of the class row at that type.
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

`AmbiguousDictionary` is why a specific instance and a blanket `c_any` instance do not
silently prefer one another
(`ambiguous_test`, `blanket_and_specific_are_ambiguous_whichever_is_nearer_test`). And a
named local dictionary that does not fit is fatal - the pass does not quietly fall back to
the table, because a fallback would make the message name a dictionary the program never
asked for (`a_broken_local_does_not_fall_back_to_the_table_test`).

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
| The CLI does not run the pass. | `variable undefined` / `missing variable` as today. | this page, first section |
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
