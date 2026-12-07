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
needs nothing new ([`guides/class_dictionaries.md`](../guides/class_dictionaries.md)):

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
function.** It is not a statement about running a program. The pass is reached from the CLI
only under one flag, `--classes <table>`: `eyg elaborate` always runs it, and `eyg run`,
`eyg eval` and `eyg check` run it only when they are given a table, never without one. The
`eyg` binary installed on this host (`eyg --version` → `eyg v0.1.0`) has neither the flag nor
an `elaborate` subcommand, so on this host no command runs the pass at all.

## The layer map

An EYG program passes through these layers. The proof covers exactly one of them.

| # | layer | what it is | where it lives | proved here? |
| --- | --- | --- | --- | --- |
| 1 | **surface text** | EYG source as characters | [`packages/gleam_parser/src/eyg/parser/parser.gleam`](../packages/gleam_parser/src/eyg/parser/parser.gleam) (647 lines) — its own grammar, emitting `ir.` constructors directly | **no** |
| 2 | **the IR** | the whole language: 21 expression constructors, one per node kind | [`packages/gleam_ir/src/eyg/ir/tree.gleam:16`](../packages/gleam_ir/src/eyg/ir/tree.gleam) `pub type Expression(m)`, constructors at lines 17–43 | not as a *language*; the pass' view of it is mirrored (`Expr` in the Lean file) |
| 3 | **the spec** | the IR in JSON, plus executable suites that pin what each built-in returns | [`spec/README.md`](../spec/README.md), `spec/ir_suite.json`, `spec/evaluation/{core,builtins,effects}_suite.json` | **no** — the suites are run, not proved |
| 4 | **elaboration: the class pass** | rewrite the IR's class holes to dictionary bindings, before inference | [`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam) — `elaborate at 1136, `nodes at 974, `rewrite at 1000 | **yes — this is the layer the proof is about** |
| 5 | **inference** | Hindley–Milner-style inference over the IR, with effects | [`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`](../packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam) | **no** — it enters the proof as *data* (see "What the base system is") |
| 6 | **evaluation** | running the program | `packages/gleam_interpreter`, `packages/loam`, `packages/gleam_compiler` | **no** |

Two things the **yes** in column 5 does not mean. It means a Lean function mirrors that Gleam
function and theorems about it are proved — not that the theorems run on programs you can run,
and not that the mirror was checked against the Gleam code (it was not; that is obligation 1).
And layer 4 is currently *not* on the path a program takes unless the program is run with the
opt-in flag: the pass is not called by `eyg run`, `eyg eval` or `eyg check` when no class
table is given. Both halves of that are spelled out immediately below.

The pass is called from exactly one place in the whole source tree:

```
grep -rn 'elaborate\.elaborate' --include='*.gleam' packages/*/src | grep -v '/build/'
# packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam:122:  system.Done(elaborate.elaborate(tree, classes, context, references, instances))
```

which is `opt_in.elaborate_tree`, the one function every command that runs the pass calls.
`eyg elaborate` is the command whose whole job is the pass
([`packages/gleam_cli/src/eyg/cli/elaborate.gleam:2`](../packages/gleam_cli/src/eyg/cli/elaborate.gleam)):
"This is the command whose whole job is the pass. `run`, `eval`, `check`, `compile`, `parse`
and `script` also run it, but only when the caller gives them a class table with `--classes`;
without the flag they never touch it." So the proved layer is a pass that today sits *beside*
the pipeline, entering it only under the flag.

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
| the five the walk reaches | `Variable`, `Lambda`, `Apply`, `Let`, `Reference` | `var`, `lambda`, `apply`, `let_`, `reference` ([`Theorems.lean:386-390`](../formal/lean/Theorems.lean)) | yes — a `Variable` at a hole position is replaced, a `Reference` is built from a published dictionary |
| the other sixteen | `Binary`, `Integer`, `String`, `Tail`, `Cons`, `Vacant`, `Empty`, `Extend`, `Select`, `Overwrite`, `Tag`, `Case`, `NoCases`, `Perform`, `Handle`, `Builtin` | `other : Nat -> Expr`, one opaque value per kind (obligation 8) | no — `nodes` and `rewrite` reach them only through their `_` branch, so they are leaves |

A `Select` or `Overwrite` node, for instance, is real IR that a program can contain, but the
class pass never looks inside it. "The theorems cover all 21 node kinds" therefore means
"they cover all 21 as *shapes*, and they say the sixteen un-inspected ones are untouched" —
not that the pass understands them. That is also why `rewrite_shape` and `rewrite_unchanged`
are stated over `Expr` rather than over a smaller type: the claim is that no node outside the
five can be created, removed or renamed.

One more shade, and it is a limitation rather than a wording problem: the catch-all is
`other : Nat -> Expr` ([`Theorems.lean:390`](../formal/lean/Theorems.lean)), and nothing in the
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

> The intermediate representaion [sic] of EYG is the stable interface for the language.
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
    `bindings : Store`, `level : Nat` ([`Theorems.lean:1052-1056`](../formal/lean/Theorems.lean)) —
    what the first inference run returned, already flattened into node lists (obligation 11).
    An `ANode` is a node together with the type and the reason inference found for it, and that
    is what the pass reads to recognise a hole and to read the pinned class parameter's type.
  - `Check` is a structure with one field, `errorsOf : Expr -> List (Expr × Reason)`
    ([`Theorems.lean:1061-1062`](../formal/lean/Theorems.lean)), standing for "run inference again
    on this tree and here are the errors it reports".
  Faithfulness obligation 9 in the file's header is explicit about this, and neither of these is
  an `axiom` or a `variable`: they are arguments, which is exactly why the base system is a
  hypothesis of the theorems instead of something the file assumes.

Every type in the pass' signature is one of these, so no theorem paraphrase has to be guessed
at:

| name in the signature | what it is in the Lean file |
| --- | --- |
| `Expr` | `var`, `lambda`, `apply`, `let_`, `reference`, `other : Nat -> Expr` ([`Theorems.lean:385-391`](../formal/lean/Theorems.lean)) |
| `Ty`, `Mono`, `Poly` | one type `Ty` carrying a `var` flag; `Mono` and `Poly` are abbreviations for it (`:170-171`, obligation 5) |
| `Class` | `label : String`, `parameter : Nat`, `dictionary : Poly` (`:637`) — a declared class, already expanded |
| `Head` | nine constructors (`:308-317`) — the head of the pinned type: `intHead`, `stringHead`, `binaryHead`, `listHead`, `funHead`, `promiseHead`, `recordHead : List String -> Head`, `unionHead : List String -> Head`, `openHead` |
| `FirstPass` | the four fields above (`:1035-1039`) |
| `Check` | one field, `errorsOf : Expr -> List (Expr × Reason)` (`:1044-1045`) |
| `Refs` | `List (Nat × Poly)` (`:799`) — published dictionaries keyed by a `Nat` standing in for a content id (obligation 2) |
| `External` | `name : String`, `reference : Ref` (`:755`) — a dictionary the caller has to supply |
| `Selection` | `className`, `inst`, `head`, `origin : Origin` (`:761`), where `Origin` is `inScope` or `published : Ref -> Origin` (`:743`) — one hole's chosen dictionary |
| `Failure` | nine constructors: `missing`, `ambiguous`, `undetermined`, `classMismatch`, `notAMember`, `classIllFormed`, `unresolved`, `malformed`, `stuck` (`:771`); `stuck` is mirror-only and reports fuel exhaustion. It is not a contradiction with "the pass never gets stuck": thesis 6 (`rewrite_needs_no_fuel`:2890, `solve_needs_no_fuel`:2945) proves that at the fuel which reaches every node the fuelled function is *equal* to the unfuelled one, and the unfuelled one has no `stuck` branch — so `stuck` cannot occur at that fuel |
| `Reason` | six constructors (`:387-393`), the subset of `error.gleam`'s the pass can produce (obligation 1): `missingVariableName : String -> Reason`, `missingReference : Ref -> Reason`, `typeMismatch : Ty -> Ty -> Reason`, `missingRow : String -> Reason`, `recursive : Reason`, `sameTail : Ty -> Ty -> Reason` |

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
without changing the answer: `visitedCount_le`:2797 and `visitedCount_eq`:2820 show the fuelled
walk visits at most as many nodes as there are, and all of them once the fuel reaches that
number; `rewrite_needs_no_fuel`:2890 and `solve_needs_no_fuel`:2945 then show that with enough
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
# OK formal/lean: 126 theorems, 126 #print axioms lines, 89 citation lines,
#   0 sorry/axiom/variable/native_decide/trust, 0 sorryAx
```

Two warm runs of that command on this host timed 5.8 s and 6.9 s of `real` time, because the
build directory was already warm; a cold build (after clearing `LEAN_CACHE_DIR`) measures
150–240 s ([`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md)). Lean was chosen over
Rocq, Agda and Isabelle for a practical reason rather than a logical one: the pass is written in
a style that ports to plain Lean 4 with no library at all, and the comparison itself is in the
same note. The file is 3711 lines and holds 109 `def`s, 7 `abbrev`s, 23 `inductive` declarations, 9 `structure`s and 126 `theorem`s
(`wc -l < Theorems.lean`, `grep -c '^def '`, `grep -c '^inductive '`, `grep -c '^theorem '`).
It depends on nothing: the header says "plain Lean 4 (no mathlib)"
([`Theorems.lean:4`](../formal/lean/Theorems.lean)), and `grep -c '^require' lakefile.lean`
prints `0`.

### The one design choice that explains the rest: functions first, judgements on top

A textbook type-system proof starts by *declaring the judgement as an inductive relation*:

```lean
inductive Select : Nat -> Nat -> List Class -> Scope -> Externs -> Refs -> Candidate
    -> Ty -> Store -> Prop
  | inScope : ... -> Select fuel lvl classes scope exts refs cand ty store
```

one constructor per rule in [`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md),
and then every theorem is proved *by induction on the derivation* and read by *inversion* -
"the last rule used was this one, so its premises hold".

`Theorems.lean` mirrors Gleam code, and Gleam code computes, so the rules were first written
as **functions**: `candidates`, `choose`, `solve`, `rewrite`, `elaborate` are `def`s written
case-for-case against the Gleam functions, and every theorem is an equation about the value
those functions return. That is a proof about an *algorithm*.

The judgement floor is now in the same file. Six relations, one rule each, sit under
"the judgement layer" ([`Theorems.lean:1480`](../formal/lean/Theorems.lean)):

| relation | header at | rule it copies |
| --- | --- | --- |
| `WellFormed : Class -> Prop` | `:1492` | `(WellFormed)`, note `:88` |
| `Pin : Nat -> Nat -> Scope -> Store -> Class -> Ty -> Store -> Ty -> Prop` | `:1503` | `(Pin)`, note `:104` |
| `Index : Scope -> Externs -> String -> String -> List Candidate -> Prop` | `:1516` | `(Index)` and `(Specificity)`, note `:120` and `:124` |
| `Fits : Nat -> Nat -> Candidate -> Ty -> Scope -> Refs -> Store -> Prop` | `:1535` | `(Fits)`, note `:153` |
| `Select : Nat -> Nat -> Classes -> Scope -> Externs -> Refs -> Candidate -> Ty -> Store -> Prop` | `:1547` | `(Select)`, note `:129` |
| `Elab : fuel -> Classes -> FirstPass -> Refs -> Externs -> Check -> Expr -> Expr -> List Selection -> Prop` | `:1563` | `(Elab)`, note `:160` |

Every one of them carries a `Rules notes/metatheory-class-dictionaries.md:NNN (RuleName)`
citation, and the gate re-derives those line numbers against the live note. `(Var)`,
`(Hole)` and `(Let)` are deliberately *not* relations: in the note they are hypotheses about
the input, not rules with a conclusion to induct on, so they stay as assumptions.

A relation cites the **note**, never a Gleam function. That is the difference between a
`Mirrors` line and a `Rules` line: a `Mirrors` line is a claim about code nobody can check
with a tool, and a `Rules` line is a claim about a document in this repository, which the
gate *can* check.

Then the bridges say the two presentations agree, one per relation: `wellFormed_iff`:1609,
`pin_iff`:1631, `fits_iff`:1644, `index_iff_candidates`:1671, `choose_iff_select`:1703 and
`elab_iff`:1794 are each an `↔` between a derivation and the value the mirrored function
computes; `candidates_already_unique`:1691 is the equality that stops the candidate list's
`unique` from hiding a second match. None is proved by `rfl`. That matters: `rfl` would say the
relation and the function are *the same definition*, which is not true and would not survive
a change to either. Each bridge is a proof that a computation and a set of rules pick out
exactly the same cases - the reader has to see the argument, not a reduction.

Before these bridges, a statement like "the candidate list has no duplicates" (`thesis 0`)
was a fact about a function, and a rule system that could not be named could not contradict
it. Now the same fact is stated twice - once as a derivation and once as a return value -
and the `↔` is what makes the two readings interchangeable.

What that choice buys and costs:

| | with inductive judgements alone | with this file's functions *plus* the bridges |
| --- | --- | --- |
| what a theorem reads like | "if this derivation exists, then ..." | "a derivation exists exactly when this function returns this" |
| how you case-split | inversion on the last rule applied | `cases` / `match` / `rcases` on the data (113 / 72 / 20 occurrences) |
| can you run it | no | yes: the mirror is executable, so a reader can feed it the same data the Gleam pass gets |
| what you cannot state yet | - | anything that needs the *base* inference pass: canonicity, the second pass never failing |

The open halves are listed in the Lean file's own header under "The judgement floor: what
the relations prove, and the halves they do not", in [`formal/README.md`](../formal/README.md)
and in the guide's open list below.

### The seven rules, written out

The relations above cite rules by line number. Here they are, copied verbatim from

[`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md), which is
the source: the note is what the relations were written against, `check.sh` re-reads these
exact lines on every run, and this claim's gate compares the numbers the two documents
cite against the numbers the note currently has. Each block names the note line its label
sits on — the same number the Lean `Rules …` citation carries, plus the range of note lines the
block was cut from. So a reader who wants to check a `Rules
notes/metatheory-class-dictionaries.md:129 (Select)` citation can compare this copy against the
note line by line. What the page cannot do is prove the copy is current; that is the gate's job.
`sh formal/lean/check.sh` re-reads those exact note lines, so if the rules move it fails before
the proof does.

