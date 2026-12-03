---
name: Writing a backend for the EYG IR
description: How to add a second runtime or compiler: what the IR guarantees, what a backend must supply, and what may change without breaking published programs.
---

# Writing a backend for the EYG IR

A **backend** is anything that turns `Node(Expression, meta)` into something that runs. The
language does not have a syntax ([`guides/ir.md`](./ir.md)), so a backend never parses: it reads
a DAG of nodes whose shape is fixed by [`packages/gleam_ir/src/eyg/ir/tree.gleam`](../packages/gleam_ir/src/eyg/ir/tree.gleam)
and tested by [`spec/`](../spec/).

There are already two backends in this repository. Neither shares code with the other; both read
the same nodes.

| backend | size | value model | how effects work |
| --- | --- | --- | --- |
| CEK interpreter, `packages/gleam_interpreter` | 1368 lines in `src/eyg/interpreter/` (9 files; `state.gleam` 280, `builtin.gleam` 433) | Gleam data: `Value(m)` is a tagged type over the IR | explicit continuation stack; `Perform`/`Handle` are delimited continuations |
| JS transpiler, `packages/gleam_compiler` | 501 lines (`js.gleam` 373, `ir.gleam` 128) | native JS values | a `bind`/`handle` trampoline emitted into the generated JS |

Two throwaway backends were also written to measure the cost of a target, and are kept as
evidence rather than as shipped code: `spike/eyg2wasm/` (IR → WebAssembly text) and
`spike/eyg2llvm/` (IR → LLVM IR, compiled with clang in a container). Both read the same 119
fixtures and both diff their output against `eyg eval`.

The interpreter is a *reference* implementation: it is what `spec/evaluation/` suites are written
against. The transpiler is a *translation* implementation: it rewrites the IR into another IR
first, then emits text.

---

## The contract a backend must keep

These are not style suggestions. Each is a property a published program depends on. A published
module **is** its IR, stored as a CID of the dag-json encoding, so anything a backend changes about
the meaning of a node changes the meaning of every program that references it.

1. **One root expression, no statements.** `Let`, not a sequence. There is no block, no
   top-level list.
2. **Application takes exactly one argument.** `f(x, y)` surface syntax is `Apply(Apply(f, x), y)`.
   `Cons`, `Extend`, `Select`, `Tag`, `Case` are *values* that happen to be functions, not syntax.
   A backend that gives them multiple arguments in one step breaks partial application.
3. **Metadata is a channel, not a decoration.** `Node(m) = #(Expression(m), m)` — the CLI carries
   a `source.Location`, the analyser carries a type, the hub carries nothing. A backend may read
   it, may rewrite it, but must not erase it before analysis has had its pass. The JS compiler
   reuses it as a purity flag: `k(node: ir.Node(Bool))` in
   `packages/gleam_compiler/src/eyg/compiler/ir.gleam`.
4. **Effects are delimited, and the handler is a node.** `Handle(label)` wraps an expression.
   Effects must be resumable at the point of the handler, not hoisted to the top of the program.
   This is the single hardest requirement in the language; see the section below.
5. **`Vacant` is storable and unrunnable.** It has a CID (there is a fixed constant for it in
   `dag_json.gleam`), so unfinished programs can be saved, shared and diffed. Evaluating it aborts.
   A backend may not treat a hole as a syntax error.
6. **Records are immutable chains, and `Overwrite` is prepend.** `Extend` adds, `Select` reads
   the first match. `Overwrite` is not a mutation.
7. **Integers must be exactly representable.** `dag_json.gleam` refuses an integer that is not
   safe on the JavaScript target rather than silently rounding it. A backend on a 64-bit machine
   inherits this rule, and must not "fix" it by widening.
8. **Division, not exceptions.** `int_divide` returns a `Result`. There is no trapping in the
   language; a backend whose host traps on divide-by-zero has to convert the trap into a value.
9. **Equality is structural.** `equal` compares IR structure, not host identity. Two backends must
   agree that two structurally identical programs are equal.
10. **References resolve to content.** `Reference(Content(cid))`, `Reference(Package(name))`,
    `Reference(Version)`, `Reference(Pinned)`, `Reference(Relative)`. A backend that cannot fetch a
    CID cannot run a program that contains one — refusing it is a legitimate backend boundary,
    silencing it is not.

---

## Where a new backend plugs in

```
surface adapters (text parser, dag-json, editor, visual editor, spreadsheet cells)
        │
        ▼
   Node(IR)  ←── the stable interface (spec/README.md)
        │
        ├── analysis (packages/gleam_analysis)      type inference, class dictionaries
        ├── formal mirror (formal/lean/Theorems.lean)
        │
        ▼
   internal lowering, per backend  ←  never published, never a compatibility surface
        │
        ▼
   target: JavaScript / BEAM / native / Wasm / a VM
```

The important line is the one labelled *internal lowering*. The IR is the interface; a backend's
own normalised form is private. `packages/gleam_compiler` already does this: `unnest`, `alpha`,
and `k`-conversion rewrite the IR into a shape it can emit, and none of it is visible outside the
package.

**A backend should never publish its internal IR.** If it did, published CIDs would refer to
something the language does not guarantee.

### Staged design for multiple targets

The migration that this repository can actually afford, in order:

1. **Keep the IR as it is.** It is already the interface; nothing about adding a target requires
   changing it.
2. **Give each backend a private lowering.** This exists for JS. Do the same for any new target.
3. **Write the conformance suites as the contract.** `spec/ir_suite.json` fixes the CID of each
   constructor; `spec/evaluation/core_suite.json` (27 cases), `builtins_suite.json` (70) and
   `effects_suite.json` (10) fix the observable behaviour. A new backend is "correct" when it
   passes them, not when it compiles.
