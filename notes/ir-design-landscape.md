---
name: ir-design-landscape
description: The reference cases this repository used when deciding that the IR is the stable interface: GHC External Core, MLIR dialects, Unison's content-addressed trees, Roslyn red-green trees, and what managed-language WebAssembly backends actually have to build. Citations, not conclusions; the conclusions live in docs/world/decisions/ADR-001.
date: 2026-12-03
---

# IR designs worth comparing to EYG's

Collected while writing `guides/ir.md`, `guides/ir_backends.md` and ADR-001. Each entry is a
precedent for a specific design choice EYG makes, so the choice can be defended by pointing at
someone else who paid for it.

## A core language as the public interface

- **GHC External Core** — GHC's documentation published a small core language as an external,
  stable interface so other tools could consume compiled Haskell without parsing Haskell.
  <https://www.haskell.org/ghc/docs/7.0.1/core.pdf> The lesson for EYG: the thing you publish is
  the thing you must not break, so publish the smallest thing you can.
- **Roslyn (C#)** — the syntax tree *is* the public API. Red-green trees make the tree immutable
  and incremental, so an editor can edit one node without copying the whole program; the semantic
  model is built on top of it, not beside it.
  <https://learn.microsoft.com/en-us/dotnet/csharp/roslyn/tree> The lesson: if the tree is public,
  editability and identity become part of the contract. EYG's `Vacant` holes and CID-per-node are
  the same idea pushed further — a hole in a program is still a node with an address.

## Content-addressed syntax as the interface

- **Unison, "The Big Idea"** — programs are content-addressed hash trees; every definition is
  identified by its hash, so "the code" and "the value of the code" are the same object.
  <https://unison.dev/the-big-idea> This is the closest existing peer to EYG's
  `Reference(Content(cid))`: a reference is not a name, it is the content.

## Many IRs instead of one

- **MLIR** (Lattner et al., arXiv:2002.11054) — the answer to "which IR should we standardise on?"
  is "none: dialects, with explicit lowering pipelines between them." Dialects can be
  *dialect-only* (never lowered to machine code) precisely because the framework treats the
  interface, not the target, as the stable thing.
  <https://arxiv.org/abs/2002.11054> The lesson for EYG: a second backend does not require a
  second *public* IR; it requires a private lowering, which is exactly what
  `packages/gleam_compiler/src/eyg/compiler/ir.gleam` already does.

## What a target runtime really costs

- **Wasocaml** (Andrès et al., hal-04311345) — OCaml to Wasm-GC. The paper is explicit that
  compiling a garbage-collected language to Wasm means reimplementing the runtime, and that using
  references forces "a completely different compilation strategy" (no linear memory at all). It
  also says a correctness proof of the compilation scheme is not available because the semantics
  of the Wasm extensions are still being written.
  <https://inria.hal.science/hal-04311345> The lesson: the hard part of a backend is the value
  model, and the hard part of the value model is the host's memory model.
- **Wasm/k: Delimited Continuations for WebAssembly** (Pinckney, Guha, Brun, DLS 2020,
  arXiv:2010.01723) — WebAssembly has no first-class continuations; the paper adds five
  instructions (`control`, `restore`, `continuationcopy`, `continuationdelete`, `prompt`) and
  implements them in Wasmtime, beating Asyncify (which copies the stack into linear memory) by 18%
  in performance and 30% in code size for green threads.
  <https://arxiv.org/abs/2010.01723> The lesson: EYG's `Perform`/`Handle` are exactly the feature
  this paper exists to support. Any Wasm backend needs one of these, or must refuse the node.
- **Asyncify / stack copying** is the fallback used in practice when WasmGC is unavailable, which
  is what the spike's linear-memory cell model is a version of.
- **Javy** (Bytecode Alliance) and the **StarlingMonkey** AOT SpiderMonkey work (cfallin, 2024)
  show the "run JS inside Wasm" route: it works, and it means shipping a JavaScript engine rather
  than compiling to Wasm. <https://github.com/bytecodealliance/javy>,
  <https://www.cfallin.org/blog/2024-08-27/aot-js/>

## Effects and handlers

- **Plotkin & Pretnar, "Handlers of Algebraic Effects"** (arXiv:1203.1539) — the theory behind
  `Perform`/`Handle`: effects are algebraic operations, handlers intercept them, and the handler
  is an ordinary expression. <https://arxiv.org/abs/1203.1539> The lesson: if effects are values
  and handlers are expressions, the IR must contain them as nodes — which is why `Perform` and
  `Handle` are constructors rather than flags.

## Where EYG differs from all of the above

Every IR listed is *lowered*: it loses names, loses partial application, loses the shape of the
source. EYG's IR is deliberately not lowered. It keeps single-argument application, keeps record
field labels, keeps holes, keeps references to other modules. That is why a backend cannot just
"emit machine code" from it; it has to build the semantics first. It is also why the same IR can
be an editor document, a type-checker input, a proof object and a published artifact without
translation.
