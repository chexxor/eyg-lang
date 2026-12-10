---
id: hole-vs-unreadable
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-10
verify: "grep -q 'option.unwrap(tail, #(tree.Vacant, #(0, 0)))' packages/gleam_cli/src/eyg/cli/shell.gleam && grep -q 'd.failure(#(ir.Vacant, meta), \"valid node key\")' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'decode.failure(dag_json.vacant_cid, \"CID\")' packages/gleam_hub/src/eyg/hub/schema.gleam && eyg eval -c '{\"0\":\"q\"}' 2>&1 | grep -q 'unexpected' && ! grep -q 'ir.Vacant' packages/hub/test/hub/modules/controller_test.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_hub/src/eyg/hub/schema.gleam, packages/gleam_hub/src/eyg/hub/cache.gleam, packages/gleam_cli/src/eyg/cli/shell.gleam, packages/gleam_cli/src/eyg/cli/tui/state.gleam, packages/loam/src/loam/source.gleam, packages/gleam_parser/src/eyg/parser/parser.gleam, packages/touch_grass/src/touch_grass/source.gleam, packages/hub/test/hub/modules/controller_test.gleam, spec/README.md, commit:2d646cc]
supersedes: null
superseded_by: null
---

# hole-vs-unreadable

A milestone plan, not a change. `Vacant` currently means three different things in the
code, and nobody has checked whether that ever collides. This page fixes the checkpoints
and the command that shows each one is still open.

## Why

`Vacant` appears as:

1. **The author's hole.** `spec/README.md:35`: "To represent an incomplete program use
   the `vacant` node, which is a valid expression node for hole in the program."
   Inference stamps it `Error(error.Todo)` (`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:449-452`).
2. **The decoder's discard value.** Every decode failure in the IR codec passes
   `#(ir.Vacant, meta)` as the placeholder argument (`packages/gleam_ir/src/eyg/ir/dag_json.gleam:94,134,144`),
   and the hub's CID decoder uses the constant `dag_json.vacant_cid` in the same position
   (`packages/gleam_hub/src/eyg/hub/schema.gleam:10`).
3. **"Nothing was typed".** The REPL's empty tail and the editor's empty draft are
   Vacant nodes with ordinary location meta and no error tag
   (`packages/gleam_cli/src/eyg/cli/shell.gleam:93,195`;
   `packages/gleam_cli/src/eyg/cli/tui/state.gleam:604-606`).

Meaning 2 is almost certainly harmless - a failed decoder returns an error and the
placeholder is never read - but "almost certainly" is exactly what a milestone is for.
Meaning 1 is the load-bearing one: it is what the publish gate keys on (the
`publish-check-gate` proposal, `modula` at `2d646cc`; not ported to this branch), and the
hub's own cache flags the
conflation as unresolved (`packages/gleam_hub/src/eyg/hub/cache.gleam:44-45`).

## Milestones

Each is done when its command exits 0. They are ordered; later ones depend on earlier
ones.

**M1 - map the meanings.** Done 2026-12-03. All three uses exist and none of them
produces a hole in a decoded tree: CLI input is tried as DAG-JSON first and falls back
to the surface parser (`packages/touch_grass/src/touch_grass/source.gleam:63-74`; on `modula`
the same logic sits in `loam/source.gleam`), so
`eyg eval -c '{"0":"q"}'` fails with a *parse* error, `error: unexpected "0"`, not with
"code incomplete". A malformed node never becomes `Vacant` on the wire.

Check: `eyg eval -c '{"0":"q"}' 2>&1 | grep -q 'unexpected'`

**M2 - test the derived rule that no published module can contain a hole.** Open. The
hub's rejection of unsound bundles is tested with an undefined variable and with
`let x = 0` followed by `y` (`packages/hub/test/hub/modules/controller_test.gleam:177,223`),
never with `Vacant` itself. The claim "a skeleton cannot be published" is currently
derived from inference plus the gate, not asserted anywhere.

Check: `grep -q 'reject_hole' packages/hub/test/hub/modules/controller_test.gleam`

Deliverable: `reject_hole_root_test` and `reject_hole_in_function_body_test`, using
`ir.Vacant` as the root and as a lambda body, both expecting 422.

**M3 - split the cache's `Invalid` status.** Open. `FetchStatus.Invalid` means both
"this content is not EYG code" and "this is EYG code that is unsound or impure"
(`packages/gleam_hub/src/eyg/hub/cache.gleam:44-45`). Separating them is the precondition
for any publish gate that explains itself.

Check: `grep -q 'NotEygCode' packages/gleam_hub/src/eyg/hub/cache.gleam`

**M4 - decide whether an intentional skeleton is publishable at all.** Open, and
unanswerable until M2 and M3 are done. Today a hole is a compile error, so a draft
cannot be shared. If drafts should be shareable, a hole must be *declared* rather than
accidental - which is a question about the node set, and the node set is the stable
interface (ADR-001). Note that `Vacant` is already part of the language's self-description
as a type (`packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam:74`), so any
new distinction is a change to what EYG says its own AST is.

## Cost

M1 is reading. M2 is a test needing the hub's Postgres test harness. M3 is a type change
in one package plus its callers. M4 is a design decision, and the expensive one: it
touches `spec/`, every runtime, and the ADR that makes the node set the public interface.

## Verification performed

Run on 2026-12-03 from the repository root, branch `modula`.

```sh
eyg eval -c '{"0":"z"}'
```

exits 1 with `error: tried to run a todo`.

```sh
eyg check -c '{"0":"z"}'
```

exits 1 with `error: code incomplete / hint: this expression is not yet implemented`.

```sh
eyg eval -c '{"0":"q"}'
```

exits 1 with `error: unexpected "0" at position 0` - the malformed-node case goes through
the surface parser, not through the IR decoder.

```sh
grep -n 'ir.Vacant' packages/gleam_ir/src/eyg/ir/dag_json.gleam
```

lists lines 94, 103, 134, 144, 188: one success (`"z"`) and four failure placeholders.

M2 and M3 were not implemented; their check commands exit 1 today, which is the point.

Port note, 2026-12-07: carried to `error-reporting-gap-analysis` from commit `2d646cc` unchanged
except that its `sources` name `commit:2d646cc` where they named this branch's missing
`ADR-001-ir-as-the-stable-interface.md`, and the `publish-check-gate` link became a plain reference.
Its `verify` was not edited and exits 0 here. The port log behind this move
(`notes/porting-modula-world-model.md`) stays local to `error-reporting-p0`.
