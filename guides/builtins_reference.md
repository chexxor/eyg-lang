---
name: Builtins reference
description: Reference of every builtin function defined.
group: Language
order: 220
---

Builtins are runtime-provided functionality.
They are used in scripts with the syntax `!name`.

The list below is not a list someone maintains by hand. `spec/builtins.json` is the contract: 29
names, each with its type, its arity, whether it is total, its `kind` and its callback declaration.
The checker, the reference runtime and the JavaScript backend each keep a table, and a test in each
package compares that table against the file, so a name in this guide that the contract does not
declare is a bug, not a documentation drift.

A name is not grantable just because a runtime happens to implement it. A program is checked against
a grant, and a name outside it is a check error before anything runs:

```
error: missing builtin '!not_granted'
hint: the builtin contract for this run does not grant '!not_granted'
```

The type names used in the signatures below are defined in the
[EYG type system reference](/guides/eyg-type-system-reference).

Builtins have the same behaviour over all EYG implementations.
A runtime agnostic test suite for builtins is [available](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/evaluation/builtins_suite.json).

"Same behaviour" is a requirement on what a program observes, not a claim that every
implementation runs the same code. It is checked, not asserted: `spec/evaluation/builtins_suite.json`
runs in the reference runtime and against the emitted JavaScript, and a case that expects a failure
names the payload the break carries, not just its label. For example the suite pins
`int_multiply past the safe integer range breaks with the operands` as
`{"Unrepresentable": {"builtin": "int_multiply", "args": [{"integer": 4503599627370496}, {"integer": 2}]}}`
in both runtimes
(`packages/gleam_interpreter/test/eyg/interpreter_test.gleam:118`,
`packages/gleam_compiler/test/eyg/compile/spec_test.gleam:97`).

The rule a backend is meant to follow is that a faster body may replace a definition only where it
*refines* it - the same results, never more results - under a precondition the checker can discharge.
That is the design in
[`docs/world/decisions/ADR-002-ffi-two-axes.md`](../docs/world/decisions/ADR-002-ffi-two-axes.md) and
[`docs/world/decisions/ADR-004-performance-ffi.md`](../docs/world/decisions/ADR-004-performance-ffi.md),
and part of it is built. What exists today: the emitted bodies carry the same guards the
reference runtime carries, so a fast path does not contradict the declared definition
(`eyg compile -c '!int_multiply(4503599627370496, 2)'` emits `Number.isSafeInteger`), and the guard is
*omitted* where the checker proves the call site safe: `eyg compile -c '!int_multiply(6, 7)'` emits
`(6 * 7)`. The rule lives in `packages/gleam_analysis/src/eyg/analysis/precondition.gleam`, and the
call sites it discharges are pinned in `spec/evaluation/builtins_suite.json` by fixtures that assert the
emitted text as well as the result. What does not exist: a manifest beside the module saying which body
was used, and a row for any builtin other than `int_multiply`. Until those exist the refinement rule is
only partly a guarantee - and the honest tier for every builtin is "attested": the pinned cases pass,
and that is all the record can say.

Behaviour that differs between runtimes is not a builtin: a builtin is the part of the language
that every implementation must agree on, and the runtime-specific boundary is an effect.

Conventions:

- `{}` is the unit record.
- Fallible builtins (e.g. `!string_from_binary`, `!int_parse`) return an `Ok(value) | Error(reason)`.

## General

| Builtin     | Signature                    | Notes                                                  |
|-------------|------------------------------|--------------------------------------------------------|
| `!equal`    | `(a, a) -> True({}) \| False({})` | Returns `True({})` or `False({})`.                     |
| `!fix`      | `((self) -> self) -> self`, where `self` is `(a) -> b` | Y-combinator. Use for self-recursive closures. The constructor is passed the function it builds, so it has to return a function. |
| `!never`    | `(Never) -> a`               | Conventionally used with `!never(perform Abort(msg))`.         |

## Integers

