---
id: adding-an-ir-node
type: runbook
owner: human
status: current
verified_at: 2026-12-03
verify: "for c in Variable Lambda Apply Let Binary Integer String Tail Cons Vacant Empty Extend Select Overwrite Tag Case NoCases Perform Handle Builtin Reference; do grep -q \"ir\.$c\" packages/gleam_ir/src/eyg/ir/dag_json.gleam || exit 1; done && grep -q 'ir_suite.json' packages/gleam_ir/test/eyg/ir/dag_json_test.gleam && grep -q 'effects_suite.json' packages/gleam_interpreter/test/eyg/interpreter_test.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, spec/README.md, spec/ir_suite.json, guides/ir_backends.md]
---

# Adding a constructor to the IR

A new node is not a syntax change. Published modules are CIDs of the IR, so a new constructor is a
compatibility event: old documents stay valid, but every consumer that pattern-matches on
`Expression(m)` has to handle the new case. Do all of these steps in one commit.

**Gate for this runbook:** it passes when every constructor in `tree.gleam` is also present in
`dag_json.gleam`, and the two spec suites are still referenced by the tests that run them.

## 1. The node

`packages/gleam_ir/src/eyg/ir/tree.gleam` — add the constructor to `Expression(m)`, then add the
constructor helper (`pub fn foo(label)`) in the block at L82-178.

## 2. Traversal

Same file: `children` (L399), `map_children` (L414), `fold` (L455), `fold_post_order` (L475),
`rewrite` (L500), `rewrite_with` (L512), `map_children_with` (L523). A node that is not handled in
`map_children` is silently skipped by every structural edit in `morph`, the editor and the analyser.

## 3. The codec

`packages/gleam_ir/src/eyg/ir/dag_json.gleam`: add the code in `decoder` (the `"0"` switch, from L62)
**and** in `to_data_model` (from L169). Pick a short code; the existing set is
`v f a l x i s ta c z u e g o t m n p h b # @ .`. Codes are permanent — never reassign one.

Round-trip test: `packages/gleam_ir/test/eyg/ir/dag_json_test.gleam` runs `spec/ir_suite.json`.

## 4. The spec

`spec/README.md` — document the JSON shape.
`spec/ir_suite.json` — add `{"name": …, "source": {…}, "cid": "…"}`. Compute the CID, do not
guess it: `eyg parse -c '<source json>'` prints the address of the document it parses.

## 4. Evaluation semantics

`packages/gleam_interpreter/src/eyg/interpreter/state.gleam` and `block.gleam` — the reference
behaviour. Add a case to `spec/evaluation/core_suite.json` (or `builtins_suite.json` /
`effects_suite.json` if it involves effects). The suites are runtime-agnostic: they are what a
second implementation is measured against.

## 5. The other consumers

Each of these matches on constructors and will fail or misbehave if the new node is unhandled:

| file | why it matters |
| --- | --- |
| `packages/gleam_parser/src/eyg/parser/parser.gleam` | surface syntax for the node |
| `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` | type inference |
| `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` | the class-dictionary pass |
| `packages/gleam_compiler/src/eyg/compiler/ir.gleam` and `js.gleam` | the JS backend |
| `packages/morph/src/morph/editable.gleam` | structural edits |
| `packages/website/src/website/components/tree.gleam` | the IR tree renderer |
| `packages/touch_grass/src/touch_grass/eyg_parse.gleam` | effect definitions |

## 6. The proof, if the pass is affected

`formal/lean/Theorems.lean` mirrors the class-dictionary pass. If the new node participates in that
pass, add the mirror definition and the theorem. `formal/lean/check.sh` re-reads
`notes/metatheory-class-dictionaries.md`, which is cited **by line number** — if the note changes
shape, re-derive the citations in the same commit.

## 7. Run the gates

```sh
eyg script entry.eyg                                  # all eyg_packages suites
node ../pi-eyg-codemode/pi-simple-world-model/bin/world_lint.mjs
node ../pi-eyg-codemode/pi-simple-world-model/bin/world_map.mjs
```

The per-package Gleam loops are in `CONTRIBUTING.md`; the Erlang half needs `erl`/`erlc`/`escript`
or the container invocation given there.

## What not to do

- Do not change an existing constructor's fields. That re-addresses every published module.
- Do not add a constructor without a `spec/ir_suite.json` entry and an evaluation case. Without
  them, a second implementation has nothing to conform to.
- Do not put the new node's *lowering* in the IR. Lowering belongs in a backend
  (see [`guides/ir_backends.md`](../../../guides/ir_backends.md)).