**`(WellFormed)` — a table entry is only usable if its parameter is pinned to its row** — label at `notes/metatheory-class-dictionaries.md:88`; the block spans note lines 87-89

```
   a occurs inside r          a differs from every row-tail index of r
  -------------------------------------------------------------------   (WellFormed)
   class c(a) { r } is instantiated at a hole; otherwise IllFormedClass(c, problem)
```

**`(Pin)` — instantiate the class row at the hole and unify, which pins the parameter** — label at `notes/metatheory-class-dictionaries.md:104`; the block spans note lines 101-107

```
   Γ ; θ ⊢ c ⇓ α ; θ₀ ; Error(MissingVariable(c))      class c(a) { r } ∈ C
   p fresh                                        (α is the hole's annotation)
   r* = instantiate(r, a := p)
   θ₁ = unify(r*, θ₀ α)                                (Pin; failure -> ClassMismatch)
   τ = resolve(p, θ₁)
  --------------------------------------------------------------------------
   the class is being used at τ
```

**`(Index)`, `(Specificity)` and `(Select)` — which instances are visible, which one wins, what selection means** — labels at `notes/metatheory-class-dictionaries.md:120`, `notes/metatheory-class-dictionaries.md:124` and `notes/metatheory-class-dictionaries.md:129`; the block spans note lines 118-130

```
   τ = h            h a head constructor          k = instance_name(c, h)
   matched(Γ, c, h) = [k, c_any] ∩ Γ, de-duplicated, in scope order
  ------------------------------------------------------------------------   (Index)
   matched = [m₁ … mₘ]

   k ∈ [m₁ … mₘ]      candidates = [k]
  ----------------------------------------------------------------  (Specificity)
   k ∉ [m₁ … mₘ]      candidates = [m₁ … mₘ]

   candidates = []                 -> Missing(c, h)
   candidates = [i₁], fits fails   -> NotAMember(c, i₁, reason)
   candidates = [i₁], fits ok      -> C ; Γ ; θ₁ ⊢ c ▹ i₁ @ h        (Select)
   candidates = [i₁ … iₙ], n > 1   -> Ambiguous(c, h, [i₁ … iₙ])
```

**`(Fits)` — the chosen dictionary's own type really does fit the row** — label at `notes/metatheory-class-dictionaries.md:153`; the block spans note lines 151-154

```
   (i, σ) ∈ Γ, first such                                   (the same (Var) lookup)
   d = instantiate(σ)                    unify(r*, d) succeeds
  ---------------------------------------------------------------------------      (Fits)
   fits(i, r*, Γ) = Ok
```

**`(Elab)` — the whole pass: select, rewrite, re-check** — label at `notes/metatheory-class-dictionaries.md:160`; the block spans note lines 158-161

```
   C ; Γ ; θ ⊢ c ▹ i @ h        e' = e[hole at pre-order position p := Var i]
   ⊢ e' ✓  (second inference pass, all_errors = ∅)
  ----------------------------------------------------------------------------     (Elab)
   C ⊢ e ⇒ e' ; {…}
```

Reading them: `Γ` is the scope (a list of `label : Poly(τ)`, innermost binding first), `θ` is
the unification store, `C` the class table, `⊢` "given these premises", `⇓` "infers this
annotation", `▹` "selects this instance for this hole", and `e[position := node]` the pre-order
rewrite the pass performs. `(Pin)`'s label rides on its unification premise rather than on its
own line, which is the same reason the Lean relation `Pin` is indexed by the run's `fuel` and
level instead of being named after a function: it is a step of `choose`, not a function.

Two of the rules are recent additions and the note says so where it explains them: `(WellFormed)`
is the table-entry side condition, added 2026-11-22 (note
`notes/metatheory-class-dictionaries.md:92`), and `(Specificity)` — an exact instance hiding the
class' blanket entry — is why `Index` has two constructors and not one (note
`notes/metatheory-class-dictionaries.md:133`).

That is the whole rule system the file mirrors. Nothing in `formal/` adds a rule, and the gate
counts the seven names: a rule that stopped being cited, or a cited line that stopped carrying a
rule, fails `sh formal/lean/check.sh`.

### Reading a theorem without tactics

A theorem in this file has one of two shapes:

```lean
theorem candidates_eq (cls head : String) (scope : List (String × Poly)) (exts : List External) :
    candidates cls head scope exts = … := rfl        -- :1307, proved by `rfl`

theorem t3_chooseF_deterministic {fuel : Nat} {c : Class} {t : Mono} …      -- :2280
```

