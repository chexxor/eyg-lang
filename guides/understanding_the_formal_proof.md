---
name: Understanding the formal proof
description: Where to start reading the machine-checked class-dictionary proof — the layer map, what properties a language like EYG has to satisfy, how the Lean file is built, what sugar versus core means, what proving the IR instead of the surface language means, and exactly where the proof stops. Written for an EYG developer who has never written a tactic.
---

## Read this first

This page is the front door to `formal/lean/Theorems.lean`. It answers six questions, and
after reading it you should be able to open the Lean file and know what you are looking at:

1. Which part of the implementation is proved, and which part is not?
2. What properties does a language like EYG have to satisfy, which of them does EYG
   satisfy, and which of those are actually proved here?
3. What is the architecture of a Lean proof of a type system and an evaluation semantics,
   and what does this file use instead of a tactic tutorial?
4. Does it matter whether something is syntax sugar or a core part of the language?
5. What is the difference between proving the surface language and proving the IR?
6. Where does this proof stop, and what would the next step need?

Who this assumes: you write EYG and Gleam, you know what a proof assistant does with
total functions and symbolic manipulation, you have seen a sequent-style or evaluation
rule before (the way OCaml-style languages are described with a small typed core calculus
and extensions). What it does **not** assume: that you know Lean's tactic language, that
you know which metatheoretic properties a language is *supposed* to have, or that you have
seen how a type-system proof is organised inside a proof assistant. Everything you need is
written out here, with the file and line each claim comes from.

What this page is **not**: it is not a second proof. The theorems live in
[`formal/lean/Theorems.lean`](../formal/lean/Theorems.lean), the plan and the measured
facts behind them live in
[`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md), and the rules themselves
live in [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md).
This page is the map and the vocabulary that make those three readable in that order.

Every number and every `file:line` on this page was produced by a command run against this
revision; `formal/README.md` re-runs the gate that keeps them honest. Where something is
not proved, this page says so in as many words.

## The layer map

An EYG program passes through these layers. The proof covers exactly one of them.

| # | layer | what it is | where it lives | proved here? |
| --- | --- | --- | --- | --- |
| 1 | **surface text** | EYG source as characters | [`packages/gleam_parser/src/eyg/parser/parser.gleam`](../packages/gleam_parser/src/eyg/parser/parser.gleam) (647 lines) — its own grammar, emitting `ir.` constructors directly | **no** |
| 2 | **the IR** | the whole language: 21 expression constructors, one per node kind | [`packages/gleam_ir/src/eyg/ir/tree.gleam:16`](../packages/gleam_ir/src/eyg/ir/tree.gleam) `pub type Expression(m)`, constructors at lines 17–43 | not as a *language*; the pass' view of it is mirrored (`Expr` in the Lean file) |
| 3 | **the spec** | the IR in JSON, plus executable suites that pin what each built-in returns | [`spec/README.md`](../spec/README.md), `spec/ir_suite.json`, `spec/evaluation/{core,builtins,effects}_suite.json` | **no** — the suites are run, not proved |
| 4 | **elaboration: the class pass** | rewrite the IR's class holes to dictionary bindings, before inference | [`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam) — `elaborate` at :162, `nodes` at :704, `rewrite` at :718 | **yes — this is the layer the proof is about** |
| 5 | **inference** | Hindley–Milner-style inference over the IR, with effects | [`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`](../packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam) | **no** — it enters the proof as *data* (see "What the base system is") |
| 6 | **evaluation** | running the program | `packages/gleam_interpreter`, `packages/loam`, `packages/gleam_compiler` | **no** |

The pass at layer 4 is reached from exactly one place in the whole source tree:

```
grep -rn 'elaborate\.elaborate' --include='*.gleam' packages/*/src | grep -v '/build/'
# packages/gleam_cli/src/eyg/cli/elaborate.gleam:72:  case elaborate.elaborate(tree, classes, context, references, instances) {
```

which is the `eyg elaborate` command, and the command's own header says it plainly
([`packages/gleam_cli/src/eyg/cli/elaborate.gleam:3`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam)):
"This is the only place the pass is reachable from the CLI." `eyg run`, `eyg eval` and `eyg
check` never call it. So the proved layer is a pass that today sits *beside* the pipeline,
not inside it. That is the single most important thing to know before reading any theorem:
a theorem about this pass is a theorem about a function from IR to IR, not about running a
program.

### What the pass does, in four steps

From the pass' own module header
([`class_/elaborate.gleam:9-25`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)),
quoted in shortened form:

1. infer the program **as written** — inference tolerates an unbound variable
   (`contextual.gleam:330-333` gives it a fresh meta and records `error.MissingVariable`),
   so after this pass the type at the hole is known;
