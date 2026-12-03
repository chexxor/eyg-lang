---
name: The EYG intermediate representation
description: What the IR is, why there is no surface syntax, and how text becomes IR.
---
# The EYG Intermediate Representation

Newcomers usually ask the same question first: **EYG has no syntax, so what is a program?**
A program is an intermediate representation. The text you type is an adapter that parses into
that representation; everything else in the toolchain — the editor, the type checker, the
interpreter, the JavaScript compiler, the hub, the Lean proof — reads the representation
directly.

The declaration of this is in [`spec/README.md`](../spec/README.md), and the proof that it is
true in code is one line: `loam/source.gleam`'s `parse_with/3` tries
`json.parse(code, dag_json.decoder(...))` **before** it tries the text parser. An IR document is
a valid EYG program in exactly the same way a text program is.

---

## The shape of a node

A node is an expression plus metadata:

```
Node(m) = #(Expression(m), m)
```

`m` is whatever the consumer needs: a `source.Location` for the CLI, a type for inference,
nothing at all for the hub. The expression itself has **21 constructors**, defined in
[`packages/gleam_ir/src/eyg/ir/tree.gleam`](../packages/gleam_ir/src/eyg/ir/tree.gleam).

There is no statement form. A program is one root expression.

### The constructors, and how they are written as JSON

The type of a node is the value under the key `"0"`. Codes are short on purpose, because every
published module is stored as this JSON.

| code | constructor | fields | meaning |
| --- | --- | --- | --- |
| `v` | `Variable` | `l` | a label in scope |
| `f` | `Lambda` | `l`, `b` | a function: one parameter, one body |
| `a` | `Apply` | `f`, `a` | function application |
| `l` | `Let` | `l`, `v`, `t` | bind `l` to `v`, then evaluate `t` |
| `x` | `Binary` | `v` | a literal byte array |
| `i` | `Integer` | `v` | an integer literal |
| `s` | `String` | `v` | a string literal |
| `ta` | `Tail` | — | the end of a list |
| `c` | `Cons` | — | the list constructor, applied like a function |
| `z` | `Vacant` | — | a hole: code that is known but not written yet |
| `u` | `Empty` | — | the empty record |
| `e` | `Extend` | `l` | add a field to a record |
| `g` | `Select` | `l` | read a field |
| `o` | `Overwrite` | `l` | replace a field |
| `t` | `Tag` | `l` | construct a tagged value (`Ok`, `Error`, …) |
| `m` | `Case` | `l` | match on a tag |
| `n` | `NoCases` | — | a match with no branches |
| `p` | `Perform` | `l` | request an effect |
| `h` | `Handle` | `l` | intercept an effect |
| `b` | `Builtin` | `l` | a runtime-provided operation |
| `#` | `Reference` | `l` (CID) | another module, by content |
| `@` | `Reference` | `p`, `r`, `l` | a published package, by name and release |
| `.` | `Reference` | `i` | a relative location in the current workspace |

Every function in EYG takes one argument. `f(x, y)` in the surface syntax is
`Apply(Apply(f, x), y)`, and the `!` prefix is `Apply(builtin, argument)`. Currying is not a
convenience — it is the only application form, which is why `Extend`, `Select`, `Tag`, `Case`
and `Cons` are all partial applications rather than special syntax.

Five constructors take no arguments at all: `Tail`, `Cons`, `Vacant`, `Empty`, `NoCases`. They
exist so that *everything* is a value: `Cons` by itself is a function waiting for two
arguments, not a syntax rule.

---

## Why the IR is the interface, not the syntax

Most languages make the surface text the contract and the AST an implementation detail. EYG
inverts that: the IR is the stable interface, declared as such in `spec/README.md`, and
published modules are content identifiers (CIDs) **of the IR document**.

That has three consequences that are easy to miss:

1. **A CID is a program.** `eyg run '#baguqeera…'` fetches a CAR archive whose payload is the
   IR JSON. Changing the IR changes every published address, so the IR is a compatibility
   surface, not an internal detail.
2. **Dependency resolution lives in the IR library.** `tree.gleam` exports `children`,
   `map_children`, `fold`, `fold_post_order`, `rewrite`, `rewrite_with`, `pin` and `locate`.
   Anyone working on a program works through these, not through a syntax tree of their own.
3. **Type inference and the formal proof operate on the IR.** `packages/gleam_analysis` and
   `formal/lean/Theorems.lean` mirror `Expression(m)` directly. See
   [`guides/understanding_the_formal_proof.md`](./understanding_the_formal_proof.md).

---

## How text becomes IR

```
text ──lex──▶ tokens ──parse──▶ Node(Location) ──▶ analysis ──▶ interpreter or JS
                                   │
                                   └── dag_json ──▶ CAR ──▶ CID  (what the hub stores)
```

- The parser is `packages/gleam_parser`; it produces `Node(source.Location)`.
- `packages/gleam_ir/src/eyg/ir/dag_json.gleam` (228 lines) is the bidirectional JSON codec. It
  rejects integers that are not exactly representable as doubles, and it has a fixed constant
  for the CID of `Vacant`.
- `packages/gleam_ir/src/eyg/ir/car.gleam` (162 lines) wraps the JSON in a CAR v1 (IPLD)
  content-addressed archive. CIDs are CIDv1 / sha256 / base32.

You can see the whole pipeline from the CLI: `eyg parse <file>` prints the IR, and
`eyg eval -c '<ir json>'` runs it. Try this to build intuition (all three commands were run and
printed what is shown):

```bash
eyg parse -c 'let x = 1 x'      # surface syntax -> IR
eyg parse -c '{"0":"l","l":"x","v":{"0":"i","v":1},"t":{"0":"v","l":"x"}}'
eyg eval -c '{"0":"l","l":"x","v":{"0":"i","v":1},"t":{"0":"v","l":"x"}}'
```

The first two print the same JSON: an IR document is a program. The third prints `1` — the IR
written by hand, evaluated. Note that the nested `let` in EYG surface syntax is `let x = 1 x`
(value then continuation), not `let x = 1 in x`; see
[`guides/syntax.md`](./syntax.md#let-bindings).

---

## Reading the IR as a human

The IR is a DAG, not a tree: a node is shared rather than duplicated, which is why the serialised
form is compact and why `spec/ir_suite.json` can list one expected CID per constructor.

The two hardest things to read at first:

- **Effects are nodes.** `Perform` and `Handle` are ordinary expressions in the tree. A runtime
  that cannot express delimited continuations cannot run a program that contains them; this is
  the boundary any backend has to confront (see
  [`guides/ir_backends.md`](./ir_backends.md)).
- **`Vacant` is a real constructor.** It is a hole in a program that still has a CID, so an
  editor can save, share and diff unfinished code. Running it aborts.

---

## Where to go next

- The machine-readable node table and conformance suites: [`spec/README.md`](../spec/README.md),
  [`spec/ir_suite.json`](../spec/ir_suite.json), [`spec/evaluation/`](../spec/evaluation/).
- Writing a second runtime or compiler: [`guides/ir_backends.md`](./ir_backends.md).
- The effect surface available to a program run by the CLI:
  [`guides/cli_effects_reference.md`](./cli_effects_reference.md).
