# formal/ — the machine-checked class-dictionary proof

`formal/` holds the Lean 4 mirror of the class-dictionary selection pass
(`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`), the theses proved
about that mirror, and the script that re-measures every number quoted about it.

If you have never read a type-system proof inside a proof assistant, start with
[`guides/understanding_the_formal_proof.md`](../guides/understanding_the_formal_proof.md).
It is the front door: the layer map, what properties a language like EYG has to satisfy,
how this file is built for someone who does not write tactics, sugar versus core, the IR
versus the surface language, and what the proof stops at. This README is the entry point at
the proof itself: what is proved, what is not, the reading order, and the one command that
re-asserts all of it.

## What is in this directory

| path | what it is |
| --- | --- |
| [`lean/Theorems.lean`](./lean/Theorems.lean) | the whole development: 2366 lines, 58 theorems, one `#print axioms` line per theorem, and 70 `Mirrors <file>#<fn>` citations — one per *mirrored Gleam function*, not one per Lean declaration (106 declarations; the guide gives the census) |
| [`lean/check.sh`](./lean/check.sh) | the gate. Re-runs the counts, the discipline patterns, `lake build`, `lean` and the axiom audit; fails loudly with the line that disagreed |
| [`lean/lakefile.lean`](./lean/lakefile.lean), [`lean/lean-toolchain`](./lean/lean-toolchain), [`lean/lake-manifest.json`](./lean/lake-manifest.json) | the build. `leanprover/lean4:v4.36.0`, no dependencies (no mathlib) |
| [`PURPOSE`](./PURPOSE) | the one-line statement of what the directory is for |

## What is proved

Everything proved here is proved **at the IR layer**, about a Lean function that mirrors the
Gleam pass. The pass is `elaborate : Expr → List Class → FirstPass → Check → Refs → List
External → Nat → Sum (Expr × List Selection) (List Failure)`
([`Theorems.lean:1098`](./lean/Theorems.lean)); the bare `Nat` before the arrow is the fuel the
mirror adds to make the recursion checkable (thesis 6 proves it is harmless for the walk, and
never bounds the unifier). `Expr` mirrors `ir/tree.gleam#Expression`
with one catch-all `other : Nat -> Expr` constructor standing for the node kinds the pass does
not inspect (obligation 8). That is not a one-to-one map: the sixteen un-inspected kinds are an
uninterpreted integer, so `other 999` is a legal Lean tree that the Gleam IR cannot build, and the
quantifier "for every `Expr`" ranges over those trees too. The two inference results are *data*, not judgements: `FirstPass` is a
structure holding the flattened node list of the analysed tree, the flattened node list of the
original tree, the binding store and the current level
([`Theorems.lean:1014`](./lean/Theorems.lean)), and `Check` is a structure holding one
function `errorsOf : Expr → List (Expr × Reason)`, standing for "the second inference pass over
the rewritten tree reported these errors" ([`Theorems.lean:1023-1024`](./lean/Theorems.lean)).
Neither is an `axiom` or a `variable`; they are arguments, which is what makes every theorem
here conditional on a base system rather than assuming one.

58 theorems, in the four blocks the file itself is written in
(`awk '/^theorem /{ if (NR<1252) a++; else if (NR<1443) b++; else if (NR<1711) c++; else d++ } END{print a,b,c,d,a+b+c+d}' formal/lean/Theorems.lean` → `16 13 8 21 58`):

