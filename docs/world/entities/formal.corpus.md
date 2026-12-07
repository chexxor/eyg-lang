---
id: formal.corpus
type: entity
owner: delegate
status: current
verified_at: 2026-12-07
verify: "test -f formal/lean/check_corpus.sh && grep -q 'check_corpus.sh' .github/workflows/test.yml && [ \"$(wc -l < formal/lean/corpus/ids.txt)\" = 17 ] && [ \"$(wc -l < formal/lean/corpus/unify/ids.txt)\" = 23 ] && [ \"$(ls formal/lean/corpus/unify/*.txt | grep -vc ids.txt)\" = 23 ]"
confidence: high
sources: [formal/lean/check_corpus.sh, formal/lean/Driver.lean, formal/lean/corpus/README.md, formal/lean/corpus/ids.txt, packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam, packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness_test.gleam, formal/lean/check.sh, guides/understanding_the_formal_proof.md, formal/README.md]
supersedes: null
superseded_by: null
---

# formal.corpus

There is a differential corpus for the class-dictionary pass and for the unifier it calls: the real
Gleam `elaborate` and the Lean mirror are run over the same 17 fixtures, the shipped `unify` and the
mirror's unifier over the same 23 probes, and the answers are compared character for character.
Measured 2026-12-02 on `modula`, `sh formal/lean/check_corpus.sh` prints:

```text
report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing
OK corpus: 17 cases, 17 agree, 0 differ
unifier arms exercised by the probes: bind-an-unbound-variable,bind-two-unbound-variables,effect-rewrite-aligns-the-two-tails,effect-rewrite-extends-an-unbound-row-tail,effect-rewrite-same-tail-re-resolves-the-report,effect-rewrite-skips-earlier-effects,identical-variable,occurs-check-clamps-a-younger-level,occurs-check-follows-a-bound-variable,occurs-check-reports-a-recursive-type,report-a-mismatch-of-two-leaves,row-rewrite-aligns-the-two-tails,row-rewrite-extends-an-unbound-row-tail,row-rewrite-follows-an-already-bound-variable,row-rewrite-is-order-sensitive,row-rewrite-reports-a-missing-field,row-rewrite-same-tail-guard,row-rewrite-skips-earlier-fields,unify-a-function-componentwise,unify-a-list-element,unify-a-promise-and-never,unify-two-union-rows-in-order,unwrap-a-bound-variable-on-both-sides
OK unifier: 23 probes, 23 agree, 0 differ
```

`formal/lean/check_citations.sh:160` runs that script, so the corpus is part of the citation gate,
not an optional extra; `check.sh` deliberately does not run it because it needs a Gleam toolchain
as well as Lean. The CI job runs it as its own step.

This claim's `verify` does not run the harness. Running it takes about 16 seconds on a warm tree and
more on a cold one, and the world gate kills any verify at 20 seconds, so a claim that re-runs the
corpus goes red for a reason that has nothing to do with the corpus. The verify checks the wiring -
the harness exists, CI runs it as a step, and the manifests still list 17 fixtures and 23 probes -
and the counts above come from the gate that does run it.

## What the corpus is

| part | where | what it does |
| --- | --- | --- |
| fixtures | `formal/lean/corpus/<id>.txt`, listed in `corpus/ids.txt` | one case each: class table, reference table, published instances, program, first inference pass, second-pass report, expected report kind, and the `class_/elaborate_test.gleam` test the case came from |
| Gleam harness | `packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam` | builds the real `ir.Node`, `canonical.Class`, `dict.Dict` and `External` values and calls the shipped `class_/elaborate.gleam#elaborate`; prints `CORPUS <id> fp … res …` |
| Lean driver | `formal/lean/Driver.lean` | reads the fixture text into the mirror's `Expr`, `Class`, `Refs`, `FirstPass`, `Check` and runs the mirror's `elaborate`; prints the same line |
| unifier probes | `formal/lean/corpus/unify/<id>.txt`, listed in `corpus/unify/ids.txt` | one pair of types plus one binding store, with the mirrored functions it pins and the arm it is built to hit |
| gate | `formal/lean/check_corpus.sh` | builds the mirror first (`:95`), runs both sides, compares each pair of lines (`:127`), checks each manifest against its fixture directory (`:51`, `:225`), re-derives each fixture's expected report kind from what the pass actually printed (`:151`, `:268`), and requires the probes to cover every mirrored unifier function (`:293`) and at least 15 distinct arms (`:296`) |

The harness is a test module, not source: `packages/*/src` is untouched, and
`gleam test --target javascript` in `packages/gleam_analysis` passes with the corpus assertions in
`corpus_harness_test.gleam` (119 tests, no failures at this revision).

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

## Why the unifier has its own probes

The 17 class fixtures reach `unify` only as a black box: an arm deep inside the unifier can be
masked by everything the pass does around it. The probes call the shipped
`type_/binding/unify.gleam#unify_with_bindings` and the mirror's `unifyWithBindingsF` on the same
inputs directly. That is how the mirror's first unifier bug surfaced: `rewriteEffectF` rebuilt a
position from the effect the recursive search returned rather than the effect standing at that
position. No theorem mentions `rewriteEffectF`, so the fix changed no proof - the corpus caught what
the theorems never touched.

## Not this

The corpus is agreement between two implementations on 17 class fixtures and 23 unifier probes. It is **not** a proof that
`formal/lean/Theorems.lean` is the Gleam pass. The correspondence between the mirror and the source
remains a cited faithfulness obligation (see [formal.lean-proof](formal.lean-proof.md) and the
eleven obligations in the Lean file header), and the coverage boundary in
[formal.mirror-coverage](formal.mirror-coverage.md) still says which modules and constructors have no
Lean model at all. Anyone who reads "the corpus passes" as "the mirror is proved equivalent" has
read past what the gate can show.

Reproduced 2026-11-27 and 2026-12-02, drift-tested three times:

- changing `corpus/missing.txt`'s `expect missing` to `expect ok` printed
  `FAIL case missing expects ok but the pass reported missing` and exited 1;
- changing `corpus/explicit-dictionary.txt`'s `chk clean` to `chk unresolved recursive` printed
  `FAIL case explicit-dictionary: the pass and the mirror disagree` and, at the end,
  `FAIL 1 of 17 cases disagree`, exiting 1;
- deleting the `min l lvl` clamp in the mirror's `occursStep` printed
  `FAIL probe unify-occurs-clamps-level: the unifier and the mirror disagree`, then
  `FAIL 2 of 23 probes disagree`, exiting 1.

All three were restored and the gate is green.
