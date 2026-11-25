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

Every number and every `file:line` on this page was produced by a command run against the
repository on branch `modula`, 2026-11-25. `formal/README.md` re-runs the gate
that keeps the proof-side numbers honest; the counts this page derives by grep are collected in
["Re-checking every number on this page"](#re-checking-every-number-on-this-page) at the end, so
a claim here can be re-measured in a minute instead of trusted. Where something is not proved,
this page says so in as many words.

## What the feature is, in four lines

Before any of the six questions can be answered, it helps to know what the pass is *for*.
A class is an ordinary record type, an instance is an ordinary value of that record, and
handing a dictionary to a function is ordinary application — that half is plain EYG and
needs nothing new ([`guides/class-dictionaries.md`](../guides/class-dictionaries.md)):

```eyg
// the class monoid(a) is the record type {empty: a, append: (a, a) -> a}
let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let combine = (d, x, y) -> { d.append(x, y) }
combine(monoid_int, 3, 4)
```

The new part is writing **`monoid`** — the class name — where a dictionary belongs, and
letting the *type at that call site* choose which instance to use. The class pass is the
thing that rewrites `monoid` into `monoid_int` before inference ever runs. `total(monoid,
steps)` is the example this page keeps returning to.

And the sentence that orients everything below it, stated here so it is not buried in a
 table: **the pass is a function from IR to IR, and every theorem in
[`formal/lean/Theorems.lean`](../formal/lean/Theorems.lean) is a statement about that
function.** It is not a statement about running a program. The pass is reached from one CLI
command, `eyg elaborate`, never from `eyg run`, `eyg eval` or `eyg check`, and the `eyg`
binary installed on this host (`eyg --version` → `eyg v0.1.0`) has no `elaborate` subcommand
at all.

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

Two things the **yes** in column 5 does not mean. It means a Lean function mirrors that Gleam
function and theorems about it are proved — not that the theorems run on programs you can run,
and not that the mirror was checked against the Gleam code (it was not; that is obligation 1).
And layer 4 is currently *not* on the path a program takes: the pass is not called by `eyg run`,
`eyg eval` or `eyg check`. Both halves of that are spelled out immediately below.

The pass at layer 4 is reached from exactly one place in the whole source tree:

```
grep -rn 'elaborate\.elaborate' --include='*.gleam' packages/*/src | grep -v '/build/'
# packages/gleam_cli/src/eyg/cli/elaborate.gleam:72:  case elaborate.elaborate(tree, classes, context, references, instances) {
```

which is the `eyg elaborate` command, and the command's own header says it plainly
([`packages/gleam_cli/src/eyg/cli/elaborate.gleam:3`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam)):
"This is the only place the pass is reachable from the CLI." `eyg run`, `eyg eval` and `eyg
check` never call it. So the proved layer is a pass that today sits *beside* the pipeline,
not inside it.

Which `eyg` you type matters, and the worked example below uses the second of these two:
the binary installed on this host (`~/.local/bin/eyg`, `eyg --version` → `eyg v0.1.0`) has no
`elaborate` subcommand — its `--help` lists `shell, tui, script, eval, check, run, compile,
parse, share, fetch, publish, signatory, overlay` and nothing else. The subcommand exists in
this branch's source, and the way to run it from the source is
`cd packages/gleam_cli && gleam run --target javascript --module eyg_cli -- elaborate …`.
Everything else on this page inherits its scope from that fact: a theorem about this pass is
a theorem about a function from IR to IR, not about running a program.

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

Do not read that as "27 node kinds". Twenty of those names are constructors of
`Expression(m)`, which has **21** of them ([`packages/gleam_ir/src/eyg/ir/tree.gleam:17-43`](../packages/gleam_ir/src/eyg/ir/tree.gleam)).
The other seven belong to the reference machinery: `Content`, `Package`, `Version`, `Pinned`
and `Relative` are constructors of `Reference` (`:53-58`), and `Expression` and `Release` are
the type names the parser imports. One name is in the list twice in different senses: `Reference`
is both an expression constructor (`:43`) and the type whose constructors are `Content`, `Package`,
`Version`, `Pinned` and `Relative`. A grep of `ir.[A-Z]…` cannot tell a constructor from a type
name, which is why the 20-of-21 count needs the constructor list at `ir/tree.gleam:17-43` rather
than the grep alone. The one expression constructor the parser never emits is
`Binary` (`:22`, a bit array — this grammar has no spelling for a bit literal). So the parser
can build 20 of the 21 node kinds, while the theorems, which quantify over `Expr`, speak about
all 21.

### Which node kinds can the pass touch?
The 21 constructors of `Expression(m)` ([`ir/tree.gleam:17-43`](../packages/gleam_ir/src/eyg/ir/tree.gleam))
sort into two groups, and the distinction is what the hygiene theorems are about.

| group | node kinds | how the mirror represents it | can `rewrite` change it? |
| --- | --- | --- | --- |
| the five the walk reaches | `Variable`, `Lambda`, `Apply`, `Let`, `Reference` | `var`, `lambda`, `apply`, `let_`, `reference` ([`Theorems.lean:352-358`](../formal/lean/Theorems.lean)) | yes — a `Variable` at a hole position is replaced, a `Reference` is built from a published dictionary |
| the other sixteen | `Binary`, `Integer`, `String`, `Tail`, `Cons`, `Vacant`, `Empty`, `Extend`, `Select`, `Overwrite`, `Tag`, `Case`, `NoCases`, `Perform`, `Handle`, `Builtin` | `other : Nat -> Expr`, one opaque value per kind (obligation 8) | no — `nodes` and `rewrite` reach them only through their `_` branch, so they are leaves |

A `Select` or `Overwrite` node, for instance, is real IR that a program can contain, but the
class pass never looks inside it. "The theorems cover all 21 node kinds" therefore means
"they cover all 21 as *shapes*, and they say the sixteen un-inspected ones are untouched" —
not that the pass understands them. That is also why `rewrite_shape` and `rewrite_unchanged`
are stated over `Expr` rather than over a smaller type: the claim is that no node outside the
five can be created, removed or renamed.

One more shade, and it is a limitation rather than a wording problem: the catch-all is
`other : Nat -> Expr` ([`Theorems.lean:358`](../formal/lean/Theorems.lean)), and nothing in the
file maps a `Nat` back to a node kind. So "for every `Expr`" also ranges over `other 999`, a
tree the Gleam IR cannot build at all. The theorems stay true — they are theorems about the
mirror's functions — but the domain of "every expression" is larger than the set of legal EYG
trees, and the sixteen un-inspected kinds are carried as an uninterpreted integer rather than
as sixteen constructors.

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
selection; it is item 2 of the four scope items in "What this proof does not check" below, and
item 4 of "What is not proved" in `formal/README.md`.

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
halves are stated in "What this proof does not check".

## What the base system is

Type-system proofs normally define the typing judgement as an inductive relation and prove
things about it. This file does something narrower and more concrete, and knowing it stops
most confusion:

- The **class rules** are mirrored as definitions: `candidates`, `choose`, `solve`,
  `rewrite`, `elaborate` are Lean functions written to match the Gleam functions line for
  line, each with a `Mirrors <file>#<fn>` comment naming the blob sha it was read from.
- The two **inference passes** are *not* mirrored. The base inference pass
  (`inference/levels_j/contextual.gleam`) enters as **data**, in two shapes:
  - `FirstPass` is a structure with four fields — `tree : List ANode`, `original : List Expr`,
    `bindings : Store`, `level : Nat` ([`Theorems.lean:1014-1018`](../formal/lean/Theorems.lean)) —
    what the first inference run returned, already flattened into node lists (obligation 11).
    An `ANode` is a node together with the type and the reason inference found for it, and that
    is what the pass reads to recognise a hole and to read the pinned class parameter's type.
  - `Check` is a structure with one field, `errorsOf : Expr -> List (Expr × Reason)`
    ([`Theorems.lean:1023-1024`](../formal/lean/Theorems.lean)), standing for "run inference again
    on this tree and here are the errors it reports".
  Faithfulness obligation 9 in the file's header is explicit about this, and neither of these is
  an `axiom` or a `variable`: they are arguments, which is exactly why the base system is a
  hypothesis of the theorems instead of something the file assumes.

Every type in the pass' signature is one of these, so no theorem paraphrase has to be guessed
at:

| name in the signature | what it is in the Lean file |
| --- | --- |
| `Expr` | `var`, `lambda`, `apply`, `let_`, `reference`, `other : Nat -> Expr` ([`Theorems.lean:352-358`](../formal/lean/Theorems.lean)) |
| `Ty`, `Mono`, `Poly` | one type `Ty` carrying a `var` flag; `Mono` and `Poly` are abbreviations for it (`:170-171`, obligation 5) |
| `Class` | `label : String`, `parameter : Nat`, `dictionary : Poly` (`:616`) — a declared class, already expanded |
| `Head` | nine constructors (`:308-317`) — the head of the pinned type: `intHead`, `stringHead`, `binaryHead`, `listHead`, `funHead`, `promiseHead`, `recordHead : List String -> Head`, `unionHead : List String -> Head`, `openHead` |
| `FirstPass` | the four fields above (`:1014`) |
| `Check` | one field, `errorsOf : Expr -> List (Expr × Reason)` (`:1023`) |
| `Refs` | `List (Nat × Poly)` (`:799`) — published dictionaries keyed by a `Nat` standing in for a content id (obligation 2) |
| `External` | `name : String`, `reference : Ref` (`:734`) — a dictionary the caller has to supply |
| `Selection` | `className`, `inst`, `head`, `origin : Origin` (`:740`), where `Origin` is `inScope` or `published : Ref -> Origin` (`:722`) — one hole's chosen dictionary |
| `Failure` | nine constructors: `missing`, `ambiguous`, `undetermined`, `classMismatch`, `notAMember`, `classIllFormed`, `unresolved`, `malformed`, `stuck` (`:750`); `stuck` is mirror-only and reports fuel exhaustion. It is not a contradiction with "the pass never gets stuck": thesis 6 (`rewrite_needs_no_fuel` :2205, `solve_needs_no_fuel` :2260) proves that at the fuel which reaches every node the fuelled function is *equal* to the unfuelled one, and the unfuelled one has no `stuck` branch — so `stuck` cannot occur at that fuel |
| `Reason` | six constructors (`:366-373`), the subset of `error.gleam`'s the pass can produce (obligation 1): `missingVariableName : String -> Reason`, `missingReference : Ref -> Reason`, `typeMismatch : Ty -> Ty -> Reason`, `missingRow : String -> Reason`, `recursive : Reason`, `sameTail : Ty -> Ty -> Reason` |

That is why the theorems are *conditional*: they say things like "if the first pass gave
these types, and the second pass finds no errors, then …". The base type system is a
hypothesis inside the statements, not something proved here. A reader who expects the file
to prove EYG type-checks correctly is reading the wrong layer — and the file says so, so
nobody has to guess.

The one piece of the *type machinery* that is mirrored for real is the unifier and its
binding store: `unify.gleam` and `type_/binding.gleam` appear in the `Mirrors` citations,
with `Ty` standing for both `Mono` and `Poly` (a monotype is a `Ty` whose `var` flags are
all false), Gleam `Result` mirrored by `Sum`, and `Result(x, Nil)` by `Option`
(obligations 5 and 10).

"Termination is inherited from the Gleam code" means something specific, and it is easy to read
wrongly. Lean rejects a recursive definition the compiler cannot see decreasing on an argument.
The real Gleam unifier is a worklist loop that halts because each step binds something; the
mirror cannot copy that argument, so every recursive mirrored function takes an extra
`fuel : Nat` and returns `outOfFuel` when it runs out. Making the file checkable therefore costs
the mirror a parameter the real pass does not have. Thesis 6 is the proof that the price is paid
without changing the answer: `visitedCount_le` :2112 and `visitedCount_eq` :2135 show the fuelled
walk visits at most as many nodes as there are, and all of them once the fuel reaches that
number; `rewrite_needs_no_fuel` :2205 and `solve_needs_no_fuel` :2260 then show that with enough
fuel the fuelled functions are *equal* to the plain ones. So a fuel bound that suffices for
every input **is** proved, for every function the mirror contains: `fuel ≥ (nodes e).length`
for the rewrite, `fuel = holes.length` for the solver. What is not proved is a bound for the
**unifier's own fuel**: `unify.gleam#do_unify` and its helpers *are* mirrored (:594, :603), but
the fuel handed to them is an unconstrained argument, and no theorem says how much of it is
enough (obligation 3). The file proves that the fuel it invents is harmless; it cannot prove that
the unifier it copied terminates on every input.

## Where the evaluation semantics is, and why this file has none

Question 3 of the six asks about a proof of a type system *and* an evaluation semantics, so it
is worth saying plainly which of the two this file contains.

A Lean proof of an evaluation semantics normally takes one of two shapes: an inductive `Step :
Expr -> Expr -> Prop` relation (or a total function `eval : Expr -> Value`) plus theorems that a
step preserves types, that a well-typed term can always step, and that a normal form has the
shape its type promises. None of that is here, and not because it was forgotten:

- Elaboration is **not** evaluation. It is a whole-program rewrite over the IR that runs before
  inference; it never reduces a term. The theorems in `formal/lean/Theorems.lean` are about a
  function `Expr -> Sum (Expr × List Selection) (List Failure)`: a pass, not a step relation.
- Evaluation lives in the runtimes — `packages/gleam_interpreter`, `packages/loam`,
  `packages/gleam_compiler` — and its behaviour is pinned by *suites*, not proofs:
  `spec/evaluation/core_suite.json`, `builtins_suite.json` and `effects_suite.json` record inputs
  and expected outputs every implementation must reproduce
  ([`spec/README.md:96`](../spec/README.md): "Builtins must behave the same way for all
  implementations").
- EYG does not promise termination in general. `spec/README.md:109` says `fix` means "no
  guarantees about memory usage of a general EYG program", and `:112` says a program without
  `fix` is total — that conditional is itself unproved.

So the honest one-sentence summary of this development is: a verified *elaboration pass* over
the IR, conditional on a base inference system, with nothing proved about how a program reduces
or runs. A reader who wants the evaluation side should read the catalogue's evaluation rows in
"What a language has to satisfy" and treat the `spec/` suites as the evidence rather than the
theorems.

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

Two warm runs of that command on this host timed 5.8 s and 6.9 s of `real` time, because the
build directory was already warm; a cold build (after clearing `LEAN_CACHE_DIR`) measures
150–240 s ([`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md)). Lean was chosen over
Rocq, Agda and Isabelle for a practical reason rather than a logical one: the pass is written in
a style that ports to plain Lean 4 with no library at all, and the comparison itself is in the
same note. The file is 2366 lines and holds 76 `def`s, 16 `inductive` declarations and 58 `theorem`s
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
# 211 simp, 136 by, 122 exact, 78 rw, 71 match, 70 cases, 57 have, 36 omega, 35 intro,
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

#### A whole proof, annotated

The vocabulary above is enough to read this, the hygiene theorem that says the rewrite never
changes the tree's shape ([`Theorems.lean:1865-1877`](../formal/lean/Theorems.lean)). Its
statement is an equation between two computed values, not a judgement:

```lean
theorem rewrite_pos (e : Expr) (picks : List (Nat × Selection)) (pos : Nat) :
    (rewrite e picks pos).2 = pos + (nodes e).length := by
  induction e generalizing pos with
  | var label => simp [rewrite, replaceNode_snd, nodes]
  | reference reference => simp [rewrite, replaceNode_snd, nodes]
  | other n => simp [rewrite, replaceNode_snd, nodes]
  | lambda label body ih => simp [rewrite, nodes, ih, replaceNode_snd]; omega
  | apply function argument ihf iha =>
    simp [rewrite, nodes, ihf, iha, replaceNode_snd, List.length_append]
    omega
  | let_ label definition body ihd ihb =>
    simp [rewrite, nodes, ihd, ihb, replaceNode_snd, List.length_append]
    omega
```

What each line is doing:

- `induction e generalizing pos` — six cases, one per constructor of the mirror's `Expr`
  (`:352-358`): `var`, `reference`, `other`, `lambda`, `apply`, `let_`. The 21 node kinds of
  `ir/tree.gleam` collapse into those six (see "Which node kinds can the pass touch?" below),
  so the induction is over six shapes, not twenty-one. The Gleam `rewrite` has four arms
  (`ir.Lambda`, `ir.Apply`, `ir.Let` and a `_` catch-all, `class_/elaborate.gleam:725-740`);
  the mirror names the two leaf kinds the pass *can* rewrite (`var`, `reference`) apart from
  the opaque `other`, which is what makes the equation provable case by case.
  `generalizing pos` is needed because `pos` is an
  argument that changes in the recursive calls; without it the induction hypothesis would be
  locked to one value of `pos` and could not be applied to `pos + 1`.
- `ih`, `ihf`, `iha` are the induction hypotheses for the subexpressions. They are *functions*,
  because the proposition mentions `pos`: `ih : ∀ pos, …`, so `ih (pos + 1)` is the hypothesis
  applied to the position the recursive call actually uses.
- `simp [rewrite, replaceNode_snd, nodes]` — unfold those three definitions and let Lean's
  simplifier reduce the resulting match expressions. For the leaf cases the two sides become
  literally the same number, so the goal closes.
- `omega` — after `simp` has rewritten the goal into arithmetic on `Nat` (`length (body ++
  [..]) = length body + 1` and the like), `omega` finishes the linear arithmetic. This is the
  tactic the 36 `omega` uses are for.
- `List.length_append` appears in the `apply` and `let_` cases because `nodes` concatenates the
  children's node lists, and `simp` needs that equation spelled out.

Nothing here is a judgement, an inference rule or a derivation. It is an equation about what a
function returns, proved by structural induction on the input tree — the same shape a Gleam
property test has, except that it holds for *every* input instead of a sampled one.

Because the file mirrors data, the mirrored types derive `Repr, DecidableEq` (22 `deriving`
lines, e.g. `Shape` at :1727), which is what makes `==` on them a `Bool` — the same
structural equality Gleam uses.

### What a `Mirrors <file>#<fn>` citation commits to

There are 70 lines containing `Mirrors ` and 3 containing `Measures ` — 73 citation lines — and
106 top-level declarations: 76 `def`, 16 `inductive`, 7 `structure`, 7 `abbrev`. A citation line
is therefore *not* one per definition, and the arithmetic closes like this (both commands are in
the re-check section at the end of this guide):

```sh
awk '{L[NR]=$0}
     /^(def|inductive|structure|abbrev) /{ d++; c=0
       for (i=NR-1; i>=NR-4 && i>=1; i--) if (L[i] ~ /Mirrors |Measures /) { c=1; break }
       if (c) cited++; else uncited++ }
     END{print d, cited, uncited}' formal/lean/Theorems.lean     # 106 68 38
```

So 68 declarations are cited directly and 38 are not. (A `grep -B4 … | grep -c` gives 66: that
counts *marker lines* that sit within four lines above some declaration — 73 marker lines in all,
66 of them attached to a declaration, 7 attached to a theorem or a group header instead — and a
marker line can serve two declarations, so it is not a count of declarations. Use the `awk` above.)
Of the 38, the largest share sit in a group
whose header names the Gleam function in prose instead of with a marker — the six `choose` pieces
under the comment at :865-871, the five Group A helpers under the header at :1252, the
`Shape`/`freshLabels`/`visitedCount` measuring block after :1729. The remainder are result types of
a cited function (`Reason` :366, `URes` :379, `OccStep` :393, `RowRes` :431, `EffRes` :473,
`Step` :518, `FitRes` :822, `Walk` :1057) or helpers written only so a theorem can be stated at
all. Each of the twelve the file calls out by name is checkable by opening the file at the line
given and reading upward: `Reason` :366 and `URes` :379 (result types of cited
functions), `chooseStore1` :880, `chooseResolved` :884 and `chooseHead` :887 (all four `choose`
pieces are introduced by the group comment at :865-871, which quotes
`class_/elaborate.gleam:275-293`), `rewriteF` :980 (the fuelled twin of a cited function,
obligation 3), `abbrev Hole` :1039 (a pairing of what the cited `hole` at :1028 returns), and
`wantedNames` … `allCandidates` :1267-1283 (introduced by the Group A header at :1252). The
rule the file follows is one citation per *mirrored Gleam function*; a helper that only exists to
make a theorem expressible is either cited with `Measures` or says so in words.

A citation has two forms, and they commit to different things:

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

The same 58 theorems are cut three ways on this page: by file block (16/13/8/21), by name family
(16/16/20/6) and by the property they serve in the catalogue. Whenever a number like 16 or 21
appears, check which cut it is; the cuts overlap and none of them is a thesis.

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

The same 58 split a second way, by what the *names* are for. The four families below do cover
every theorem exactly once — the command after the table proves it — but a family is a naming
family, not a thesis: the `rewrite` family contains the fuel theorems and the determinism
theorem, so use this table to find a theorem, never to group theses. Each count is a `grep -cE`
at this revision:

| family | how they are named | count |
| --- | --- | --- |
| named for a thesis | `t0_` 5, `t1_` 2, `t2_` 5, `t3_` 3, `t7_` 1 — `grep -cE '^theorem t[0-9]_'` prints 16 | 16 |
| the list lemmas of block `:1113` | `memB_*` 1, `elemB_*` 3, `filterSome*` 1, `mem_filterSome` 1, `mem_uniqueFrom` 1, `unique*` 5, `nodup*` 3, `foldl_uniqueFrom` 1 — `grep -cE '^theorem (memB|elemB|filterSome|mem_filterSome|mem_uniqueFrom|foldl_uniqueFrom|unique|nodup)'` prints 16 | 16 |
| rewrite, hygiene and fuel facts | `findFirst` 2, `replaceNode` 1, `rewrite` 7, `nodes_` 4, `visitedCount` 2, `solveWalkF` 1, `solve_needs` 1, `solveStep` 1 (`grep -cE '^theorem (findFirst\|replaceNode\|rewrite\|nodes_\|visitedCount\|solveWalkF\|solve_needs\|solveStep)'` prints 19) plus `no_gensym` 1 | 20 |
| named for the claim they anchor | `candidates_eq` :1286, `mem_scopeCandidates` :1292, `mem_tableCandidates` :1307, `nameEq_iff` :1259, `not_mem_of_not_elemB` :1261, `instance_name_not_injective` :2275 | 6 |

16 + 16 + 20 + 6 = 58, and nothing is counted twice and nothing is left out — run this:

```
grep -oE '^theorem (t[0-9]_|memB|elemB|filterSome|mem_filterSome|mem_uniqueFrom|foldl_uniqueFrom|unique|nodup|findFirst|replaceNode|rewrite|nodes_|visitedCount|solveWalkF|solve_needs|solveStep|no_gensym|candidates_eq|mem_scopeCandidates|mem_tableCandidates|nameEq_iff|not_mem_of_not_elemB|instance_name_not_injective)[a-zA-Z0-9_]*' \
  Theorems.lean | sed 's/^theorem //' | sort > /tmp/families.txt
wc -l < /tmp/families.txt      # -> 58
uniq -d /tmp/families.txt      # -> prints nothing
```

The trailing `[a-zA-Z0-9_]*` is not decoration: without it `grep -o` prints only the matched prefix,
so the five `t0_` theorems collapse to one line and the count is wrong.

The overlap that *does* matter, and is easy to trip on: the `rewrite` prefix count already contains
`rewriteF_pos` (:2171) and `rewrite_needs_no_fuel` (:2205), which are fuel theorems, and
`rewrite_pos` (:1865), which is the determinism theorem — the names group by subject, not by
thesis. The plan's own list of the 21 list/membership lemmas it leans on is at
[`notes/formal-proof-plan.md:516`](../notes/formal-proof-plan.md).
The numbering is confusing in one place worth knowing before reading any theorem name. The
file's `t0/t1/t2/t3` is the objective's numbering (0 selection by fit, 1 exact beats blanket, 2
coherence, 3 determinism), and then it agrees with the note at 5 hygiene, 6 fuel, 7 naming. The
note's own headings are Progress=1, Preservation=2, Determinism=3, Coherence=4, Hygiene=5,
Termination=6, Naming=7. The two systems cross at 2 and 4: what the note calls Theorem 4
(coherence) is the file's thesis 2, and the file never states a thesis 4 at all — so "thesis 3"
means determinism here and progress there. `formal/README.md` prints the whole bridge table with
the line of every theorem; the note's version is at
[`notes/formal-proof-plan.md:501-520`](../notes/formal-proof-plan.md).

One consequence to hold in mind before reading any name: a prefix is a plan section, not a
property. Inside the file `t3_` covers two different claims — `t3_chooseF_deterministic` (:1701)
and `t3_elaborate_deterministic` (:1706) are determinism, while `t3_solveWalk_one_outcome` (:1685)
is the pass-progress half — and `t2_missing_shape` (:1511), a coherence claim by name, supplies the
other half of that progress result. So two theorems can share a prefix and serve different rows of
the catalogue, and one theorem can serve two rows.

Two rules survive the collision. **Read the words in the name, not the number**: `t2_shadowed`
is about shadowing (coherence), `rewrite_pos` is about positions (determinism), and the number
only tells you which section of the plan the theorem was written for. **Expect a name and a
block to disagree.** The four blocks are grouped by subject, not by thesis: `t2_shadowed` sits
in Group A because it is about the candidate list, and the fuel theorems sit in Group C because
they are about the walk. When the number, the words and the block disagree, the words win.

### What `#print axioms` audits, and why 56 of 58 name one, two or three of Lean's axioms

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

Read the counts as a distribution: 8 theorems name exactly one axiom, 23 name two, 25 name all
three, 2 name none — 56 of the 58 name something, and the only things they can name are those
three.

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

One more thing it cannot catch, worth saying while we are here: a theorem whose hypotheses can
never be satisfied prints the same axiom line as a theorem with real content. `#print axioms`
says nothing about inhabitation. Nothing in the Lean file constructs a `FirstPass` and a `Check`
that make a selection happen — the file proves equations *for any* such data. Where non-vacuity
is evidenced is outside the Lean file: the Gleam test suite
([`packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam))
and the worked example at the end of this guide, both of which run the real pass on programs
where a hole is genuinely filled.

## The theorems, in words

All 58 of them, in the order the file states them, in four tables that follow the file's own
section headers — the same 16 + 13 + 8 + 21 split counted in "How the 58 theorems group". Each
row gives the line the theorem is stated at, what the statement says in plain language, and what
the proof is actually used for. The Lean statement is the authority; where a paraphrase could
mislead, the row says so.

Three things to know before reading the tables, all measured at this revision:

- **16 of the 58 carry a thesis prefix**: `grep -cE '^theorem t[0-9]_' Theorems.lean` prints 16,
  and per prefix `t0_` 5, `t1_` 2, `t2_` 5, `t3_` 3, `t7_` 1, `t5_` 0, `t6_` 0. The other 42 are
  the lemmas those proofs call. Note the zeros: theorems for thesis 5 (hygiene) and thesis 6
  (termination) exist, they are simply not named `t5_`/`t6_` — they are the `rewrite_*`,
  `nodes_*`, `visitedCount_*` and `*_no_fuel` rows in the last table.
- **The line in the first column is where `theorem` is written, not where the proof ends.** A
  statement spans several lines, so a grep for its ending prints a later number: `candidates_eq`
  is stated at `:1286` and its proof closes with `:= rfl` on `:1290`; `t3_chooseF_deterministic`
  is stated at `:1701` and closes at `:1704`. Both numbers are correct; they point at the same
  theorem.
- **Three theorems end `:= rfl`** — `grep -n ':= rfl' Theorems.lean` prints exactly three lines
  (`:1290`, `:1704`, `:1709`). `rfl` means "true because of how the function is written", which
  is a different kind of fact from "true after an induction", and it matters: those three are
  statements about the *shape of the mirror*, not results about the pass. The rows say so.
- Notation used below: `chooseF` is the mirrored selection function, and it returns either
  `.inl (store, selection)` (success) or `.inr (Failure.something …)` (a report). "The row
  unified" means `unifyWithBindingsF … = .ok s2` — the class's record row and the hole's own
  type were unified without error. "The fit succeeded" means `fitsF … = .ok` — the candidate's
  dictionary type satisfies that row.

### The list lemmas (16, block `:1113`)

None of these mention classes. They are the facts about lists, membership and deduplication that
the candidate rules are stated with, and they are here because the mirror spells those rules out
with `elemB`, `filterSome` and a fold instead of borrowing a library notion.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `memB_iff_mem` :1119 | `elemB l x = true ↔ x ∈ l` — the boolean membership test the mirror copies from Gleam agrees exactly with ordinary list membership | the bridge between "a branch took this way" and "this element is in that list"; the other three `elemB` rows are its one-directional forms |
| `elemB_pos` :1123 | if `x ∈ l` then `elemB l x = true` | turning a membership fact into a fact about a test |
| `elemB_not` :1127 | if `x` is not in `l` then `elemB l x` is not `true` | the contrapositive direction |
| `elemB_neg` :1131 | if `x` is not in `l` then `elemB l x = false` (needs `LawfulBEq`, i.e. that `==` behaves as equality) | rewrites a negative test to `false`, not merely to "not true" |
| `filterSome_eq_filterMap` :1139 | the mirror's `filterSome` is Lean's `List.filterMap` | lets the proofs use the library's lemmas about `filterMap` on a mirrored function |
| `mem_filterSome` :1152 | `b` is in the filtered list exactly when some `x` in the input produced it (`f x = some b`) | says what "dropped, because it was not a candidate" means: nothing survives that was not produced |
| `foldl_uniqueFrom` :1161 | dedup written as a left fold ("append it if not already seen") equals the file's recursive `uniqueFrom` | the two spellings of dedup are the same function; one of only two theorems whose axiom line is empty |
| `unique_eq_uniqueFrom` :1169 | `unique l = uniqueFrom [] l` | the same, started from an empty accumulator; the second empty axiom line |
| `nodup_append_single` :1172 | a duplicate-free list with one new element appended is still duplicate-free | the inductive step of "dedup produces no duplicates" |
| `nodup_uniqueFrom` :1182 | `uniqueFrom acc l` has no duplicates whenever `acc` has none | dedup actually dedups |
| `mem_uniqueFrom` :1195 | `x ∈ uniqueFrom acc l ↔ x ∈ acc ∨ x ∈ l` | dedup loses nothing |
| `uniqueFrom_append` :1217 | if `l` is duplicate-free and shares no element with `acc`, `uniqueFrom acc l = acc ++ l` | when nothing must be removed, dedup is concatenation — used where candidate lists are already known distinct |
| `uniqueFrom_eq_self` :1236 | dedup of a duplicate-free list, from the empty accumulator, is that list | the same fact in a form a proof can rewrite with |
| `nodup_unique` :1241 | `unique l` is duplicate-free, for every `l` | the general statement coherence and one-outcome-per-hole call |
| `unique_eq_self` :1245 | `unique l = l` whenever `l` is duplicate-free | an already-unique list is untouched by dedup |
| `unique_idem` :1249 | `unique (unique l) = unique l` | dedup twice is dedup once |

### Group A — the candidate list: names, origins, specificity (13, block `:1252`)

This block is thesis 0 ("the candidate list the mirror builds is the candidate list the rule
describes") and thesis 1 ("the two-tier specificity rule has exactly two outcomes").

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `nameEq_iff` :1259 | `nameEq a b = true ↔ a = b` — the mirror's name comparison is plain string equality | every name test in the candidate code can be read as equality of strings |
| `not_mem_of_not_elemB` :1261 | if the *negated* membership test says "absent", the element really is absent | handles the `!elemB …` spelling the mirror copies from Gleam |
| `candidates_eq` :1286 | the mirror's `candidates cls head scope exts` **is** "if any exact `<class>_<head>` entry is present keep only those, else keep all" — proved `:= rfl` | thesis 0's rule written as a function. `rfl` says the equality holds by how the function is defined: it pins the mirror to the rule's shape; it is not a derivation about the pass |
| `mem_scopeCandidates` :1292 | anything in the in-scope candidate list has a name the rule asked for, origin "in scope", and a binding in the scope list | first half of "every candidate comes from a real place" |
| `mem_tableCandidates` :1307 | anything in the published candidate list has a wanted name, appears in the external instance table under exactly that name, carries origin `published ref`, and its name is **not** taken in the scope | second half, plus: the published list is what the scope does not already provide |
| `t0_allCandidates_names` :1324 | every candidate's name is one of the two names the rule looks for — `<class>_<head>` or `<class>_any` | thesis 0, observable half: no third kind of name can enter the list |
| `t0_candidate_names` :1337 | the same, after the exact/blanket choice has been made | ditto, for the list `choose` actually consumes |
| `t0_allCandidates_origin` :1348 | every candidate came from a binding in scope, or from an entry of the external table with the reference that entry carries | thesis 0: candidates are not invented |
| `t0_candidate_origin` :1364 | ditto, for the filtered list | ditto |
| `t1_exact_hides_blanket` :1378 | if the candidate list contains the exact instance `<class>_<head>`, then **every** member of that list is that instance | thesis 1, and coherence's mechanism: an exact entry cannot compete with the blanket one, so the "two candidates" situation is unreachable in the mirror |
| `t1_blanket_only` :1395 | if it does not contain the exact instance, every member is the blanket `<class>_any` | the complementary half: the two-tier rule has no third outcome |
| `t2_shadowed` :1405 | a candidate whose origin is `published r` cannot also be bound in the scope | the two sources are disjoint, so one dictionary is never counted twice |
| `t2_published_name_shadowed` :1430 | the same, for the filtered candidate list | ditto at the level `choose` sees |

### Group B — what `choose` can return (8, block `:1443`)

These are the "report shapes": each possible outcome of the selection function is tied to a
fact about the candidate list and the unification that produced it.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `t2_ambiguous_shape` :1457 | if the answer is `Ambiguous(class, head, ids)` then the row unified, the candidate list has at least two entries, and the reported `ids` are exactly those entries' candidate ids | an "ambiguous" report is not a guess: it names the real candidate set, and it is about multiplicity only — the types were fine |
| `t2_missing_shape` :1511 | if the answer is `Missing(class, head)` then the row unified and the candidate list is empty | "no instance for this head" means the row was fine and nothing was found |
| `t0_notAMember_shape` :1564 | if the answer is `NotAMember(name, reason)` then for some head the candidate list is exactly one candidate, its name is the one reported, and `fitsF` on it returned `.no reason` | ties the report to a failed **fit** against a single candidate — the theorem behind "the row check, not the name, is what decides" |
| `t2_choose_success_singleton` :1618 | if the answer is a selection, then the candidate list for the head it selected is a one-element list, and the selection's class name, instance name and origin are that candidate's | every success names one real candidate, with its provenance |
| `solveStep_sizes` :1671 | processing one hole yields either exactly one selection or exactly one failure — the two lengths sum to 1 | a hole has exactly one outcome; nothing is silently dropped or double-counted |
| `t3_solveWalk_one_outcome` :1685 | over a list of holes, selections + failures = the number of holes | thesis 3's progress half: the solver accounts for every hole it was given |
| `t3_chooseF_deterministic` :1701 | `chooseF … = chooseF …`, proved `:= rfl` | **read honestly**: in Lean a function is a function, so equal arguments give equal results and this needs no argument at all. What it records is the *shape* — selection is a total pure function with no oracle and no hidden state. The bite of determinism is in `rewrite_pos` and the counting rows below, which say *where* a choice lands |
| `t3_elaborate_deterministic` :1706 | `elaborate … = elaborate …`, `:= rfl` | ditto, at the top of the pass |

### Group C — the rewrite pass, the fuel, and the naming index (21, block `:1711`)

Thesis 5 (hygiene), thesis 6 (termination of the pass' own recursion) and thesis 7 (the naming
index), plus the bookkeeping theorems that make determinism say something.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `findFirst_some_mem` :1781 | if `findFirst l p = some x` then `x ∈ l` | the search cannot invent an element |
| `findFirst_some` :1797 | and that element satisfies the predicate | what the search returns is what it was looking for |
| `replaceNode_snd` :1818 | replacing one node leaves the position counter as it was given | position bookkeeping is independent of what was written into the node |
| `rewrite_shape` :1831 | `shapeOf (rewrite e picks pos).1 = shapeOf e` — the tree's shape is unchanged | thesis 5: the rewrite replaces nodes in place; it never grows, shrinks or reorders a tree |
| `nodes_length_pos` :1854 | `(nodes e).length ≥ 1` | every node counts, so the position arithmetic means something |
| `rewrite_pos` :1865 | the counter after a rewrite is `pos + (nodes e).length` | thesis 3's real content: positions are exactly pre-order node indices, so the same selections land at the same positions every run |
| `nodes_length_lambda` :1880 | a lambda counts 1 plus its body | the counting equations the two rows above are proved by induction on |
| `nodes_length_apply` :1884 | an application counts 1 plus both sides | ditto |
| `nodes_length_let_` :1889 | a `let` counts 1 plus both halves | ditto |
| `rewrite_unchanged` :1896 | if no selection's position lies inside the tree's range, the tree comes back unchanged | a selection only touches the node it is addressed to |
| `rewrite_new_labels` :1971 | every label in the rewritten tree was already in the original, or is the instance name of a selection | thesis 5: the only names a rewrite can introduce are the chosen dictionary names |
| `no_gensym` :2030 | every label the rewrite could call "fresh" is a selection's instance name | the pass never generates a symbol — the gensym case is the one the pass' own limits list refuses to do ([`class_/elaborate.gleam:27-31`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)) |
| `rewrite_no_new_reference` :2048 | every published reference in the rewritten tree was already there, or comes from a selection's origin | the rewrite cannot conjure a module reference |
| `visitedCount_le` :2112 | the fuelled walk visits at most `(nodes e).length` nodes | thesis 6: the fuelled function cannot run away |
| `visitedCount_eq` :2135 | with fuel ≥ the number of nodes, it visits all of them | enough fuel means "no limit at all" |
| `rewriteF_pos` :2171 | the fuelled rewrite's counter is `pos + visitedCount fuel e` | fuelled and unfuelled bookkeeping agree |
| `rewrite_needs_no_fuel` :2205 | with fuel ≥ `(nodes e).length`, `rewriteF` is exactly `rewrite` | the fuel is a device for making the proof terminate, not a restriction on the pass |
| `solveWalkF_eq_solveWalk` :2240 | with fuel ≥ the number of holes, the fuelled solver is exactly the plain one | ditto, for hole solving |
| `solve_needs_no_fuel` :2260 | `solve` equals `solveF` run with fuel equal to the number of holes | the solver's bound is its own input size, so the fuel never binds |
| `instance_name_not_injective` :2275 | two *different* heads can produce the same instance name, by witness: `instanceName "showable" (recordHead ["x", "y"]) = instanceName "showable" (recordHead ["x_y"])` | thesis 7's warning half: a name is not a key. A record head with fields `x, y` collides with one whose field is literally spelled `x_y` |
| `t7_selection_uses_fits_not_names` :2283 | if `chooseF` succeeded then there is a store `s2` with `unifyWithBindingsF … = .ok s2` — the class row unified with the hole's type | thesis 7's guarantee half: a selection is evidence of a successful **fit**, so a colliding name cannot by itself pick a dictionary. Read it next to the row above |

Read as a whole: the file proves that the mirror's candidate list is the rule's list in every
name, origin and multiplicity it can observe; that every outcome of selection is a report with a
reason rooted in the candidate list and the row check; that the rewrite is a shape-preserving,
name-preserving, position-determining substitution; and that the fuel used to make all of this
provable does not change what the pass computes. Three `:= rfl` rows and 42 supporting lemmas are
part of that picture, not accidents in it.

## What a language has to satisfy, and what EYG satisfies

The question "what properties must a language like EYG satisfy?" has no single right answer,
because a language design *chooses* which properties it promises. What exists is a standard
catalogue, and this section walks it in the order a PLT reader would: the two halves of type
safety, then the properties an *elaboration* algorithm needs, then the properties a language
with type classes is usually asked for, then the ones EYG deliberately does not promise.
For each: what it means here, and whether it is proved in `formal/lean/Theorems.lean`, checked
somewhere else in this repository, or open.

Three vocabulary items first, because almost everything else is built from them.

- **Progress**: a well-typed program never gets stuck — one more step is always available.
- **Preservation** (a.k.a. *subject reduction*): a step of evaluation cannot change the type —
  if `e : τ` and `e → e'`, then `e' : τ`.
- **Canonicity**: every value of a type is a *canonical* one — for a record row, an actual
  `Extend` chain of fields rather than an unresolved variable or a row tail. It is the third leg
  of type safety: progress and preservation say a well-typed program keeps running and stays
  well typed; canonicity says what it computes is in the shape the type promised. It is named in
  this guide's open list and is not stated anywhere in the Lean file, because stating it needs
  the judgement layer described above.

Together they are the classic **type safety** sandwich: a well-typed program can run forever
(progress) and stays well typed while it runs (preservation), so a type error can never appear
as a runtime crash. Note the shape: safety is a theorem about *the language*, and it is proved
by induction on the typing derivation. Everything in `formal/lean/Theorems.lean` is one floor
below that — theorems about a *pass over the IR*, which is why they are conditional on the base
system rather than proofs of it.

### The catalogue

Two naming conventions meet in this table, and reading it wrong is the single most common way
to get confused. The **rows** are named by property in plain English. The **theorem names**
carry the file's own thesis numbers (`t0` selection by fit, `t1` exact beats blanket, `t2`
coherence, `t3` determinism, `t5` hygiene, `t6` fuel, `t7` naming) — there is no thesis 4.
The note `notes/formal-proof-plan.md` numbers the same theses differently (Progress 1,
Preservation 2, Determinism 3, Coherence 4, Hygiene 5, Termination 6, Naming 7), so "thesis 3"
means determinism in the Lean file and progress in the note. `formal/README.md` prints the whole
bridge table, with the line of every theorem. So when a row below says "`t3_solveWalk_one_outcome`",
read the row title as the claim and the name as the address in the file. One name can appear in
two rows — `t2_missing_shape` :1511 is both a report-shape theorem (thesis 2) and the "never
silent" half of progress — because the same lemma is used in two different proofs.

| property | what it would mean in EYG | status | where it lives |
| --- | --- | --- | --- |
| **Progress of the pass (half: one outcome per hole)** — the elaborator never gets stuck | `elaborate` returns `Ok` or a non-empty report, never silence and never a crash | **proved here** (half: one-outcome-per-hole) | [`Theorems.lean`](../formal/lean/Theorems.lean) `t3_solveWalk_one_outcome`, `solveStep_sizes`, `t2_missing_shape`; rules at [`notes/metatheory-class-dictionaries.md:171`](../notes/metatheory-class-dictionaries.md) |
| **Preservation for elaboration (only in half)** — rewriting does not break the type | the rewritten tree still type-checks | **half proved here, half checked** | the proved half is `t7_selection_uses_fits_not_names` :2283 — the name carries thesis 7's prefix, but the fact it supplies is the preservation half: a successful selection carries evidence that the class row unified with the hole's type. The other half is not a theorem. "Replay" means the implementation's last case runs inference *again* on the rewritten tree and returns `Unresolved` if it errors (`class_/elaborate.gleam:190-193`; the doc comment says "require the rewritten program to type-check", `:156-157`). That re-run is pinned by `accepted_programs_still_type_check_test` in [`packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam); rules at `metatheory-class-dictionaries.md:187` |
| **Determinism** — selection is a function | the same program and table always select the same dictionaries at the same positions | **proved here** | `t3_chooseF_deterministic`, `t3_elaborate_deterministic`, `rewrite_pos`, `nodes_length_pos/lambda/apply/let_`; pinned by `elaboration_is_deterministic_for_generated_programs_test`; `metatheory-class-dictionaries.md:222` |
| **Coherence / instance uniqueness** — one dictionary per (class, head) in a scope | a hole cannot have two candidate instances; exact entry hides the blanket one | **proved here, one scope only** | `t2_shadowed`, `t2_published_name_shadowed`, `t2_ambiguous_shape`, `t2_choose_success_singleton`; pinned by `an_exact_instance_hides_the_blanket_one_test`; `metatheory-class-dictionaries.md:240`. Cross-module ownership is **open** |
| **Hygiene** — no capture, no invented names | the rewrite adds no binder, no gensym label, no free variable | **proved here** | `rewrite_shape`, `rewrite_unchanged`, `rewrite_new_labels`, `no_gensym`, `rewrite_no_new_reference`, `replaceNode_snd`; pinned by `nothing_is_invented_for_generated_programs_test`; `metatheory-class-dictionaries.md:297` |
| **Termination of the pass** | every recursive mirrored function finishes on every input | **proved here for the pass' own recursion**; the base unifier's termination is **inherited from the Gleam code, not proved** — see "What the base system is" | `visitedCount_le`, `visitedCount_eq`, `rewrite_needs_no_fuel`, `solveWalkF_eq_solveWalk`, `solve_needs_no_fuel`; `metatheory-class-dictionaries.md:323`. Precision, in two sentences that do not contradict each other: **the walk functions that are mirrored** (`rewrite`, the hole solver) are proved to have a fuel that suffices for *every* input — `fuel ≥ (nodes e).length` (`rewrite_needs_no_fuel` :2205) and `fuel = holes.length` (`solve_needs_no_fuel` :2260) — and at that fuel the fuelled function is *equal* to the unfuelled one. **The unifier is mirrored too** (`unify.gleam#do_unify` :594, `#unify_with_bindings` :603), but
its fuel is an argument the theorems never bound, so no sufficing bound for it is proved
(obligation 3). |
| **Non-vacuity: selection is by fit, not by name (observable half only)** | the candidate list really is the rule's candidate set; a name collision cannot pick a wrong dictionary | **proved in half** (the observable half); the `↔` bridges are **open** | `candidates_eq`, `t0_allCandidates_names`, `t0_allCandidates_origin`, `t0_notAMember_shape`, `instance_name_not_injective`, `t7_selection_uses_fits_not_names`; pinned by `a_colliding_instance_name_is_refused_by_the_row_check_test`; `metatheory-class-dictionaries.md:332` |
| **Type safety of EYG itself** (progress + preservation of the *base* language) | a well-typed EYG program runs and stays well typed | **open — not proved anywhere in this repository**, machine-checked or otherwise; every theorem above is conditional on it | stated at [`notes/metatheory-class-dictionaries.md:381-383`](../notes/metatheory-class-dictionaries.md) ("The base system's own progress and preservation … are not proved anywhere in this repository, machine-checked or otherwise") |
| **Determinism of evaluation** — a program has one value | the same IR yields the same value in every implementation | **checked, not proved** | `spec/evaluation/core_suite.json`, `builtins_suite.json`, `effects_suite.json`, run by the runtimes; "Builtins must behave the same way for all implementations" ([`spec/README.md:96`](../spec/README.md)) |
| **Termination of evaluation** | every program halts | **deliberately not promised** — a design choice, not a gap | [`spec/README.md:109`](../spec/README.md) `fix` means "no guarantees about memory usage of a general EYG program"; `:112` claims "a program without `fix` is total an guaranteed to terminate" (the spec's own typo, quoted as written) — that conditional is itself **unproved**, and nothing in `spec/`, `formal/` or the tests tests it |
| **Canonicity** — a well-typed closed value has the shape its type promises | a value of a record row really is an `Extend` chain | **open** | nothing in `formal/`, `spec/` or the tests states it |
| **Class laws** — an instance satisfies the class's equations | `append` is associative for every `monoid` value | **outside the system by design** | "the row constrains the shape and the types of an instance, never its equations. There is no proposition layer" ([`notes/metatheory-class-dictionaries.md:352-353`](../notes/metatheory-class-dictionaries.md)); the two-tier plan lives in [`notes/classes-as-records.md`](../notes/classes-as-records.md) |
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
   "Faithfulness obligations (NOT machine-checked)" header, quoted in "What this proof does not
   check" below.
3. **The `↔` bridges of thesis 0.** `candidates_already_unique`, `choose_iff_select` and
   `elab_iff` do not exist in the file; only the observable half of "the mirror is the rules"
   is proved.
4. **Cross-module coherence.** Which module *may* provide a canonical instance is not
   implemented, so it cannot be proved; two published entries under one name are reported
   `Ambiguous`, and no program in the current language can print that report.
5. **The surface language.** No theorem connects source text to IR.
6. **A fuel that suffices for the unifier**, and termination of evaluation in general.
7. **Laws, deferred constraints, sub-constraints inside a dictionary**, canonicity,
   idempotence, compositionality.

These seven are not gaps of the same kind, and it matters which is which if you are deciding
what to work on next:

- **blocked by a missing layer** — items 1 and 3, and canonicity from item 7. The `↔` bridges
  cannot even be *stated* until the inductive judgements exist: "the sequent relations do not
  exist… the inductive `Prop`s of 'The sequent relations' — were not written"
  ([`notes/formal-proof-plan.md:809-813`](../notes/formal-proof-plan.md)). Base-system progress,
  preservation and canonicity all need that same floor.
- **not attempted at all** — items 5 and 6. No Lean definition of the parser exists, and no
  theorem bounds the unifier's fuel. Neither is a failed proof; they were never started.
- **settled by design, not by proof** — items 4 and 7's class laws. There is no proposition
  layer, so a class law is not expressible; the module-ownership rule that cross-module
  coherence would state is not implemented, so there is nothing to prove.

"Open" in this guide means *no proof exists in this repository*. It does not mean a proof is
expected, plausible, or planned; for two of these the thing being proved is not even a
well-formed statement yet.

Where a row says *checked*: in this repository that means a named Gleam test or a JSON suite
that the runtime executes. A test that passes is evidence, not a proof, and this guide does not
use one word for the other.

## A worked example, run end to end

Everything in this section was run in this repository at this revision, and the commands are
reproducible. The example is the smallest one that shows the pass doing its job: one class, one
instance the program already has in scope, one hole. No hub and no network are involved, because
an in-scope instance is just a binding.

**1. The class, as data.** `class` is not syntax, so the class is a JSON table (the format is
documented at [`class_table.gleam:9-27`](../packages/gleam_cli/src/eyg/cli/internal/class_table.gleam),
and the same monoid is spelled out pretty-printed at `:29-40`). These are the two files the
example uses, written out so the commands below can be run as they are:

```sh
cat > /tmp/monoid_table.json <<'EOF'
[{"label": "monoid", "parameter": 1, "tail": 2, "fields": [["empty", ["var", 1]], ["append", ["fun", ["var", 1], "empty", ["fun", ["var", 1], "empty", ["var", 1]]]]]}]
EOF

cat > /tmp/hole.eyg <<'EOF'
let monoid_int = {empty: 0, append: (a, b) -> { a }}
let sum_pair = (d, x, y) -> { d.append(x, y) }
sum_pair(monoid, 1, 2)
EOF
```

`parameter: 1` and `tail: 2` are the two quantified variables of the row: the class's parameter
`a` and the row's open tail. `fields` is the sugar described earlier — it expands to
`Record(RowExtend("empty", Var(1), RowExtend("append", (a, a) -> a, Var(2))))`.

**2. The program with a hole.** The dictionary exists as an ordinary binding named by the
convention `<class>_<head>`; the call site names the class instead of the dictionary:

```eyg
let monoid_int = {empty: 0, append: (a, b) -> { a }}
let sum_pair = (d, x, y) -> { d.append(x, y) }
sum_pair(monoid, 1, 2)
```

`monoid` is an unbound identifier — a hole, exactly as the layer map describes. `monoid_int` is
the in-scope dictionary. (The `append` here is a placeholder body: the pass checks a dictionary's
*shape and types*, never its equations, so a wrong body is not what this example is about.)

**3. What the parser alone produces.** The installed CLI has no `elaborate` command — `eyg`
`v0.1.0` answers `eyg elaborate /tmp/hole.eyg` with `error: no such file: /tmp/elaborate`,
because `elaborate` is not one of its commands. The pass is reachable from a branch-built CLI:

```sh
cat > /tmp/by_hand.eyg <<'EOF'
let monoid_int = {empty: 0, append: (a, b) -> { a }}
let sum_pair = (d, x, y) -> { d.append(x, y) }
sum_pair(monoid_int, 1, 2)
EOF

# parse the holed program and the same program with the dictionary written by hand
eyg parse /tmp/hole.eyg > /tmp/parse_hole.json        # 604 bytes
eyg parse /tmp/by_hand.eyg > /tmp/parse_byhand.json   # 608 bytes
```

The two parses differ in exactly one place — byte 158, where the hole version has `"l":"monoid"`
and the hand-written version has `"l":"monoid_int"` (the four extra bytes are those four
characters). Counting the two names in each file: `"monoid"` 1 → 0, `"monoid_int"` 1 → 2. That is
the whole distance between "a hole" and "a dictionary", at the IR level.

**4. Run the pass.** `--table` takes the JSON above; the command is documented in
[`cli/elaborate.gleam:1-24`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam):

```
cd packages/gleam_cli && gleam run --target javascript --module eyg_cli -- \
  elaborate --table /tmp/monoid_table.json /tmp/hole.eyg
```

stdout is exactly two lines. Line 1, verbatim (24 characters):

```
monoid int -> monoid_int
```

Line 2 is the rewritten program as one line of IR JSON, 608 bytes — too wide to print whole
here. Its first 133 characters, so you can recognise it:

```
{"0":"l","l":"monoid_int","t":{"0":"l","l":"sum_pair","t":{"0":"a","a":{"0":"i","v":2},"f":{"0":"a","a":{"0":"i","v":1},"f":{"0":"a",
```

and the byte that matters is byte 158, `"l":"monoid"` in the input's parse and `"l":"monoid_int"`
in the output's.

The report line is one per hole, spelled `<class> <head> -> <instance>`
([`cli/elaborate.gleam:11-13`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam), built by
`selection_line` at `:135-145`). With nothing after `monoid_int` because the origin is `InScope`:
a `Published` selection would print the reference too (`:141-144`). The head is `int` because the
head is read out of the *inferred type of the class parameter* — `canonical.head_of` at
[`class_/canonical.gleam:88`](../packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam),
called at [`class_/elaborate.gleam:292`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)
— and `IntegerHead` is spelled `int` (`head_name`, `class_/elaborate.gleam:606-614`), so the name the
rule asks for is `monoid <> "_" <> "int"` (`instance_name`, `:602-604`).

**5. What happened inside the hole.** The pass' own doc comment names the steps
([`class_/elaborate.gleam:258-261`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)):
"check the class entry, pin the class parameter to the type the program uses at this hole, and
pick the in-scope binding for that head". In this run:

| step | in the code (`fn choose`, `:262-328`) | in this example |
| --- | --- | --- |
| make a fresh monotype for the class parameter | `binding.mono(level, bindings)` :275 | a new meta takes the place of `a` (the table's `parameter: 1`) |
| instantiate the class's record row at it | `instantiate(class.dictionary, class.parameter, parameter, …)` :276-283 | the row is `{empty: a, append: (a, a) -> a, … open tail}` with `a` now that meta |
| unify that row with the type inference gave the hole | `unify.unify_with_bindings(row, type_, …)` :284 | succeeds; the failure branch is `ClassMismatch` :285-286 |
| resolve the parameter meta; if it is still a variable, refuse | `binding.resolve` :288, `t.Var(_) -> Error(Undetermined(…))` :289-290 | it resolved — `d.append(x, y)` with `x`, `y` integers forced it |
| read the **head** out of the resolved type | `canonical.head_of(parameter, bindings)` :292, `head_name` :293 | `IntegerHead`, spelled `int` |
| ask for the candidate names that head implies | `candidates(class.label, head, scope, externals)` :294 | `monoid_int` first; `monoid_any` only if it is absent |
| check the one candidate actually fits the row | `fits(only, row, …)` :297 | succeeds, so the selection is made; a `.no` here is what `t0_notAMember_shape` describes |

That is the "pinned class parameter" step: nothing in the program says `int`. The pass invents a
meta for the class parameter, lets inference's own typing of `d.append(x, y)` pin it, and reads
the head off the result — which is why `monoid_int` is the name the rule asks for here.

**The head is not written anywhere in the program.** Change only the two argument values, in the
same file, and add the matching dictionary:

```eyg
let monoid_int = {empty: 0, append: (a, b) -> { a }}
let monoid_string = {empty: "", append: (a, b) -> { a }}
let sum_pair = (d, x, y) -> { d.append(x, y) }
sum_pair(monoid, "a", "b")
```

Measured, same revision, same table:

```
monoid string -> monoid_string
```

(30 characters, where the `int` run's line was 24). Delete `monoid_string` and the same program
fails instead, with exit 1 and no rewrite printed:

```
error: missing dictionary 'monoid_string'
hint: define 'monoid_string' in scope, or 'monoid_any' for one that fits every type
```

That wording comes from `type_/binding/debug.gleam:103` (the `error:` line) and `:166-171` (the `hint:` line, in
`pub fn hint`, `:153`)
([`type_/binding/debug.gleam`](../packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam));
"no rewrite on failure, exit 1" is the command's stated behaviour
([`cli/elaborate.gleam:15-17`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam)). Two things to
take from it: the head — hence the name asked for — is a fact about the *types* inference found,
not about the text; and a `Missing` report names the dictionary the naming rule wanted, including
the blanket `monoid_any` fallback, which is exactly the shape `t2_missing_shape` :1511 pins (the
row unified, the candidate list empty).

**6. Compare it to the program a person would have written.**

```
cmp /tmp/elab_ir.json /tmp/parse_byhand.json   # identical, 608 bytes
```

The tree the pass produced is byte-for-byte the tree the parser produces for the hand-written
program. And against the *unfixed* parse, the only difference is at that same byte 158. So the
pass changed one node, in place, and it was the node the hole was.

**7. Which theorem covers which thing you just saw.**

| what you saw | the theorem that says it must happen |
| --- | --- |
| the name asked for was `monoid_int`, and only the two names `monoid_int` / `monoid_any` were ever candidates | `candidates_eq` :1286, `t0_allCandidates_names` :1324 |
| the in-scope `monoid_int` won, and nothing competed with it | `t1_exact_hides_blanket` :1378, `t2_shadowed` :1405 |
| the chosen candidate came from a real binding, and the selection carries its origin | `mem_scopeCandidates` :1292, `t2_choose_success_singleton` :1618 |
| one hole, one line of report, no failure | `solveStep_sizes` :1671, `t3_solveWalk_one_outcome` :1685 |
| only one node changed, and the tree shape is the same | `rewrite_shape` :1831, `rewrite_unchanged` :1896, `rewrite_pos` :1865 |
| the only new label is the dictionary's own name; no fresh symbol was minted | `rewrite_new_labels` :1971, `no_gensym` :2030 |
| the choice was earned by a type fit, not by name-matching | `t7_selection_uses_fits_not_names` :2283, `t0_notAMember_shape` :1564 |
| running it again on the same input gives the same bytes | `t3_elaborate_deterministic` :1706 (the `:= rfl` half), `rewrite_pos` :1865 (the positional half) |

What the example does **not** show: that the program is *correct*. `append` here ignores its
second argument, and no theorem cares — laws are outside the system by design
([`notes/metatheory-class-dictionaries.md:352-353`](../notes/metatheory-class-dictionaries.md)).
It also does not show the parser's role, or the `fields`/`tail` expansion: both sit before the
proved layer, as the next section spells out.

## What this proof does not check

The file itself says this, in a header that is deliberately impossible to miss. Quoted verbatim,
[`formal/lean/Theorems.lean:10-52`](../formal/lean/Theorems.lean):

```lean
## Faithfulness obligations (NOT machine-checked)

The correspondence between this file and the Gleam code is a cited reading of the
Gleam source, never a checked fact. The obligations:

1. `Reason` here has exactly the six cases the pass builds or matches
   (`error.gleam` has more); a reason outside that set is out of scope.
2. `Cid` is mirrored by `Nat`. A content identifier is opaque to the pass - it is
   only ever used as a dictionary key and inside `candidate_id` - so an opaque `Nat`
   stands for one. Its rendering in `candidate_id` is `Nat`'s, not `cid#to_string`.
3. The unifier is mirrored, bounded by a fuel the Gleam original does not have. Its
   termination is inherited from the Gleam code, not proved. `rewrite_needs_no_fuel`
   and `solve_needs_no_fuel` prove a fuel that suffices for every input for the walk
   functions; no such bound is proved for `unifyFuel`, the fuel threaded into the
   unifier. Monotonicity in the fuel is proved, so more fuel can never change the
   answer.
4. The binding store is an association list with distinct keys. `dictInsert` removes
   the old entry for a key and appends the new one, so `dictSize = List.length`
   matches `dict.size`; the order of keys is never observed by the pass.
5. `Mono` and `Poly` are the same Lean type `Ty`: a monotype is a `Ty` in which every
   `var` flag is `false`, which is what `canonical.gleam#to_poly` produces. Gleam
   `Result` is mirrored by `Sum` (`inl` = `Ok`, `inr` = `Error`), and
   `Result(x, Nil)` by `Option`.
6. Where the Gleam code diverges - `panic as "bad row"`, `panic as "bad effect"`,
   `panic as "missing row binding"`, and the `let assert Ok = dict.get(...)` of
   `binding.gleam#resolve` and `unify.gleam#do_occurs_and_levels` - the mirror is
   total and takes a written-out default branch. The mirror agrees with the Gleam
   code wherever the Gleam code does not diverge.
7. Gleam `Int` indices and levels are mirrored by `Nat`; the pass never makes one
   negative.
8. `Expr` stands for `ir/tree.gleam#Expression` with one constructor `other` for
   every node kind the pass does not inspect; `nodes` and `rewrite` reach those only
   through their `_` branch.
9. The base inference pass (`inference/levels_j/contextual.gleam`) is not mirrored.
   Its two results come in as the data `FirstPass` and `Check`, so `elaborate` below
   is a pure function of data.
10. `unify.gleam#do_unify` matches `Ok(binding.Unbound(level))`, where `level` is a
    pattern name that shadows the function's own `level`. The mirror reproduces that
    shadowing - it passes the binding's level to `do_occurs_and_levels`, not the
    caller's - and says so at the definition.
11. `FirstPass.tree` is `nodes(analysis.tree)` already flattened, and
    `FirstPass.original` is `nodes(analysis.original)`; the pass only ever walks
    those two lists.
```

Read them as what each one *permits*, because each is a place where the Lean object is not the
Gleam object:

| obligation | what a reader must not conclude |
| --- | --- |
| 1 | that a report the real pass can produce is covered, unless it is one of the six the mirror models |
| 2 | that anything about how a content identifier *prints* is proved — a `Nat` stands in for one |
| 3 | that the unifier terminates. It is inherited from the Gleam code; what is proved is that the fuel does not distort the answer |
| 4 | that key order in the binding store is irrelevant *to Gleam*; it is unobserved *by the pass*, which is what the mirror needs |
| 5 | that `Mono` and `Poly` are distinct objects in the mirror — they are one type, with a flag |
| 6 | that the mirror reproduces a `panic`. It takes a written-out branch instead; the two agree only where Gleam does not diverge |
| 7 | that negative indices were considered — they were ruled out by assumption |
| 8 | that the theorems cover what the pass does with node kinds it does not inspect — they cover them only as opaque leaves |
| 9 | that inference is proved anywhere. It enters as data, so every theorem is conditional on it |
| 10 | that a subtle shadowing in `do_unify` was fixed in the mirror — it was reproduced, and marked |
| 11 | that the pass re-derives node lists — it walks two lists someone else flattened |

Four more things are outside the file's claim, and they are not obligations so much as scope:

1. **No parser theorem.** Nothing says this source text means this IR. The worked example ran the
   parser and the pass side by side; that is a demonstration, not a proof. See "Surface language
   versus IR".
2. **No theorem about the class table's own sugar.** `fields`/`tail` is expanded by
   `decode_table` ([`class_table.gleam:74`](../packages/gleam_cli/src/eyg/cli/internal/class_table.gleam))
   before the mirror's `Class` ever appears.
3. **No laws, no propositions.** A theorem can tell you a dictionary has the right shape and
   types; nothing in EYG can tell you `append` is associative.
4. **No claim about the Gleam code's correctness.** The gate checks that 58 Lean theorems are
   proved with no `sorry` and no postulates. It does not check, and cannot check, that the Lean
   file describes `class_/elaborate.gleam`. That correspondence is carried by the `Mirrors
   <file>#<fn>` comments and the blob shas, and by a human reading both sides.

The seven-item open list in "The open list, in one place" is the same territory as a checklist;
this section is the version with the file's own words in it.

## Where to read next

1. This page, for the map and the vocabulary.
2. [`formal/README.md`](../formal/README.md) — the entry point at the proof itself: the
   reading order inside the Lean file, and the one command that re-asserts every number.
3. [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md) —
   the rules as judgements, and the seven properties in the form a PLT reader expects.
4. [`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md) — the measured plan: why
   Lean, the encoding conventions, the exact Lean statement of each thesis, and "What the
   file does not check".
5. [`formal/lean/Theorems.lean`](../formal/lean/Theorems.lean) — the file itself, read against
   ["The theorems, in words"](#the-theorems-in-words) and the worked example.

## Re-checking every number on this page

Written 2026-11-25 on branch `modula`. Every count on this page came from a command, and the
commands are here so a reader can re-measure instead of trusting the page. If one of these
prints a different number from the prose above, the page is stale: fix the page and the
`formal.proof-guide` claim in `docs/world/` in the same commit.

```sh
export ELAN_HOME=$HOME/.local/share/elan
sh formal/lean/check.sh                       # the gate; prints the 58/58/70 line

# the Lean file's own structure
wc -l < formal/lean/Theorems.lean             # 2366
grep -c '^theorem ' formal/lean/Theorems.lean # 58
grep -c 'Mirrors ' formal/lean/Theorems.lean  # 70
grep -c 'Measures ' formal/lean/Theorems.lean # 3
grep -cE '^def |^inductive |^structure |^abbrev ' formal/lean/Theorems.lean   # 76 + 16 + 7 + 7 = 106
awk '{L[NR]=$0} /^(def|inductive|structure|abbrev) /{d++;c=0; for(i=NR-1;i>=NR-4&&i>=1;i--) if(L[i]~/(Mirrors|Measures) /){c=1;break} if(c)cited++; else uncited++} END{print d,cited,uncited}' formal/lean/Theorems.lean   # 106 68 38
grep -cE '^theorem t[0-9]_' formal/lean/Theorems.lean                         # 16
awk '/^theorem /{ if (NR<1252) a++; else if (NR<1443) b++; else if (NR<1711) c++; else d++ } END{print a,b,c,d,a+b+c+d}' formal/lean/Theorems.lean   # 16 13 8 21 58
grep -nE '^theorem (candidates_eq|t2_missing_shape|rewrite_pos)\b' formal/lean/Theorems.lean   # 1286, 1511, 1865
grep -n ':= rfl' formal/lean/Theorems.lean    # 1290, 1704, 1709

# claims about other files
grep -rin 'class' packages/gleam_parser/src | wc -l                            # 0
grep -n '^## [1-7]\. ' notes/metatheory-class-dictionaries.md | cut -d: -f1   # 171 187 222 240 297 323 332 — the line the catalogue's seven `metatheory-class-dictionaries.md:NNN` citations point at
grep -n "The base system's own progress and preservation" notes/metatheory-class-dictionaries.md  # 381 — the start of the guide's 381-383 citation
grep -n 'the row constrains the shape' notes/metatheory-class-dictionaries.md                      # 352 — the start of the guide's 352-353 citation
grep -oE 'metatheory-class-dictionaries\.md:[0-9]+' guides/understanding_the_formal_proof.md | cut -d: -f2 | sort -u | tr '\n' ' '   # 171 187 222 240 297 323 332 352 381 — every line the guide cites in that note; this set must equal the nine line numbers the three greps above produce
grep -rin 'class' packages/gleam_ir/src | wc -l                                # 0
grep -n 'pub type Expression' packages/gleam_ir/src/eyg/ir/tree.gleam          # 16; constructors 17-43
grep -rn 'elaborate\.elaborate' --include='*.gleam' packages/*/src | grep -v '/build/'   # one hit, cli/elaborate.gleam:72
```

Two figures on this page cannot be re-derived by grep. The axiom distribution in
"What `#print axioms` audits" comes from elaborating the file (`lean formal/lean/Theorems.lean`,
then counting the printed lines), and the timings and the worked example's byte counts are
measured on this host at this revision — they are labelled as such where they appear.
