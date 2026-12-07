---
id: ADR-001-ir-as-the-stable-interface
type: adr
owner: human
status: accepted
verified_at: 2026-12-07
verify: "for c in Variable Lambda Apply Let Binary Integer String Tail Cons Vacant Empty Extend Select Overwrite Tag Case NoCases Perform Handle Builtin Reference; do grep -q \"^  $c\" packages/gleam_ir/src/eyg/ir/tree.gleam || exit 1; done && grep -q 'stable interface' spec/README.md && test -f spike/eyg2wasm/RESULTS.md && test -f spike/eyg2llvm/RESULTS.md && test -f guides/ir_backends.md && grep -q '24,810' spike/eyg2llvm/RESULTS.md"
confidence: high
sources: [spec/README.md, packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_compiler/src/eyg/compiler/ir.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, spike/eyg2wasm/RESULTS.md, spike/eyg2llvm/RESULTS.md, guides/ir.md, guides/ir_backends.md, notes/ir-design-landscape.md]
supersedes: null
superseded_by: null
---

# ADR-001: keep the IR as the language interface; add backends, not IRs

## Context

EYG has no surface syntax. The IR is the public interface
(`spec/README.md`: "The intermediate representaion of EYG is the stable interface for the
language"), published modules are CIDs of the dag-json encoding of that IR
(`packages/gleam_ir/src/eyg/ir/dag_json.gleam`, `car.gleam`), and 15 packages import
`eyg/ir/` directly. Changing the IR is therefore not a refactor; it is a compatibility event
against every address on the hub.

The question this record answers is whether that interface should be replaced by a standard IR —
WebAssembly, LLVM IR, MLIR, JVM bytecode, BEAM, GHC Core — or kept, with new targets added as
backends. It was asked because a second backend had never been measured, so "the IR is the
interface" was an assertion rather than a finding.

## Decision

**Keep the IR. Add backends that lower privately from it. Do not adopt a standard IR as the
language interface.**

Three specific commitments follow:

1. The IR stays *un-lowered*: names, single-argument application, record labels, holes and
   references are preserved. It is a semantic interface, not a machine representation.
2. Every backend has a **private** lowering. `packages/gleam_compiler/src/eyg/compiler/ir.gleam`
   (128 lines: `unnest`, `alpha`, `k`-conversion) is the precedent. A backend's internal form is
   never published and never addressed by a CID.
3. Conformance is defined by the suites in `spec/` (`ir_suite.json`, `evaluation/core_suite.json`,
   `evaluation/builtins_suite.json`, `evaluation/effects_suite.json`), not by "it compiles".

## Evidence

### The spike: IR → WebAssembly

A throwaway backend in `spike/eyg2wasm/` (see
[`spike/eyg2wasm/RESULTS.md`](../../../spike/eyg2wasm/RESULTS.md)) emitted WAT from IR and ran it
through `wabt`. Measured:

| measure | result |
| --- | --- |
| code written | 1840 lines; ~1345 of lowering, 139 of WAT rendering, 301 abandoned byte encoder |
| fixtures built | 119 of 119 assembled and validated |
| constructors expressible | 18 of 21 |
| constructors refused | 3: `Perform`, `Handle`, `Reference` |
| builtins implemented | 12 of the 30 registered in `gleam_interpreter/src/eyg/interpreter/builtin.gleam` |
| agreement with the reference interpreter | 40 agree, 32 mismatch, 47 refused |
| module size | 1658–1893 bytes, mean 1694; the fixed runtime is 43 functions |
| smallest program | `let x = 1 in x` (5 IR nodes) → 732 WAT lines, 1662 bytes |

Of the 32 mismatches, 15 are printing shape, 6 are error-channel differences, and 11 are genuine
semantic divergences (record ordering, integer-division rounding, divide-by-zero, dropped tags).
Every divergence is a place where the IR does not specify a machine behaviour and the backend had
to invent one.

The cost was not the IR. It was the value model: WebAssembly has no values, no closures, no
strings and no heap, so the spike had to define 16-byte cells in linear memory (tag, A, B, C) and
re-implement environments, records and captured scopes as one linked-list structure. WasmGC —
which would remove most of that — is not available on this host: Node 24's V8 rejects GC type
forms and wabt 1.0.39 with `--enable-gc` cannot parse `struct`. `externref` does work.

### Why the standard IRs do not fit as *the* interface

- **WebAssembly** — no closures, no values, no resumable stack. `Perform`/`Handle` require either
  stack copying (Asyncify) or the delimited-continuation extension from Wasm/k (Pinckney et al.,
  DLS 2020, arXiv:2010.01723). A language interface that cannot express its own effect nodes is
  not an interface.
- **LLVM IR** — measured, not assumed. A second backend (`spike/eyg2llvm/`, see
  [`spike/eyg2llvm/RESULTS.md`](../../../spike/eyg2llvm/RESULTS.md)) lowered the same 119
  fixtures to LLVM IR, compiled all 119 with clang 22.1.3 and ran them. It is 1524 lines, of
  which 890 are a hand-written value runtime and only 17 on average are the lowering of the
  program itself. 18 of 21 constructors are expressible; `Perform`, `Handle` and `Reference` are
  refused — the same three as on WebAssembly, for the same reason (no resumable stack, no fetch).
  Adopting LLVM as the *interface* would mean every published program being a boxed 40-byte cell:
  `Vacant` is representable in LLVM (it is tag 7 in the cell), but only by giving up the type
  system LLVM exists for. LLVM also has no graphemes, so `string_length("ß↑e̊")` returns 8 there
  and 3 in the reference implementation — a semantic divergence the IR does not settle.
- **MLIR** — the useful idea is dialects: many IRs, one framework, explicit lowering
  (Lattner et al., arXiv:2002.11054). EYG already does this informally. Adopting MLIR as the
  *interface* would move the compatibility surface out of EYG's control and put it in a C++
  toolchain; adopting its *pattern* costs nothing and is already done. This is an **estimate, not
  a measurement**: MLIR could not be installed on this host or in the Alpine container the spike
  used (`apk search mlir` returns nothing), so no MLIR backend was written. See the labelled
  section in `spike/eyg2llvm/RESULTS.md`.
- **JVM bytecode / BEAM** — both carry a VM and a module format that assume a class/module system
  and a host runtime EYG does not have. They are targets, not interfaces.
- **GHC External Core** — the closest analogue to what EYG has: a small core language published as
  the stable external surface. It is evidence that the current design works, not an alternative
  to it.
- **Roslyn red-green trees** — precedent for a syntax tree as a public API with editability as a
  guarantee; `Vacant` is EYG's version of the same guarantee, at node granularity.

## Consequences

+ A new syntax, editor or runtime is a parser plus a renderer, not a language change.
+ Published addresses are stable as long as the node set is stable.
- A backend is a runtime project. The WebAssembly spike is 1840 lines and the LLVM spike 1524;
  in both, the majority is the value model, not the lowering. On LLVM, 890 of 1524 lines are the
  runtime and the mean program lowering is 17 lines.
- `Perform`, `Handle` and `Reference` are the boundary of what any sandboxed backend can run;
  backends must state plainly that they refuse them rather than pretend support.
- Adding a constructor is a compatibility event: every pattern match on `Expression(m)` in
  `gleam_analysis`, `gleam_interpreter`, `gleam_compiler`, `morph` and `website` must handle it.

## Conditions that would reopen this decision

The decision is not permanent. It changes if any of these becomes true, and each has a test:

1. **A second target needs the same lowering more than once.** If two backends independently
   write the same normalisation (they will: currying elimination, effect sequencing), extract that
   into a shared lowering layer. Measure it by counting duplicated functions between
   `gleam_compiler/src/eyg/compiler/ir.gleam` and the next backend.
2. **WasmGC becomes available in the target environments.** Then a Wasm backend stops needing a
   hand-built value model, and the cost estimate above (1840 lines) is no longer the right number.
   Re-run `spike/eyg2wasm/measure.sh` on a WasmGC host before deciding.
3. **Performance becomes the constraint.** The measured interpreter cost is ~2.6 s fixed for the
   vendored benchmark program and 51 s on its full 1990-line input, growing superlinearly with
   input volume (`spike/perf/`, `./scaling.sh`); if evaluation time dominates, a compiling backend
   becomes worth the runtime project — and the LLVM spike says what that project actually costs.
4. **The hub's address space needs to survive an IR change.** If a future IR is ever introduced,
   it must ship as a *dialect* with a mapping to v1, and every old CID must still resolve. If that
   mapping cannot be written, the IR cannot change.

## What is not decided

- Whether a Wasm backend should exist as a shipped feature. The spike says the cost is a runtime
  project; it does not say whether that is worth it.
- Whether `Perform`/`Handle` should be representable in a restricted "core IR" subset for
  sandboxes. That is a design question the spike informs but does not answer.