| block | lines | theorems | what it establishes |
| --- | --- | --- | --- |
| list and membership lemmas | [`:1113`](./lean/Theorems.lean) | 16 | Lean-only bridges from the boolean `List.any`/`filter_map` style of the mirror to `∈`, plus `unique` idempotence and `List.Nodup`. No Gleam counterpart |
| Group A — the candidate list | [`:1252`](./lean/Theorems.lean) | 13 | thesis 0 (the candidate list is the rule's candidate set; selection is by fit, not by name), thesis 1 (an exact instance hides the blanket one), and the two thesis-2 lemmas that sit in this block: `t2_shadowed` [`:1405`](./lean/Theorems.lean) and `t2_published_name_shadowed` [`:1430`](./lean/Theorems.lean) |
| Group B — what `choose` can return | [`:1443`](./lean/Theorems.lean) | 8 | the rest of thesis 2 (the report shapes: `ambiguous` only when two candidates survive, `missing` only when none does) and thesis 3 (determinism, three parts) |
| Group C — the rewrite, the fuel, the naming index | [`:1711`](./lean/Theorems.lean) | 21 | thesis 5 (hygiene: the rewrite keeps the shape, changes only a holed `var` node, invents no binder, no gensym label, no new reference), thesis 6 (the fuel never binds the pass: `rewrite` and `solve` agree with their fuelled versions once the fuel reaches every node), thesis 7 (the instance name is an index, not a test; a selection carries a replayable `fits`) |

Two numberings are in use in this repository, and mixing them up is the easiest way to misread
a theorem name. The file uses the objective's: thesis **0** selection by fit, **1** exact beats
blanket, **2** coherence, **3** determinism, then **5** hygiene, **6** fuel, **7** naming. The
note [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md) heads its own sections
Progress = 1, Preservation = 2, Determinism = 3, Coherence = 4, Hygiene = 5, Termination = 6,
Naming = 7. They cross over: the note's 4 is the file's 2, and the file never states a thesis 4.
Here is the whole bridge, with the line of each theorem in the file. A theorem can appear in
two rows, because one lemma can serve two properties: `t2_missing_shape` [`:1511`](./lean/Theorems.lean)
is a report-shape theorem (thesis 2) and also the "never silent" half of progress.

| the property | the note calls it | the file calls it | proved by |
| --- | --- | --- | --- |
| the candidate list is the rule's candidate set | Theorem 0, "the mirror is the rules" | thesis 0, observable half only | `candidates_eq` [`:1286`](./lean/Theorems.lean), `t0_allCandidates_names` [`:1324`](./lean/Theorems.lean), `t0_candidate_names` [`:1337`](./lean/Theorems.lean), `t0_allCandidates_origin` [`:1348`](./lean/Theorems.lean), `t0_candidate_origin` [`:1364`](./lean/Theorems.lean), `t0_notAMember_shape` [`:1564`](./lean/Theorems.lean) |
| an exact instance hides the blanket one | (no heading of its own) | thesis 1 | `t1_exact_hides_blanket` [`:1378`](./lean/Theorems.lean), `t1_blanket_only` [`:1395`](./lean/Theorems.lean) |
| the pass never gets stuck | Theorem 1, Progress | thesis 3, lemma half | `solveStep_sizes` [`:1671`](./lean/Theorems.lean), `t3_solveWalk_one_outcome` [`:1685`](./lean/Theorems.lean), `t2_missing_shape` [`:1511`](./lean/Theorems.lean) |
| the rewrite does not break the type | Theorem 2, Preservation | thesis 7, replay half | `t7_selection_uses_fits_not_names` [`:2283`](./lean/Theorems.lean) — the other half is item 2 of "What is not proved": inference on the rewritten tree is not mirrored |
| selection is a function | Theorem 3, Determinism | thesis 3 | `t3_chooseF_deterministic` [`:1701`](./lean/Theorems.lean), `t3_elaborate_deterministic` [`:1706`](./lean/Theorems.lean), `rewrite_pos` [`:1865`](./lean/Theorems.lean), `nodes_length_pos/lambda/apply/let_` [`:1854`](./lean/Theorems.lean)–`:1889` |
| one dictionary per (class, head) in a scope | Theorem 4, Coherence | thesis 2 | `t2_shadowed` [`:1405`](./lean/Theorems.lean), `t2_published_name_shadowed` [`:1430`](./lean/Theorems.lean), `t2_ambiguous_shape` [`:1457`](./lean/Theorems.lean), `t2_missing_shape` [`:1511`](./lean/Theorems.lean), `t2_choose_success_singleton` [`:1618`](./lean/Theorems.lean) |
| nothing is invented, nothing is captured | Theorem 5, Hygiene | thesis 5 | `replaceNode_snd` [`:1818`](./lean/Theorems.lean), `rewrite_shape` [`:1831`](./lean/Theorems.lean), `rewrite_unchanged` [`:1896`](./lean/Theorems.lean), `rewrite_new_labels` [`:1971`](./lean/Theorems.lean), `no_gensym` [`:2030`](./lean/Theorems.lean), `rewrite_no_new_reference` [`:2048`](./lean/Theorems.lean) |
| the fuel never binds the pass | Theorem 6, Termination | thesis 6 | `visitedCount_le` [`:2112`](./lean/Theorems.lean), `visitedCount_eq` [`:2135`](./lean/Theorems.lean), `rewriteF_pos` [`:2171`](./lean/Theorems.lean), `rewrite_needs_no_fuel` [`:2205`](./lean/Theorems.lean), `solveWalkF_eq_solveWalk` [`:2240`](./lean/Theorems.lean), `solve_needs_no_fuel` [`:2260`](./lean/Theorems.lean) |
| the instance name is an index, not a key | Theorem 7, Naming index | thesis 7 | `instance_name_not_injective` [`:2275`](./lean/Theorems.lean), `t7_selection_uses_fits_not_names` [`:2283`](./lean/Theorems.lean) |

Every theorem is stated in words, one row each, in
["The theorems, in words"](../guides/understanding_the_formal_proof.md#the-theorems-in-words).

Nothing in `formal/` postulates anything: the file contains no `sorry`, no `axiom`, no
`variable`, no `native_decide`, no `trust`, and of the 58 printed axiom sets 2 depend on no
axioms at all while 56 list only Lean's own `propext`, `Classical.choice`, `Quot.sound`. See
the gate output below.

## What is not proved

Read this before quoting any theorem as "EYG is proved sound". The full list, with the
file's own words quoted, is
["What this proof does not check"](../guides/understanding_the_formal_proof.md#what-this-proof-does-not-check).

1. **That this file is the Gleam pass.** The correspondence is a cited reading of the Gleam
   source, never a checked fact. The file says so itself, in its own header: *"## Faithfulness
   obligations (NOT machine-checked)"* at [`Theorems.lean:10`](./lean/Theorems.lean), eleven
   numbered obligations ending at `:52`. A `Mirrors` citation is an obligation on the reader
   who changes either side, not a proof.
2. **The base language.** The inference pass (`inference/levels_j/contextual.gleam`) is not
   mirrored. Its results arrive as the data `FirstPass` and `Check` arguments
   (obligation 9), so every theorem here is conditional on a base system that has no progress
   or preservation proof anywhere in this repository.
3. **The surface language.** No theorem connects source text to IR. `spec/ir_suite.json` pins
   IR encoding, decoding and hashing, and `packages/gleam_parser` tests pin parser output:
   both are checked, not proved. There is no bridge theorem from a source string to an `Expr`,
   and that is a decision about scope, not an accident — see
   ["Surface language versus IR"](../guides/understanding_the_formal_proof.md#surface-language-versus-ir-what-each-ones-proof-would-need)
   for what such a proof would need.
4. **The class-table sugar.** The mirror starts from an already-expanded `Class`, so the
   `fields`/`tail` JSON form ([`cli/internal/class_table.gleam`](../packages/gleam_cli/src/eyg/cli/internal/class_table.gleam))
   sits before the proved layer.
5. **Termination of the base unifier.** Inherited from the Gleam code, not proved
   (obligation 3). What *is* proved is monotonicity in the fuel and that the fuelled and
   unfuelled walks agree.
6. **The `↔` bridges of thesis 0** (`candidates_already_unique`, `choose_iff_select`,
   `elab_iff`) — only the observable half is proved.
7. **Cross-module coherence, class laws, canonicity, idempotence, compositionality**, and
   elaborator completeness. Class laws are outside the system by design: the row constrains
   shape and types, never equations ([`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md)).

## Reading order

1. [`Theorems.lean:10-52`](./lean/Theorems.lean) — the eleven faithfulness obligations. Read
   these first; they are the boundary of everything after them.
2. [`Theorems.lean:54-82`](./lean/Theorems.lean) — what the file claims about itself, and the
   two greps and the axiom audit that keep that claim honest.
3. [`:84`](./lean/Theorems.lean)–`:1112` — the mirror, one definition per Gleam function, in
   the order the file groups them: string/list helpers `:84`, types/rows/binding store `:147`,
   `binding.gleam` `:202`, `canonical.gleam` `:305`, `ir/tree.gleam` `:338`,
   `type_/binding/error.gleam` `:361`, `type_/binding/unify.gleam` `:375`,
   `class_/elaborate.gleam` `:613`, the tree `nodes`/`rewrite` `:924`, the pass `holes`/`solve`/
   `elaborate` `:997`.
4. [`:1113`](./lean/Theorems.lean) — the 16 list lemmas the theses lean on.
5. [`:1252`](./lean/Theorems.lean) — Group A, theses 0 and 1 plus the two thesis-2 name
   lemmas `t2_shadowed` and `t2_published_name_shadowed`.
6. [`:1443`](./lean/Theorems.lean) — Group B, thesis 2's report shapes and thesis 3.
7. [`:1711`](./lean/Theorems.lean) — Group C, theses 5, 6 and 7.
8. [`:2305`](./lean/Theorems.lean) — the audit block: one `#print axioms` line per theorem, in
   the order the file states them.

Read it against
["The theorems, in words"](../guides/understanding_the_formal_proof.md#the-theorems-in-words)
and the worked example in the guide, which is the same pass run for real at this revision.

## Re-running the gate

```sh
export ELAN_HOME=$HOME/.local/share/elan
sh formal/lean/check.sh
```

`ELAN_HOME` must be **exported**. The elan proxy binaries take their toolchain root from the
environment; with `ELAN_HOME` set only as a shell variable they fall back to `~/.elan` and
download a second copy of the toolchain, and the gate fails on its own `~/.elan` check. The
script installs nothing and writes only `.lake/` build output under `formal/lean/`.

Measured on this host at this revision (exit 0; two warm runs timed 5.8 s and 6.9 s of `real`
time with a populated `LEAN_CACHE_DIR`, 150–240 s after that cache is cleared; 0 bytes on
stderr):

```text
lean --version                             Lean (version 4.36.0, x86_64-unknown-linux-gnu, commit 611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9, Release)
lake --version                             Lake version 5.0.0-src+611c117 (Lean version 4.36.0)
glibc (ldd --version)                      ldd (GNU libc) 2.44
toolchain path                             /home/chexxor/.local/lib/lean4/lean-4.36.0-linux
ELAN_HOME (exported)                       /home/chexxor/.local/share/elan
elan toolchain list                        leanprover/lean4:v4.36.0 v4.36.0
~/.elan                                    absent (no elan download)
grep -c '^theorem ' Theorems.lean          58
grep -c '^#print axioms' Theorems.lean     58
wc -l < Theorems.lean                      2366
grep -c 'Mirrors ' Theorems.lean           70
forbidden patterns (sorry axiom variable native_decide trust) 0
TODO comment lines                         0
lake build exit                            0
lean Theorems.lean exit                    0
lean stderr bytes                          0
#print axioms lines printed                58
  printing no axioms at all                2
  listing Lean's built-in axioms only      56
  naming the unproved-goal marker sorryAx  0
  naming any other axiom                   0
OK formal/lean: 58 theorems, 58 #print axioms lines, 70 citation lines, 0 sorry/axiom/variable/native_decide/trust, 0 sorryAx
```

The toolchain is not on `PATH` on this host: it lives at `~/.local/lib/lean4/lean-4.36.0-linux`
with elan links under `~/.local/share/elan`. How it got there, and why Lean was chosen over
Rocq, Agda and Isabelle, is in
[`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md).

## If you change something here

- Every definition carries a `Mirrors <file>#<fn>` comment naming the **blob sha** it was read
  from. Re-derive a sha with `git rev-parse HEAD:<path>`, e.g.
  `git rev-parse HEAD:packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` →
  `a33ffc62fd6e04d0492053e934cc389136e38d1e`, which is the sha cited at
  [`Theorems.lean:613`](./lean/Theorems.lean). If a Gleam file changes, either the mirror
  changes with it or its citation changes: the citation is the claim, and it is the part a
  reader can check.
- A new theorem changes the counts the file states about itself at
  [`Theorems.lean:54-82`](./lean/Theorems.lean), the counts quoted in this README and in
  [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md), and the
  `formal.lean-proof` claim in [`docs/world/`](../docs/world/). Change them in the same commit
  as the theorem, then re-run the gate.
- Do not add `sorry`, `axiom`, `variable`, `native_decide` or `trust`. The gate greps for them.
- The metatheory the file is a mirror *of* is in
  [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md); the
  implementation is [`class_/elaborate.gleam`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam).
  The three must not drift.
