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
