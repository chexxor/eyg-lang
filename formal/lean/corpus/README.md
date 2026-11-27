# The class-pass differential corpus

One text file per case. Each fixture is read by the Lean driver; the Gleam harness does not
read it, it *generates* it. Both sides print one normalised line per case, and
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

`formal/lean/check.sh` runs the corpus gate, so a corpus mismatch is a gate failure, not a
note. Run it on its own too:

```sh
sh formal/lean/check_corpus.sh
# report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
# OK corpus: 17 cases, 17 agree, 0 differ
```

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