| Builtin          | Signature                | Notes                                       |
|------------------|--------------------------|---------------------------------------------|
| `!int_add`       | `(Integer, Integer) -> Integer`      |                                             |
| `!int_subtract`  | `(Integer, Integer) -> Integer`      |                                             |
| `!int_multiply`  | `(Integer, Integer) -> Integer`      |                                             |
| `!int_divide`    | `(Integer, Integer) -> Ok(Integer) \| Error({})`      | Integer division.                           |
| `!int_absolute`  | `(Integer) -> Integer`           |                                             |
| `!int_compare`   | `(Integer, Integer) -> Lt({}) \| Eq({}) \| Gt({})`      | |
| `!int_parse`     | `(String) -> Ok(Integer) \| Error({})` | Returns `Error({})` on bad input.      |
| `!int_to_string` | `(Integer) -> String`        |                                             |

## Strings

| Builtin                 | Signature                                                       | Notes                                                                                  |
|-------------------------|------------------------------------------------------------------|----------------------------------------------------------------------------------------|
| `!string_append`        | `(String, String) -> String`                                     |                                                                                        |
| `!string_length`        | `(String) -> Integer`                                                | Length in graphemes.                                                                   |
| `!string_uppercase`     | `(String) -> String`                                             |                                                                                        |
| `!string_lowercase`     | `(String) -> String`                                             |                                                                                        |
| `!string_starts_with`   | `(String, String) -> True({}) \| False({})`                                        |                                                               |
| `!string_ends_with`     | `(String, String) -> True({}) \| False({})`                                        |                                                               |
| `!string_replace`       | `(String, String, String) -> String`                             | `!string_replace(input, from, to)`.                                                    |
| `!string_split`         | `(String, String) -> {head: String, tail: List(String)}`         | Note the record shape: `head` is the first piece, `tail` is the rest as a flat list.   |
| `!string_split_once`    | `(String, String) -> Ok({pre: String, post: String}) \| Error({})`    | Splits on first occurrence; `Error({})` if the separator is absent.                    |
| `!string_to_binary`     | `(String) -> Binary`                                             | UTF-8 encode.                                                                          |
| `!string_from_binary`   | `(Binary) -> Ok(String) \| Error({})`                                 | UTF-8 decode; `Error({})` if the binary isn't valid UTF-8.                             |

## Lists

| Builtin       | Signature                              | Notes                                                                                                 |
|---------------|----------------------------------------|-------------------------------------------------------------------------------------------------------|
| `!list_pop`   | `(List(a)) -> Ok({head: a, tail: List(a)}) \| Error({})` | `Error({})` for the empty list.                                                  |
| `!list_fold`  | `(List(a), b, (a, b) -> b) -> b`       | Standard left-fold. There is no `map` or `each` builtin; map and each are written as a fold, as shown under Common idioms.          |

## Binaries

| Builtin                  | Signature                                | Notes                                                                |
|--------------------------|------------------------------------------|----------------------------------------------------------------------|
| `!binary_size`           | `(Binary) -> Integer`                        | Size in bytes.                                                       |
| `!binary_concat`         | `(Binary, Binary) -> Binary`             |                                                                      |
| `!binary_compare`        | `(Binary, Binary) -> Lt({}) \| Eq({}) \| Gt({})` | Byte-wise comparison.                                      |
| `!binary_from_integers`  | `(List(Integer)) -> Binary`                  | Each int must be 0..255.                                             |
| `!binary_fold`           | `(Binary, b, (Integer, b) -> b) -> b`        | Byte-by-byte left fold.                                              |

## Common idioms

### Iterate a list for its side effects

There is no dedicated `each` builtin — fold with a discard accumulator:

```eyg
let _ = !list_fold(items, {}, (item, _) -> {
  perform StandardOut(!string_append(item, "\n"))
})
```

### Split a string into a flat list of lines

```eyg
let {head, tail} = !string_split(text, "\n")
let lines = [head, ..tail]
```