Read it as: the names in `()` are inputs you must hand over, the names in `{}` are inputs
Lean works out from the statement; then comes the proposition; then `:= rfl` ("this is true by
computation, both sides reduce to the same thing") or `:= by` followed by tactics.

Tactics are just named reasoning steps, and this file uses a small set. Counted by `grep` over
the file:

```
grep -oE '\b(by|simp|induction|omega|cases|intro|exact|rw|refine|have|constructor|apply|rcases|match|by_cases)\b' \
  Theorems.lean | sort | uniq -c | sort -rn
# 290 simp, 195 by, 159 exact, 113 cases, 98 rw, 72 match, 72 have, 61 intro, 49 apply,
# 36 omega, 20 rcases, 19 induction, 13 by_cases, 11 constructor, 2 refine
```

(These are word counts, so a `match` or `have` written in a term counts too — the point of the
number is only that the vocabulary is tiny.) Enough to read every proof here:

- `rfl` — both sides compute to the same value.
- `simp` — rewrite with the equations of the definitions above, repeatedly. Most `simp` steps
  in this file are "this is true because `unique` and `filterSome` are defined this way".
- `rw [a, b]` — replace subterms using the equalities `a`, `b`.
- `induction … with | nil => … | cons a t ih => …` — structural induction on a list or a
  `Expr`; `ih` is the induction hypothesis, `generalizing acc` re-generalises an accumulator
  so the induction is strong enough (`foldl_uniqueFrom, 1199-1193).
- `cases` / `rcases` / `match` — take the possible shapes of a value one at a time; the
  substitute for inversion.
- `omega` — arithmetic on `Nat`, used for the fuel bounds.
- `intro` / `exact` / `apply` — the natural-deduction basics: assume the hypothesis, finish
  with this term, or reduce this goal to the conclusion of that lemma.
- `by_cases h : p` — either `p` or `¬p`; 13 uses, and this is where `Classical.choice` enters
  a proof.

#### A whole proof, annotated

The vocabulary above is enough to read this, the hygiene theorem that says the rewrite never
changes the tree's shape ([`Theorems.lean:2545-2546`](../formal/lean/Theorems.lean)). Its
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
  (`:374-379`): `var`, `reference`, `other`, `lambda`, `apply`, `let_`. The 21 node kinds of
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
lines, e.g. `Shape at 2318), which is what makes `==` on them a `Bool` — the same
structural equality Gleam uses.

### What a `Mirrors <file>#<fn>` citation commits to

There are 70 lines containing `Mirrors `, 3 containing `Measures ` — 73 code citations — and 6
containing `Rules notes/metatheory-class-dictionaries.md:`, one line per judgement relation; the
`Index` line names two rules, so six lines carry seven rule citations. The gate re-derives nine
note line numbers — the seven rule lines (`(WellFormed)` 88, `(Pin)` 104, `(Index)` 120,
`(Specificity)` 124, `(Select)` 129, `(Fits)` 153, `(Elab)` 160) plus the note's `Progress` (171)
and `Preservation` (187) headings, which the progress and preservation comments cite — and checks
each one still holds that rule or heading in the live note. There are
126 top-level declarations: 90 `def`, 22 `inductive`, 7 `structure`, 7 `abbrev`. A citation line
is therefore *not* one per definition, and the arithmetic closes like this (both commands are in
the re-check section at the end of this guide):

```sh
awk '{L[NR]=$0}
     /^(def|inductive|structure|abbrev) /{ d++; c=0
       for (i=NR-1; i>=NR-4 && i>=1; i--) if (L[i] ~ /Mirrors |Measures /) { c=1; break }
       if (c) cited++; else uncited++ }
     END{print d, cited, uncited}' formal/lean/Theorems.lean     # 126 68 58
```

So 68 declarations are cited directly and 58 are not. (A `grep -B4 … | grep -c` gives 66: that
counts *marker lines* that sit within four lines above some declaration — 73 marker lines in all,
66 of them attached to a declaration, 7 attached to a theorem or a group header instead — and a
marker line can serve two declarations, so it is not a count of declarations. Use the `awk` above.)
Of the 58, the largest share sit in a group
whose header names the Gleam function in prose instead of with a marker — the six `choose` pieces
under the comment at :886-892, the five Group A helpers under the header at :1273, the
`Shape`/`shapeOf`/`labelsOf`/`refsOf`/`freshLabels`/`inRange`/`visitedCount` measuring block at :2301-:2345, inside the Group C block that starts at :2290. The remainder are result types of
a cited function (`Reason :399, `URes :412, `OccStep :426, `RowRes :464, `EffRes :506,
`Step`:561, `FitRes`:865, `Walk`:1100) or helpers written only so a theorem can be stated at
all. Each of the twelve the file calls out by name is checkable by opening the file at the line
given and reading upward: `Reason :399 and `URes :412 (result types of cited
functions), `chooseStore1`:923, `chooseResolved`:927 and `chooseHead`:930 (all six `choose`
pieces are introduced by the group comment at :886-892, which quotes
`class_/elaborate.gleam:275-293`), `rewriteF`:1023 (the fuelled twin of a cited function,
obligation 3), `abbrev Hole` :1060 (a pairing of what the cited `hole at 1066 returns), and
`wantedNames`:1310 … `allCandidates`:1326 (introduced by the Group A header at :1273). The
rule the file follows is one citation per *mirrored Gleam function*; a helper that only exists to
make a theorem expressible is either cited with `Measures` or says so in words.

A citation has two forms, and they commit to different things:

```lean
-- Mirrors `class_/elaborate.gleam#join` (blob a33ffc62fd6e04d0492053e934cc389136e38d1e).  -- :146
-- Measures `class_/elaborate.gleam#rewrite` (blob a33ffc…, the shape the walk should      -- :2290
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
sources side by side. The gate counts the citation lines ([`check.sh:86`](../formal/lean/check.sh)),
and since 2026-11-26 it checks the sha half of every one of them: the cited sha must equal
`git hash-object` of the file the citation names ([`census.sh:47`](../formal/lean/census.sh)
recomputes the hash, [`census.sh:48`](../formal/lean/census.sh) compares it and fails the run).
What no tool can check is the other half — whether the Lean definition reads the Gleam function the
way the comment says it does. The obligations that comparison has to satisfy are listed in the
file's own header
under the heading "Faithfulness obligations (NOT machine-checked)" ([`Theorems.lean:10`](../formal/lean/Theorems.lean),
eleven numbered items, `:10-64`), each ending with a `[discharged: kind name]` tag, and they are re-listed in
[`notes/formal-proof-plan.md`](../notes/formal-proof-plan.md).

### How the 126 theorems group

The same 126 theorems are cut three ways on this page: by file block (16/13/0/11/4/8/4/8/24/4/31/3),
by name family (16/21/27/6/26/27) and by the property they serve in the catalogue. Whenever a
number like 16 or 31 appears, check which cut it is; the cuts overlap and none of them is a
thesis.

The file's own section headers divide it, and the count of `^theorem ` lines inside each
header is 16 + 13 + 0 + 11 + 4 + 8 + 4 + 8 + 24 + 4 + 31 + 3 = 126:

| block | header at | what is in it | theorems |
| --- | --- | --- | --- |
| the mirror: helpers, types, store, `binding`, `canonical`, `ir/tree`, `error`, `unify`, `elaborate`, `nodes`/`rewrite`, the pass | `:122`, `:185`, `:240`, `:343`, `:376`, `:399`, `:413`, `:656`, `:967`, `:1040` | definitions only - lines 122-1150 of 3711, close to a third of the file | 0 |
| "The list lemmas the theses lean on" | `:1156` | list, membership and `unique` facts the later proofs call | 16 |
| "Group A - the candidate list: names, origins, specificity, coherence" | `:1295` | thesis 0 (the observable half), thesis 1, thesis 2 | 13 |
| "The judgement layer: the sequent relations" | `:1485` | six `inductive ... -> Prop` relations, no theorems | 0 |
| "The bridges: the rules and the functions are the same thing" | `:1598` | the `↔` between each relation and its function | 11 |
| "Progress and preservation, stated as judgements" | `:1820` | the two provable halves, over `Elab` | 4 |
| "Non-vacuity: literal witnesses" | `:1881` | a concrete input for which each relation fails, or holds | 8 |
| "The guide's two programs, as literals" | `:1942` | the worked examples from `guides/class_dictionaries.md` as `Expr` values | 4 |
| "Group B - what `choose` can return" | `:2044` | the report shapes (thesis 2) and one-outcome-per-hole (thesis 3's progress half) | 8 |
| "Group C: the rewrite pass (theses 5 and 6) and the naming index (thesis 7)" | `:2312` | shape/hygiene, fuel, the IR tree itself, and selection-by-fit | 24 |
| "Idempotence: running the pass on its own output changes nothing" | `:2990` | `rewrite` with no picks is the identity, and elaborating an already-elaborated program returns it with no selections | 4 |
| "`inference/levels_j/contextual.gleam` - the report side of inference" | `:3048` | the context and analysis records, the reason resolver, the report builder, the expected-type check and the reference loop, plus progress and preservation over derivations for that half | 31 |
| "What the obligations leave to a theorem" | `:3554` | the three header obligations whose claim could be written inside the mirror instead of in prose | 3 |
| "The audit block" | `:3582` | one `#print axioms` line per theorem, in the order the theorems are stated | - |

The counting command, run here:

```
awk '/^theorem /{ if (NR<1156) a++; else if (NR<1295) b++; else if (NR<1485) c++;
     else if (NR<1598) d++; else if (NR<1820) e++; else if (NR<1881) f++;
     else if (NR<1942) g++; else if (NR<2044) h++; else if (NR<2312) i++;
     else if (NR<2990) j++; else if (NR<3048) k++; else if (NR<3554) l++; else m++ }
     END{print a+0,b+0,c+0,d+0,e+0,f+0,g+0,h+0,i+0,j+0,k+0,l+0,m+0,a+b+c+d+e+f+g+h+i+j+k+l+m}' Theorems.lean
# 0 16 13 0 11 4 8 4 8 24 4 31 3 126   (the first column is the definitions blocks)
```

The same 126 split a second way, by what the *names* are for. The seven families below cover
every theorem exactly once - the command after the table proves it - but a family is a naming
family, not a thesis: the `rewrite` family contains the fuel theorems and the determinism
theorem, so use this table to find a theorem, never to group theses. Each count is a
`grep -cE` at this revision:

| family | how they are named | count |
| --- | --- | --- |
| named for a thesis | `t0_` 5, `t1_` 2, `t2_` 5, `t3_` 3, `t7_` 1 - `grep -cE '^theorem t[0-9]_'` prints 16 | 16 |
| list and membership lemmas | `memB_*` 1, `elemB_*` 3, `filterSome*` 4 (one in the list block, `filterSome_eq_filterMap`, and three in the inference report block), `mem_filterSome` 1, `mem_uniqueFrom` 1, `unique*` 5, `nodup*` 5 (`nodup_allCandidates` and `nodup_filter` sit with the bridges in the file but are named here), `foldl_uniqueFrom` 1 | 21 |
| rewrite, hygiene, fuel and IR-tree facts | `findFirst` 2, `replaceNode` 2, `rewrite` 11 (`rewrite_preserves_alignment` is the newest - the rewrite cannot break the report's pairing), `nodes_` 5, `visitedCount` 2, `solveWalkF` 1, `solve_needs` 1, `solveStep` 1, `solve_no_holes` 1 (`grep -cE '^theorem (findFirst\|replaceNode\|rewrite\|nodes_\|visitedCount\|solveWalkF\|solve_needs\|solveStep\|solve_no_holes)'` prints 26) plus `no_gensym` 1 | 27 |
| named for the claim they anchor | `candidates_eq`:1329, `mem_scopeCandidates`:1335, `mem_tableCandidates`:1350, `nameEq_iff`:1302, `not_mem_of_not_elemB`:1304, `instance_name_not_injective`:2960 | 6 |
| the judgement floor | bridges 11 (`wellFormed_iff`, `pin_iff`, `fits_iff`, `index_iff_candidates`, `candidates_already_unique`, `choose_iff_select`, `recheck_inl_inv`, `elab_rule_forward`, `elab_iff`), plus `nodup_allCandidates` and `nodup_filter`, progress/preservation 4, `candidates_of_empty_scope` 1, `witness_*` 7, `guide_*` 4, `elaborate_idempotent` 1 | 26 |
| the obligations made checkable | `dictInsert_replaces` 1, `nodes_other_is_a_leaf` 1, `rewrite_other_unchanged` 1 - one theorem for each header obligation whose claim can be stated inside the mirror (obligations 4 and 8) | 3 |
| the report side of inference | `strictZip*` 2, `report_none_iff` 1, `reportEntry*` 2, `allErrors*` 6, `rootMono_root` 1, `checkExpectedType*` 3, `contextCheck*` 2, `bindStep_done` 1, `loopWithReferencesF*` 4, `checkWithReferences_returns` 1, `secondPassOf_report` 1, `elab_preservation_report` 1, `elab_recheck_fails_with_witness` 1, `elab_report_reason_traces_to_node` 1 | 27 |

16 + 21 + 27 + 6 + 26 + 27 + 3 = 126, and nothing is counted twice and nothing is left out - run this:

```
grep -oE '^theorem (t[0-9]_|memB|elemB|filterSome|mem_filterSome|mem_uniqueFrom|foldl_uniqueFrom|unique|nodup_|findFirst|replaceNode|rewrite|nodes_|visitedCount|solveWalkF|solve_needs|solveStep|no_gensym|candidates_eq|mem_scopeCandidates|mem_tableCandidates|nameEq_iff|not_mem_of_not_elemB|instance_name_not_injective|wellFormed_iff|pin_iff|fits_iff|index_iff_candidates|candidates_already_unique|choose_iff_select|elab_rule_forward|elab_iff|recheck_inl_inv|finish_ne_nil|elaborate_ne_nil|elab_progress|elab_preservation_check|witness_|candidates_of_empty_scope|guide_|dictInsert_replaces|nodes_other_is_a_leaf|rewrite_other_unchanged)[a-zA-Z0-9_]*' \
  Theorems.lean | sed 's/^theorem //' | sort > /tmp/families.txt
wc -l < /tmp/families.txt      # -> 126
uniq -d /tmp/families.txt      # -> prints nothing
```

The trailing `[a-zA-Z0-9_]*` is not decoration: without it `grep -o` prints only the matched
prefix, so the five `t0_` theorems collapse to one line and the count is wrong.

### What `#print axioms` audits, and why 122 of 126 name one, two or three of Lean's axioms

`#print axioms <name>` is a Lean command that prints which axioms that theorem's proof depends
on. The file ends with 126 of them, one per theorem, in the order the theorems are stated (:3585
to the end) - and `check.sh:103` compares the two lists position by position, so an audit line
attached to the wrong theorem is a gate failure rather than a prose claim. Elaborating the file
prints 126 lines; counted at this revision:

| axiom set printed | how many theorems |
| --- | --- |
| `does not depend on any axioms` | 4 |
| `[propext, Classical.choice, Quot.sound]` | 61 |
| `[propext, Quot.sound]` | 28 |
| `[propext]` | 32 |
| `[Quot.sound]` | 1 |
| anything else, including `sorryAx` | **0** |

Read the counts as a distribution: 33 theorems name exactly one axiom (32 `[propext]`, one
`[Quot.sound]`), 28 name two, 61 name all three, 4 name none — 122 of the 126 name something, and
the only things they can name are those three.

Lean's logic has exactly three built-in axioms, and those are their names: `propext`
(propositional extensionality — two propositions with the same truth are equal, which is what
lets `simp` rewrite through an `↔`), `Quot.sound` (quotients are sound — Lean's `Quot` is under
some of the equality reasoning `List` lemmas use), and `Classical.choice` (choice, hence
excluded middle — picked up the moment a proof does a non-constructive case split, e.g.
`by_cases`). A proof inherits an axiom from any lemma it calls that used one, which is why a
file that postulates nothing still prints 120 lines naming them.

The three informative lines are the exceptions: `foldl_uniqueFrom (1199),
`unique_eq_uniqueFrom (1207) and `bindStep_done (3450) print *no* axioms at all. Read them
(:1185-1189 and :3441-3446): `induction l generalizing acc` plus `rw [unique, foldl_uniqueFrom]`,
and for `bindStep_done` a one-line `simp` over a `match` - induction and the file's own equations,
nothing from the library. They are the clearest illustration of what the audit is measuring.

What the audit rules out, concretely:

- a step left unproved: a `sorry` makes Lean print `sorryAx …` for that theorem, and the gate
  fails on it (`grep -c sorryAx` must be 0);
- a fact postulated inside the file: an `axiom` or `variable` declaration would appear by name
  in the printed list — and the file cannot contain one, because `sorry`, `axiom`, `variable`,
  `native_decide` and `trust` are forbidden patterns that `check.sh:153` counts (0 here);
- a decision procedure trusted instead of proved: `native_decide` is forbidden for the same
  reason.

What the audit does **not** say, and this is the sentence a reader must not skip: it says
nothing about whether the Lean definitions match the Gleam functions. A theorem about a mirror
that misreads the pass prints exactly the same axiom line as a theorem about a faithful one.
The audit proves that nothing is hidden. It cannot prove that anything is faithful.

One more thing it cannot catch, worth saying while we are here: a theorem whose hypotheses can
never be satisfied prints the same axiom line as a theorem with real content. `#print axioms`
says nothing about inhabitation. Nothing in the Lean file constructs a `FirstPass` and a `Check`
that make a selection happen *for a whole program of arbitrary shape* — the theses are equations
*for any* such data. The file does build two concrete runs, the guide's own programs, and they do
select (`guide_program1_selects_monoid_int`:1990, `guide_program2_selects_published_monoid_int`
:2016); what it never builds is a proof that an arbitrary well-typed program yields a derivation.
Alongside those, non-vacuity is evidenced outside the Lean file: the Gleam test suite
([`packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam))
and the worked example at the end of this guide, both of which run the real pass on programs
where a hole is genuinely filled.

## The theorems, in words

All 92 of them, in the order the file states them, in tables that follow the file's own
section headers — the same 16 + 13 + 0 + 11 + 4 + 8 + 4 + 8 + 24 + 4 split counted in "How the 92
theorems group". Each row gives the line the theorem is stated at, what the statement says in
plain language, and what the proof is actually used for. The Lean statement is the authority;
where a paraphrase could mislead, the row says so.

Four things to know before reading the tables, all measured at this revision:

- **16 of the 92 carry a thesis prefix**: `grep -cE '^theorem t[0-9]_' Theorems.lean` prints 16,
  and per prefix `t0_` 5, `t1_` 2, `t2_` 5, `t3_` 3, `t7_` 1, `t5_` 0, `t6_` 0. The other 72 are
  the bridges, the witnesses, the guide literals and the lemmas those proofs call. Note the
  zeros: theorems for thesis 5 (hygiene) and thesis 6 (termination) exist, they are simply not
  named `t5_`/`t6_` — they are the `rewrite_*`, `nodes_*`, `visitedCount_*` and `*_no_fuel` rows
  in the last table.
- **The line in the first column is where `theorem` is written, not where the proof ends.** A
  statement spans several lines, so a grep for its ending prints a later number: `candidates_eq`
  is stated at `:1307` and its proof closes with `:= rfl` on `:1311`; `t3_chooseF_deterministic`
  is stated at `:2280` and closes at `:2283`. Both numbers are correct; they point at the same
  theorem.
- **Three theorems end `:= rfl`** — `:1311`, `:2283` and `:2288`. (`grep -n ':= rfl'` prints
  four lines; the fourth, `:1795`, is a `rfl` inside a proof term, not a theorem.) `rfl`
  means "true because of how the function is written", which is a different kind of fact from
  "true after an induction", and it matters: those three are statements about the *shape of the
  mirror*, not results about the pass. The rows say so. **None of the six `↔` bridges is proved
  this way** — `wellFormed_iff`, `pin_iff`, `fits_iff`, `index_iff_candidates`,
  `choose_iff_select` and `elab_iff` each carry a real proof, because a derivation and a
  function are not the same definition and cannot be equated by computation.
  `candidates_already_unique`, the seventh theorem in the block, is the odd one out: it is an
  equality between two function calls, and its proof is `rw [candidates_eq]` followed by
  `unique_eq_self` applied to `nodup_filter` and `nodup_allCandidates` — a duplicate-free
  argument, not a computation Lean performs in one step. It is there to stop `unique` from hiding
  a second match, not to bridge a relation.
- Notation used below: `chooseF` is the mirrored selection function, and it returns either
  `.inl (store, selection)` (success) or `.inr (Failure.something …)` (a report). "The row
  unified" means `unifyWithBindingsF … = .ok s2` — the class's record row and the hole's own
  type were unified without error. "The fit succeeded" means `fitsF … = .ok` — the candidate's
  dictionary type satisfies that row.

### The list lemmas (16, block `:1134`)

None of these mention classes. They are the facts about lists, membership and deduplication that
the candidate rules are stated with, and they are here because the mirror spells those rules out
with `elemB`, `filterSome` and a fold instead of borrowing a library notion.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `memB_iff_mem`:1162 | `elemB l x = true ↔ x ∈ l` — the boolean membership test the mirror copies from Gleam agrees exactly with ordinary list membership | the bridge between "a branch took this way" and "this element is in that list"; the other three `elemB` rows are its one-directional forms |
| `elemB_pos`:1166 | if `x ∈ l` then `elemB l x = true` | turning a membership fact into a fact about a test |
| `elemB_not`:1170 | if `x` is not in `l` then `elemB l x` is not `true` | the contrapositive direction |
| `elemB_neg`:1174 | if `x` is not in `l` then `elemB l x = false` (needs `LawfulBEq`, i.e. that `==` behaves as equality) | rewrites a negative test to `false`, not merely to "not true" |
| `filterSome_eq_filterMap`:1182 | the mirror's `filterSome` is Lean's `List.filterMap` | lets the proofs use the library's lemmas about `filterMap` on a mirrored function |
| `mem_filterSome`:1195 | `b` is in the filtered list exactly when some `x` in the input produced it (`f x = some b`) | says what "dropped, because it was not a candidate" means: nothing survives that was not produced |
| `foldl_uniqueFrom`:1204 | dedup written as a left fold ("append it if not already seen") equals the file's recursive `uniqueFrom` | the two spellings of dedup are the same function; one of only two theorems whose axiom line is empty |
| `unique_eq_uniqueFrom`:1212 | `unique l = uniqueFrom [] l` | the same, started from an empty accumulator; the second empty axiom line |
| `nodup_append_single`:1215 | a duplicate-free list with one new element appended is still duplicate-free | the inductive step of "dedup produces no duplicates" |
| `nodup_uniqueFrom`:1225 | `uniqueFrom acc l` has no duplicates whenever `acc` has none | dedup actually dedups |
| `mem_uniqueFrom`:1238 | `x ∈ uniqueFrom acc l ↔ x ∈ acc ∨ x ∈ l` | dedup loses nothing |
| `uniqueFrom_append`:1260 | if `l` is duplicate-free and shares no element with `acc`, `uniqueFrom acc l = acc ++ l` | when nothing must be removed, dedup is concatenation — used where candidate lists are already known distinct |
| `uniqueFrom_eq_self`:1279 | dedup of a duplicate-free list, from the empty accumulator, is that list | the same fact in a form a proof can rewrite with |
| `nodup_unique`:1284 | `unique l` is duplicate-free, for every `l` | the general statement coherence and one-outcome-per-hole call |
| `unique_eq_self`:1288 | `unique l = l` whenever `l` is duplicate-free | an already-unique list is untouched by dedup |
| `unique_idem`:1292 | `unique (unique l) = unique l` | dedup twice is dedup once |

### Group A — the candidate list: names, origins, specificity (13, block `:1273`)

This block is thesis 0 ("the candidate list the mirror builds is the candidate list the rule
describes") and thesis 1 ("the two-tier specificity rule has exactly two outcomes").

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `nameEq_iff`:1302 | `nameEq a b = true ↔ a = b` — the mirror's name comparison is plain string equality | every name test in the candidate code can be read as equality of strings |
| `not_mem_of_not_elemB`:1304 | if the *negated* membership test says "absent", the element really is absent | handles the `!elemB …` spelling the mirror copies from Gleam |
| `candidates_eq`:1329 | the mirror's `candidates cls head scope exts` **is** "if any exact `<class>_<head>` entry is present keep only those, else keep all" — proved `:= rfl` | thesis 0's rule written as a function. `rfl` says the equality holds by how the function is defined: it pins the mirror to the rule's shape; it is not a derivation about the pass |
| `mem_scopeCandidates`:1335 | anything in the in-scope candidate list has a name the rule asked for, origin "in scope", and a binding in the scope list | first half of "every candidate comes from a real place" |
| `mem_tableCandidates`:1350 | anything in the published candidate list has a wanted name, appears in the external instance table under exactly that name, carries origin `published ref`, and its name is **not** taken in the scope | second half, plus: the published list is what the scope does not already provide |
| `t0_allCandidates_names`:1367 | every candidate's name is one of the two names the rule looks for — `<class>_<head>` or `<class>_any` | thesis 0, observable half: no third kind of name can enter the list |
| `t0_candidate_names`:1380 | the same, after the exact/blanket choice has been made | ditto, for the list `choose` actually consumes |
| `t0_allCandidates_origin`:1391 | every candidate came from a binding in scope, or from an entry of the external table with the reference that entry carries | thesis 0: candidates are not invented |
| `t0_candidate_origin`:1407 | ditto, for the filtered list | ditto |
| `t1_exact_hides_blanket`:1421 | if the candidate list contains the exact instance `<class>_<head>`, then **every** member of that list is that instance | thesis 1, and coherence's mechanism: an exact entry cannot compete with the blanket one, so the "two candidates" situation is unreachable in the mirror |
| `t1_blanket_only`:1438 | if it does not contain the exact instance, every member is the blanket `<class>_any` | the complementary half: the two-tier rule has no third outcome |
| `t2_shadowed`:1448 | a candidate whose origin is `published r` cannot also be bound in the scope | the two sources are disjoint, so one dictionary is never counted twice |
| `t2_published_name_shadowed`:1473 | the same, for the filtered candidate list | ditto at the level `choose` sees |

### The judgement layer (0 theorems, block `:1463`)

Six `inductive ... -> Prop` declarations, no proofs yet. Each constructor is one rule from
[`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md), and the
comment above it says which line of the note it copies. A relation on its own asserts nothing;
it only says which sequents are derivable. The next block is where they meet the code.

| relation | stated at | constructor(s) | rule it copies |
| --- | --- | --- | --- |
| `WellFormed : Class -> Prop` | :1492 | `rule` | `(WellFormed)`, note :88 |
| `Pin : fuel -> level -> Scope -> Store -> Class -> Ty -> Store -> Ty -> Prop` | :1503 | `rule` | `(Pin)`, note :104 |
| `Index : Scope -> Externs -> class -> head -> List Candidate -> Prop` | :1516 | `exact`, `blanket` | `(Index)` note :120 and `(Specificity)` note :124 |
| `Fits : fuel -> level -> Candidate -> Ty -> Scope -> Refs -> Store -> Prop` | :1535 | `rule` | `(Fits)`, note :153 |
| `Select : fuel -> level -> Classes -> Scope -> Externs -> Refs -> Candidate -> Ty -> Store -> Prop` | :1547 | `rule` | `(Select)`, note :129 |
| `Elab : fuel -> Classes -> FirstPass -> Refs -> Externs -> Check -> src -> out -> List Selection -> Prop` | :1563 | `rule` | `(Elab)`, note :160 |

The relation's argument order is not the function's. `elaborate (`1136`) takes
`src, classes, first, chk, refs, exts, unifyFuel`; `Elab` puts `fuel` first because an
`Elab` derivation is indexed by the run it came from, and moves `chk` after `refs`/`exts`
because the re-check premise `chk.errorsOf out = []` is the last thing the rule needs. The same
seven values, two orderings: `elab_iff` is what relates them.

`fuel` and `level` are explicit arguments because the mirror threads them: the relations are
indexed by the same numbers the functions take, so a derivation can be compared with the run
that produced it. `(Var)`, `(Hole)` and `(Let)` are not relations - in the note they are
hypotheses about the input tree, and inductivizing a hypothesis would buy nothing.

### The bridges (11, block `:1576`)

Each row is an `↔`: a derivation exists exactly when the mirrored function says so.

| theorem | stated at | what it says | why it is not `rfl` |
| --- | --- | --- | --- |
| `wellFormed_iff | 1604 | `WellFormed c` holds iff the mirrored `wellFormed c` returns `Ok` | the relation has a constructor; the function has a `match` - they are different definitions, and the proof goes through the row-check that both unfold to |
| `pin_iff | 1626 | a `Pin` derivation exists exactly when the pinned row (`chooseRow`, `chooseStore1`) unifies with the annotation and reads back this `τ` (`chooseResolved`) | `(Pin)` has no Gleam function of its own - it is the four `let` lines of `choose`, and this says what those lines compute |
| `fits_iff | 1639 | a candidate fits at a level iff `fitsF` returns `Ok` | published candidates are resolved through `refsGet` inside `schemeOf`; the proof has to carry that lookup |
| `nodup_filter | 1663 | filtering a duplicate-free list stays duplicate-free | a `Pairwise` argument over the filtered list - `List.Pairwise.filter` |
| `nodup_allCandidates | 1657 | the candidate list the rules consume has no repeated entries | derived from the scope and table lists being distinct, then filtered |
| `index_iff_candidates | 1666 | the index rule picks the exact entry iff `candidates` filtered by the exact name is non-empty, otherwise the blanket entry | the two-tier rule is spelled out case by case, not by computation |
| `candidates_already_unique | 1686 | `candidates ...` is already duplicate-free, so `unique` on it changes nothing | this is the non-vacuity of thesis 0: the rule's list and the function's list are the same list, not merely equated after deduplication |
| `choose_iff_select | 1698 | `chooseF` succeeds with a selection iff `Select` derives that selection at that fuel and level | both directions are needed: the forward direction reads the unify-and-fit out of `chooseF`, the reverse rebuilds the call from the derivation |
| `recheck_inl_inv | 1762 | if `elaborate`'s final `match chk.errorsOf out` lands in the `Ok` branch, the report is empty and the output is the rewritten source | an inversion lemma; without it the `let out := ...` in `elaborate` cannot be spoken about |
| `elab_rule_forward | 1776 | given the five premises of the `(Elab)` rule, `elaborate` returns `Ok (out, sels)` | the forward half of the bridge, stated separately so the rule's premises are named |
| `elab_iff | 1789 | a derivation exists iff `elaborate` returns that output and those selections | the reverse direction destructures `strictZip` and `solve`, then rebuilds the constructor |

The reader's takeaway: these six `↔`s, one per relation, are what turn "the function does X" into "the rules
derive X". They are proved by case analysis and inversion, never by `rfl`, because a relation
and a function are not the same definition.

### Progress and preservation, stated as judgements (4, block `:1798`)

| theorem | stated at | what it proves | what it does not prove |
| --- | --- | --- | --- |
| `finish_ne_nil | 1822 | `finish` never returns `inr []` - a walk that fails reports at least one failure | nothing about the walk's termination |
| `elaborate_ne_nil | 1827 | `elaborate` never fails with an empty report | that it never fails at all |
| `elab_progress | 1853 | every input either has an `Elab` derivation or produces a non-empty failure report | that a derivation exists for every well-typed input - the note's `Fits`-then-`Var` argument needs the base inference pass (missing layer, obligation 9) |
| `elab_preservation_check | 1870 | a derivation carries its own type check: `chk.errorsOf out = []` | that the check passes for every well-typed input (missing layer, obligation 9) |

Two things these two theorems do not say, because readers ask. First, nothing relates `first` to
`chk`: the pass takes the base inference results and the re-check as separate arguments, so a
derivation is a fact about *this* pair of inputs, not about a well-typed program. Second, the
`fuel` in `Elab` and the `fuel` argument of `elaborate` are the same number - a derivation is
indexed by the run that produced it, so a `Select` at fuel 7 and an `elaborate` at fuel 3 are
different statements. Since `Failure.stuck` is mirror-only, that indexing is what keeps the
relation honest: at fuel too small for the walk, `elab_progress` gives a non-empty report
(`stuck`), not a derivation.

### Group B — what `choose` can return (8, block `:2022`)

These are the "report shapes": each possible outcome of the selection function is tied to a
fact about the candidate list and the unification that produced it.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `t2_ambiguous_shape`:2058 | if the answer is `Ambiguous(class, head, ids)` then the row unified, the candidate list has at least two entries, and the reported `ids` are exactly those entries' candidate ids | an "ambiguous" report is not a guess: it names the real candidate set, and it is about multiplicity only — the types were fine |
| `t2_missing_shape`:2112 | if the answer is `Missing(class, head)` then the row unified and the candidate list is empty | "no instance for this head" means the row was fine and nothing was found |
| `t0_notAMember_shape`:2165 | if the answer is `NotAMember(name, reason)` then for some head the candidate list is exactly one candidate, its name is the one reported, and `fitsF` on it returned `.no reason` | ties the report to a failed **fit** against a single candidate — the theorem behind "the row check, not the name, is what decides" |
| `t2_choose_success_singleton`:2219 | if the answer is a selection, then the candidate list for the head it selected is a one-element list, and the selection's class name, instance name and origin are that candidate's | every success names one real candidate, with its provenance |
| `solveStep_sizes`:2272 | processing one hole yields either exactly one selection or exactly one failure — the two lengths sum to 1 | a hole has exactly one outcome; nothing is silently dropped or double-counted |
| `t3_solveWalk_one_outcome`:2286 | over a list of holes, selections + failures = the number of holes | thesis 3's progress half: the solver accounts for every hole it was given |
| `t3_chooseF_deterministic`:2302 | `chooseF … = chooseF …`, proved `:= rfl` | **read honestly**: in Lean a function is a function, so equal arguments give equal results and this needs no argument at all. What it records is the *shape* — selection is a total pure function with no oracle and no hidden state. The bite of determinism is in `rewrite_pos` and the counting rows below, which say *where* a choice lands |
| `t3_elaborate_deterministic`:2307 | `elaborate … = elaborate …`, `:= rfl` | ditto, at the top of the pass |

### Group C — the rewrite pass, the IR tree, the fuel, and the naming index (24, block `:2290`)

Thesis 5 (hygiene), thesis 6 (termination of the pass' own recursion) and thesis 7 (the naming
index), plus the bookkeeping theorems that make determinism say something.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `findFirst_some_mem`:2382 | if `findFirst l p = some x` then `x ∈ l` | the search cannot invent an element |
| `findFirst_some`:2398 | and that element satisfies the predicate | what the search returns is what it was looking for |
| `replaceNode_snd`:2419 | replacing one node leaves the position counter as it was given | position bookkeeping is independent of what was written into the node |
| `replaceNode_written`:2436 | the node comes back untouched, or it was an `Expr.var` and what replaces it is an `Expr.var` or an `Expr.reference` | the IR claim under thesis 5: only a variable node can be rewritten, and the two node kinds written are exactly the `ir.Variable` / `ir.Reference` the Gleam pass emits ([`class_/elaborate.gleam:752-753`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)). No other node kind is touched, and no node kind outside the mirror's `Expr` is invented |
| `rewrite_shape`:2459 | `shapeOf (rewrite e picks pos).1 = shapeOf e` — the tree's shape is unchanged | thesis 5: the rewrite replaces nodes in place; it never grows, shrinks or reorders a tree |
| `rewrite_nodes_length`:2483 | `rewrite` preserves `(nodes e).length`, at every starting position | the count the position arithmetic runs on is unchanged by the rewrite, so a selection's index still addresses the same node afterwards |
| `nodes_eq_children`:2528 | `nodes e = e :: (children e).map nodes | flatten` | the mirror's case-split `nodes` **is** the Gleam `[node, ..list.flat_map(children, nodes)]` of `class_/elaborate.gleam#nodes`: the pre-order index a selection carries indexes this flattening. Before this theorem that equivalence lived only in a comment |
| `nodes_length_pos`:2539 | `(nodes e).length ≥ 1` | every node counts, so the position arithmetic means something |
| `rewrite_pos`:2550 | the counter after a rewrite is `pos + (nodes e).length` | thesis 3's real content: positions are exactly pre-order node indices, so the same selections land at the same positions every run |
| `nodes_length_lambda`:2565 | a lambda counts 1 plus its body | the counting equations the two rows above are proved by induction on |
| `nodes_length_apply`:2569 | an application counts 1 plus both sides | ditto |
| `nodes_length_let_`:2574 | a `let` counts 1 plus both halves | ditto |
| `rewrite_unchanged`:2581 | if no selection's position lies inside the tree's range, the tree comes back unchanged | a selection only touches the node it is addressed to |
| `rewrite_new_labels`:2656 | every label in the rewritten tree was already in the original, or is the instance name of a selection | thesis 5: the only names a rewrite can introduce are the chosen dictionary names |
| `no_gensym`:2715 | every label the rewrite could call "fresh" is a selection's instance name | the pass never generates a symbol — the gensym case is the one the pass' own limits list refuses to do ([`class_/elaborate.gleam:27-31`](../packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam)) |
| `rewrite_no_new_reference`:2733 | every published reference in the rewritten tree was already there, or comes from a selection's origin | the rewrite cannot conjure a module reference |
| `visitedCount_le`:2797 | the fuelled walk visits at most `(nodes e).length` nodes | thesis 6: the fuelled function cannot run away |
| `visitedCount_eq`:2820 | with fuel ≥ the number of nodes, it visits all of them | enough fuel means "no limit at all" |
| `rewriteF_pos`:2856 | the fuelled rewrite's counter is `pos + visitedCount fuel e` | fuelled and unfuelled bookkeeping agree |
| `rewrite_needs_no_fuel`:2890 | with fuel ≥ `(nodes e).length`, `rewriteF` is exactly `rewrite` | the fuel is a device for making the proof terminate, not a restriction on the pass |
| `solveWalkF_eq_solveWalk`:2925 | with fuel ≥ the number of holes, the fuelled solver is exactly the plain one | ditto, for hole solving |
| `solve_needs_no_fuel`:2945 | `solve` equals `solveF` run with fuel equal to the number of holes | the solver's bound is its own input size, so the fuel never binds |
| `instance_name_not_injective`:2960 | two *different* heads can produce the same instance name, by witness: `instanceName "showable" (recordHead ["x", "y"]) = instanceName "showable" (recordHead ["x_y"])` | thesis 7's warning half: a name is not a key. A record head with fields `x, y` collides with one whose field is literally spelled `x_y` |
| `t7_selection_uses_fits_not_names`:2968 | if `chooseF` succeeded then there is a store `s2` with `unifyWithBindingsF … = .ok s2` — the class row unified with the hole's type | thesis 7's guarantee half: a selection is evidence of a successful **fit**, so a colliding name cannot by itself pick a dictionary. Read it next to the row above |

Read as a whole: the file proves that the mirror's candidate list is the rule's list in every
name, origin and multiplicity it can observe; that every outcome of selection is a report with a
reason rooted in the candidate list and the row check; that the rewrite is a shape-preserving,
name-preserving, position-determining substitution; and that the fuel used to make all of this
provable does not change what the pass computes. The three `:= rfl` rows named in the tables above
are part of that picture, not accidents in it, and so is every lemma in this block: 24 theorems,
which is the largest block in the file.

### Idempotence: running the pass on its own output (4, block `:2973`)

The pass rewrites the program and then asks the second inference pass whether the rewritten
program is clean. These four theorems say what happens when the pass is run *again* on that
output: nothing changes.

| theorem | what it says | what it is used for |
| --- | --- | --- |
| `rewrite_no_picks`:3009 | `rewrite e [] pos = (e, pos + (nodes e).length)` | the identity half: with no selections there is nothing to replace |
| `solve_no_holes`:3016 | `solve [] lvl s refs exts fuel = inl []` | a program with no holes produces no selections and no failures |
| `elaborate_idempotent`:3026 | if the pass succeeded on `src` producing `out`, and the second run's first pass has no holes and reports no errors, then `elaborate out … = inl (out, [])` | the exact shape of "elaborating twice is elaborating once": same tree, empty selection list |
| `rewrite_double`:3041 | `rewrite (rewrite e picks 0).1 [] 0` is the same tree as `rewrite e picks 0` | the rewrite step on its own result is a no-op |

The premise `holesWalk pairs classes = []` is not derived here. It is the second inference pass's
report, and inference is not mirrored (obligation 9), so it is stated as a hypothesis. Everything
that follows from it is proved. The corpus supplies the premise from real data: the Gleam harness
runs the pass on the output of the pass, and `check_corpus.sh` compares both sides' second-run
lines (`formal/lean/census.sh`'s boundary counts and `formal/lean/corpus/README.md` say what that
can and cannot show).

### Non-vacuity: literal witnesses (8, block `:1859`)

A relation that nothing can satisfy is as useless as a relation everything can satisfy. Each
row below is a concrete input, written out, for which the relation provably does *not* hold -
or, in one case, does.

| witness | stated at | the input | what it shows |
| --- | --- | --- | --- |
| `witness_not_wellFormed | 1882 | the class `c` whose row is a free type variable | a row with an unbound variable is not well formed, and the relation says so |
| `candidates_of_empty_scope | 1887 | no scope, no published instances | the candidate function returns `[]` - the index rule has nothing to pick |
| `witness_index_of_empty_scope | 1891 | the same empty input | the *blanket* constructor of `Index` still applies: the rule is not empty of derivations |
| `witness_not_index_wrong_candidate | 1895 | an entry named `x` for class `c`, head `h` | the index rule rejects a candidate whose name is neither `c_h` nor `c_any` |
| `witness_not_fits_missing_binding | 1901 | a candidate with no binding in the store | `Fits` fails because its scheme cannot be instantiated |
| `witness_not_select_unindexable | 1907 | a candidate the index rule never accepted | `Select` cannot be derived from an unindexable candidate |
| `witness_not_pin_ill_formed_class | 1916 | an ill-formed class | `Pin`'s first premise is `WellFormed`, so the derivation is blocked - the relations compose, they are not a bag of independent predicates |
| `witness_not_elab_rejected | 1929 | guide program 1 against a `Check` that reports a type mismatch | no `Elab` derivation exists when the second pass reports anything |

`chkEmpty`:1927 and `chkReject`:1931 stand for the base inference pass, which is not
mirrored (obligation 9). They are data, not code: a `Check` is a function `Expr -> List (Expr ×
Reason)`, and the witnesses hand Lean a specific one.

### The guide's two programs, as literals (4, block `:1920`)

Two runs from
[`guides/class_dictionaries.md`](../class_dictionaries.md) are written here as `Expr` values -
the IR the pass actually consumes - together with the `FirstPass` data the base inference pass
would have produced. The first is the fence under `Example 1: one call site, behaviour chosen
by type` (`class_dictionaries.md:389`), the dictionary in scope. The second is not Example 2; it
is the published-instance run the same guide describes under `Instances the program does not
have in scope` (`class_dictionaries.md:455`), where the
table entry carries a `content` id instead of a label, so the rewritten hole becomes a
`Reference` node rather than a variable.

| theorem | stated at | what it states |
| --- | --- | --- |
| `guide_program1_selects_monoid_int | 1985 | running `elaborate` on the first program returns `Ok` with the hole replaced by `monoid_int` - proved by `rfl`, because it is a computation on closed values |
| `guide_program2_selects_published_monoid_int | 2011 | the same for the second program, where the dictionary is a published reference (content id 42) and the rewritten hole becomes a `reference` node |
| `guide_program1_is_an_elab_derivation | 2018 | the same run *is* an `Elab` derivation - obtained by applying the `.mpr` direction of `elab_iff` |
| `guide_program2_is_an_elab_derivation | 2028 | ditto, for the published case |

This is where `rfl` is legitimate. The bridges equate a relation with a function over *arbitrary*
inputs, so they need arguments; a closed program with a concrete dictionary is a computation, and
Lean can carry it out. The second pair of rows is the point: the same run is both a function
result and a derivation, because the bridge says so.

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
  this guide's open list and is not stated anywhere in the Lean file. The judgement layer above
  is what makes it *statable* — a canonicity statement quantifies over derivations, not over
  return values — but stating it is still not done here, and proving it would need an evaluation
  relation this file does not have.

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
two rows — `t2_missing_shape`:2112 is both a report-shape theorem (thesis 2) and the "never
silent" half of progress — because the same lemma is used in two different proofs.

| property | what it would mean in EYG | status | where it lives |
| --- | --- | --- | --- |
| **Progress of the pass (half: one outcome per hole)** — the elaborator never gets stuck | `elaborate` returns `Ok` or a non-empty report, never silence and never a crash | **proved here** (half: one-outcome-per-hole) | [`Theorems.lean`](../formal/lean/Theorems.lean) `t3_solveWalk_one_outcome`, `solveStep_sizes`, `t2_missing_shape`; rules at [`notes/metatheory-class-dictionaries.md:171`](../notes/metatheory-class-dictionaries.md) |
| **Preservation for elaboration (only in half)** — rewriting does not break the type | the rewritten tree still type-checks | **half proved here, half checked** | the proved half is `t7_selection_uses_fits_not_names`:2968 — the name carries thesis 7's prefix, but the fact it supplies is the preservation half: a successful selection carries evidence that the class row unified with the hole's type. The other half is not a theorem. "Replay" means the implementation's last case runs inference *again* on the rewritten tree and returns `Unresolved` if it errors (`class_/elaborate.gleam:190-193`; the doc comment says "require the rewritten program to type-check", `:156-157`). That re-run is pinned by `accepted_programs_still_type_check_test` in [`packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/elaborate_test.gleam); rules at `metatheory-class-dictionaries.md:187` |
| **Determinism** — selection is a function | the same program and table always select the same dictionaries at the same positions | **proved here** | `t3_chooseF_deterministic`, `t3_elaborate_deterministic`, `rewrite_pos`, `nodes_length_pos/lambda/apply/let_`; pinned by `elaboration_is_deterministic_for_generated_programs_test`; `metatheory-class-dictionaries.md:222` |
| **Coherence / instance uniqueness** — one dictionary per (class, head) in a scope | a hole cannot have two candidate instances; exact entry hides the blanket one | **proved here, one scope only** | `t2_shadowed`, `t2_published_name_shadowed`, `t2_ambiguous_shape`, `t2_choose_success_singleton`; pinned by `an_exact_instance_hides_the_blanket_one_test`; `metatheory-class-dictionaries.md:240`. Cross-module ownership is **open** |
| **Hygiene** — no capture, no invented names | the rewrite adds no binder, no gensym label, no free variable | **proved here** | `rewrite_shape`, `rewrite_unchanged`, `rewrite_new_labels`, `no_gensym`, `rewrite_no_new_reference`, `replaceNode_snd`; pinned by `nothing_is_invented_for_generated_programs_test`; `metatheory-class-dictionaries.md:297` |
| **Termination of the pass** | every recursive mirrored function finishes on every input | **proved here for the pass' own recursion**; the base unifier's termination is **inherited from the Gleam code, not proved** — see "What the base system is" | `visitedCount_le`, `visitedCount_eq`, `rewrite_needs_no_fuel`, `solveWalkF_eq_solveWalk`, `solve_needs_no_fuel`; `metatheory-class-dictionaries.md:323`. Precision, in two sentences that do not contradict each other: **the walk functions that are mirrored** (`rewrite`, the hole solver) are proved to have a fuel that suffices for *every* input — `fuel ≥ (nodes e).length` (`rewrite_needs_no_fuel`:2890) and `fuel = holes.length` (`solve_needs_no_fuel`:2945) — and at that fuel the fuelled function is *equal* to the unfuelled one. **The unifier is mirrored too** (`unify.gleam#do_unify` :594, `#unify_with_bindings` :603), but
its fuel is an argument the theorems never bound, so no sufficing bound for it is proved
(obligation 3). |
| **Non-vacuity: selection is by fit, not by name** | the candidate list really is the rule's candidate set; a name collision cannot pick a wrong dictionary | **proved**, and now stated as derivations: the six relations and six `↔` bridges | `wellFormed_iff`:1609, `fits_iff`:1644, `index_iff_candidates`:1671, `candidates_already_unique`:1691, `choose_iff_select`:1703, `elab_iff`:1794, plus `candidates_eq`, `t0_*`, `instance_name_not_injective`, `t7_selection_uses_fits_not_names`; `metatheory-class-dictionaries.md:332` |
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
3. **The judgement floor is a mirror of the note, not of Gleam.** The six relations and their
   bridges (`wellFormed_iff`, `pin_iff`, `fits_iff`, `index_iff_candidates`,
   `candidates_already_unique`, `choose_iff_select`, `elab_iff` — six `↔`, one per relation, and
   one equality) are now in the file - they were the plan's largest gap, and
   they are closed. What they say is "the Lean function agrees with the Lean rules". They do
   **not** say the Gleam function agrees with either; that is obligation 2 again, one floor up.
4. **Cross-module coherence.** Which module *may* provide a canonical instance is not
   implemented, so it cannot be proved; two published entries under one name are reported
   `Ambiguous`, and no program in the current language can print that report.
5. **The surface language.** No theorem connects source text to IR.
6. **A fuel that suffices for the unifier**, and termination of evaluation in general.
7. **Laws, deferred constraints, sub-constraints inside a dictionary**, canonicity,
   idempotence, compositionality.

These seven are not gaps of the same kind, and it matters which is which if you are deciding
what to work on next:

- **blocked by a missing layer** — items 1 and 3, and canonicity from item 7. The judgement
  floor itself is now built: the six relations and their bridges exist and are proved, and
  progress and preservation are *stated* over `Elab` (`elab_progress`:1858,
  `elab_preservation_check`:1875). What is still blocked is proving they hold for *every*
  well-typed input: the note's `Fits`-then-`Var` argument runs through the base inference pass,
  which is not mirrored (obligation 9). Base-system progress, preservation and canonicity all
  need that pass, not the relations.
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

Two documents are prerequisites for this section, and neither is on the three-file reading path
above: [`guides/class_dictionaries.md`](../class_dictionaries.md) for the class table as data and
the two instance kinds (`Example 1: one call site, behaviour chosen by type` at
`class_dictionaries.md:389`, `Instances the program does not have in scope` at
`class_dictionaries.md:455`), and
[`class_/error.gleam`](../packages/gleam_analysis/src/eyg/analysis/class_/error.gleam) for the
`Failure`/`Reason` vocabulary the reports below print.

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
  elaborate --table /tmp/monoid_table.json /tmp/hole.eyg > /tmp/elab_out.txt
tail -n 1 /tmp/elab_out.txt > /tmp/elab_ir.json     # line 2 alone: the rewritten IR
```

stdout is exactly two lines, hence `/tmp/elab_ir.json`: the `tail` is what makes step 6 a
comparison and not a guess. Line 1, verbatim (24 characters):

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
the blanket `monoid_any` fallback, which is exactly the shape `t2_missing_shape`:2112 pins (the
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
| the name asked for was `monoid_int`, and only the two names `monoid_int` / `monoid_any` were ever candidates | `candidates_eq`:1329, `t0_allCandidates_names`:1367 |
| the in-scope `monoid_int` won, and nothing competed with it | `t1_exact_hides_blanket`:1421, `t2_shadowed`:1448 |
| the chosen candidate came from a real binding, and the selection carries its origin | `mem_scopeCandidates`:1335, `t2_choose_success_singleton`:2219 |
| one hole, one line of report, no failure | `solveStep_sizes`:2272, `t3_solveWalk_one_outcome`:2286 |
| only one node changed, and the tree shape is the same | `rewrite_shape`:2459, `rewrite_unchanged`:2581, `rewrite_pos`:2550 |
| the only new label is the dictionary's own name; no fresh symbol was minted | `rewrite_new_labels`:2656, `no_gensym`:2715 |
| the choice was earned by a type fit, not by name-matching | `t7_selection_uses_fits_not_names`:2968, `t0_notAMember_shape`:2165 |
| running it again on the same input gives the same bytes | `t3_elaborate_deterministic`:2307 (the `:= rfl` half), `rewrite_pos`:2550 (the positional half) |

What the example does **not** show: that the program is *correct*. `append` here ignores its
second argument, and no theorem cares — laws are outside the system by design
([`notes/metatheory-class-dictionaries.md:352-353`](../notes/metatheory-class-dictionaries.md)).
It also does not show the parser's role, or the `fields`/`tail` expansion: both sit before the
proved layer, as the next section spells out.

## What this proof does not check

The file itself says this, in a header that is deliberately impossible to miss. Quoted verbatim,
[`formal/lean/Theorems.lean:10-64`](../formal/lean/Theorems.lean):

```lean
## Faithfulness obligations (NOT machine-checked)

The correspondence between this file and the Gleam code is a cited reading, never a checked fact.
11 obligations are listed below; each ends with `[discharged: kind name]`, and
`formal/lean/check_obligations.sh` re-checks every one of them against this file and the Gleam
sources as they sit on disk. `kind` is `type` when the mirror's own types leave no room for the
misreading, `theorem` when a named theorem in this file now carries the half that was prose, and
`gate` when only a structural check can do it.

1. `Reason` here has exactly the six cases the pass builds or matches
   (`error.gleam` has more); a reason outside that set is out of scope. [discharged: type reason-cases]
2. `Cid` is mirrored by `Nat`: opaque to the pass, used as a dictionary key, inside
   `candidate_id`, and in the structural `==` of the whole `Candidate` records `unique`
   dedups. Its rendering in `candidate_id` is `Nat`'s, not `cid#to_string`. [discharged: type cid-as-nat]
3. The unifier is mirrored, bounded by a fuel the Gleam original does not have. Its
   termination is inherited from the Gleam code, not proved. `rewrite_needs_no_fuel`
   and `solve_needs_no_fuel` prove a fuel that suffices for every input for the walk
   functions; no such bound is proved for `unifyFuel`, the fuel threaded into the
   unifier. Monotonicity in the fuel is proved, so more fuel can never change the
   answer. [discharged: theorem fuel-bounded]
4. The binding store is an association list with distinct keys. `dictInsert` removes
   the old entry for a key and appends the new one, so `dictSize = List.length`
   matches `dict.size`; the order of keys is never observed by the pass. [discharged: theorem store-keys]
5. `Mono` and `Poly` are the same Lean type `Ty`: a monotype is a `Ty` in which every
   `var` flag is `false`, which is what `canonical.gleam#to_poly` produces. Gleam
   `Result` is mirrored by `Sum` (`inl` = `Ok`, `inr` = `Error`); `Result(x, Nil)` by
   `Option`, with the opposite polarity: `some r` = `Error(r)`, `none` = `Ok(nil)`. [discharged: type polarity]
6. Where the Gleam code diverges - `panic as "bad row"`, `panic as "bad effect"`,
   `panic as "missing row binding"`, and the `let assert Ok = dict.get(...)` of
   `binding.gleam#resolve` and `unify.gleam#do_occurs_and_levels` - the mirror is total
   and takes a written-out default branch. Where a default arm is the Gleam code's own,
   such as the five primitive `Ty`s reached by `instantiate`'s catch-all, it is written there. [discharged: gate panic-arms]
7. Gleam `Int`s the pass reads - indices, levels, a `versionRef`'s version - are mirrored by `Nat`;
   the pass never makes one negative and never orders one, since it only ever renders one. A
   `Pinned(release)` is a `Nat` keyed on the release's rendering: the release itself is never read. [discharged: type nat-for-int]
8. `Expr` stands for `ir/tree.gleam#Expression` with one constructor `other` for every
   node kind the pass does not inspect (`nodes` and `rewrite` reach those only through
   their `_` branch), and the `Expression(m)` metadata parameter is erased in the mirror. [discharged: theorem inert-other]
9. The base inference pass (`inference/levels_j/contextual.gleam`, its size comes from
   `census.sh`) is not mirrored whole. What is mirrored is its *report side*: the context record, the analysis
   record, the resolution of a reason against the store, the report builder, the expected-type
   check and the reference loop, in the section named for that file. `do_infer` and everything
   it calls - the code that writes the node annotations the report reads - is not mirrored, so
   the annotations stay data the mirror is handed as `FirstPass` and `Check`, and `elaborate`
   below is still a pure function of data. Progress and preservation for the mirrored half are
   proved over derivations (`elab_preservation_report`, `elab_recheck_fails_with_witness`). [discharged: gate inference-slice]
10. `unify.gleam#do_unify` matches `Ok(binding.Unbound(level))`, where `level` is a
    pattern name that shadows the function's own `level`. The mirror reproduces that
    shadowing - it passes the binding's level to `do_occurs_and_levels`, not the
    caller's - and says so at the definition. [discharged: gate shadowing]
11. `FirstPass.tree` is `nodes(analysis.tree)` already flattened, and
    `FirstPass.original` is `nodes(analysis.original)`; the pass only ever walks
    those two lists. That walk is now a checked condition rather than a bare assertion:
    `strictZip_success` proves a successful pairing is exactly `List.zip` of the two lists
    with equal lengths, and `rewrite_preserves_alignment` proves the rewrite cannot break it. [discharged: theorem flatten-walk]
```

Every one of those eleven tags is re-checked against the file and the Gleam sources by
`sh formal/lean/check_obligations.sh`, which prints one line per obligation and this summary:

```text
OK obligations: 11 header obligations, 11 discharged, 4 by a tighter mirror type, 4 by a named theorem, 3 by a structural gate
```

`check.sh:120` runs that script and reports the count; `check_obligations.sh:301` is the line that
prints the summary. An obligation whose tag is deleted, or whose named check is removed from the
script, makes the gate exit 1 rather than quietly returning to prose.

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

### The coverage boundary, printed by the gate

This page can state the boundary and still get the numbers wrong. The gate prints them instead,
re-derived from the live Gleam sources on every run. Measured 2026-11-26 on `modula`,
`sh formal/lean/check.sh` prints this between the citation count and the rule check:

```text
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
```

Three things that block is for:

- **A citation cannot quietly describe code that no longer exists.** Each
  `` ### `path` (blob <sha>) `` header in the Lean file names a mirrored file; the gate resolves
  that name against the tracked source tree (`git ls-files`, so the `build/` copies of the same
  files are not candidates), and requires the sha to equal `git hash-object` of the file as it sits
  on disk. Every sha mentioned anywhere in the file must be one of those six. Reproduced
  2026-11-26: changing one character of the `class_/elaborate.gleam` sha printed
  `FAIL cited blob a33ffc62fd6e04d0492053e934cc389136e38d1f is not the current hash of packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam (it is a33ffc62fd6e04d0492053e934cc389136e38d1e): the mirror describes a stale reading of the Gleam code` and exited 1;
  the file was restored and the gate is green. Because the comparison is against the working tree,
  an *uncommitted* edit to a mirrored Gleam file fails the gate too.
- **"The IR is mirrored" is a claim about one file of six.** `tree.gleam` is mirrored. The JSON
  encoding (`dag_json.gleam`, 228 lines), the content-addressed container (`car.gleam`, 162), the
  identifier itself (`cid.gleam`, 23), `integer.gleam` (17) and `utils.gleam` (8) are not — which is
  why obligation 2 lets a `Cid` be a `Nat`: nothing in this file can say anything about how a
  content identifier is computed or printed. The published form of the IR, the one
  `spec/ir_suite.json` pins with its 21 cases and their cids, has no Lean model at all.
- **"The pass is mirrored" says nothing about syntax.** 1674 lines of parser, 0 mirrored, printed
  beside a pointer to the gap claim. And the base inference pass — 889 lines — enters only as the
  data `FirstPass` and `Check`, which is why every progress or preservation statement here is
  conditional.

Read the `Failure` line carefully: the mirror has *more* constructors than the pass (9 vs 8), because
`stuck` is a state a real run cannot reach. It is what the unifier fuel of obligation 3 turns an
unbounded walk into, and `elab_progress` has to say what happens when the mirror lands there.

Four more things are outside the file's claim, and they are not obligations so much as scope:

1. **No parser theorem.** Nothing says this source text means this IR. The worked example ran the
   parser and the pass side by side; that is a demonstration, not a proof. See "Surface language
   versus IR".
2. **No theorem about the class table's own sugar.** `fields`/`tail` is expanded by
   `decode_table` ([`class_table.gleam:74`](../packages/gleam_cli/src/eyg/cli/internal/class_table.gleam))
   before the mirror's `Class` ever appears.
3. **No laws, no propositions.** A theorem can tell you a dictionary has the right shape and
   types; nothing in EYG can tell you `append` is associative.
4. **No claim about the Gleam code's correctness.** The gate checks that 88 Lean theorems are
   proved with no `sorry` and no postulates. It does not check, and cannot check, that the Lean
   file describes `class_/elaborate.gleam`. That correspondence is carried by the `Mirrors
   <file>#<fn>` comments and the blob shas, and by a human reading both sides.

The seven-item open list in "The open list, in one place" is the same territory as a checklist;
this section is the version with the file's own words in it.

### The differential corpus: two implementations, the same inputs

Every `Mirrors <file>#<fn>` comment is a promise. The closest thing this repository has to
evidence that the promise is kept is a corpus: `formal/lean/corpus/` holds 17 cases, each one a
program, a class table, a reference table, the published instances, and the first inference pass
that `contextual` produced for it.

- [`packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam`](../packages/gleam_analysis/test/eyg/analysis/class_/corpus_harness.gleam)
  builds those cases out of the real `ir.Node`, `canonical.Class`, `dict.Dict` and `External` types
  and calls `class_/elaborate.gleam#elaborate` — the pass as it ships.
- [`formal/lean/Driver.lean`](../formal/lean/Driver.lean) reads the same text into the mirror's
  `Expr`, `Class`, `Refs`, `FirstPass` and `Check` and calls the mirror's `elaborate`. It is a
  checker, not a proof: it declares no theorems, and `check.sh:208` counts them to make sure of it.

Both print one normalised line per case:

```text
CORPUS <id> fp <the first inference pass> res <what the pass decided>
```

and, for every case the pass rewrote, a second line: the same pass run again on the program the
first run returned.

```text
IDEM <id> fp <the first inference pass of the second run> res <what the second run decided>
```

`formal/lean/check_corpus.sh` runs both and compares them character for character
(`check_corpus.sh:127` is the comparison). It is a gate of its own — it needs a Gleam toolchain as
well as Lean, so `check.sh` does not call it — and the driver's case list is `corpus/ids.txt`, which
`check_corpus.sh:51` requires to equal the fixture directory listing, so a fixture that nobody runs
cannot hide. The mirror is built before it is run (`check_corpus.sh:95`), because `lake env lean
--run` otherwise reuses a stale `.olean`, and the gate can pass on a mirror that is no longer the one
on disk. The two sides must print the same number of re-elaboration lines (`check_corpus.sh:115`),
and a case the pass rewrote that has no second line from the mirror is a failure
(`check_corpus.sh:172`). Measured 2026-12-02 on `modula`:

```sh
sh formal/lean/check_corpus.sh
# report kinds covered by the corpus: ambiguous,class_ill_formed,class_mismatch,missing,not_a_member,ok,undetermined,unresolved
# idempotence: 6 cases re-elaborated, 6 fixed points, 0 differing
# OK corpus: 17 cases, 17 agree, 0 differ
# unifier functions pinned by the probes: unify.gleam#do_occurs_and_levels,unify.gleam#do_unify,unify.gleam#rewrite_effect,unify.gleam#rewrite_row,unify.gleam#unify_with_bindings
# unifier arms exercised by the probes: bind-an-unbound-variable,bind-two-unbound-variables,effect-rewrite-aligns-the-two-tails,effect-rewrite-extends-an-unbound-row-tail,effect-rewrite-same-tail-re-resolves-the-report,effect-rewrite-skips-earlier-effects,identical-variable,occurs-check-clamps-a-younger-level,occurs-check-follows-a-bound-variable,occurs-check-reports-a-recursive-type,report-a-mismatch-of-two-leaves,row-rewrite-aligns-the-two-tails,row-rewrite-extends-an-unbound-row-tail,row-rewrite-follows-an-already-bound-variable,row-rewrite-is-order-sensitive,row-rewrite-reports-a-missing-field,row-rewrite-same-tail-guard,row-rewrite-skips-earlier-fields,unify-a-function-componentwise,unify-a-list-element,unify-a-promise-and-never,unify-two-union-rows-in-order,unwrap-a-bound-variable-on-both-sides
# OK unifier: 23 probes, 23 agree, 0 differ
```

Read the result narrowly, because it is easy to over-read:

- **It is agreement between two implementations, not a proof of fidelity.** Two programs giving
  the same answer on 17 inputs is two programs giving the same answer on 17 inputs. The claim that
  `choose` in Lean *is* `choose` in Gleam is still carried by the 70 `Mirrors` comments and a human
  reading both sides. The corpus makes those comments testable; it does not make them theorems.
- **Each case is traceable.** Every fixture carries `from_test <name>`, the
  `class_/elaborate_test.gleam` test its program and class table came from, so the corpus is built
  from the pass's own suite rather than invented inputs.
- **Every report kind the pass can reach is covered.** The eight kinds above are all of them except
  `Malformed`, which needs the annotated tree and the source tree to have different shapes — a state
  `contextual`'s `strict_zip` invariant makes unreachable, as the pass's own comment at
  `class_/elaborate.gleam:151-153` says. The harness names `Malformed` in
  `corpus_covers_every_reachable_report_test` instead of manufacturing an impossible input for it.
- **The fixture's own expectation is re-checked.** `check_corpus.sh:151` re-derives the report kind
  from the line the pass printed and compares it with the fixture's `expect` field, so a case cannot
  keep claiming to cover a kind it no longer reaches. Drift-tested 2026-11-27: changing
  `corpus/missing.txt`'s `expect missing` to `expect ok` printed `FAIL case missing expects ok but
  the pass reported missing` and exited 1; the file was restored.
- **The rewrite is compared, not just the decision.** The `res` half carries the rewritten tree in
  the corpus's prefix notation, so the 16 node kinds the mirror stands for with `other` are compared
  node for node — with their payloads written as `0`, since the mirror carries none (obligation 8).
- **The unifier is tested on its own, not only through the whole pass.** The 17 corpus cases reach
  `unify` only as a black box: a wrong arm deep inside the unifier can be masked by the rest of the
  pass. So the corpus has a second half. `corpus/unify/` holds 23 probes, each a pair of types and a
  binding store, and the harness calls the shipped `unify.gleam#unify_with_bindings` on it while
  `Driver.lean` calls the mirror's `unifyWithBindingsF` on the same text
  (`check_corpus.sh:248` is the comparison). `corpus/unify/ids.txt` is checked against the directory
  listing (`check_corpus.sh:225`), the two sides must print the same number of probe lines
  (`check_corpus.sh:240`), each probe's own `expect` field is re-derived from what Gleam printed
  (`check_corpus.sh:268`), each probe file is compared with what the harness regenerates byte for
  byte (`check_corpus.sh:277`), and the set of probes must pin every mirrored unifier function
  (`check_corpus.sh:293`) and exercise at least 15 distinct arms (`check_corpus.sh:296`). The arms are
  named by the probe itself, so the list the gate prints is derived from the fixtures rather than
  claimed. This is how the first unifier bug in the mirror was found: probe `unify-effect-order-reordered`
  showed the mirror rebuilding a position from the effect the search *returned* instead of the effect
  standing at that position, and no theorem mentions `rewriteEffectF`, so no proof had to change.
- **The first pass is data, not a claim about inference.** Gleam computes `fp`; Lean reads it back
  (obligation 9). A fixture that has drifted from what `contextual` actually produces shows up as a
  disagreement in the `fp` half rather than as a quiet lie.
- **The fixtures are reproducible from a clone.** The harness prints the record for every case in the
  same run that prints the comparison lines, and `check_corpus.sh:161` compares each printed record
  with the file in `formal/lean/corpus/`, byte for byte. A fixture edited by hand, or one generated
  against an older version of the pass, fails the gate instead of staying in the corpus.
- **Re-elaborating is a no-op on these cases.** For each of the 6 cases the pass rewrote, running the
  pass again on the program it produced returns the same tree with an empty selection list. The
  mirror does the same thing: `Driver.lean` feeds its own `elaborate` output back into `elaborate`,
  and the resulting `IDEM` line is compared with the real pass's. What the mirror cannot compute is
  the second run's first inference pass, so the fixture carries it; the premise of
  `elaborate_idempotent (3021) is exactly the fact these lines show to hold for these inputs.

The format, the notation, and how to regenerate the fixtures are in
[`formal/lean/corpus/README.md`](../formal/lean/corpus/README.md).

### The audit register: a finding is only finished when it is dispositioned

Running the mirror against the corpus tests behaviour on 17 inputs. It does not look at the
*shape* of a mirrored definition: an arm order, an erased type parameter, a `Nat` standing
for an `Int`. Those are checked by reading the two sources side by side, and the reading was
done in two independent passes over all 70 `Mirrors` citations, one hunting divergences and
one asking whether each divergence is already stated. Every finding they produced is in
[`notes/mirror-seam-audit.md`](../notes/mirror-seam-audit.md), one line each, and each line
carries a disposition: `fixed`, `new obligation`, `covered by a corpus case` or
`not-an-issue`. `check.sh:177` counts the finding lines and the `open` ones and fails while
any finding has no disposition; it also re-derives the register's own summary line from the
lines, so the register cannot report a count it does not have. Before the register can be
trusted at all, the auditor has to prove it can see a planted divergence: two mutations were
seeded in a scratch copy and both roles had to report both, and `check.sh:198` fails if the
transcript of that seeded run or the planted diff is missing, or if a transcript names only one
of the two mutations. Nine findings, 0 open, measured
2026-11-27:

```sh
sh formal/lean/check.sh | grep 'audit findings'
# audit findings (open / dispositioned)               0 / 9
```

The register is the place a reader goes when a mirror comment looks wrong: add the line with
disposition `open`, and the gate stops the round until someone answers it.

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
sh formal/lean/check.sh                       # the gate; prints the 126/126/89 line

# the Lean file's own structure
wc -l < formal/lean/Theorems.lean             # 3711
grep -c '^theorem ' formal/lean/Theorems.lean # 126
grep -c '^#print axioms' formal/lean/Theorems.lean # 126
grep -c 'Mirrors ' formal/lean/Theorems.lean  # 89
grep -c 'Measures ' formal/lean/Theorems.lean # 3
grep -c 'Rules notes/metatheory-class-dictionaries.md:' formal/lean/Theorems.lean   # 6
grep -cE '^inductive (WellFormed|Pin|Index|Select|Fits|Elab) :' formal/lean/Theorems.lean  # 6 — the judgement relations
grep -cE '^def |^inductive |^structure |^abbrev ' formal/lean/Theorems.lean   # 109 + 23 + 9 + 7 = 148
grep -cE '^theorem t[0-9]_' formal/lean/Theorems.lean                         # 16
awk '/^theorem /{ if (NR<1156) a++; else if (NR<1295) b++; else if (NR<1485) c++; else if (NR<1598) d++; else if (NR<1820) e++; else if (NR<1881) f++; else if (NR<1942) g++; else if (NR<2044) h++; else if (NR<2312) i++; else if (NR<2990) j++; else if (NR<3048) k++; else if (NR<3554) l++; else m++ } END{print a+0,b+0,c+0,d+0,e+0,f+0,g+0,h+0,i+0,j+0,k+0,l+0,m+0,a+b+c+d+e+f+g+h+i+j+k+l+m}' formal/lean/Theorems.lean   # 0 16 13 0 11 4 8 4 8 24 4 31 3 126
grep -nE '^theorem (wellFormed_iff|pin_iff|fits_iff|index_iff_candidates|candidates_already_unique|choose_iff_select|elab_iff)\b' formal/lean/Theorems.lean   # 1609, 1631, 1644, 1671, 1691, 1703, 1794
grep -nE '^theorem (candidates_eq|t2_missing_shape|rewrite_pos)\b' formal/lean/Theorems.lean   # 1329, 2112, 2550
grep -n ':= rfl' formal/lean/Theorems.lean    # 1333, 1817, 2305, 2310, 3456, 3459, 3491, 3576 — eight lines, one of them a theorem declaration
sh formal/lean/check_citations.sh               # every `name` :NNNN citation in this page, formal/README.md and notes/formal-proof-plan.md re-derived against the file; the pointers those three documents make into the gate scripts (`check.sh:86`, `check.sh:103`, `check.sh:120`, `check.sh:153`, `check.sh:177`, `check.sh:198`, `check.sh:208`, `check_obligations.sh:301`, `check_corpus.sh:51`, `check_corpus.sh:95`, `check_corpus.sh:115`, `check_corpus.sh:127`, `check_corpus.sh:151`, `check_corpus.sh:161`, `check_corpus.sh:172`, `check_corpus.sh:225`, `check_corpus.sh:240`, `check_corpus.sh:248`, `check_corpus.sh:268`, `check_corpus.sh:277`, `check_corpus.sh:293`, `check_corpus.sh:296`, `census.sh:47`, `census.sh:48`) landing on a line marked `# @gate`, and every `# @gate` mark being cited by at least one of the three documents; the Lean counts the two notes quote (3711 lines, 126 theorems) confirmed against the file; every summary line the corpus gate prints quoted verbatim by both reader documents; the obligation gate's summary line quoted verbatim by both reader documents; and the coverage-boundary lines of "The coverage boundary, printed by the gate" compared line-for-line with `sh formal/lean/census.sh`

# the audit register ("The audit register: a finding is only finished when it is dispositioned")
awk -F'|' '/^- `#[0-9]+ \|/ {n++; d=$4; gsub(/^[[:space:]]+|[[:space:]]+$/,"",d); if (d=="open") o++} END{print n" findings, "o+0" open"}' notes/mirror-seam-audit.md   # 9 findings, 0 open

# the corpus ("The differential corpus: two implementations, the same inputs")
sh formal/lean/check_corpus.sh                                   # OK corpus: 17 cases, 17 agree, 0 differ; OK unifier: 23 probes, 23 agree, 0 differ
ls formal/lean/corpus/*.txt | grep -v ids.txt | wc -l            # 17 fixtures
ls formal/lean/corpus/unify/*.txt | grep -v ids.txt | wc -l      # 23 unifier probes
wc -l < formal/lean/corpus/ids.txt                               # 17 ids in the manifest the driver reads with no arguments
grep -c '^from_test ' formal/lean/corpus/*.txt | awk -F: '{s+=$2} END{print s}'   # 17, one provenance line per fixture
grep -o '^expect [a-z_]*' formal/lean/corpus/*.txt | sed 's/expect //' | sort -u | tr '\n' ' '   # the report kinds covered
awk 'NR>=151 && NR<=153' packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam   # Malformed, and the comment saying contextual makes it unreachable

# claims about other files
grep -rin 'class' packages/gleam_parser/src | wc -l                            # 0
grep -n '^## [1-7]\. ' notes/metatheory-class-dictionaries.md | cut -d: -f1   # 171 187 222 240 297 323 332 — the line the catalogue's seven `metatheory-class-dictionaries.md:NNN` citations point at
grep -nE ' {2,}\((WellFormed|Pin|Index|Specificity|Select|Fits|Elab)\b' notes/metatheory-class-dictionaries.md | cut -d: -f1 | tr '\n' ' '   # 88 104 120 124 129 153 160 — the rule labels "The seven rules, written out" copies, and the lines the Lean `Rules …` citations carry
grep -n 'NotARecordRow, UnusedParameter' notes/metatheory-class-dictionaries.md | cut -d: -f1   # 92 — the (WellFormed) paragraph this page cites
grep -n 'is the rule `candidates` adopted' notes/metatheory-class-dictionaries.md | cut -d: -f1   # 133 — the (Specificity) paragraph this page cites
grep -nE '^## Example 1:|^### Instances the program does not have in scope' guides/class_dictionaries.md | cut -d: -f1 | tr '\n' ' '   # 289 354 — the two headings the "guide's two programs" section cites
grep -n "The base system's own progress and preservation" notes/metatheory-class-dictionaries.md  # 381 — the start of the guide's 381-383 citation
grep -n 'the row constrains the shape' notes/metatheory-class-dictionaries.md                      # 352 — the start of the guide's 352-353 citation
grep -oE 'metatheory-class-dictionaries\.md:[0-9]+' guides/understanding_the_formal_proof.md | cut -d: -f2 | sort -u | tr '\n' ' '   # 104 120 124 129 133 153 160 171 187 222 240 297 323 332 352 381 88 92 — every line the guide cites in that note (the sort is lexical, which is why 88 and 92 land last); this set must equal the eighteen numbers the six greps above produce
grep -rin 'class' packages/gleam_ir/src | wc -l                                # 0
grep -o 'ir\.[A-Z][A-Za-z]*' packages/gleam_parser/src/eyg/parser/parser.gleam | sort -u | wc -l   # 27 names in the sugar grep; 20 are Expression constructors, 7 are not
grep -n 'pub type Expression' packages/gleam_ir/src/eyg/ir/tree.gleam          # 16; the 21 constructors sit on 17-43

# the coverage boundary the gate prints ("The coverage boundary, printed by the gate")
sh formal/lean/check.sh | sed -n '/blob sha current/,/obligation 9/p'   # the whole block quoted above
git ls-files 'packages/gleam_ir/src/*.gleam' | xargs wc -l | tail -1      # 1126 total, 6 files
git ls-files 'packages/gleam_parser/src/*.gleam' | xargs wc -l | tail -1  # 1674 total, 7 files
git ls-files 'packages/gleam_analysis/src/*.gleam' | xargs wc -l | tail -1 # 2824 total, 8 files
wc -l < packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam   # 889, obligation 9
grep -cE '^  [A-Z][A-Za-z0-9_]*([({].*)?$' packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam  # 16 constructors of error.Reason (the file has one pub type), vs 6 mirrored
grep -c '^  | ' formal/lean/Theorems.lean                                  # 345 Lean constructor clauses, all inductives
git hash-object packages/gleam_ir/src/eyg/ir/tree.gleam                    # 1fb9a7ad… — the sha the mirror must cite
grep -rn 'elaborate\.elaborate' --include='*.gleam' packages/*/src | grep -v '/build/'   # one hit, cli/internal/opt_in.gleam:122
```

Two figures on this page cannot be re-derived by grep. The axiom distribution in
"What `#print axioms` audits" comes from elaborating the file (`lean formal/lean/Theorems.lean`,
then counting the printed lines), and the timings and the worked example's byte counts are
measured on this host at this revision — they are labelled as such where they appear.