2. instantiate the class row with a fresh meta standing for its parameter, and unify it
   against the type at the hole. That *pins* the parameter — the type the class is being
   used at — with no type-level syntax;
3. take the head of that pinned type and look for an in-scope binding named
   `<class>_<head>`, or `<class>_any` for a blanket instance, exact match hiding the blanket
   one;
4. rewrite the hole to that binding and infer **again**. Whether the chosen dictionary
   actually fits is decided by ordinary unification in that second pass, not by a private
   type system inside the pass.

Step 4 is why the whole design is possible without touching the parser, the IR or the spec:
the rewrite only ever produces a node that already existed.

```
grep -n 'InScope -> ir.Variable\|Published(reference) -> ir.Reference' \
  packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam
# 752:        InScope -> ir.Variable(selection.instance)
# 753:        Published(reference) -> ir.Reference(reference)
```

`Variable` and `Reference` are two of the 21 existing constructors
([`ir/tree.gleam:17`](../packages/gleam_ir/src/eyg/ir/tree.gleam) and `:43`). The rewrite
walks the tree by pre-order position and replaces the holed `Variable` nodes and nothing
else, so the output tree has *the same shape and the same annotations* as the input
(`rewrite`'s own comment, `class_/elaborate.gleam:715-717`). That is not a style choice:
inference zips its annotations against the original node list with `strict_zip`
([`contextual.gleam:131`](../packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam)
and `:161`), and a `let assert Ok` on that zip means a rewrite that changed the shape would
crash every analysis consumer instead of merely annoying them.

## Where the class vocabulary enters

There is no class syntax. Two measurements, both run for this page:

```
grep -rin 'class' packages/gleam_parser/src | wc -l      # -> 0
grep -rin 'class' packages/gleam_ir/src  | wc -l         # -> 0
```

The parser never mentions a class; the IR has no class, instance or method node. What a
class *use* looks like in a program is an ordinary function call, and what it parses to is
ordinary IR:

```
eyg parse -c 'total(monoid, steps)'
{"0":"a","a":{"0":"v","l":"steps"},"f":{"0":"a","a":{"0":"v","l":"monoid"},"f":{"0":"v","l":"total"}}}
```

That JSON is `Apply(Apply(Variable "total", Variable "monoid"), Variable "steps")` (`"a"` is
`Apply`, `"v"` is `Variable`): nothing about it says "class". The *pass* is what decides
that `total` is a declared class name and that this call site is a hole to fill; the
parser sees a call to an unbound variable, which is exactly the hole the pass looks for.

Declaring a class, then, is not a program. It fails at the parser:

```
eyg eval -c 'class monoid(a) { empty: a }'
error: unexpected `monoid` at position 6 — the expression is complete but there are leftover tokens
```

A class is **data**, in a JSON class table handed to `eyg elaborate`
([`packages/gleam_cli/src/eyg/cli/internal/class_table.gleam:1-4`](../packages/gleam_cli/src/eyg/cli/internal/class_table.gleam)):
"Class tables as data, so a caller can hand the elaboration pass the classes a program uses
without any surface syntax for declaring a class." `decode_table` (`:74`) reads the classes,
`decode_instances` (`:158`) reads the canonical instances that live in other modules. The
`class monoid(a) { … }` spelling you see in the class-dictionaries guide is documentation
notation for that JSON, nothing more.

## Sugar and core, and why the distinction matters here

EYG's surface syntax and its IR are unusually close: the parser builds IR constructors
directly, so almost every surface form *is* a core node. The measurable version — every IR
constructor the parser itself emits:

```
grep -o 'ir\.[A-Z][A-Za-z]*' packages/gleam_parser/src/eyg/parser/parser.gleam | sort -u
# Apply Builtin Case Cons Content Empty Expression Extend Handle Integer Lambda Let
# NoCases Overwrite Package Perform Pinned Reference Relative Release Select String
# Tag Tail Vacant Variable Version
```

Three things follow, and they are the reason the sugar/core question is worth its own section.

**1. A class hole is not sugar.** `total(monoid, steps)` is core IR — an application. The
pass reads a *meaning* into an existing node; it does not translate a new spelling. So no
theorem about the pass can be dismissed as "true only because of how the surface syntax was
desugared": there is no desugaring step to be suspicious about. This is a design decision,
recorded in [`notes/classes-as-records.md`](../notes/classes-as-records.md), and it is what
keeps the proof about the language rather than about a macro.

**2. Where sugar *does* exist, it is in the data format, not in the program.** The class
table has one: `fields`/`tail` is a shorthand that expands into a record row with an open
tail — `class_table.gleam:13` "It desugars to `Record(RowExtend(f1, t1, …))`, which is what
`canonical.open_rows` builds", and the sugar's own handler is documented at `:301`. A
theorem about selection is stated *after* that expansion: the Lean mirror takes a `Class`,
which is the expanded row. So a bug in the JSON sugar is not covered by the theorems about
selection, and this is one of the two gaps named in "What is not proved" below.

**3. Sugar that *would* matter is not built yet.** The pass' own limits list says a hole in
a generic function whose caller picks the type is reported `Undetermined` rather than
lifted into an implicit parameter of the enclosing function, and that this lift is the one
place a fresh (gensym) label would be needed
([`class_/elaborate.gleam:27-31`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam),
with the verified EYG limits in [`notes/macros-and-limits.md`](../notes/macros-and-limits.md)).
"Does sugar matter?" therefore has a live answer in this repository: **it matters exactly
where a construct creates a name or changes a tree shape.** Both are what the hygiene
theorems are about, and both are why the pass refuses to invent a label today.

## Surface language versus IR: what each one's proof would need

This is the question most worth being precise about, and EYG answers it unusually sharply
because the project says out loud which layer is the language
([`spec/README.md:8-9`](../spec/README.md)):

> The intermediate representaion of EYG is the stable interface for the language.
> There is "no syntax" for the EYG language.

In most languages the surface text is the public interface and the AST is an implementation
detail. EYG inverts that: the IR *is* the interface, the JSON encoding of it is what is
published and hashed, and a parser is an optional adapter — "Want your own syntax? Build a
parser to target the IR and use the rest of the EYG tooling". Layer 1 is not promised to be
stable; layer 2 is.

So "is this proof about the surface language or the IR?" has two parts:

- **The proof is about the IR, and by the spec's own doctrine that is the language.**
  `elaborate` is a function `IR → IR × Selections`. Every theorem in the file quantifies
  over `Expr`, which mirrors `ir/tree.gleam#Expression` — with one catch-all constructor
  `other` for the node kinds the pass does not inspect (faithfulness obligation 8 in the
  file's own header). Progress, determinism, hygiene and the rest are all stated at that
  layer.
- **Nothing proves that a particular piece of surface text means the IR you intended.**
  That would be a *parser* theorem: "for this source string, the tree the parser returns is
  the tree the spec's JSON encodes". No such theorem exists here, and it is out of the
  proof's stated scope. What exists instead is a suite: `spec/ir_suite.json` pins encoding,
  decoding and hashing of IR, and the parser tests in `packages/gleam_parser` pin its
  output shape. Those are checked, not proved.

The practical consequence for a reader: when a theorem says "for every expression", it means
every IR expression — including expressions no EYG parser can currently produce. That makes
the theorems *stronger* than the surface language (they cover trees a hand-written parser
could build) and *weaker* in exactly one way (a parser bug is outside their reach). Both
halves are stated in the guide's "What is not proved".

## What the base system is

Type-system proofs normally define the typing judgement as an inductive relation and prove
things about it. This file does something narrower and more concrete, and knowing it stops
most confusion:

- The **class rules** are mirrored as definitions: `candidates`, `choose`, `solve`,
  `rewrite`, `elaborate` are Lean functions written to match the Gleam functions line for
  line, each with a `Mirrors <file>#<fn>` comment naming the blob sha it was read from.
- The two **inference passes** are *not* mirrored. The base inference pass
  (`inference/levels_j/contextual.gleam`) enters as **data**: `FirstPass` carries what the
  first inference returned (the node list, the type at each hole), `Check` carries a single
  function `errorsOf : Expr -> Bool` standing for "the second inference reported no
  errors". Faithfulness obligation 9 in the file's header is explicit about this.

That is why the theorems are *conditional*: they say things like "if the first pass gave
these types, and the second pass finds no errors, then …". The base type system is a
hypothesis inside the statements, not something proved here. A reader who expects the file
to prove EYG type-checks correctly is reading the wrong layer — and the file says so, so
nobody has to guess.

The one piece of the *type machinery* that is mirrored for real is the unifier and its
binding store: `unify.gleam` and `type_/binding.gleam` appear in the `Mirrors` citations,
with `Ty` standing for both `Mono` and `Poly` (a monotype is a `Ty` whose `var` flags are
all false), Gleam `Result` mirrored by `Sum`, and `Result(x, Nil)` by `Option`
(obligations 5 and 10). Termination of the base unifier is *inherited from the Gleam code*,
not proved: every recursive mirrored function is bounded by an explicit `fuel` argument and
reports exhaustion as `outOfFuel`. What is proved about fuel is subtler, and it is the
content of thesis 6 — see "The theorems, in words".

## How the Lean file is built, for someone who does not write tactics

Everything measured in this section came from three commands run at this revision: the gate
itself, a `grep` over the file for its own structure, and one elaboration of the file that
prints the axiom audit.

```
export ELAN_HOME=$HOME/.local/share/elan
sh formal/lean/check.sh
# OK formal/lean: 58 theorems, 58 #print axioms lines, 70 citation lines,
#   0 sorry/axiom/variable/native_decide/trust, 0 sorryAx
```

That run took 6.6 s wall because the build directory was already warm; a cold build measures
150–240 s ([`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md)). The file is 2366
lines and holds 76 `def`s, 16 `inductive` declarations and 58 `theorem`s
(`wc -l < Theorems.lean`, `grep -c '^def '`, `grep -c '^inductive '`, `grep -c '^theorem '`).
It depends on nothing: the header says "plain Lean 4 (no mathlib)"
([`Theorems.lean:4`](../formal/lean/Theorems.lean)), and `grep -c '^require' lakefile.lean`
prints `0`.

### The one design choice that explains the rest: functions, not judgements

A textbook type-system proof starts by *declaring the judgement as an inductive relation*:

```lean
inductive Select : Class -> Type -> Scope -> ... -> Selection -> Prop
  | inScope : ... -> Select c t scope ... sel
  | blanket : ... -> Select c t scope ... sel
```

one constructor per rule in [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md),
and then every theorem is proved *by induction on the derivation* and read by *inversion* —
"the last rule used was this one, so its premises hold". That is the shape a PLT reader
expects, and it is not what this file does.

`Theorems.lean` states the same rules as **functions that compute**, because the thing it
mirrors is Gleam code that computes. `candidates`, `choose`, `solve`, `rewrite`, `elaborate`
are `def`s written case-for-case against the Gleam functions, and every theorem is an
equation, an `↔`, or an implication about the value those functions return.

The 16 `inductive` declarations in the file are **data, not judgements**. Fifteen of them sit
inside the mirror sections, under headers that name the Gleam file being mirrored
([`:147`](../formal/lean/Theorems.lean) types/rows/store, `:202` `binding.gleam`, `:305`
`canonical.gleam`, `:338` `ir/tree.gleam`, `:361` `error.gleam`, `:375` `unify.gleam`, `:613`
`class_/elaborate.gleam`): `Ty` (:152), `Binding` (:180), `Head` (:308), `Ref` (:342), `Expr`
(:352), `Reason` (:366), `URes` (:379), `OccStep` (:393), `RowRes` (:431), `EffRes` (:473),
`Step` (:518), `IllFormed` (:623), `Origin` (:722), `Failure` (:750), `FitRes` (:822). The
sixteenth, `Shape` (:1722), is Lean-only and the file says so (:1713-1717): it is `Expr` with
labels, references and indices erased, and it exists only so that "the rewrite preserved the
tree" can be stated as an equality of shapes (`rewrite_shape`, :1831). There is no typing
judgement, no `Select`, no `Elab` in this file.

What that choice buys and costs — this is the paragraph to remember before reading a proof:

| | with inductive judgements | with the file's functions |
| --- | --- | --- |
| what a theorem reads like | "if this derivation exists, then …" | "for every input, this function returns this" — the way a Gleam property test reads |
| how you case-split | inversion on the last rule applied | `cases` / `match` / `rcases` on the data (70 / 71 / 19 occurrences) |
| can you run it | no | yes: the mirror is executable, so a reader can feed it the same data the Gleam pass gets |
| what you cannot state | — | anything that needs a derivation: progress and preservation of the *base* language, canonicity |
| what you must add first | nothing | the `↔` bridges between relation and function — which is exactly what is missing: `candidates_already_unique`, `choose_iff_select`, `elab_iff` are planned at [`notes/formal-proof-plan.md:539-552`](../notes/formal-proof-plan.md) and do not exist in the file |

So the file is a proof about an *algorithm*, not a proof about a *language*, and the reason is
structural, not lazy: stating language properties needs the judgement layer, and writing that
layer means proving it agrees with the Gleam functions — which is the faithfulness question
again, one floor up.

### Reading a theorem without tactics

A theorem in this file has one of two shapes:

```lean
theorem candidates_eq (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    candidates cls head scope exts = … := rfl        -- :1286, proved by `rfl`

theorem t3_chooseF_deterministic {fuel : Nat} {c : Class} {t : Mono} …      -- :1701
```

Read it as: the names in `()` are inputs you must hand over, the names in `{}` are inputs
Lean works out from the statement; then comes the proposition; then `:= rfl` ("this is true by
computation, both sides reduce to the same thing") or `:= by` followed by tactics.

Tactics are just named reasoning steps, and this file uses a small set. Counted by `grep` over
the file:

```
grep -oE '\b(by|simp|induction|omega|cases|intro|exact|rw|refine|have|constructor|apply|rcases|match|by_cases)\b' \
  Theorems.lean | sort | uniq -c | sort -rn
# 211 simp, 135 by, 122 exact, 78 rw, 71 match, 70 cases, 56 have, 36 omega, 35 intro,
# 25 apply, 19 rcases, 18 induction, 13 by_cases, 3 constructor, 1 refine
```

(These are word counts, so a `match` or `have` written in a term counts too — the point of the
number is only that the vocabulary is tiny.) Enough to read every proof here:

- `rfl` — both sides compute to the same value.
- `simp` — rewrite with the equations of the definitions above, repeatedly. Most `simp` steps
  in this file are "this is true because `unique` and `filterSome` are defined this way".
- `rw [a, b]` — replace subterms using the equalities `a`, `b`.
- `induction … with | nil => … | cons a t ih => …` — structural induction on a list or a
  `Expr`; `ih` is the induction hypothesis, `generalizing acc` re-generalises an accumulator
  so the induction is strong enough (`foldl_uniqueFrom`, :1161-1170).
- `cases` / `rcases` / `match` — take the possible shapes of a value one at a time; the
  substitute for inversion.
- `omega` — arithmetic on `Nat`, used for the fuel bounds.
- `intro` / `exact` / `apply` — the natural-deduction basics: assume the hypothesis, finish
  with this term, or reduce this goal to the conclusion of that lemma.
- `by_cases h : p` — either `p` or `¬p`; 13 uses, and this is where `Classical.choice` enters
  a proof.

Because the file mirrors data, the mirrored types derive `Repr, DecidableEq` (22 `deriving`
lines, e.g. `Shape` at :1727), which is what makes `==` on them a `Bool` — the same
structural equality Gleam uses.

### What a `Mirrors <file>#<fn>` citation commits to

There are 70 lines containing `Mirrors ` in the file (that number is the third figure in the
gate's output line). A citation has two forms, and they commit to different things:

```lean
-- Mirrors `class_/elaborate.gleam#join` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e).  -- :125
-- Measures `class_/elaborate.gleam#rewrite` (blob a33ffc…, the shape the walk should      -- :1729
--   leave alone).  Lean-only: it measures, it does not mirror.
```

A **Mirrors** citation says: this Lean definition was written by reading that Gleam function at
that exact blob. A **Measures** citation says: this Lean-only helper does not mirror anything;
it exists to measure the output of that Gleam function so a theorem can say something about it.
The file is explicit about which helpers are Lean-only (:1713-1716).

Six distinct blob shas are cited, and today all six are the blob `HEAD` still has for that
file (`git rev-parse HEAD:<path>`, run for this page):

| blob sha | file it is the blob of |
| --- | --- |
| `a33ffc62fd6e04d0492053e934cc389136e38d1e` | `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` |
| `98d9737600511314a069eda363a46943b431ea95` | `packages/gleam_analysis/src/eyg/analysis/type_/binding.gleam` |
| `1b9545d1cd4a42711c610c3006972cb277646635` | `packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` |
| `1fb9a7ad351101cd613d82cf5b2af9ebdf5b3dc5` | `packages/gleam_ir/src/eyg/ir/tree.gleam` |
| `21562ddbff2d5ba12b86ed471cdfa27dac125525` | `packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam` |
| `3c7ad97b8a98471e4c0af23e80fb9b15f34dc813` | `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam` |

What a citation commits the **author** to: every definition names the function and the revision
it was read from, so when the Gleam code changes the sha stops matching and the mirror is
visibly stale. That is not a hypothetical — commit `c4afb62` refreshed the cited shas and line
numbers when the tree moved.

What a citation commits the **reader** to: the correspondence is checked by a human reading two
sources side by side. The gate counts citation lines ([`check.sh:61`](../formal/lean/check.sh))
and checks nothing else about them, because no tool can compare a Gleam function to a Lean
definition. The obligations that comparison has to satisfy are listed in the file's own header
under the heading "Faithfulness obligations (NOT machine-checked)" ([`Theorems.lean:10`](../formal/lean/Theorems.lean),
eleven numbered items, `:10-52`), and they are re-listed in
[`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md).

### How the 58 theorems group

The file's own section headers divide it, and the count of `^theorem ` lines inside each header
is 16 + 13 + 8 + 21 = 58:

| block | header at | what is in it | theorems |
| --- | --- | --- | --- |
| the mirror: helpers, types, store, `binding`, `canonical`, `ir/tree`, `error`, `unify`, `elaborate`, `nodes`/`rewrite`, the pass | `:84`, `:147`, `:202`, `:305`, `:338`, `:361`, `:375`, `:613`, `:924`, `:997` | definitions only — lines 84–1112 of 2366, close to half the file | 0 |
| "The list lemmas the theses lean on" | `:1113` | list, membership and `unique` facts the later proofs call | 16 |
| "Group A — the candidate list: names, origins, specificity, coherence" | `:1252` | thesis 0 (the observable half), thesis 1, thesis 2 | 13 |
| "Group B — what `choose` can return" | `:1443` | the report shapes (thesis 2) and one-outcome-per-hole (thesis 3's progress half) | 8 |
| "Group C: the rewrite pass (theses 5 and 6) and the naming index (thesis 7)" | `:1711` | shape/hygiene, fuel, and selection-by-fit | 21 |
| "The audit block" | `:2305` | one `#print axioms` line per theorem | — |

The counting command, run here:

```
awk '/^theorem /{ if (NR<1252) a++; else if (NR<1443) b++; else if (NR<1711) c++; else d++ }
     END{print a, b, c, d, a+b+c+d}' Theorems.lean
# 16 13 8 21 58
```

The same 58 split a second way, by what the names are for (each count is a `grep -cE
'^theorem <prefix>'` at this revision, so read the overlap note):

| family | how they are named | count |
| --- | --- | --- |
| named for a thesis | `t0_` 5, `t1_` 2, `t2_` 5, `t3_` 3, `t7_` 1 — `grep -cE '^theorem t[0-9]_'` prints 16 | 16 |
| the list lemmas of block `:1113` | `memB_*`, `elemB_*`, `filterSome*`, `unique*`, `nodup*`, `foldl_uniqueFrom` | 16 |
| rewrite, hygiene and fuel facts | `findFirst` 2, `replaceNode` 1, `rewrite` 7, `nodes_` 4, `visitedCount` 2, `solveWalkF` 1, `solve_needs` 1, `solveStep` 1 (`grep -cE '^theorem (findFirst\|replaceNode\|rewrite\|nodes_\|visitedCount\|solveWalkF\|solve_needs\|solveStep)'` prints 19) plus `no_gensym` 1 | 20 |
| named for the claim they anchor | `candidates_eq` :1286, `mem_scopeCandidates` :1292, `mem_tableCandidates` :1307, `nameEq_iff` :1259, `not_mem_of_not_elemB` :1261, `instance_name_not_injective` :2275 | 6 |

16 + 16 + 20 + 6 = 58. The overlap note: the `rewrite` prefix count already contains
`rewriteF_pos` (:2171) and `rewrite_needs_no_fuel` (:2205), which are fuel theorems, and
`rewrite_pos` (:1865), which is the determinism theorem — the names group by subject, not by
thesis. The plan's own list of the 21 list/membership lemmas it leans on is at
[`notes/formal-proof-plan.md:516`](../notes/formal-proof-plan.md).
The numbering is confusing in one place worth knowing: the file's `t0/t1/t2/t3` is the
*objective's* numbering, while the note's headings are Progress=1 … Naming=7, and there is no
thesis 4 in the file. The mapping table is at
[`notes/formal-proof-plan.md:495-514`](../notes/formal-proof-plan.md).

### What `#print axioms` audits, and why 56 of 58 name only three axioms

`#print axioms <name>` is a Lean command that prints which axioms that theorem's proof depends
on. The file ends with 58 of them, one per theorem, in order (:2305 to the end). Elaborating
the file prints 58 lines; counted at this revision:

| axiom set printed | how many theorems |
| --- | --- |
| `does not depend on any axioms` | 2 |
| `[propext, Classical.choice, Quot.sound]` | 25 |
| `[propext, Quot.sound]` | 23 |
| `[propext]` | 7 |
| `[Quot.sound]` | 1 |
| anything else, including `sorryAx` | **0** |

Lean's logic has exactly three built-in axioms, and those are their names: `propext`
(propositional extensionality — two propositions with the same truth are equal, which is what
lets `simp` rewrite through an `↔`), `Quot.sound` (quotients are sound — Lean's `Quot` is under
some of the equality reasoning `List` lemmas use), and `Classical.choice` (choice, hence
excluded middle — picked up the moment a proof does a non-constructive case split, e.g.
`by_cases`). A proof inherits an axiom from any lemma it calls that used one, which is why a
file that postulates nothing still prints 56 lines naming them.

The two informative lines are the exceptions: `foldl_uniqueFrom` (:1161) and
`unique_eq_uniqueFrom` (:1169) print *no* axioms at all. Read them
(:1164-1170): `induction l generalizing acc` plus `rw [unique, foldl_uniqueFrom]` — induction
and the file's own equations, nothing from the library. They are the clearest illustration of
what the audit is measuring.

What the audit rules out, concretely:

- a step left unproved: a `sorry` makes Lean print `sorryAx …` for that theorem, and the gate
  fails on it (`grep -c sorryAx` must be 0);
- a fact postulated inside the file: an `axiom` or `variable` declaration would appear by name
  in the printed list — and the file cannot contain one, because `sorry`, `axiom`, `variable`,
  `native_decide` and `trust` are forbidden patterns that `check.sh:72` counts (0 here);
- a decision procedure trusted instead of proved: `native_decide` is forbidden for the same
  reason.

What the audit does **not** say, and this is the sentence a reader must not skip: it says
nothing about whether the Lean definitions match the Gleam functions. A theorem about a mirror
that misreads the pass prints exactly the same axiom line as a theorem about a faithful one.
The audit proves that nothing is hidden. It cannot prove that anything is faithful.

## What a language has to satisfy, and what EYG satisfies

The question "what properties must a language like EYG satisfy?" has no single right answer,
because a language design *chooses* which properties it promises. What exists is a standard
catalogue, and this section walks it in the order a PLT reader would: the two halves of type
safety, then the properties an *elaboration* algorithm needs, then the properties a language
with type classes is usually asked for, then the ones EYG deliberately does not promise.
For each: what it means here, and whether it is proved in `formal/lean/Theorems.lean`, checked
somewhere else in this repository, or open.

Two vocabulary items first, because almost everything else is built from them.

- **Progress**: a well-typed program never gets stuck — one more step is always available.
- **Preservation** (a.k.a. *subject reduction*): a step of evaluation cannot change the type —
  if `e : τ` and `e → e'`, then `e' : τ`.

Together they are the classic **type safety** sandwich: a well-typed program can run forever
(progress) and stays well typed while it runs (preservation), so a type error can never appear
as a runtime crash. Note the shape: safety is a theorem about *the language*, and it is proved
by induction on the typing derivation. Everything in `formal/lean/Theorems.lean` is one floor
below that — theorems about a *pass over the IR*, which is why they are conditional on the base
system rather than proofs of it.

### The catalogue

| property | what it would mean in EYG | status | where it lives |
| --- | --- | --- | --- |
| **Progress of the pass** — the elaborator never gets stuck | `elaborate` returns `Ok` or a non-empty report, never silence and never a crash | **proved here** (half: one-outcome-per-hole) | [`Theorems.lean`](../formal/lean/Theorems.lean) `t3_solveWalk_one_outcome`, `solveStep_sizes`, `t2_missing_shape`; rules at [`notes/metatheory-class-dictionaries.md:166`](../notes/metatheory-class-dictionaries.md) |
| **Preservation for elaboration** — rewriting does not break the type | the rewritten tree still type-checks | **proved only as a conditional replay**; the real guarantee is elaborate-then-re-check | `t7_selection_uses_fits_not_names`; the implementation's own last case re-runs inference; pinned by `accepted_programs_still_type_check_test` in [`packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam); rules at `metatheory-class-dictionaries.md:182` |
| **Determinism** — selection is a function | the same program and table always select the same dictionaries at the same positions | **proved here** | `t3_chooseF_deterministic`, `t3_elaborate_deterministic`, `rewrite_pos`, `nodes_length_pos/lambda/apply/let_`; pinned by `elaboration_is_deterministic_for_generated_programs_test`; `metatheory-class-dictionaries.md:217` |
| **Coherence / instance uniqueness** — one dictionary per (class, head) in a scope | a hole cannot have two candidate instances; exact entry hides the blanket one | **proved here, one scope only** | `t2_shadowed`, `t2_published_name_shadowed`, `t2_ambiguous_shape`, `t2_choose_success_singleton`; pinned by `an_exact_instance_hides_the_blanket_one_test`; `metatheory-class-dictionaries.md:235`. Cross-module ownership is **open** |
| **Hygiene** — no capture, no invented names | the rewrite adds no binder, no gensym label, no free variable | **proved here** | `rewrite_shape`, `rewrite_unchanged`, `rewrite_new_labels`, `no_gensym`, `rewrite_no_new_reference`, `replaceNode_snd`; pinned by `nothing_is_invented_for_generated_programs_test`; `metatheory-class-dictionaries.md:292` |
| **Termination of the pass** | every recursive mirrored function finishes on every input | **proved here for the pass' own recursion** (fuel never binds it); the base unifier's termination is **inherited, not proved** | `visitedCount_le`, `visitedCount_eq`, `rewrite_needs_no_fuel`, `solveWalkF_eq_solveWalk`, `solve_needs_no_fuel`; `metatheory-class-dictionaries.md:318` |
| **Non-vacuity: selection is by fit, not by name** | the candidate list really is the rule's candidate set; a name collision cannot pick a wrong dictionary | **proved in half** (the observable half); the `↔` bridges are **open** | `candidates_eq`, `t0_allCandidates_names`, `t0_allCandidates_origin`, `t0_notAMember_shape`, `instance_name_not_injective`, `t7_selection_uses_fits_not_names`; pinned by `a_colliding_instance_name_is_refused_by_the_row_check_test`; `metatheory-class-dictionaries.md:327` |
| **Type safety of EYG itself** (progress + preservation of the *base* language) | a well-typed EYG program runs and stays well typed | **open — not proved anywhere in this repository**, machine-checked or otherwise; every theorem above is conditional on it | stated at [`notes/metatheory-class-dictionaries.md:344`](../notes/metatheory-class-dictionaries.md) ("The base system's own progress and preservation … are not proved here") |
| **Determinism of evaluation** — a program has one value | the same IR yields the same value in every implementation | **checked, not proved** | `spec/evaluation/core_suite.json`, `builtins_suite.json`, `effects_suite.json`, run by the runtimes; "Builtins must behave the same way for all implementations" ([`spec/README.md:96`](../spec/README.md)) |
| **Termination of evaluation** | every program halts | **deliberately not promised** — a design choice, not a gap | [`spec/README.md:109`](../spec/README.md) `fix` means "no guarantees about memory usage of a general EYG program"; `:112` "a program without `fix` is total an guaranteed to terminate" — that conditional is itself **unproved** |
| **Canonicity** — a well-typed closed value has the shape its type promises | a value of a record row really is an `Extend` chain | **open** | nothing in `formal/`, `spec/` or the tests states it |
| **Class laws** — an instance satisfies the class's equations | `append` is associative for every `monoid` value | **outside the system by design** | "the row constrains the shape and the types of an instance, never its equations. There is no proposition layer" ([`notes/metatheory-class-dictionaries.md:346-350`](../notes/metatheory-class-dictionaries.md)); the two-tier plan lives in [`notes/classes-as-records.md`](../notes/classes-as-records.md) |
| **Completeness of the elaborator** — if a dictionary exists, the pass finds it | every solvable hole is solved | **open, and false by design** | the pass reports `Undetermined` instead of deferring, resolves one level deep, and reads a flat scope: limits listed at [`class_/elaborate.gleam:27-61`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam); pinned by `a_constraint_inside_a_generic_function_is_undetermined_test` |
| **Idempotence of the rewrite** — running the pass twice changes nothing after the first pass | `elaborate (elaborate e) = elaborate e` | **open** | no theorem in `Theorems.lean` states it; nothing in the tests asserts it |
| **Preservation of meaning across parsing** (surface → IR) | the tree the parser returns is the tree the text means | **open** | no parser theorem exists; `spec/ir_suite.json` pins encoding/decoding/hashing of IR, and `packages/gleam_parser` tests pin output shape — both checked, not proved |
| **Preservation of meaning across the class-table sugar** | the `fields`/`tail` JSON expands to the row the class means | **open** | `class_table.gleam:13` and `:301`; the mirror starts from an already-expanded `Class`, so this sugar sits before the proved layer |
| **Compositionality / contextual equivalence** | replacing a subterm by an equal one preserves the program's meaning | **open** | not stated in `formal/`, `spec/` or the tests |

### The open list, in one place

Read this list before quoting any theorem as "EYG is proved sound". What is not proved:

1. **The base system.** EYG's inference, rows and effects have no progress or preservation
   proof in this repository at all. Everything in the Lean file is conditional on that base,
   by construction (`FirstPass` and `Check` are arguments).
2. **The mirror's faithfulness.** The correspondence between the Lean definitions and the
   Gleam functions is a cited reading, never a checked fact — see the file's own
   "Faithfulness obligations (NOT machine-checked)" header and "What is not checked" below.
3. **The `↔` bridges of thesis 0.** `candidates_already_unique`, `choose_iff_select` and
   `elab_iff` do not exist in the file; only the observable half of "the mirror is the rules"
   is proved.
4. **Cross-module coherence.** Which module *may* provide a canonical instance is not
   implemented, so it cannot be proved; two published entries under one name are reported
   `Ambiguous`, and no program in the current language can print that report.
5. **The surface language.** No theorem connects source text to IR.
6. **Termination of the base unifier**, and of evaluation in general.
7. **Laws, deferred constraints, sub-constraints inside a dictionary**, canonicity,
   idempotence, compositionality.

Where a row says *checked*: in this repository that means a named Gleam test or a JSON suite
that the runtime executes. A test that passes is evidence, not a proof, and this guide does not
use one word for the other.

## Where to read next

1. This page, for the map and the vocabulary.
2. [`formal/README.md`](../formal/README.md) — the entry point at the proof itself: the
   reading order inside the Lean file, and the one command that re-asserts every number.
3. [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md) —
   the rules as judgements, and the seven properties in the form a PLT reader expects.
4. [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md) — the measured plan: why
   Lean, the encoding conventions, the exact Lean statement of each thesis, and "What the
   file does not check".
5. [`formal/lean/Theorems.lean`](../formal/lean/Theorems.lean) — the file itself, read
   against the theorem table below.
