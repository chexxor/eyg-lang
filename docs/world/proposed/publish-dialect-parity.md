---
id: publish-dialect-parity
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-07
verify: "grep -q 'opt_in.classes != None' packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam && grep -q 'Publish(package: String, file: String)' packages/gleam_cli/src/eyg/cli/args.gleam && grep -q 'rewrites the IR using only nodes that already exist' packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam && grep -q 'same IR node as an ordinary string' packages/gleam_parser/src/eyg/parser/parser.gleam && grep -q 'idempotence' formal/lean/check_corpus.sh && grep -q 'string with line breaks' spec/ir_suite.json && grep -q 'source.parse_input(code, input)' packages/gleam_cli/src/eyg/cli/share.gleam"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam, packages/loam/src/loam/source.gleam, packages/gleam_cli/src/eyg/cli/share.gleam, packages/gleam_parser/src/eyg/parser/parser.gleam, packages/gleam_parser/src/eyg/parser/lexer.gleam, packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam, packages/gleam_ir/src/eyg/ir/tree.gleam, spec/ir_suite.json, guides/syntax.md, guides/class_dictionaries.md, formal/lean/check_corpus.sh, docs/world/proposed/multiline-strings.md, docs/world/decisions/ADR-001-ir-as-the-stable-interface.md]
supersedes: null
superseded_by: null
---

# publish-dialect-parity

Proposal: the publish path must run the same dialect and the same elaboration pass as
`run`, `check` and `compile`, and upload the tree those commands act on. This is where
"the IR is the surface" meets the class and `"""` work on this branch.

## Why

One flag, two features. `--classes <table>` turns on the class-dictionary pass, and it is
also what lets the lexer read `"""` blocks:

```gleam
pub fn blocks(opt_in: config.OptIn) -> Bool {
  opt_in.classes != None
}
```

`packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam:37-39`.

Publish has no flag. `Publish(package: String, file: String)`
(`packages/gleam_cli/src/eyg/cli/args.gleam:26,206`) carries no table, and
`classes(parsed)` (`packages/gleam_cli/src/eyg/cli/args.gleam:94-102`) returns `None` for
anything that is not `Run`, `Script`, `Eval`, `Check`, `Compile` or `Parse`. `share.upload`
then parses with `source.parse_input` (`packages/gleam_cli/src/eyg/cli/share.gleam:39`),
which is `parse` → `parse_with(code, origin, False)`
(`packages/loam/src/loam/source.gleam:64-76`).

Three consequences, in order of severity:

1. **A module using `"""` cannot be published.** The lexer only accepts a triple-quote
   block when `blocks` is true, so the upload path fails at parse. Measured on this
   branch by running the CLI from the source (`gleam run -m eyg_cli` in
   `packages/gleam_cli`): a triple-quote block fails to parse without the flag.
2. **A module with a class hole cannot be published.** The pass never runs, so the hole
   stays an unbound identifier, and the hub's own gate reports `missing_variable` and
   answers `422 unsound` (`packages/hub/src/hub/modules/controller.gleam:78`).
3. **`--classes` on the publish command line is silently accepted and ignored.**
   `take_classes` (`packages/gleam_cli/src/eyg/cli/args.gleam:47-66`) strips the flag from
   the argument list before the command is matched, and `classes(parsed)` then drops it
   for `Publish`. A user who writes `eyg publish --classes table.json pkg file.eyg` gets
   no error and no elaboration.

## What is proposed

`publish` and `share` take `--classes <table>`, run `opt_in.program` on the file - the
same entry point every other command uses - and upload the **elaborated** tree.

That is the only choice consistent with the IR being the interface. The class pass is
described in its own header as "a pass that runs before the final inference and rewrites
the IR using only nodes that already exist. Nothing here changes the parser, the IR or
the spec" (`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam:1-8`), and a
solved hole becomes either `ir.Variable` or `ir.Reference`
(`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam:750-753`). So the
elaborated tree is a normal IR program: the hub can check it with `infer.pure()` and no
class table at all, and the consumer needs nothing beyond the published content. Package
references in the bundle are already pinned to concrete releases by `ir.pin`
(`packages/gleam_ir/src/eyg/ir/tree.gleam:575-603`), which is what makes a release
reproducible.

