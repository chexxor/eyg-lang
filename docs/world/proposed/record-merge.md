---
id: record-merge
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-03
verify: "eyg eval -c 'let p = {name: \"a\", age: 1} {age: 2, ..p}' | grep -q 'age: 2' && ! eyg eval -c 'let p = {name: \"a\"} {age: 2, ..p}' >/dev/null 2>&1 && ! grep -rq 'record_merge' packages/gleam_analysis/src spec/evaluation/builtins_suite.json"
confidence: high
sources: [guides/syntax.md, guides/builtins_reference.md, guides/class_dictionaries.md, packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam, packages/gleam_parser/src/eyg/parser/parser.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_compiler/src/eyg/compiler/js.gleam, spec/evaluation/builtins_suite.json, notes/classes-as-records.md]
supersedes: null
superseded_by: null
---

# record-merge

Proposal: build one record from two, the second record's fields winning. Nothing here is
decided. This page records the gap, what exists today, and what the change would cost.

## Why

A record of functions is how EYG spells a dictionary - `guides/class_dictionaries.md` and
`notes/classes-as-records.md` both pass one by hand. The recurring edit is "take the
default dictionary, change two fields": a handler set, a test double, a config with
defaults. Today that edit repeats every field of the base record, because `..` overwrites
and cannot add a field (`guides/syntax.md:242-253`), and no builtin or effect enumerates a
record's fields, so a merge cannot be written as library EYG either.

`notes/classes-as-records.md:201-215` already settles on the explicit-field pattern for
dictionary extension and names `..` as the trap. This proposal asks whether that pattern
should become a language operation instead of a per-call-site chore.

## What is proposed

`!record_merge(base, override)` - the result carries override's fields with override's
types, plus base's fields that override does not mention. Rightmost wins on a duplicate
label. Total, so no `Result` wrapper.

The same operation could instead be literal syntax: `{..base, ..override}`, which would
also make `{..base}` legal as the identity.

## What exists today

- Record update is overwrite-only. `{age: 2, ..person}` works; `{new_field: 1, ..person}`
  fails with `missing record field: new_field`. At least one field is required, so
  `{..person}` is invalid syntax.
- Reading is already width-subtyped: rows are open, so a consumer of `{log}` accepts
  `{alert, log}`. `rewrite_row` (`packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam:157`)
  walks to the label it needs and leaves the rest.
- The typing rule for update is fixed-shape, one label at a time: `overwrite(l)` at
  `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:541-547`
  is `(a, Record{l: b, ..r}) -> Record{l: a, ..r}`.
- There is no record builtin at all (`guides/builtins_reference.md`) and no reflection
  effect, so field enumeration does not exist at the value level.

## Cost

The hard part is typing, not evaluation. `isomorphic.Type`
(`packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam:7-21`) is kindless - "all
types have the same kind" - and a row tail is an ordinary type variable. A merge signature
`Record(r1) * Record(r2) -> Record(merge(r1, r2))` is a computation *on* rows, and
unification has no such rule; `rewrite_row` only walks a row it already knows.

- Cheapest version: require both argument rows to be closed at the call site, then the
  result row is computable by synthesis. That covers the motivating case.
- General version: a row-union constraint in `do_unify`, or the kinded type layer sketched
  in `notes/classes-as-records.md` under "Associated types". Both are wide changes.

A builtin also touches every runtime and the cross-runtime suite: the typing rule in
`contextual.gleam`, `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam`,
`packages/gleam_compiler/src/eyg/compiler/js.gleam`, and cases in
`spec/evaluation/builtins_suite.json`.

## Options

- **A - builtin, closed rows only.** Smallest change, covers defaults-plus-override.
- **B - literal syntax `{..a, ..b}`.** Same typing rule, nicer surface, and it edits the
  record-literal grammar (`packages/gleam_parser/src/eyg/parser/parser.gleam:567-597`
  builds the overwrite chain) plus the structural editor's node set.
- **C - no change.** Keep the explicit-field pattern; it is documented, it type-checks the
  override, and the class-dictionary work does not need merge yet.

Recommendation: A if dictionaries turn out to be composed often in `eyg_packages/`,
otherwise C. Do not do B before A - the typing rule is the expensive part and the syntax
can follow it.

## Open questions

- Field order in the result. Printing sorts labels and the index name sorts them too, so
  order may not matter; confirm before promising anything.
- Whether the result row stays open when the base row is open.
- Whether merge is allowed on union rows (tagged values) as well as record rows.

## Verification performed

Run on 2026-11-23 from the repository root, `eyg v0.1.0`.

```sh
eyg eval -c 'let p = {name: "a", age: 1}
{age: 2, ..p}'
```

prints `{age: 2, name: "a"}`, exit 0.

```sh
eyg eval -c 'let p = {name: "a"}
{age: 2, ..p}'
```

exits 1 with `error: missing record field: age`.

```sh
grep -rq 'record_merge' packages/gleam_analysis/src spec/evaluation/builtins_suite.json
```

exits 1 - no such builtin in analysis or in the cross-runtime suite.

Width subtyping at the read side:

```sh
eyg eval -c 'let f = (r) -> { r.name }
f({name: "a", age: 3})'
```

prints `"a"`, exit 0. The override workaround, which is what a merge would replace:

```sh
eyg eval -c 'let d = {alert: (_m) -> {"alert"}, log: (_m) -> {"file"}}
let m = (d, c) -> { let merged = { log: c.log, ..d } merged }
let h = m(d, {log: (_m) -> {"console"}})
[h.alert({}), h.log({})]'
```

prints `["alert", "console"]`, exit 0.
