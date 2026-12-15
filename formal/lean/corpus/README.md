# The class-pass differential corpus

Two corpora in one directory. `corpus/*.txt` holds the class-pass cases, `corpus/unify/*.txt`
the unifier probes. Each fixture is read by the Lean driver; the Gleam harness does not read it,
it *generates* it. Both sides print one normalised line per case, and
`formal/lean/check_corpus.sh` runs them and compares.

- `packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam` builds the real
  `ir.Node`, `canonical.Class`, reference dictionary and `External` list from its own case
  table and runs `eyg/analysis/class_/elaborate` — the pass as it ships.
- `formal/lean/Driver.lean` reads the fixture text, builds the mirror's `Expr`, `Class`,
  `Refs`, `External`, `FirstPass` and `Check`, and runs the mirror's `elaborate`.

Each side prints:

```
CORPUS <id> fp <first inference pass> res <what the pass decided>
```

`formal/lean/check.sh` does not run this gate - it needs a Gleam toolchain as well as Lean - but
the CI job in `.github/workflows/test.yml` runs it on every push, so a corpus mismatch is a gate
failure, not a note. Run it on its own too:

```sh
sh formal/lean/check_corpus.sh
# report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
# idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing
# OK corpus: 17 cases, 17 agree, 0 differ
# unifier functions pinned by the probes: unify.gleam#do_occurs_and_levels,unify.gleam#do_unify,unify.gleam#rewrite_effect,unify.gleam#rewrite_row,unify.gleam#unify_with_bindings
# unifier arms exercised by the probes: bind-an-unbound-variable,bind-two-unbound-variables,effect-rewrite-aligns-the-two-tails,effect-rewrite-extends-an-unbound-row-tail,effect-rewrite-same-tail-re-resolves-the-report,effect-rewrite-skips-earlier-effects,identical-variable,occurs-check-clamps-a-younger-level,occurs-check-follows-a-bound-variable,occurs-check-reports-a-recursive-type,report-a-mismatch-of-two-leaves,row-rewrite-aligns-the-two-tails,row-rewrite-extends-an-unbound-row-tail,row-rewrite-follows-an-already-bound-variable,row-rewrite-is-order-sensitive,row-rewrite-reports-a-missing-field,row-rewrite-same-tail-guard,row-rewrite-skips-earlier-fields,unify-a-function-componentwise,unify-a-list-element,unify-a-promise-and-never,unify-two-union-rows-in-order,unwrap-a-bound-variable-on-both-sides
# OK unifier: 23 probes, 23 agree, 0 differ
```

The gate builds the mirror before running the driver (`check_corpus.sh:95`): `lake env lean --run`
reuses a stale `.olean` otherwise, and the first drift test of this gate passed silently for that
reason.

## What agreement shows, and what it does not

The Gleam side computes its first inference pass with `contextual`; the Lean side is *handed*
that pass as recorded in the fixture, because inference is not mirrored (obligation 9). The
`fp` half of the line is printed by both: Gleam recomputes it, Lean reads it back. So a
fixture that no longer describes what `contextual` really produces shows up as a disagreement
in the `fp` half, not as a silent lie. Likewise `chk:` records the second inference pass's
report, which the mirror consults but does not compute.

So the corpus shows: **given the same first pass, class table, reference table and published
instances, the mirrored selection rules pick the same dictionary, in the same hole, and report
the same failure, and the mirrored rewrite produces the same tree.** It says nothing about
whether the mirror models inference, and it is not a proof that the Lean definitions match the
Gleam functions — that correspondence stays a cited faithfulness obligation
(`formal/README.md`). The corpus is evidence for it on these inputs, not a theorem.

## The format

Whitespace separates tokens; an atom contains no whitespace. A quoted atom (`"monoid"`) is one
token. Fields appear in this order:

| field | contents |
| --- | --- |
| `id` | the case name, also the file name |
| `from_test` | the `elaborate_test.gleam` test the program and class table came from |
| `expect` | the report kind the pass must produce; the harness asserts it and the gate re-derives it from the pass's actual line |
| `fuel` | the mirror's unifier bound (obligation 3); the Gleam pass has none |
| `class` | `label parameter type` — one entry of the class table |
| `reference` | `cid type` — the table that types references |
| `external` | `name reference` — a published canonical instance |
| `src` | the program, as one IR expression |
| `level` | `context.level`, the inference level the pass solves holes at |
| `binding` | `index binding` — one store entry, repeated |
| `node` | `expr outcome type effect scope` — one node of the first-pass tree, pre-order |
| `original` | `expr` — one node of the tree before inference annotated it, pre-order |
| `chk` | `clean`, or `unresolved` followed by reasons — what the second inference pass reported on the rewritten program |

Types, IR nodes, reasons and scopes share one prefix notation, read by both sides:

