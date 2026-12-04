---
id: adding-a-backend
type: runbook
owner: human
status: current
verified_at: 2026-12-04
verify: "test -f packages/gleam_compiler/src/eyg/compiler/js.gleam && test -f packages/gleam_interpreter/src/eyg/interpreter/state.gleam && test -f spec/ir_suite.json && test -f spike/eyg2wasm/RESULTS.md && test -f spike/eyg2llvm/RESULTS.md && grep -q 'no syntax' spec/README.md"
confidence: high
sources: [spec/README.md, guides/ir_backends.md, packages/gleam_compiler/src/eyg/compiler/ir.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, spike/eyg2wasm/RESULTS.md, spike/eyg2llvm/RESULTS.md]
---

# Adding a second runtime or compiler for EYG

A backend reads `Node(Expression, meta)` and produces something that runs. It never parses.
The cost has been measured twice, on two targets: `spike/eyg2wasm/` (1840 lines) and
`spike/eyg2llvm/` (1524 lines). Both reach **18 of 21 constructors**, and in both the lines are
mostly the value model rather than the lowering — 890 of the 1524 LLVM lines are the runtime, and
the mean program lowering there is 17 lines.

**Gate for this runbook:** both existing backends exist, the spec suites exist, and both spike
results files are still present.

## 1. Decide what the backend covers

The whole IR, or the pure core. `Perform`, `Handle` and `Reference` are the three nodes that a
sandboxed backend usually cannot support. Refusing them is legitimate; pretending to support them
is not. State the boundary in the backend's README.

## 2. Read the nodes, do not reshape them

Use the helpers in `packages/gleam_ir/src/eyg/ir/tree.gleam`: `children`, `map_children`, `fold`,
`fold_post_order`, `rewrite`, `rewrite_with`, `pin`, `locate`. Do not build your own tree type.

## 3. Write a private lowering

`packages/gleam_compiler/src/eyg/compiler/ir.gleam` (128 lines) is the model: `unnest`, `alpha`,
then `k`-conversion, which rewrites impure applications into `let`-sequences and uses the metadata
slot (`Node(Bool)`) as a purity flag. The lowered form is internal. It is never published and never
addressed by a CID.

## 4. Choose a value model, and write it down

This is where the work is. WebAssembly has no values, so the Wasm spike defined 16-byte cells
(tag, A, B, C) in linear memory; LLVM has typed memory and pointers but no sum types, so the LLVM
spike defined a 40-byte boxed cell (`{tag, a, b, c, d}`) and 890 lines of runtime around it. Both
found the same thing: an environment binding, a record field and a captured partial argument are
one structure. Whatever target you pick, name the representation of each EYG value in a comment at
the top of the lowering, and note every semantic decision the target forces: rounding of division,
divide-by-zero, error channels, how a hole (`Vacant`) aborts, and whether string length counts
bytes or graphemes — the LLVM spike got that one wrong and it is the clearest example of a target
silently changing a language's meaning.

## 5. Run the conformance suites

- `spec/ir_suite.json` — 22 cases, one per constructor, each with the expected CID.
- `spec/evaluation/core_suite.json` — 27; `builtins_suite.json` — 70; `effects_suite.json` — 10.
- The reference interpreter (`packages/gleam_interpreter`) is what "correct" means; `eyg eval -c`
  gives you the expected output for any fixture.

A backend is done when it passes the suites it claims to support, not when it emits code.

## 6. Effects

Effects are data (`packages/loam/src/loam/platform/computer.gleam` defines the CLI's effect
surface). A backend needs one delimited-continuation mechanism plus a handler table. If the target
has no resumable stack, the two known options are stack copying into linear memory or
CPS — see `notes/ir-design-landscape.md`.

## 7. Do not touch the IR

Adding a target never requires changing `Expression(m)`. If a change feels necessary, the node is
being lowered in the wrong place. See [`adding-an-ir-node`](./adding-an-ir-node.md) for what a real
IR change costs.
