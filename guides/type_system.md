---
name: EYG type system reference
description: The type taxonomy, inference, type variables, mismatch semantics and effect typing - what the checker knows and what it reports.
group: Semantics
order: 605
---

# EYG type system reference

This page is a reference: it describes what the type checker knows - the type
taxonomy, how inference names types, what a mismatch means, and how effects are
typed - and it is meant for looking things up, not for reading end to end. It
is written the way the TypeScript handbook's *Everyday Types* is: for readers
who can already write the language, stating what it covers and what it does
not.

**Assumes** you can write EYG: the [syntax
guide](/guides/eyg-syntax-guide) covers the text form, the tutorial is
[first program](/guides/first-program), and builtin signatures are the
[builtins reference](/guides/builtins-reference).

**Does not cover** the message families the checker prints
([reading error messages](/guides/reading-error-messages)), the evaluation
rules that make a typed program mean something
([IR semantics reference](/guides/ir-semantics-reference)), or what the
builtins do.

## Types

EYG does not require type annotations: every expression's type is inferred.
The one place a type can be written is the `extern` ascription, at the end of
this page. The taxonomy is small, and each type renders as shown:

| type | renders as | example |
| --- | --- | --- |
| integer | `Integer` | `1` |
| byte string | `Binary` | bytes read from a file |
| text | `String` | `"a"` |
| unit - the empty record | `{}` | the result of `perform StandardOut("hi")` |
| list | `List(t)` | `[1, 2]` is a `List(Integer)` |
| record | `{label: t, ...}` | `{items: List(Integer), blob: String}` |
| union | `[Label: t | ...]` | `[True: {} | False: {}]` |
| never - a computation with no value | `Never` | - |
| promise - a pending computation | `Promise(t)` | - |
| function | `(arg) -> ret` | `(Integer) -> Integer` |

`boolean` is a union of two unit-typed variants, which is why `!equal(1, 2)`
checks as `[True: {} | False: {}]`.

## Inference

`eyg check` runs the checker and prints the inferred type of the whole program
when it succeeds:

```sh
eyg check -c 'let id = (x) -> { x }
{ a: id(1), b: id("a") }'
```
```text
{a: Integer, b: String}
```

The same program shape shows the second property of inference: **a let-bound
function is generalized**. `id` was inferred once and used at two different
types in one program without complaint.

A type the checker cannot pin down stays a **type variable**. A report names
one by what owns it, never by the number inference gave it: `?a.element` is
the element type of `a`, `?f.return` the return type of `f`, `?h.argument` and
`?h.effect` belong to the function `h`. A variable the report has no name for
is just `?`. An empty list is the commonest source:

```sh
eyg check -c 'let a = []
!int_add(a, 1)'
```
```text
error: type mismatch: Integer required, List(?a.element) supplied
```

The hint glosses every name it uses, so `?a.element` is never left to guess.
Inference itself is constraint-based and level-indexed
(`packages/gleam_analysis`, the `levels_j` inference); variables older than
the current level are what generalization lifts. Implementers building a
checker should read [Implementing
EYG](/guides/implementing-eyg).

## Type mismatches

A mismatch names the **required** type first and the **supplied** one second:
the type the position needs, then the type the value at the caret has.

```sh
eyg check -c '!int_add(1, "2")'
```
```text
error: type mismatch: Integer required, String supplied
hint: the value at the caret is not the type this position needs

→ in <inline>:1
 1 | !int_add(1, "2")
                 ^^^
  in <inline>:1 (needs Integer)
```

- The last frame line says **where the requirement came from**: the callee's
  parameter, the body use that fixed a lambda's parameter, the first element
  of a list. Every side of a mismatch carries what set it, and the report
  says so.
- When the disagreement is that the callee is not a function at all, the
  message says so instead of naming two types - the checker built the function
  shape to ask the question, so naming it would be a dump of a shape nobody
  wrote:

```text
error: Integer is not a function, so it cannot be applied
```

- A mismatch can carry unresolved variables (`List(?a.element)` above) and a
  function side can carry an effect row - applying `h` where an `Integer` is
  required reports `(?h.argument <?h.effect>) -> ?h.argument`, naming the
  argument, the effect row and the return of `h`.
- The mismatch is the first of the checker's eight reasons; the full
  vocabulary, with every frame shape, is
  [reading error messages](/guides/reading-error-messages).

## Effect typing

**Effect rows live inside function types.** A function's type records the
effects its body may perform as an effect row, rendered after the argument the
row belongs to:

```sh
eyg check -c '(x) -> { perform Log({ text: x }) }'
```
```text
(? <Log(↑{text: ?} ↓?)>) -> ?
```

An effect-row entry reads `Label(↑lift ↓reply)`: the effect takes a value of
the `lift` type and answers with the `reply` type. Rows are extensible - a
function can be typed against "some effects" and unified with more later.

- **`perform`** is typed `fn(a) { Label(↑a ↓b) } -> b`: it takes a value of
  the lift type, returns the reply type, and records the effect in the row.
- **`handle`** takes a handler for one effect. The handler is pure with
  respect to the effect it handles - typed `fn(lift) { kont(reply) -> return }`
  - and the continuation plus the rest of the effect row pass through, so
  handling one effect leaves the others in the row. The algebra of
  handle/resume itself is the [IR semantics
  reference](/guides/ir-semantics-reference).
- **`eyg check` accepts exactly the effects the runtime declares.** The CLI
  runtime declares the effects of the [CLI effects
  reference](/guides/cli-effects-reference), and a declared effect checks with
  its response type:

```sh
eyg check -c 'perform ReadFile({ path: "/x", offset: 0, limit: 10 })'
```
```text
[Ok: Binary | Error: String]
```

An effect the runtime does not declare fails at check time:

```text
error: unhandled effect 'Log'
hint: handle this effect or run the program in a runtime that supports it
```

## Extern ascriptions

The one place a type is written. `extern name : ascription` declares a
dependency at the top level of a block without defining it; the ascription is
text in a minimal grammar - a name, or a parenthesised type with `->` chains -
and it is normalised, so two spellings of one ascription share it. The
declaration enters inference as a declared hole of the ascribed type, and the
answer the loader supplies is checked against the ascription at link time:

```eyg
extern http : (Unit) -> String

let fetch = (name) -> { !string_append(http({}), name) }

fetch("world")
```

Full coverage - coverage, shape and fill at link time - is
[externs and link](/guides/externs-and-link).