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
| [`lean/Theorems.lean`](./lean/Theorems.lean) | the whole development: 3711 lines, 126 theorems, one `#print axioms` line per theorem, 89 `Mirrors <file>#<fn>` citations — one per *mirrored Gleam function*, not one per Lean declaration (109 `def`s, 7 `abbrev`s, 23 `inductive`s, 9 `structure`s and 126 `theorem`s); the guide gives the census — and 6 `Rules notes/metatheory-class-dictionaries.md:NNN (RuleName)` citation lines, one per judgement relation (`Index`'s line names two rules, `(Index)` and `(Specificity)`, so the six lines carry seven rule citations) |
| [`lean/check.sh`](./lean/check.sh) | the gate. Re-runs the counts, the discipline patterns, `lake build`, `lean` and the axiom audit; fails loudly with the line that disagreed |
| [`lean/check_audit.sh`](./lean/check_audit.sh) | the audit-trail gate: the transcripts, the digest that indexes them, the packet coverage and the findings register must all still agree; called by `check.sh` |
| [`lean/audit/`](./lean/audit/) | the audit trail itself: the 20 packet transcripts, the two prompts, the calibration transcripts and planted diff, and `digest.tsv` |
| [`lean/lakefile.lean`](./lean/lakefile.lean), [`lean/lean-toolchain`](./lean/lean-toolchain), [`lean/lake-manifest.json`](./lean/lake-manifest.json) | the build. `leanprover/lean4:v4.36.0`, no dependencies (no mathlib) |
| [`PURPOSE`](./PURPOSE) | the one-line statement of what the directory is for |

## What is proved

Everything proved here is proved **at the IR layer**, about a Lean function that mirrors the
Gleam pass. The pass is `elaborate : Expr → List Class → FirstPass → Check → Refs → List
External → Nat → Sum (Expr × List Selection) (List Failure)`
([`Theorems.lean:1136`](./lean/Theorems.lean)); the bare `Nat` before the arrow is the fuel the
mirror adds to make the recursion checkable (thesis 6 proves it is harmless for the walk, and
never bounds the unifier). `Expr` mirrors `ir/tree.gleam#Expression`
with one catch-all `other : Nat -> Expr` constructor standing for the node kinds the pass does
not inspect (obligation 8). That is not a one-to-one map: the sixteen un-inspected kinds are an
uninterpreted integer, so `other 999` is a legal Lean tree that the Gleam IR cannot build, and the
quantifier "for every `Expr`" ranges over those trees too. The two inference results are *data*, not judgements: `FirstPass` is a
structure holding the flattened node list of the analysed tree, the flattened node list of the
original tree, the binding store and the current level
([`Theorems.lean:1052`](./lean/Theorems.lean)), and `Check` is a structure holding one
function `errorsOf : Expr → List (Expr × Reason)`, standing for "the second inference pass over
the rewritten tree reported these errors" ([`Theorems.lean:1061-1062`](./lean/Theorems.lean)).
Neither is an `axiom` or a `variable`; they are arguments, which is what makes every theorem
here conditional on a base system rather than assuming one.

126 theorems, in the blocks the file itself is written in
(the boundaries are the `/-! ###` section headers of the file, so this awk is a re-derivation, not
a remembered count:
`awk '/^theorem /{ if (NR<1156) a++; else if (NR<1295) b++; else if (NR<1485) c++; else if (NR<1598) d++; else if (NR<1820) e++; else if (NR<1881) f++; else if (NR<1942) g++; else if (NR<2044) h++; else if (NR<2312) i++; else if (NR<2990) j++; else if (NR<3048) k++; else if (NR<3554) l++; else m++ } END{print a+0,b+0,c+0,d+0,e+0,f+0,g+0,h+0,i+0,j+0,k+0,l+0,m+0,a+b+c+d+e+f+g+h+i+j+k+l+m}' formal/lean/Theorems.lean` → `0 16 13 0 11 4 8 4 8 24 4 31 3 126`):

| block | lines | theorems | what it establishes |
| --- | --- | --- | --- |
| list and membership lemmas | [`:1156`](./lean/Theorems.lean) | 16 | Lean-only bridges from the boolean `List.any`/`filter_map` style of the mirror to `∈`, plus `unique` idempotence and `List.Nodup`. No Gleam counterpart |
| Group A — the candidate list | [`:1295`](./lean/Theorems.lean) | 13 | thesis 0 (the candidate list is the rule's candidate set; selection is by fit, not by name), thesis 1 (an exact instance hides the blanket one), and the two thesis-2 lemmas that sit in this block: `t2_shadowed [`1443`](./lean/Theorems.lean) and `t2_published_name_shadowed [`1468`](./lean/Theorems.lean) |
| The judgement layer | [`:1485`](./lean/Theorems.lean) | 0 | six `inductive … -> Prop` sequent relations — `WellFormed `:1509`, `Pin `:1520`, `Index `:1533`, `Fits `:1552`, `Select `:1564`, `Elab `:1580` — a constructor for every rule in the metatheory note, two for `(Index)` (`exact` and `blanket`) |
| The bridges | [`:1598`](./lean/Theorems.lean) | 11 | each relation agrees with the function that computes it: `wellFormed_iff `:1604`, `pin_iff `:1626`, `fits_iff `:1639`, `index_iff_candidates `:1666`, `candidates_already_unique `:1686`, `choose_iff_select `:1698`, `elab_iff `:1789`, plus the helpers those proofs call (`nodup_allCandidates `:1657`, `nodup_filter `:1663`, `recheck_inl_inv `:1762`, `elab_rule_forward `:1776`). Six are `↔`, one per relation, and none of those six is proved by
     `rfl`; `candidates_already_unique `:1686` is an equality between two function calls, proved by
     `rw [candidates_eq]` and a duplicate-free argument rather than by `rfl`, and its job is to stop
     `unique` hiding a second match |
| Progress and preservation as judgements | [`:1820`](./lean/Theorems.lean) | 4 | the halves the mirror can reach: `finish_ne_nil `:1822`, `elaborate_ne_nil `:1827`, `elab_progress `:1853`, `elab_preservation_check `:1870` |
| Non-vacuity witnesses | [`:1881`](./lean/Theorems.lean) | 8 | a literal input for which each relation provably fails (and one for which it holds) |
| The guide's two programs | [`:1942`](./lean/Theorems.lean) | 4 | Example 1 and the published-instance run from `guides/class_dictionaries.md`, as `Expr` literals, machine-checked |
| Group B — what `choose` can return | [`:2044`](./lean/Theorems.lean) | 8 | the rest of thesis 2 (the report shapes: `ambiguous` only when two candidates survive, `missing` only when none does) and thesis 3 (determinism, three parts) |
| Group C — the rewrite, the IR tree, the fuel, the naming index | [`:2312`](./lean/Theorems.lean) | 24 | thesis 5 (hygiene: the rewrite keeps the shape, changes only a holed `var` node — `replaceNode_written [`2431`](./lean/Theorems.lean) — and invents no binder, no gensym label, no new reference), the IR tree's own invariants (`nodes_eq_children [`2523`](./lean/Theorems.lean), `rewrite_nodes_length [`2478`](./lean/Theorems.lean)), thesis 6 (the fuel never binds the pass: `rewrite` and `solve` agree with their fuelled versions once the fuel reaches every node), thesis 7 (the instance name is an index, not a test; a selection carries a replayable `fits`) |
| Idempotence | [`:2990`](./lean/Theorems.lean) | 4 | `rewrite` with no picks is the identity, and elaborating an already-elaborated program returns it unchanged with no selections — given the re-check report, which is data (obligation 9) |
| The report side of inference | [`:3048`](./lean/Theorems.lean) | 31 | the context and analysis records, the reason resolver, the report builder, the expected-type check and the reference loop of `inference/levels_j/contextual.gleam`, plus progress and preservation over derivations for that half - `do_infer` is still the gap obligation 9 names |
| What the obligations leave to a theorem | [`:3554`](./lean/Theorems.lean) | 3 | the halves of three header obligations that could be said inside the mirror instead of in prose: `dictInsert_replaces [`3567`](./lean/Theorems.lean), `nodes_other_is_a_leaf [`3576`](./lean/Theorems.lean), `rewrite_other_unchanged [`3578`](./lean/Theorems.lean) |

Two numberings are in use in this repository, and mixing them up is the easiest way to misread
a theorem name. The file uses the objective's: thesis **0** selection by fit, **1** exact beats
blanket, **2** coherence, **3** determinism, then **5** hygiene, **6** fuel, **7** naming. The
note [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md) heads its own sections
Progress = 1, Preservation = 2, Determinism = 3, Coherence = 4, Hygiene = 5, Termination = 6,
Naming = 7. They cross over: the note's 4 is the file's 2, and the file never states a thesis 4.
Here is the whole bridge, with the line of each theorem in the file. A theorem can appear in
two rows, because one lemma can serve two properties: `t2_missing_shape [`2107`](./lean/Theorems.lean)
is a report-shape theorem (thesis 2) and also the "never silent" half of progress.

| the property | the note calls it | the file calls it | proved by |
| --- | --- | --- | --- |
| the candidate list is the rule's candidate set | Theorem 0, "the mirror is the rules" | thesis 0, observable half only | `candidates_eq [`1324`](./lean/Theorems.lean), `t0_allCandidates_names [`1362`](./lean/Theorems.lean), `t0_candidate_names [`1375`](./lean/Theorems.lean), `t0_allCandidates_origin [`1386`](./lean/Theorems.lean), `t0_candidate_origin [`1402`](./lean/Theorems.lean), `t0_notAMember_shape [`2160`](./lean/Theorems.lean) |
| an exact instance hides the blanket one | (no heading of its own) | thesis 1 | `t1_exact_hides_blanket [`1416`](./lean/Theorems.lean), `t1_blanket_only [`1433`](./lean/Theorems.lean) |
| the pass never gets stuck — where "stuck" means the mirror-only `Failure.stuck`, a report that the fuel ran out, not a program that stops making progress; see the guide's `Failure` row | Theorem 1, Progress | thesis 3, lemma half | `solveStep_sizes [`2267`](./lean/Theorems.lean), `t3_solveWalk_one_outcome [`2281`](./lean/Theorems.lean), `t2_missing_shape [`2107`](./lean/Theorems.lean) |
| the rewrite does not break the type | Theorem 2, Preservation | thesis 7, replay half | `t7_selection_uses_fits_not_names [`2963`](./lean/Theorems.lean) — the other half is item 2 of "What is not proved": inference on the rewritten tree is not mirrored |
| selection is a function | Theorem 3, Determinism | thesis 3 | `t3_chooseF_deterministic [`2297`](./lean/Theorems.lean), `t3_elaborate_deterministic [`2302`](./lean/Theorems.lean), `rewrite_pos [`2545`](./lean/Theorems.lean), `nodes_length_pos [`2534`](./lean/Theorems.lean), `nodes_length_lambda [`2560`](./lean/Theorems.lean), `nodes_length_apply [`2564`](./lean/Theorems.lean), `nodes_length_let_ [`2569`](./lean/Theorems.lean) |
| one dictionary per (class, head) in a scope | Theorem 4, Coherence | thesis 2 | `t2_shadowed [`1443`](./lean/Theorems.lean), `t2_published_name_shadowed [`1468`](./lean/Theorems.lean), `t2_ambiguous_shape [`2053`](./lean/Theorems.lean), `t2_missing_shape [`2107`](./lean/Theorems.lean), `t2_choose_success_singleton [`2214`](./lean/Theorems.lean) |
| nothing is invented, nothing is captured | Theorem 5, Hygiene | thesis 5 | `replaceNode_snd [`2414`](./lean/Theorems.lean), `rewrite_shape [`2454`](./lean/Theorems.lean), `rewrite_unchanged [`2576`](./lean/Theorems.lean), `rewrite_new_labels [`2651`](./lean/Theorems.lean), `no_gensym [`2710`](./lean/Theorems.lean), `rewrite_no_new_reference [`2728`](./lean/Theorems.lean) |
| the fuel never binds the pass | Theorem 6, Termination | thesis 6 | `visitedCount_le [`2792`](./lean/Theorems.lean), `visitedCount_eq [`2815`](./lean/Theorems.lean), `rewriteF_pos [`2851`](./lean/Theorems.lean), `rewrite_needs_no_fuel [`2885`](./lean/Theorems.lean), `solveWalkF_eq_solveWalk [`2920`](./lean/Theorems.lean), `solve_needs_no_fuel [`2940`](./lean/Theorems.lean) |
| the instance name is an index, not a key | Theorem 7, Naming index | thesis 7 | `instance_name_not_injective [`2955`](./lean/Theorems.lean), `t7_selection_uses_fits_not_names [`2963`](./lean/Theorems.lean) |

Every theorem is stated in words, one row each, in
["The theorems, in words"](../guides/understanding_the_formal_proof.md#the-theorems-in-words).

Nothing in `formal/` postulates anything: the file contains no `sorry`, no `axiom`, no
`variable`, no `native_decide`, no `trust`, and of the 88 printed axiom sets 2 depend on no
axioms at all while the other 86 name one, two or three of Lean's own three axioms: 47 name all
of `propext`, `Classical.choice` and `Quot.sound`, 23 name two, 16 name exactly one. See
the gate output below.

## What is not proved

Read this before quoting any theorem as "EYG is proved sound". The full list, with the
file's own words quoted, is
["What this proof does not check"](../guides/understanding_the_formal_proof.md#what-this-proof-does-not-check).

1. **That this file is the Gleam pass.** The correspondence is a cited reading of the Gleam
   source, never a checked fact. The file says so itself, in its own header: *"## Faithfulness
   obligations (NOT machine-checked)"* at [`Theorems.lean:10`](./lean/Theorems.lean), eleven
   numbered obligations ending at `:52`. A `Mirrors` citation is an obligation on the reader
   who changes either side, not a proof. What the gate *can* check is that a citation is about
   the code that is here: each mirrored file's `blob <sha>` must equal `git hash-object` of that
   file, and a wrong or stale sha fails the run. That removes "the citation describes a version
   nobody has" from the list; it does not remove "the reading is correct". What also exists is a
   differential corpus (item 10): the real pass and the mirror run over the same 17 fixtures and
   their answers are compared. Agreement is evidence for the reading; it is not the reading
   becoming a theorem.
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
6. **That the judgement relations hold for every well-typed input.** The relations and their
   bridges are proved — `candidates_already_unique [`1686`](./lean/Theorems.lean),
   `choose_iff_select [`1698`](./lean/Theorems.lean), `elab_iff [`1789`](./lean/Theorems.lean).
   What is *not* proved is the note's `Fits`-then-`Var` argument that a well-typed hole always
   gets a dictionary: that needs the base inference pass, which is not mirrored (obligation 9).
   Labelled **missing layer**, not "tried and failed".
7. **The relations mirror the note, not the code.** A `Rules …:NNN (RuleName)` citation points at
   `notes/metatheory-class-dictionaries.md`, a document in this repository. The gate checks that
   the cited line still carries that rule. It does not, and cannot, check that the Gleam function
   implements the rule.
8. **Cross-module coherence, class laws, canonicity, idempotence, compositionality**, and
   elaborator completeness. Class laws are outside the system by design: the row constrains
   shape and types, never equations ([`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md)).
9. **That the mirror covers a whole package.** The gate prints the boundary so that this cannot be
   guessed at. Measured 2026-11-26 on `modula`: `packages/gleam_ir` is 6 files / 1126 lines and the
   file mirrors **1** of them (`tree.gleam`) — the JSON encoding (`dag_json.gleam` 228 lines), the
   content-addressed container (`car.gleam` 162) and the identifier itself (`cid.gleam` 23) are not
   mirrored, and obligation 2 is what abstracts a `Cid` into a `Nat`; `packages/gleam_parser` is 6
   files / 1674 lines and the file mirrors **0** of them (item 3); `packages/gleam_analysis` is 8
   files / 2641 lines and the file mirrors **5**. In type terms: `ir/tree.gleam#Expression` has 21
   constructors and Lean's `Expr` has 6, one of them the `other` catch-all (obligation 8);
   `type_/binding/error.gleam#Reason` has 15 constructors and Lean's `Reason` has 6 (obligation 1);
   `class_/elaborate.gleam#Failure` has 8 and Lean's `Failure` has 9, the extra one being
   mirror-only `stuck` (obligation 3). Read those as *what the theorems do not speak about*, not as
   a defect to fix quietly.
10. **That the mirror is the pass, tested rather than asserted.** `formal/lean/corpus/` holds 17
   fixtures and 23 unifier probes; `lean/Driver.lean` runs the mirror over them and
   [`../packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam)
   runs the real pass over the same cases. `sh formal/lean/check_corpus.sh` compares the two tables.
   It is a gate of its own — it needs both toolchains, so `check.sh` does not call it — but
   `check.sh:208` counts the theorems in `Driver.lean` (0) and scans it for the same forbidden
   patterns, so the driver cannot become a second proof file. Measured 2026-12-02:

   ```text
   report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
   idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing
   OK corpus: 17 cases, 17 agree, 0 differ
   unifier functions pinned by the probes: unify.gleam#do_occurs_and_levels,unify.gleam#do_unify,unify.gleam#rewrite_effect,unify.gleam#rewrite_row,unify.gleam#unify_with_bindings
   unifier arms exercised by the probes: bind-an-unbound-variable,bind-two-unbound-variables,effect-rewrite-aligns-the-two-tails,effect-rewrite-extends-an-unbound-row-tail,effect-rewrite-same-tail-re-resolves-the-report,effect-rewrite-skips-earlier-effects,identical-variable,occurs-check-clamps-a-younger-level,occurs-check-follows-a-bound-variable,occurs-check-reports-a-recursive-type,report-a-mismatch-of-two-leaves,row-rewrite-aligns-the-two-tails,row-rewrite-extends-an-unbound-row-tail,row-rewrite-follows-an-already-bound-variable,row-rewrite-is-order-sensitive,row-rewrite-reports-a-missing-field,row-rewrite-same-tail-guard,row-rewrite-skips-earlier-fields,unify-a-function-componentwise,unify-a-list-element,unify-a-promise-and-never,unify-two-union-rows-in-order,unwrap-a-bound-variable-on-both-sides
   OK unifier: 23 probes, 23 agree, 0 differ
   ```

   Every fixture names the `class_/elaborate_test.gleam` test its program came from, and every report
   kind the pass can reach appears at least once — `Malformed` excluded, because `contextual`'s
   `strict_zip` invariant makes it unreachable and the harness says so instead of faking an input.
   The 23 unifier probes exist because the 17 corpus cases reach `unify` only as a black box: a wrong
   arm inside the unifier can be masked by the rest of the pass, so each probe hands the shipped
   `unify.gleam#unify_with_bindings` and the mirror's `unifyWithBindingsF` the same pair of types and
   the same binding store, and the gate compares the printed lines. The probes must cover all five
   mirrored unifier functions and at least 15 distinct arms (`check_corpus.sh:293` and
   `check_corpus.sh:296`). What the corpus cannot show is the identity itself: two implementations
   agreeing on 17 inputs and 23 probes is two implementations agreeing on 17 inputs and 23 probes.
   The eleven obligations above still stand, and the format and the regeneration procedure are in
   [`lean/corpus/README.md`](./lean/corpus/README.md).
11. **That every audit finding is answered.** The mirror-seam audit read all 70 `Mirrors` citations
   in two passes and wrote its findings into
   [`../notes/mirror-seam-audit.md`](../notes/mirror-seam-audit.md), one line per finding with a
   disposition. `check.sh:177` counts those lines and fails while any finding is still `open`, and
   re-derives the register's summary line from the lines themselves. Measured 2026-11-27:
   `audit findings (open / dispositioned)  0 / 9`. The audit was calibrated before it was trusted:
   two mutations were planted in a `git archive` scratch copy and both audit roles had to report
   both, and `check.sh:198` fails if the transcripts of that seeded run, or the diff of what was
   planted, are missing or name only one of the two mutations.
12. **That the audit trail is in the repository.** The register and the calibration were only
   checkable as long as the session that produced them was around. The runs themselves are now
   tracked: 20 packet transcripts, the two prompts, the calibration transcripts and the planted
   diff, under [`lean/audit/`](./lean/audit/), indexed by `lean/audit/digest.tsv`. `check.sh`
   calls [`lean/check_audit.sh`](./lean/check_audit.sh), which fails if a transcript's sha is not
   the one the digest records, if the packets do not cover every `Mirrors` citation of the live
   file (the count is read from the file, so adding a citation to the mirror makes an audit that
   did not reach it fail), if a finding in the register is not in a transcript with the same kind
   and severity, or if a transcript reports a finding the register never listed. Measured 2026-12-01:

   ```text
   OK audit: 26 packet transcripts, 61622 bytes, coverage 1-89 by both roles, 9 findings traced to a transcript, 0 untraced, 0 orphans
   ```
13. **That each obligation is discharged by something, not by prose.** The eleven header
   obligations at [`Theorems.lean:10-64`](./lean/Theorems.lean) each end with
   `[discharged: kind name]`, and [`lean/check_obligations.sh`](./lean/check_obligations.sh)
   re-checks every one of them against the mirror and the Gleam sources as they sit on disk:
   `type` means the mirror's own types leave no room for the misreading, `theorem` means a named
   theorem in the file now carries the half that was prose, `gate` means only a structural count
   over the Gleam source can do it. `check.sh:120` runs the script and reports the count, and
   `check_obligations.sh:301` is the line that prints the summary; a tag with no check, or a check
   whose subject has moved, exits 1. Measured 2026-12-02:

   ```text
   OK obligations: 11 header obligations, 11 discharged, 4 by a tighter mirror type, 4 by a named theorem, 3 by a structural gate
   ```

## Reading order

1. [`Theorems.lean:10-64`](./lean/Theorems.lean) — the eleven faithfulness obligations. Read
   these first; they are the boundary of everything after them.
2. [`Theorems.lean:66-91`](./lean/Theorems.lean) — the judgement floor: what the relations prove
   and the halves they do not, with each gap labelled (missing layer / never attempted / settled
   by design).
3. [`Theorems.lean:80-108`](./lean/Theorems.lean) — what the file claims about itself, and the
   two greps and the axiom audit that keep that claim honest.
4. [`:110`](./lean/Theorems.lean)–`:1138` — the mirror, one definition per Gleam function, in
   the order the file groups them: string/list helpers `:110`, types/rows/binding store `:173`,
   `binding.gleam` `:228`, `canonical.gleam` `:331`, `ir/tree.gleam` `:364`,
   `type_/binding/error.gleam` `:387`, `type_/binding/unify.gleam` `:401`,
   `class_/elaborate.gleam` `:639`, the tree header `nodes`/`rewrite at 1000, the pass header
   `holes`/`solve`/`elaborate at 1136 (its `elaborate` mirror is the `def` at :1124, cited above).
5. [`:1139`](./lean/Theorems.lean) — the 16 list lemmas the theses lean on.
6. [`:1278`](./lean/Theorems.lean) — Group A, theses 0 and 1 plus the two thesis-2 name
   lemmas `t2_shadowed` and `t2_published_name_shadowed`.
7. [`:1468`](./lean/Theorems.lean) — the six judgement relations.
8. [`:1581`](./lean/Theorems.lean) — the bridges: six `↔`, one per relation, one equality and four helper lemmas.
9. [`:1803`](./lean/Theorems.lean) — progress and preservation stated over `Elab`.
10. [`:1864`](./lean/Theorems.lean) — the witnesses that the relations are not vacuous.
11. [`:1925`](./lean/Theorems.lean) — the guide's two programs as `Expr` literals.
12. [`:2027`](./lean/Theorems.lean) — Group B, thesis 2's report shapes and thesis 3.
13. [`:2295`](./lean/Theorems.lean) — Group C, theses 5, 6 and 7.
14. [`:2973`](./lean/Theorems.lean) — idempotence: elaborating an already-elaborated tree is
   elaborating it once (`rewrite_no_picks`, `solve_no_holes`, `rewrite_double`, `elaborate_idempotent`).
15. [`:3030`](./lean/Theorems.lean) — the audit block: one `#print axioms` line per theorem, in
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

The same three gates run on every push and pull request in
[`.github/workflows/test.yml`](../.github/workflows/test.yml) as the `test-formal` job. CI does not
have this host's extracted toolchain: it installs elan from the elan release tarball and lets elan
put the pinned toolchain in `~/.elan`, so the job exports `ELAN_HOME` accordingly. That is why the
toolchain block in `check.sh` asserts the host layout only when `ELAN_HOME` is the host root, and
asserts everywhere what actually matters for a proof: that `lean --version` reports the version
`formal/lean/lean-toolchain` pins. Measured 2026-12-01 by running the job's commands with a fresh
elan root (`ELAN_HOME=/tmp/ci-lean-test/elan`) on this machine:

Measured 2026-12-01 on `modula`, on this host at this revision (exit 0; two warm runs timed 5.8 s and 6.9 s of `real`
time with a populated `LEAN_CACHE_DIR`, 150–240 s after that cache is cleared; 0 bytes on
stderr):

```text
toolchain path                             /home/chexxor/.local/lib/lean4/lean-4.36.0-linux
~/.elan                                    absent (no elan download)
ELAN_HOME toolchains                       leanprover--lean4---v4.36.0 v4.36.0
lean-toolchain pin                         leanprover/lean4:v4.36.0
lean --version                             Lean (version 4.36.0, x86_64-unknown-linux-gnu, commit 611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9, Release)
lake --version                             Lake version 5.0.0-src+611c117 (Lean version 4.36.0)
glibc (ldd --version)                      ldd (GNU libc) 2.44
ELAN_HOME (exported)                       /home/chexxor/.local/share/elan
elan toolchain list                        leanprover/lean4:v4.36.0 v4.36.0
grep -c '^theorem ' Theorems.lean          126
grep -c '^#print axioms' Theorems.lean     126
wc -l < Theorems.lean                      3711
grep -c 'Mirrors ' Theorems.lean           89
audit block aligned with theorem order (misaligned lines) 0
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding.gleam 98d9737600511314a069eda363a46943b431ea95
  blob sha current: packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam 1b9545d1cd4a42711c610c3006972cb277646635
  blob sha current: packages/gleam_ir/src/eyg/ir/tree.gleam 1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam e586c5e7a6d278bd79c15dd4af7d063f8655d36d
  blob sha current: packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam 3c7ad97b8a98471e4c0af23e80fb9b15f34dc813
  blob sha current: packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam a33ffc62fd6e04d0492053e934cc389136e38d1e
  blob sha current: packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam f7e02780c8e0873686af20acfce0a7fcdab5fb70
mirrored Gleam files, each blob sha equal to git hash-object 7
distinct blob shas cited in the file       7
ir/tree.gleam#Expression constructors, live 21
  Lean Expr constructors standing for them 6 (one is the other catch-all: obligation 8)
ir/tree.gleam#Reference constructors, live vs Lean Ref 5 vs 5 (Cid stands as Nat: obligation 2)
type_/binding/error.gleam#Reason constructors, live vs Lean Reason 16 vs 6 (obligation 1)
class_/elaborate.gleam#Failure constructors, live vs Lean Failure 8 vs 9 (stuck is mirror-only: obligation 3)
packages/gleam_ir (files, lines)           6 1126
  of those, mirrored by this file          1
packages/gleam_parser (files, lines)       7 1674
  of those, mirrored by this file          0 (no surface-syntax theorem: the gap claim docs/world/proposed/surface-ir-bridge.md)
packages/gleam_analysis (files, lines)     9 3018
  of those, mirrored by this file          6
inference/levels_j/contextual.gleam, report side mirrored, do_infer not (obligation 9) 14 of 56 definitions cited here, 889 lines
unifier probes in corpus/unify/            23
  distinct unify.gleam functions pinned by a probe 5 of 6 unify definitions cited in the mirror
  distinct unifier arms exercised          23
obligation 1 Reason: every mirrored case is a live error.gleam#Reason constructor 6 of 16
obligation 2 Cid: Ref mirrors all live Reference constructors; content is Nat; no Cid type 5 / 5
obligation 3 fuel: unify-side definitions bounded, outOfFuel arms, no-fuel theorems proved 5 / 3 / 2 (unifier bound proved: 0)
obligation 4 store: dictInsert is filter-then-append, dictSize is length, replacement is a theorem 1 (dictInsert_replaces)
obligation 5 polarity: Mono and Poly are Ty; success is Sum.inl, never Sum.inr (); bridge theorems 12
obligation 6 divergence: panic branches named, diverging mirrored functions described 3 panics, 4 of 4 defaults written out
obligation 7 Ints: no Int in the mirror; the only order applied to a level is int.min 0 Int, 3 int.min mirrored by min
obligation 8 Expr: named constructors plus one inert catch-all 6 - 1 named, 1 other, 21 live
obligation 9 inference: report side mirrored, do_infer not, progress/preservation over derivations 14 of 56 definitions, 2 theorems
obligation 10 shadowing: the mirror reads the binding's level; probes that separate the two readings 6
obligation 11 the flatten walk is a checked condition, not an assertion 2 theorems
OK obligations: 11 header obligations, 11 discharged, 4 by a tighter mirror type, 4 by a named theorem, 3 by a structural gate
faithfulness obligations in the header, all discharged 11
grep -c 'Rules notes/metatheory-class-dictionaries.md:' Theorems.lean 6
rule citation line numbers re-derived against the live note 88,104,120,124,129,153,160,171,187
rules named by a citation (WellFormed Pin Index Specificity Select Fits Elab) 7
relations with a rule citation (one citation line each; Index's two constructors share one) 6
forbidden patterns (sorry axiom variable native_decide trust) 0
TODO comment lines                         0
digest rows / shas that match              28 / 28
audit packets / transcript bytes           26 / 61622
citation coverage (both roles)             1-89, no gap, no overlap
findings in the register / traced to a transcript 9 / 9
findings in a transcript not in the register 0
OK audit: 26 packet transcripts, 61622 bytes, coverage 1-89 by both roles, 9 findings traced to a transcript, 0 untraced, 0 orphans
lake build exit                            0
lean Theorems.lean exit                    0
lean stderr bytes                          0
#print axioms lines printed                126
  printing no axioms at all                4
  listing Lean's built-in axioms only      122
  naming the unproved-goal marker sorryAx  0
  naming any other axiom                   0
OK formal/lean: 126 theorems, 126 #print axioms lines, 89 citation lines, 0 sorry/axiom/variable/native_decide/trust, 0 sorryAx
```

Reading that block: the six `blob sha current` lines are the gate resolving each
`### \`path\` (blob <sha>)` header in the Lean file to a tracked source file and comparing the sha
with `git hash-object` of the file as it is on disk — so an uncommitted edit to a mirrored Gleam
file fails the gate too, which is the point. The census lines after them are re-derived from the
live Gleam sources on every run, not remembered; a reader who wants the boundary should read the
printed numbers rather than the prose in item 9 above. Reproduced 2026-11-26: adding a constructor
to `Expression(m)` makes the count print 22, and editing one character of a cited sha prints
`FAIL cited blob a33ffc62fd6e04d0492053e934cc389136e38d1f is not the current hash of
packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam (it is
a33ffc62fd6e04d0492053e934cc389136e38d1e): the mirror describes a stale reading of the Gleam code`
and exits 1. Both probes were made and undone; the tree is clean.

The rule-citation list is the set of note lines cited *anywhere* in the
file, not the set of `Rules` lines. Seven are rule lines (`(WellFormed)` 88, `(Pin)` 104,
`(Index)` 120, `(Specificity)` 124, `(Select)` 129, `(Fits)` 153, `(Elab)` 160) and two are
the note's own `Progress` (171) and `Preservation` (187) headings, which the progress and
preservation comments cite; the gate checks each one still carries that rule or heading in
the live note. `rules` counts 6 because that is how many *lines* start a rule citation -
one per relation - and `Index`'s line names two rules; the next line checks the seven
*rule names* are all named somewhere, which is how `(Specificity)`, a rule with no
relation of its own, stays covered. `Mirrors` counts 70 because the gate
counts `Mirrors` lines only; the guide's census adds the 3 `Measures` lines, which mark
Lean-only helpers with no Gleam counterpart, to get 73 citation markers spread over 126
top-level declarations. The host-specific lines (paths, glibc, timings) are this machine's;
the counts and the exit codes are the part that must agree on any machine.

The toolchain is not on `PATH` on this host: it lives at `~/.local/lib/lean4/lean-4.36.0-linux`
with elan links under `~/.local/share/elan`. How it got there, and why Lean was chosen over
Rocq, Agda and Isabelle, is in
[`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md).

## If you change something here

- Every definition carries a `Mirrors <file>#<fn>` comment naming the **blob sha** it was read
  from. Re-derive a sha with `git rev-parse HEAD:<path>`, e.g.
  `git rev-parse HEAD:packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` →
  `a33ffc62fd6e04d0492053e934cc389136e38d1e`, which is the sha cited at
  [`Theorems.lean:1133`](./lean/Theorems.lean). If a Gleam file changes, either the mirror
  changes with it or its citation changes: the citation is the claim, and it is the part a
  reader can check. Since 2026-11-26 the gate checks that claim mechanically — a sha that is not
  the current `git hash-object` of the file it is attached to exits 1 and names both hashes, so a
  silently stale reading is no longer possible.
- A new theorem changes the counts the file states about itself at
  [`Theorems.lean:87-106`](./lean/Theorems.lean), the counts quoted in this README and in
  [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md), and the
  `formal.lean-proof` claim in [`docs/world/`](../docs/world/). Change them in the same commit
  as the theorem, then re-run the gate.
- A new theorem also shifts every line number after it, which is what the line citations in
  [`guides/understanding_the_formal_proof.md`](../guides/understanding_the_formal_proof.md) and
  in this README point at. `sh formal/lean/check_citations.sh` re-derives them - it greps each
  `name` :NNNN in the guide, in this README and in
  [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md), and checks it against the line
  where that name is declared (a citation that points at a section header naming the name is
  allowed, because the reading order cites headers). It folds a citation wrapped across two lines
  first, since a line-based grep would otherwise never see it. At this revision it prints
  `OK citations: 149 name citations checked, 0 stale, 3711 lines / 126 theorems quoted by the notes and confirmed, 58 gate-script pointers landing on their @gate line, 4 guide line citations anchored to a named section header, 21 coverage-boundary lines quoted verbatim by both reader documents, 6 corpus output lines quoted verbatim by both reader documents, 1 audit-trail line quoted verbatim by formal/README.md, 1 quoted Gleam source lines re-read from the file, 30 Gleam path citations resolved in range, 6 commands that reach the class pass named in the guide`, and the `formal.proof-guide` claim runs it. It also re-reads the Lean counts the two notes quote in prose and frontmatter, because those went stale once and nothing else read them, re-reads every count of the mirror stated in the reader documents ("the whole development: 3711 lines, 126 theorems", the block table's per-block counts, the `OK formal/lean:` line it reproduces), re-checks the block table's boundaries against the file's `/-!` section headers, and compares the coverage-boundary block quoted in item 9 and in the guide against what `formal/lean/census.sh` prints right now, in both directions.
- When a reader document points at a line **of a gate script** — the guide cites `check.sh:86` for the
  citation count and `check.sh:153` for the forbidden-pattern grep — the cited line must carry a
  trailing `# @gate <name>` mark, and every mark in `check.sh` and `census.sh` must be cited by some
  document. That is what keeps "see check.sh:NN" pointing at the check it names: add a line above a
  marked check and the gate prints `check.sh:86 lands on a line with no @gate mark; check.sh marks
  its citable lines at 87 134 158 179 189` and exits 1 until the document is updated. Reproduced
  2026-12-01 by inserting one comment line above the citation count, reading the gate's output, then
  removing it.
- Do not add `sorry`, `axiom`, `variable`, `native_decide` or `trust`. The gate greps for them,
  over the whole file **including comments** — the pattern is
  `(^|[^[:alnum:]_])(sorry|axiom|variable|native_decide|trust)[^[:alnum:]_]`, so a comment that
  says "a variable" fails it too. That is deliberate: the audit block below prints the marker
  names by describing them, and the file follows its own rule.
- The metatheory the file is a mirror *of* is in
  [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md); the
  implementation is [`class_/elaborate.gleam`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam).
  The three must not drift. The note is load-bearing, not a scratch note: theorems cite its rules
  by line, and the gate re-reads those lines — a missing note prints
  `FAIL notes/metatheory-class-dictionaries.md is missing` and exits 1.
