---
id: formal.corpus
type: entity
owner: delegate
status: current
verified_at: 2026-12-02
verify: 'C=$(sh formal/lean/check_corpus.sh) && [ "$(printf "%s\n" "$C" | grep -c "^OK corpus: 17 cases, 17 agree, 0 differ")" = 1 ] && [ "$(printf "%s\n" "$C" | grep -c "report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved")" = 1 ] && [ "$(wc -l < formal/lean/corpus/ids.txt)" = 17 ] && [ "$(grep -c "^from_test " formal/lean/corpus/*.txt | awk -F: "{s+=\$2} END{print s}")" = 17 ]'
confidence: high
sources: [formal/lean/check_corpus.sh, formal/lean/Driver.lean, formal/lean/corpus/README.md, formal/lean/corpus/ids.txt, packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam, packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness_test.gleam, formal/lean/check.sh, guides/understanding_the_formal_proof.md, formal/README.md]
supersedes: null
superseded_by: null
---

# formal.corpus

There is a differential corpus for the class-dictionary pass: the real Gleam `elaborate` and the
Lean mirror are run over the same 17 fixtures and their answers are compared character for
character. Measured 2026-11-27 on `modula`, `sh formal/lean/check_corpus.sh` prints:

```text
report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
OK corpus: 17 cases, 17 agree, 0 differ
```

`formal/lean/check_citations.sh:158` runs that script, so the corpus is part of the citation gate,
not an optional extra; `check.sh` deliberately does not run it because it needs a Gleam toolchain
as well as Lean.

## What the corpus is

| part | where | what it does |
| --- | --- | --- |
| fixtures | `formal/lean/corpus/<id>.txt`, listed in `corpus/ids.txt` | one case each: class table, reference table, published instances, program, first inference pass, second-pass report, expected report kind, and the `class_/elaborate_test.gleam` test the case came from |
| Gleam harness | `packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam` | builds the real `ir.Node`, `canonical.Class`, `dict.Dict` and `External` values and calls the shipped `class_/elaborate.gleam#elaborate`; prints `CORPUS <id> fp … res …` |
| Lean driver | `formal/lean/Driver.lean` | reads the fixture text into the mirror's `Expr`, `Class`, `Refs`, `FirstPass`, `Check` and runs the mirror's `elaborate`; prints the same line |
| gate | `formal/lean/check_corpus.sh` | runs both, compares each pair of lines (`:101`), checks the driver's manifest against the fixture directory (`:51`), and re-derives each fixture's expected report kind from what the pass actually printed (`:125`) |

The harness is a test module, not source: `packages/*/src` is untouched, and
`gleam test --target javascript` in `packages/gleam_analysis` passes with the corpus assertions in
`corpus_harness_test.gleam` (114 tests, no failures at this revision).

## What agreement on the corpus establishes

For each fixture: the mirrored selection rules pick the same dictionary for the same hole, the
mirrored rewrite produces the same tree node for node, and the two sides report the same failure.
The first-pass half is computed by Gleam and read back by Lean, so a fixture that drifted from what
`contextual` actually produces shows up as a disagreement rather than as a silent assumption.

Every report kind the pass can reach is covered: `ok`, `missing`, `not_a_member`, `class_mismatch`,
`undetermined`, `ambiguous`, `class_ill_formed`, `unresolved`. `Malformed` is the exception, and it
is excluded by the code's own reasoning — it needs the annotated tree and the source tree to have
different shapes, which `contextual`'s `strict_zip` invariant makes unreachable
(`class_/elaborate.gleam:151-153`). The harness test names `Malformed` rather than inventing an
input that cannot exist.

## Not this

The corpus is agreement between two implementations on 17 inputs. It is **not** a proof that
`formal/lean/Theorems.lean` is the Gleam pass. The correspondence between the mirror and the source
remains a cited faithfulness obligation (see [formal.lean-proof](formal.lean-proof.md) and the
eleven obligations in the Lean file header), and the coverage boundary in
[formal.mirror-coverage](formal.mirror-coverage.md) still says which modules and constructors have no
Lean model at all. Anyone who reads "the corpus passes" as "the mirror is proved equivalent" has
read past what the gate can show.

Reproduced 2026-11-27, drift-tested twice:

- changing `corpus/missing.txt`'s `expect missing` to `expect ok` printed
  `FAIL case missing expects ok but the pass reported missing` and exited 1;
- changing `corpus/explicit-dictionary.txt`'s `chk clean` to `chk unresolved recursive` printed
  `FAIL case explicit-dictionary: the pass and the mirror disagree` and, at the end,
  `FAIL 1 of 17 cases disagree`, exiting 1.

Both fixtures were restored and the gate is green.
