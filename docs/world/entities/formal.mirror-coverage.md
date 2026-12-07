---
id: formal.mirror-coverage
type: entity
owner: delegate
status: current
verified_at: 2026-12-07
verify: 'C=$(sh formal/lean/census.sh) && [ "$(printf "%s\n" "$C" | grep -c "blob sha current:")" = 7 ] && [ "$(printf "%s\n" "$C" | grep -c "mirrored Gleam files, each blob sha equal to git hash-object 7")" = 1 ] && [ "$(printf "%s\n" "$C" | grep -cE "ir/tree.gleam#Expression constructors, live 21")" = 1 ] && [ "$(printf "%s\n" "$C" | grep -cE "packages/gleam_parser \(files, lines\) +7 1674")" = 1 ] && [ "$(printf "%s\n" "$C" | grep -cE "of those, mirrored by this file +0 \(no surface-syntax theorem")" = 1 ] && [ "$(printf "%s\n" "$C" | grep -cE "contextual.gleam, report side mirrored, do_infer not \(obligation 9\) 14 of 56 definitions cited here, 889 lines")" = 1 ] && [ "$(printf "%s\n" "$C" | sed -n "/^  blob sha current:/,/^inference\/levels_j/p" | grep -c .)" = 21 ]'
confidence: high
sources: [formal/lean/census.sh, formal/lean/check.sh, formal/lean/check_citations.sh, formal/lean/Theorems.lean, packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam, guides/understanding_the_formal_proof.md, formal/README.md]
supersedes: null
superseded_by: null
---

# formal.mirror-coverage

Two facts about `formal/lean/Theorems.lean` that are not about its proofs: whether its citations
describe the code that is here, and how much of the repository it does **not** model. Both are
printed by `sh formal/lean/census.sh` on every run, and `sh formal/lean/check.sh` calls that script,
so a run of the formal gate cannot skip them. Measured 2026-12-02 on `modula`.

## The citations are current, and that is machine-checked

Each `/-! ### \`path\` (blob <sha>) -/` section header in the Lean file names one mirrored Gleam
file — seven of them. `census.sh` resolves each name against the tracked source tree (`git ls-files`,
so the `build/` copies of the same sources are not candidates; a name matching more than one path
fails outright), and requires the cited sha to equal `git hash-object` of that file as it sits on
disk. Every sha mentioned anywhere in the file must be one of those seven. Current set:

| mirrored file | blob sha |
| --- | --- |
| `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` | `a33ffc62fd6e04d0492053e934cc389136e38d1e` |
| `packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` | `1b9545d1cd4a42711c610c3006972cb277646635` |
| `packages/gleam_analysis/src/eyg/analysis/type_/binding.gleam` | `98d9737600511314a069eda363a46943b431ea95` |
| `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam` | `3c7ad97b8a98471e4c0af23e80fb9b15f34dc813` |
| `packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam` | `e586c5e7a6d278bd79c15dd4af7d063f8655d36d` |
| `packages/gleam_ir/src/eyg/ir/tree.gleam` | `1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5` |
| `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` | `f7e02780c8e0873686af20acfce0a7fcdab5fb70` |

Reproduced 2026-11-26: changing one character of the `class_/elaborate.gleam` sha made the gate print
`FAIL cited blob a33ffc62fd6e04d0492053e934cc389136e38d1f is not the current hash of packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam (it is a33ffc62fd6e04d0492053e934cc389136e38d1e): the mirror describes a stale reading of the Gleam code`
and exit 1; restored, green. Because the comparison is with the working tree, an uncommitted edit to a
mirrored Gleam file fails here too.

This kills one failure mode and not the other. A citation can no longer quietly describe a version of
the code nobody has. It can still be a wrong reading of the code that is here — that half stays a
cited faithfulness obligation, see [formal.lean-proof](formal.lean-proof.md).

## The coverage boundary, counted from the live sources

| | live | mirrored | where the gap is written down |
| --- | --- | --- | --- |
| `ir/tree.gleam#Expression` constructors | 21 | `Expr` has 6, one of them the `other` catch-all | obligation 8 |
| `ir/tree.gleam#Reference` constructors | 5 | `Ref` has 5, but a `Cid` stands as a `Nat` | obligation 2 |
| `type_/binding/error.gleam#Reason` constructors | 16 | `Reason` has 6 | obligation 1 |
| `class_/elaborate.gleam#Failure` constructors | 8 | `Failure` has 9 — `stuck` is mirror-only | obligation 3 |
| `packages/gleam_ir` src files / lines | 6 / 1126 | 1 (`tree.gleam`) | obligations 2 and 8 |
| `packages/gleam_parser` src files / lines | 7 / 1674 | 0 | [surface-ir-bridge](../proposed/surface-ir-bridge.md) |
| `packages/gleam_analysis` src files / lines | 8 / 2824 | 6 | — |
| `inference/levels_j/contextual.gleam` | 889 lines, 56 definitions | 14 definitions cited as mirrored | obligation 9 |

So: "the IR is mirrored" means `tree.gleam` and nothing else in `packages/gleam_ir` — the JSON
encoding (`dag_json.gleam`, 228 lines), the content-addressed container (`car.gleam`, 162), the
identifier itself (`cid.gleam`, 23), `integer.gleam` (17) and `utils.gleam` (8) have no Lean model.
The published form of the IR — what `spec/ir_suite.json` pins with its 21 cases and their content
identifiers — is therefore outside the proved layer, and obligation 2 is the price: nothing here can
say anything about how a content identifier is computed or printed.

"The pass is mirrored" says nothing about syntax: 1674 lines of parser, 0 mirrored. The base inference
pass is split, not absent: `census.sh` counts 14 of its 56 definitions as cited by the mirror — the
context record, the analysis record, reason resolution, the report builder, the expected-type check
and the reference loop — and the remaining 42, headed by `do_infer`, are the code that writes the node
annotations. The grant field of the context record (`builtins`) is one of the un-cited half: it is
handed to `do_infer` and the report side never reads it, so the mirror erases it. Those annotations are still data the theorems are handed, which is why every progress or
preservation statement in the Lean file is conditional on them.

## How it is re-checked

`sh formal/lean/census.sh` (no Lean toolchain needed) prints the block; `check.sh` runs it and stops
on a non-zero exit; `sh formal/lean/check_citations.sh` compares the block quoted in
`guides/understanding_the_formal_proof.md` and `formal/README.md` against the live output in both
directions, so a number that changes in the code and not in the docs fails the
[formal.proof-guide](formal.proof-guide.md) claim. The 21 lines it compares (7 sha lines, 14 census
lines) matched verbatim at this revision, re-run 2026-12-02.

## Not this

- Not a claim that the mirror reads the Gleam code correctly. It checks that the *shas* name the code
  that is here.
- Not a claim that the un-mirrored modules are unimportant or that the gap should stay: the parser
  gap is a proposal in [surface-ir-bridge](../proposed/surface-ir-bridge.md), and the IR encoding gap
  has no proposal yet.
- Not a claim about the EYG suites: `spec/ir_suite.json` and the Gleam package loops are separate,
  independent gates.