```
type     int  string  binary  empty  never
         (v n)        a variable index: `Var #(false, n)`, or a monotype's `Var n`
         (q n)        a quantified variable, `Var #(true, n)`
         (-> t e t)   a function: argument, effect, result
         (list t) (rec row) (uni row) (promise t)
row      empty: (rec empty); otherwise (field name type rest)
expr     (var name)  (lambda name body)  (apply fun arg)  (let name value body)
         (ref content n) (ref pinned n)  a reference, named by one integer
         (other kind 0)  any other IR constructor, named by its Gleam constructor
outcome  ok   (err reason)
scope    (sc)  or  (sc name:type ...)
binding  (bound type)   (unbound level)
reason   (missing_var "name") (missing_row "name") (mismatch type type)
         recursive (same_tail type type) (ref content n)
```

`(other kind 0)` stands for one of the 16 `ir/tree.gleam#Expression` constructors the mirror
does not model individually (obligation 8). The payload is written `0` on purpose: the mirror
carries no payload for those nodes, so writing a real one would make the comparison richer
than what the mirror can see. What such a node contributed is still compared — it shows up in
the node's inferred type.

Only the six reasons the mirror names are expressible. A case needing another reason is a
coverage boundary, and `formal/lean/census.sh` prints that boundary instead of letting the
corpus pretend it is not there. A reference the mirror cannot name (`Package`, `Version`,
`Relative`) prints `UNSUPPORTED ...`, and
`corpus_records_stay_inside_the_mirror_test` fails if any case does.

## The unifier probes

`corpus/unify/` holds 23 probes. A probe is one pair of types and one binding store; the Gleam
side calls `type_/binding/unify.gleam#unify_with_bindings` on it, the Lean side calls the mirror's
`unifyWithBindingsF` on the same text, and the printed lines are compared character for character.
They exist because the 17 class cases reach `unify` only through the whole pass: an arm deep inside
the unifier can be masked by everything around it. Each probe names the arm it is testing (`arm`)
and the mirrored functions it exercises (`pins`), and the gate re-derives both lists from the
fixtures rather than trusting a claim - `check_corpus.sh:293` requires the probes to cover all five
mirrored unifier functions and `check_corpus.sh:296` requires at least 15 distinct arms.

Fields, in order:

| field | contents |
| --- | --- |
| `id` | the probe name, also the file name |
| `pins` | `unify.gleam#fn` list - which mirrored functions this probe actually reaches |
| `arm` | the one arm of the unifier the probe is built to hit |
| `expect` | `ok` or `fail <reason>`; the gate re-derives it from what Gleam printed |
| `fuel` | the mirror's unifier bound (obligation 3); the Gleam `unify` has none |
| `level` | the inference level passed to the occurs check |
| `t1` / `t2` | the two types, in the same prefix notation as the class corpus |
| `store` | `index binding` - one store entry, repeated |

The Gleam side prints `UNI <id> <fuel> <result>` and the driver prints the same shape from the
mirror. A probe whose types mention a variable the store does not contain is a coverage boundary,
and `corpus_records_stay_inside_the_mirror_test` fails the suite rather than letting the probe lean
on a hole.

Two things this half of the corpus has already caught. `rewriteEffectF` rebuilt a position from the
effect the recursive search *returned* instead of the effect standing at that position - Gleam writes
`t.EffectExtend(l, other_eff, new_tail)` - and probe `unify-effect-order-reordered` is the witness.
No theorem mentions `rewriteEffectF`, so the fix changed no proof; that is exactly what a
differential corpus is for.

## Regenerating the fixtures

The fixtures are the output of `record` in `corpus_harness.gleam`. After changing a case:

```sh
cd packages/gleam_analysis
gleam run --target javascript --module eyg/analysis/class_/corpus_harness   # the table
```

To rewrite the fixture files themselves, add a temporary test that prints `record(run(spec))`
for every case (as the harness's header comment describes), capture it, write each block to
`formal/lean/corpus/<id>.txt`, and delete the temporary test — the records are long, and the
package suite's output is read by people. Then run the gate; a fixture that drifted from the
pass fails on the `fp` half of the line.

The unifier probes are regenerated the same way, from `probe_record` in the same harness. The run
prints a `BEGIN UNIFY FIXTURE <id>` block per probe:

```sh
cd packages/gleam_analysis
gleam run --target javascript --module eyg/analysis/class_/corpus_harness \
  | awk '/^BEGIN UNIFY FIXTURE /{id=$4; out=1; next} /^END UNIFY FIXTURE/{out=0; next} out{print > "../../formal/lean/corpus/unify/" id ".txt"}'
```

and `formal/lean/corpus/unify/ids.txt` is the sorted list of the file names without `.txt`; the gate
(`check_corpus.sh:225`) fails if that manifest and the directory listing disagree.
