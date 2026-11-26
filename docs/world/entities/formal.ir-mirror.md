---
id: formal.ir-mirror
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-26
verify: 'B=$(git hash-object packages/gleam_ir/src/eyg/ir/tree.gleam); grep -q "blob $B)" formal/lean/Theorems.lean && grep -q "inductive Expr : Type" formal/lean/Theorems.lean && grep -q "inductive Ref : Type" formal/lean/Theorems.lean && [ "$(grep -cE "^theorem (nodes_eq_children|replaceNode_written|rewrite_shape|rewrite_nodes_length|rewrite_pos) " formal/lean/Theorems.lean)" = 5 ] && grep -q "pub type Expression" packages/gleam_ir/src/eyg/ir/tree.gleam && test -f spec/ir_suite.json'
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, formal/lean/Theorems.lean, spec/ir_suite.json, guides/understanding_the_formal_proof.md, notes/formal-proof-plan.md]
supersedes: null
superseded_by: null
---

# formal.ir-mirror

The IR is the language EYG compiles and runs; the surface text is an adapter to it
(`spec/README.md`). What is proved about the IR lives in `formal/lean/Theorems.lean`,
which mirrors `packages/gleam_ir/src/eyg/ir/tree.gleam` (blob `1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5`,
cited at `formal/lean/Theorems.lean:359`) as two Lean types: `Ref` (`:363`) for
`ir/tree.gleam#Reference` and `Expr` (`:373`) for `#Expression`.

Measured 2026-11-26 on branch `modula`, Lean 4.36.0, `sh formal/lean/check.sh` exit 0.

## What is proved about the IR here

| claim | theorem | stated at |
| --- | --- | --- |
| the pre-order flattening the pass indexes into **is** `e :: flat_map children nodes` | `nodes_eq_children` | `formal/lean/Theorems.lean:2488` |
| every expression has ≥ 1 node, and lambdas/applications/lets count 1 + their children | `nodes_length_pos`, `nodes_length_lambda`, `nodes_length_apply`, `nodes_length_let_` | `:2499`, `:2525`, `:2529`, `:2534` |
| a rewrite changes only an `Expr.var` node, and what it writes is an `Expr.var` or an `Expr.reference` — the two kinds the Gleam pass emits | `replaceNode_written` | `:2396` |
| a rewrite preserves the tree's shape | `rewrite_shape` | `:2419` |
| a rewrite preserves `(nodes e).length`, at every starting position | `rewrite_nodes_length` | `:2443` |
| a rewrite's counter is `pos + (nodes e).length`, so a selection's index addresses the same node next run | `rewrite_pos` | `:2510` |
| the rewrite invents no binder, no gensym label, no module reference | `rewrite_new_labels`, `no_gensym`, `rewrite_no_new_reference` | `:2616`, `:2675`, `:2693` |

Those are theorems about the mirror's `Expr`. Whether the mirror is the Gleam IR is a cited
obligation, not a checked fact — obligation 8 in the file's own header
(`formal/lean/Theorems.lean:10-52`): `Expr` has one constructor `other` standing for every node
kind the class pass does not inspect, and `Cid` is mirrored by an opaque `Nat` (obligation 2).

## What is checked, not proved

- IR encoding, decoding, hashing and round-tripping: `spec/ir_suite.json`, run by each runtime.
  A passing suite is evidence, not a proof.
- Parser output shape: tests under `packages/gleam_parser/src`. No Lean definition of the
  parser exists — see [surface-ir-bridge](../proposed/surface-ir-bridge.md).

## How it is re-checked

`verify` re-derives the blob sha of `tree.gleam` and requires it to be the sha the Lean file
cites, requires `Expr` and `Ref` to be declared there, requires exactly five of the tree
theorems above to be stated, and requires the Gleam type and the IR suite to exist. Change
`tree.gleam` without moving the citation, or delete a tree theorem, and this claim goes red.

## Not this

- Not a proof that this source text means this IR. No parser theorem exists, and the spec
  declares the surface syntax unstable ([`spec/README.md:8-9`](../../../spec/README.md)).
- Not a proof about the whole of `ir/tree.gleam`. The mirror's `Expr` covers the node kinds the
  class pass inspects plus one opaque `other`; the IR has more constructors
  ([`tree.gleam:16-43`](../../../packages/gleam_ir/src/eyg/ir/tree.gleam)).
- Not a proof about evaluation. The theorems above are about the tree the pass rewrites; no
  reduction relation is stated anywhere in `formal/`.
- Not a claim that the pass is idempotent or complete. Both stay open
  ([`guides/understanding_the_formal_proof.md`](../../../guides/understanding_the_formal_proof.md),
  "The open list, in one place").