4. **Make effects a runtime interface, not a backend feature.** The interpreter models every
   effect as data (`packages/loam`'s `system.Effect`). A backend needs the same thing: a list of
   effect handlers plus one delimited-continuation mechanism. That is a reusable shape, and the
   only piece worth extracting into a shared library.
5. **Only then consider a shared backend abstraction.** There is no reason for one today: two
   backends that share nothing but the IR is not a maintenance problem, it is the design working.

---

## The three constructors that do not translate

Measured twice, on two different targets:

| spike | target | code | constructors lowered | builtins | fixtures | agreement with `eyg eval` |
| --- | --- | --- | --- | --- | --- | --- |
| [`spike/eyg2wasm/`](../spike/eyg2wasm/) | WebAssembly text (wabt) | 1840 lines | 18 of 21 | 12 of 30 | 119 assembled | 40 agree, 32 mismatch, 47 refused |
| [`spike/eyg2llvm/`](../spike/eyg2llvm/) | LLVM IR (clang 22.1.3) | 1524 lines | 18 of 21 | 12 of 30 | 119 compiled | 68 agree, 7 mismatch, 44 refused |

The same three constructors are refused on both, for the same reasons:

- **`Perform` / `Handle`** — neither Wasm nor LLVM has a resumable stack. The options are: copy
  the stack into memory (the approach used for Go and for "Delimited Continuations for
  WebAssembly"), use CPS in the target language, or refuse the node. Refusing is honest if the
  backend says so.
- **`Reference`** — resolving a CID needs a fetch, a cache and a trust decision. That is a
  runtime, not a lowering. A backend targeted at a sandbox may legitimately refuse it and require
  the caller to supply resolved modules.
- **Everything else** is a value-model problem, not an expressiveness problem. The Wasm spike had
  to invent a 16-byte cell because WebAssembly has no values; the LLVM spike had to write 890
  lines of runtime because LLVM has no closures, no records and no partial application. That is
  where the lines went, in both cases.

LLVM is better than Wasm in exactly one way, and it is worth naming: it has pointers and typed
memory, so a closure's function and a record's chain can live in `ptr` fields instead of being
laundered through `i64`. Everything else had to be written by hand on both targets.

## What LLVM and MLIR would each require

**LLVM IR as a target** is viable and measured: 119/119 fixtures compile and run. The price is
the runtime — 890 of the spike's 1524 lines — and the semantics you must not quietly change:

- a value is a boxed 40-byte cell `{tag, a, b, c, d}`; `Vacant` is tag 7. A hole *is* a valid LLVM
  value once everything is boxed, which is precisely the point: you can keep EYG's semantics only
  by discarding LLVM's type system.
- `string_length` counts bytes, not graphemes (`"ß↑e̊"` is 8 in the spike, 3 in the reference).
  Graphemes need a Unicode library, which is a dependency, not a lowering detail.
- record field order and duplicate-field behaviour are not fixed by the IR; the reference uses a
  `Dict`, the spike used a cons chain, and the two disagree.
- integer division, divide-by-zero and equality all have to be expressed as values rather than as
  host traps.

**MLIR as a framework** is an *estimate*, not a measurement — MLIR could not be installed on this
host or in the container the spikes used (`apk search mlir` returns nothing), so no MLIR backend
was written. Anchored on the LLVM number, an MLIR backend would need the same value model, plus a
dialect definition and verifiers in C++, plus lowering passes to the LLVM dialect. EYG already has
the dialect shape informally (`Node(Expression, m)` → `gleam_compiler`'s private lowering → JS).
The cost of adopting MLIR is not writing MLIR; it is letting an external C++ toolchain own the
surface that published CIDs depend on.

---

## Is there a shorter path to a Wasm backend?

Yes, but not a free one. Measured options:

| path | what you avoid | what you still write | verdict for this repo |
| --- | --- | --- | --- |
| linear-memory value model (what the spike did) | nothing | the whole runtime | fine for measurement, bad for a shipped target |
| WasmGC structs (`struct`/`array`) | the cell encoding and manual GC | the semantics: currying, records, `Result`, effects | the right target, but unavailable here — Node 24's V8 rejects GC type forms and wabt 1.0.39 cannot parse `struct` |
| compile to JS, then JS→Wasm | the value model entirely | nothing, but the toolchain is a research prototype (JS²) or a bundled JS engine inside Wasm (Javy, StarlingMonkey AOT) | works, but you ship a JavaScript engine, and the guarantee you wanted from Wasm is gone |
| ship a small VM as Wasm | per-target lowering | a byte-code plus one interpreter | the pattern most managed-language Wasm runtimes actually use; worth prototyping before writing 1300 lines of runtime |

The honest conclusion, from two spikes rather than one: **the IR is not the obstacle, the runtime
is.** Any backend is a runtime project. A backend that only covers the pure core — no `Perform`,
no `Handle`, no `Reference` — is a realistic first target and is roughly what both spikes
achieved.

---

## What may change, what may not

| may change | may not |
| --- | --- |
| the metadata type `m` | the meaning of a constructor |
| a backend's private lowering | the node codes in dag-json (`v f a l x i s ta c z u e g o t m n p h b # @ .`) |
| which builtins a backend supports | the CID of a given IR document |
| how a backend reports errors | the rule that `Vacant` is a valid, addressable program |
| adding a constructor, with a spec entry and a suite | removing or renumbering one |

Adding a constructor is a compatibility event: published modules are content addresses of IR, so
old documents remain valid, but every consumer that pattern-matches on `Expression(m)` —
`gleam_analysis`, `gleam_interpreter`, `gleam_compiler`, `morph`, `website` — has to handle the
new case. The step-by-step is in [`docs/world/runbooks/adding-an-ir-node.md`](../docs/world/runbooks/adding-an-ir-node.md).