## Does the IR need new nodes for classes or multi-line strings?

No, and this branch is the evidence that the design holds.

- **Multi-line strings.** The lexer emits `StringBlock(raw: String, size: Int)`
  (`packages/gleam_parser/src/eyg/parser/token.gleam:13`); the parser turns it into the
  existing `ir.String` node and says so in a comment: "A `"""` block is the same IR node
  as an ordinary string: the layout and escape rules run here and produce one plain
  value" (`packages/gleam_parser/src/eyg/parser/parser.gleam:258-264`). The cross-runtime
  suite has a fixture for it - `"string with line breaks"`, source `{"0":"s","v":"select 1\nfrom t"}`
  (`spec/ir_suite.json:199-203`).
- **Classes.** Selection is a rewrite over existing nodes: `Apply`, `Select`, `Extend`,
  `Variable`, `Reference`. Nothing new enters the node set, so no runtime, backend or
  spec fixture changes.

What does have to be true, and is not yet fully true:

1. **Idempotence, for the whole class language, not a sample.** Publishing stores the
   elaborated IR, so elaborating it again must be a no-op. `sh formal/lean/check_corpus.sh`
   (run 2026-12-03) reports `idempotence: 6 cases re-elaborated, 6 fixed points, 0
   differing` out of 17 corpus cases. Six is a start, not a guarantee. The gate is cheap -
   it ran in seconds here - so widen it to every case.
2. **Determinism of the table.** Duplicate class labels are already refused
   (`a_class_label_declared_twice_is_rejected_test`, `guides/class_dictionaries.md`). Keep
   that, and state it in `spec/`.
3. **The table is an input, not part of the identity.** Two tables can produce two
   different CIDs from one source file. That is acceptable - the IR is the artifact and the
   source is not - but it must be *said*: the published address is the address of the
   elaborated program, and the table used to produce it is not recorded anywhere. If it
   should be, publish the table as a module and let the artifact reference it by CID.

## Options

- **A - publish the elaborated tree** (the proposal above). One gate, one dialect, no new
  nodes. Risk: elaboration must be a proven fixed point.
- **B - refuse to publish when `--classes` is absent and the file uses the dialect.** A
  stopgap: it turns a silent wrong artifact into a clear error. Do this only if A is not
  happening this cycle.
- **C - leave it.** Publishing a class program fails at the hub with an opaque error, and
  publishing a `"""` program fails at parse. It is not *wrong*, just unusable.

Recommendation: A, with the idempotence corpus widened in the same change. B is a
half-hour fallback.

## Verification performed

Run on 2026-12-03 on branch `modula`. The class pass and the `"""` lexer are not in the
released binary (`eyg v0.1.0`), so every command below ran the branch CLI:
`gleam run --target javascript --runtime bun -m eyg_cli -- <args>` from
`packages/gleam_cli`.

| command | exit | result |
| --- | --- | --- |
| `parse -c` a program with a `"""` block | 1 | `error: unexpected ""` at position 23, "the expression is complete but there are leftover tokens" |
| `parse --classes /tmp/empty_table.json -c` the same program | 0 | `{"0":"l","l":"s","t":{"0":"v","l":"s"},"v":{"0":"s","v":"hello"}}` |
| `share --classes /tmp/empty_table.json -c` the same program | 1 | the same parse error - the flag is stripped by `take_classes` and dropped by `classes(parsed)` |
| `publish testpkg /tmp/block.eyg --classes /tmp/empty_table.json` | 1 | `No signatories created...` - the flag is accepted with no complaint and never reaches the parse |
| `sh formal/lean/check_corpus.sh` | 0 | `OK corpus: 17 cases, 17 agree, 0 differ`; `OK unifier: 23 probes, 23 agree, 0 differ`; `idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing` |

The second row is the whole answer to the IR question in one line: the block became an
ordinary `"0": "s"` node holding `"hello"`, with the layout rules applied before the
value was built.
