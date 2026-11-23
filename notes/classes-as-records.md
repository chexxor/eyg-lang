---
name: classes-as-records
description: Design plan and feasibility survey for replacing Haskell-style type classes with class-as-record dictionaries, canonical/via resolution and gradual laws in EYG.
date: 2026-11-21
---

# Where this stands (2026-11-23)

**One CLI command runs the selection pass: `eyg elaborate`.** `class_/elaborate.gleam`
is imported by `packages/gleam_cli/src/eyg/cli/elaborate.gleam` and its JSON class-table
reader, so `eyg elaborate <program> --table <classes.json>` prints one selection line per
class hole and the rewritten program as IR JSON. `eyg run`, `eyg eval` and `eyg check`
still never call it: a program that writes a class-name hole still fails there. Re-check:

```sh
grep -rn "import eyg/analysis/class_/elaborate" packages --include=*.gleam
eyg run -c 'perform StandardOut(monoid)'
```

The first grep prints the pass' own test, the CLI's two non-test files and those two
files' tests - nothing else. The second command prints exactly `error: variable undefined:
monoid` (hint: `check the variable name or add a \`let\` binding before it is used`);
`eyg check` words the same failure as `error: missing variable 'monoid'`. `gleam test` in
`packages/gleam_analysis` (110 tests, no failures, 2026-11-23, on `javascript/bun` and in
the erlang container) and in `packages/gleam_cli` (158 tests) exercise the pass from both
sides. The module is experimental: it has no published package name and its path may move,
and `elaborate` is not in a published `eyg` binary yet.

The user-facing explanation, with the two programs that need this functionality, is in
`guides/class-dictionaries.md`. Everything below is the design record: what is expressible
in the language today, what the spike demonstrates, and what is blocked on what.

# Why

Type classes solve "one name, behaviour chosen by type". EYG has no such mechanism:
overloading today is either a monomorphic builtin (`!int_compare`, `!binary_compare`) or a
record of functions passed by hand. This note plans an alternative that keeps the ergonomics
and drops the shadow system: a class *is* a record type, an instance *is* a value of it, and
the only mechanism is dictionary passing plus implicit selection.

## What EYG can express today (verified 2026-11-21)

These are the ground facts the design has to work with, each with the check that re-derives it.

| finding | where | re-check |
| --- | --- | --- |
| Class = record type, instance = ordinary value, explicit passing works with no compiler change. | any `.eyg`; `!list_fold` is `(List(a), b, (a,b) -> b) -> b` in `guides/builtins_reference.md` | the command below prints `10 24 9` |
| Two instances for the same type coexist with no newtype wrapper, because an instance is a value in scope, not a global table entry: `mono` and `mul` are both dictionaries over `Int`. | the snippet below | `... fold(mono, [1,2,3,4])` is `10`, `... fold(mul, [1,2,3,4])` is `24` |
| Consumers need only the fields they use: a dictionary with extra fields is accepted. Row polymorphism already gives class extension. | `t.RowExtend` / `rewrite_row` in `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam` | `fold({empty: 0, append: ..., extra: 7}, [4,5])` is `9` |

The one command behind those three rows:

```sh
eyg run -c 'let mono = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let mul = {empty: 1, append: (a, b) -> { !int_multiply(a, b) }}
let fold = (d, xs) -> { !list_fold(xs, d.empty, (x, acc) -> { d.append(x, acc) }) }
let _ = perform StandardOut(!int_to_string(fold(mono, [1,2,3,4])))
let _ = perform StandardOut(" ")
let _ = perform StandardOut(!int_to_string(fold(mul, [1,2,3,4])))
let _ = perform StandardOut(" ")
perform StandardOut(!int_to_string(fold({empty: 0, append: (a, b) -> { !int_add(a, b) }, extra: 7}, [4,5])))'
```

A record is a function-carrying value and a field is selected with `.`, so a class dictionary
is not a new kind of thing in EYG - it is what the language already does.

| The type language has one kind and no type-level application: `Type(var)` has no `TypeApp`, so `f : Type -> Type` (the article's `Functor`) is not expressible. | `packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam`, comment "isomorphic as the opposite of kinded, all types have the same kind" | `grep -c "TypeApp" packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam` prints `0` |
| Types are not values, so an associated type cannot be a record field today. `!capture` (value -> AST) exists in the spec's type but is commented out in analysis. | `isomorphic.gleam` `ast()`/`reference()`; `contextual.gleam` line ~626 | `grep -n '"capture"' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` shows it commented |
| The IR has no declaration or type node: every constructor of `Expression` is a value node. Classes/instances have no IR encoding, so syntax for them must be elaborated *before* the IR or a node added. | `packages/gleam_ir/src/eyg/ir/tree.gleam`; `spec/README.md` node list | `sed -n '/pub type Expression/,/^}/p' packages/gleam_ir/src/eyg/ir/tree.gleam` |
| Inference is node-for-node: `all_errors`/`info_at` `strict_zip` the original and annotated trees, so analysis cannot insert a dictionary argument without changing that invariant (or adding the node upstream). | `contextual.gleam` lines 131 and 161 | `grep -n strict_zip packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` |
| Inference is levels-J with row polymorphism: `Context{env: List(#(String, Poly)), level, bindings}`, `gen`/`instantiate` in `type_/binding.gleam`, work-list unification in `type_/binding/unify.gleam`, expected-type push in `with_expected_type`. | `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` | `cd packages/gleam_analysis && gleam test` |
| Functions carry their effect row in their type (`Fun(arg, eff, ret)`) and effect rows are row-polymorphic: the language already resolves "which handler answers this label" structurally, which is the same shape as instance search. | `isomorphic.gleam` `EffectExtend`; `unify.gleam` `rewrite_effect` | see `guides/advanced_effects.md` |

Consequence: the cheap half of the plan (dictionaries as values, coherence by scope,
composition by row extension) is expressible *today* as library code. What is missing is
implicit selection, the coherence rule that picks one canonical instance, and anything that
needs types to appear where values live (associated types, higher-kinded classes).

## Design decisions recorded here

- No parser or IR change in the first spike: selection is studied as a function over
  monotypes, in `packages/gleam_analysis`, because inserting an argument into the IR breaks
  the node-for-node invariant above.
- Canonical lookup keys on the head constructor of the type, not on syntax: `Int`, `String`,
  `List t`, `Record{...}`. See the spike section below.
- Classes are for type-indexed behaviour. Capabilities already have an answer in this
  language: effects (`Perform`/`Handle`, `EffectExtend` rows). Do not model a capability as a
  class; the handler *is* an implicitly scoped dictionary and the runtime already picks it.

## Elaboration

A class is a closed record type over its parameters, in the AST that already exists:

```
Monoid a  ==  Record(RowExtend("empty", a,
                    RowExtend("append", Fun(a, Empty, Fun(a, Empty, a)), Empty)))
```

An instance declaration elaborates to two things: a `Let` binding of a record value (this is
what `via` and any explicit call pass today), and one row in the canonical table, keyed
`{class label, head constructor of the parameter type}`. There is no dictionary *type*
notion to add, no instance table in the value language, and the interpreter and compiler
need no change - a dictionary is a record and calling a field is `d.append(x, y)`.

A constraint at a call site is an extra function parameter whose type is the class's record
row, with the field types left as unbound `Var`s. That representation is what makes the
spike expressible without touching the IR: resolving means binding those vars to a record
value already in scope.

## The spelling, decided

A constraint has to be *written* with syntax that already exists: no parser, IR or builtin
change is allowed. Chosen: **an unbound identifier whose label is a declared class name**,
in a value position - `total(monoid, steps)`.

Why that one:

- it is legal syntax today and already an error today: `contextual.gleam:330-333` gives an
  unbound variable a fresh meta and records `error.MissingVariable(x)`, and the CLI prints
  "variable undefined". So the spelling can only turn an existing failure into a selection;
  it cannot change what a working program means.
  re-check: `eyg run -c 'perform StandardOut(monoid)'` prints `error: variable undefined: monoid`.
- inference already tolerates the unbound variable and pins its type from the surrounding
  call, so the elaborator can read the type at that node after a normal inference run
  instead of inventing a constraint language. re-check:
  `sed -n '330,333p' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`.
- a dictionary is a value, so the hole sits in a value position: no type syntax is touched.
- the override case needs no mechanism: a `let monoid = {...}` in scope is an ordinary
  binding and nearest-binding-wins shadowing hides the class name, which *is* `via`, the
  test double and the capability injection, all at once.
  re-check: `eyg run -c 'let x = 1 let x = 2 perform StandardOut(!int_to_string(x))'` prints `2`.

Rejected:

| alternative | why not |
| --- | --- |
| `vacant` as the hole | it has no textual syntax (`guides/syntax.md` "Vacant"), and the word itself parses as an identifier: `eyg eval -c 'vacant'` reports `variable undefined: vacant`. |
| a hand-written `<class>_canonical` accessor | it is explicit, so it performs no selection; a `let` already does this today. Useful as the *table*, not as the spelling. |
| a new builtin (`!select`) | builtin signatures live in the spec suite; a new builtin is a spec change, out of bounds. |
| a new IR node or type annotations | both are IR/parser changes, out of bounds, and the node-for-node invariant in `contextual.gleam:131,161` is what keeps analysis consumers working. |

Declarations are conventions, not syntax: a class lives in the module that exports its
canonical dictionaries, and an instance for class `c` and type head `h` is an exported value
named `c_h`, with heads `int`, `string`, `binary`, `list`, `record`, `union`, `fun`, `promise`,
`any` (a type whose head is not one of those: an unresolved variable), or the sorted
`_`-joined labels for a record or union - see `head_of` in
`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` and `head_name` in
`elaborate.gleam`, pinned by `head_naming_test`.
`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` already makes.

Known boundary, stated rather than hidden: selection needs the type at the use site. When
the type is still an unresolved meta there - a generic function whose caller chooses it -
the constraint must be deferred to the call site as an added parameter. The first
implementation reports a diagnostic for that case instead of deferring; the deferral is the
next feature, not part of this one.

## Resolution algorithm (the part worth getting right)

`resolve(class, type, scope, table, bindings)`:

1. `binding.resolve` the type, then take its head: `Integer`, `String`, `Binary`, `List t`,
   `Record row`, `Union row`, `Fun`, `Promise`, `Var`.
2. Candidates in order of specificity: an entry bound in `scope` for this class and a
   unifiable type; then the canonical table entry whose key head matches; then a table entry
   for the same class whose key is a variable (a blanket instance).

`scope` is searched **innermost-first**: the nearest binding of a label is the one tried,
exactly as `Lambda`/`Let` prepend to `env` and as `list.key_find` at
`contextual.gleam:323` resolves a variable. Both `canonical.resolve` and
`elaborate.candidates` use that order; pinned by
`the_nearest_local_dictionary_is_the_one_tried_test` (canonical) and
`a_nearer_binding_of_the_instance_name_wins_test` (elaborate).
3. Coherence, applied when step 2 reaches the table: only the module that declares the head
   constructor of the type, or the module that declares the class, may contribute a canonical
   entry. Third-party modules contribute named values only.
4. One candidate: `binding.instantiate` its scheme and `unify` it with the expected
   dictionary row. Several: `Ambiguous(class, type, ids)`. None: `Missing(class, type)`.
5. The chosen dictionary is then an ordinary value. `via` is not a second mechanism: it puts
   the value in `scope` at that call site, and step 2's first rule wins by being nearer.

Because a local binding outranks the table, the same instance declaration form serves local
override, test double, and capability injection; the only special-cased thing is *which*
canonical entry the table holds.

Where it hooks, and the cost of each choice:

- **(A) before analysis.** A pass over the IR inserts the dictionary parameters and arguments
  as `Lambda`/`Apply`/`Let`/`Variable` nodes that already exist. `strict_zip` in
  `contextual.gleam:131,161` stays true, the interpreter and compiler stay untouched, and the
  cost is a second pass plus a place to record class and instance declarations. No IR node is
  needed if declarations are a package convention (a module exporting
  `<class>_canonical` records), which is what the spike assumes.
- **(B) inside analysis.** `do_infer` records the chosen dictionary in node meta and a later
  step rewrites the tree. Cheaper to write, but it breaks the node-for-node invariant, so
  `all_errors`, `info_at`, `type_at`, `scope_at` and every consumer that zips meta to the
  original has to change. Rejected for the spike.
- Ownership for step 3 is recoverable: `check_with_references` already threads a dict of
  reference to scheme (`contextual.gleam:104`), and `Reference` carries package, version and
  module CID, so "which module declared this" is metadata away, not a new subsystem.

## Composition by row extension

`Foldable c extends Collection c` is a wider record row, not a new relation. This already
holds today: a consumer that uses `empty` and `append` accepts a dictionary carrying
`extra: 7` (verified above), because `rewrite_row` in `unify.gleam` walks to the field it
needs and leaves the rest. Two encodings, both expressible now:

- **flat**: the `Foldable` dictionary carries `Collection`'s fields beside its own. One
  lookup, no qualified access, and row extension is just record extension.
- **nested**: `{collection: {...}, fold: ...}`. Cleaner ownership, but every use is
  `d.collection.insert`, which reads like a module rather than a class.

Recommend flat, but build it field by field, not with `..`. Corrected 2026-11-22: `..` is an
*overwrite*, it cannot add a field (`guides/syntax.md` "Record Update (Overwrite)"), so
`{fold: ..., ..collection_dict}` is a program that fails at runtime:

```sh
$ eyg run -c 'let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {sum: 1, ..coll}
perform StandardOut(!int_to_string(sub.sum))'
error: missing record field: sum
hint: check the record contains this field before selecting or overwriting it
```

What works is writing the parent's fields out, which is what a derived instance would emit:

```sh
$ eyg run -c 'let coll = {empty: 0, append: (a, b) -> { !int_add(a, b) }}
let sub = {empty: coll.empty, append: coll.append, sum: 1}
let use = (d) -> { !int_add(d.empty, d.sum) }
perform StandardOut(!int_to_string(use(sub)))'
1
```

Field order is irrelevant on both sides of the equation: a consumer of `{empty, sum}`
accepts `{sum: 1, append: ..., empty: 0}` (the command above with fields shuffled also
prints `1`), the value printer sorts fields (`eyg eval -c 'let r = {b: 1, a: 2} r'` prints
`{a: 2, b: 1}`), and the *index* name sorts labels too - `row_suffix` does
`list.sort(labels, string.compare)` (`elaborate.gleam:618`), so `{x, y}` and `{y, x}` are
both `record_x_y`.

## Associated types

The article's `type Elem c` inside a class is the piece EYG cannot express. `Type(var)` in
`isomorphic.gleam` has no type-level application and no type-as-value node, and the header
comment is explicit: "isomorphic as the opposite of kinded, all types have the same kind".

- **(a) a kinded type layer**: add `TypeApp` and type-variable sorts to `Type`, kind-check in
  `do_unify`, extend `ftv`/`gen`/`instantiate` in `binding.gleam`. The work is mechanical but
  wide: `isomorphic.Type` is matched exhaustively by `resolve`, `gen`, `do_inst`, `do_unify`,
  `do_occurs_and_levels`, `ftv` and `close` - seven case expressions to update, plus errors.
  This is also the prerequisite for `f : Type -> Type`.
- **(b) a value-level witness**: the dictionary carries a phantom marker and the consumer
  reads the element type from it. No new type layer, but the type leaks into values, the user
  sees the witness, and it is exactly the `Proxy` dead end.

Recommend (a), and treat "associated types or higher-kinded classes" as one decision, since
both need it. Do not do (b) as a stepping stone; it will not be thrown away.

## The inference fork, and the recommendation

- **Keep full HM**: constraints are ordinary parameters with record-row types, resolved when
  the constraint is generated (after the value arguments are unified, with
  `with_expected_type` available for the push in the other direction). What is then
  impossible: associated types, `Functor`-style classes, any type-level computation. What is
  gained: inference stays as it is, and ambiguity is decidable at one point per call site.
- **Allow annotations**: buy (a) at the price of the current inference - levels-J cannot
  invent a type-level function, so an instance must state its type fields, and type-level
  search has to be bounded by hand.
- **Recommendation**: two tiers, HM in the value language and a closed kind fragment
  (`*` and `* -> *` only, no type-level computation) for class headers, where an instance
  that uses a type field must write it out. That keeps today's inference untouched for
  everything that does not ask for associated types, and it is the line 1ML draws.

## Laws, two tiers

There is nothing to check a law against today: `error.Reason` has no equation-shaped case and
analysis never evaluates. Honest costs:

- **Tier 1, counterexample search** (the realistic first step): compile the law to a program
  that evaluates both sides over generated values of the instance's type and reports the first
  disagreement, run at `instance` declaration time. No SMT, no new type layer, no proof terms;
  it catches the mistakes that matter (wrong `append`, wrong identity) and misses anything over
  function fields. Cost: a value generator per head constructor, and a policy for which laws
  run at build versus on demand.
- **Tier 2, SMT discharge**: needs a lowering of the language to a decidable fragment. EYG has
  `!fix` (general recursion, documented in `spec/README.md` as giving "no guarantees about
  memory usage"), effects, and records with arbitrary rows, so there is no decidable fragment
  to lower into yet. Not a small gap; do not plan on it.
- **Proof obligations with erasure**: needs a proposition layer and an erasure pass. There is
  neither, and QTT-style multiplicity would have to be threaded through inference. Deferred
  outright.

## The macro boundary

EYG has no macro system: `packages/gleam_parser` is a fixed grammar and the IR is the stable
interface (`spec/README.md`, "there is no syntax"). So `@derive` is not a macro question here
first:

- **derive belongs in the elaborator.** Generating `Monoid (Pair a)` from a data shape needs
  the field types of the constructor, i.e. it needs the analysis. A textual generator emits
  untyped source and re-derives nothing.
- **resolution and law checking must not be source generation.** Both are type-directed; if
  they were done before analysis they would re-implement, worse, the implicit search that
  step 2 above is doing inside the type system.
- **user-extensible compile-time strategy** ("check my laws my way") is the last thing to
  design, and the model to copy is elaborator reflection, not a Lisp-style expander: a
  phase that runs after types exist. Out of scope until elaboration is settled.

## The spike (experimental, not wired into inference)

`packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` plus
`packages/gleam_analysis/test/eyg/analysis/class_/canonical_test.gleam`. It builds classes and
instances as ordinary `binding.Poly` values and runs selection against the real monotype
representation. Nothing in `inference/`, the IR, the parser or the spec is touched.

Run it:

```sh
cd packages/gleam_analysis
gleam format --check src test && gleam build --target javascript --warnings-as-errors && gleam test --target javascript --runtime bun
```

The BEAM half of the CONTRIBUTING gate needs `escript`, which this host does not have; it was
run in the container CONTRIBUTING names, passing the host's `gleam` binary in. Copy the flags
from CONTRIBUTING rather than from here - the invocation below is that command with only one
package, and `docs/world/traps.md` records why they matter:

```sh
podman run --rm --security-opt label=disable -v "$PWD":/work:rw \
  -v "$HOME/.local/bin/gleam":/usr/local/bin/gleam:ro -w /work \
  docker.io/library/erlang:27-slim sh -c '
  cd packages/gleam_analysis && gleam format --check src test && gleam build --warnings-as-errors && gleam test'
```

Fresh check that neither this note nor CONTRIBUTING drifted back to the mount labels that
relabel the host tree (the pattern is written `[,zZ]` so it does not match this line itself):

```sh
grep -c ':rw[,zZ]\|:ro[,zZ]' CONTRIBUTING.md notes/classes-as-records.md
```

Both files print `0`, so neither mounts with a `,z` or `,Z` label; the `label=disable` flag
above is the one CONTRIBUTING's command gives, and `docs/world/traps.md` says why the labels
are the wrong fix.

What the tests establish, in the order they appear:

- the canonical dictionary is selected from the *inferred* type (an unbound variable pinned to
  `Integer` by unification), and the selected value then unifies with the parameter position
  the call site expected;
- two canonical entries for one type are `Ambiguous`, not a preference;
- a `via` dictionary in scope wins at that call site and the next call site sees the canonical
  one again - the override is an argument, not a global change;
- a dictionary of the wrong shape, and a dictionary missing a required field, are rejected by
  ordinary row unification;
- a dictionary wider than the class asks for is accepted, and accepted *across class labels*:
  eligibility is "is a value of this record row", not "was declared for this class name";
- a `String` instance found through an open index is used for `String` and refused for
  `Integer`: the head constructor is an index, unification decides.

What the spike taught, that the design above had wrong or missing:

- **A class row must carry an open tail and an instance row a closed one.** With a closed
  class tail, `{append: ...}` rejects a `{empty: ..., append: ...}` dictionary; with an open
  class tail and a closed dictionary, extra fields are accepted and missing fields are still
  `MissingRow`. That asymmetry is the representation rule, not an optimisation.
- **`expected_dictionary` (class parameter pinned to the call-site type) is part of selection,
  not a convenience.** Selection written against the un-pinned class row accepts a dictionary
  for the wrong type; the first version of the spike did exactly that and passed its own tests.
- **An instance's key and its dictionary must instantiate as one scheme.** The spike calls
  `instantiate` twice, so a row-pattern instance matches a wider type through its key while
  its dictionary stays written for one concrete shape - the last test asserts the resulting
  `NotAMember` rather than hiding it.
- **Ambiguity errors need the candidate list.** `Reason` here carries ids; `error.Reason` in
  `type_/binding/error.gleam` now carries them too - see "The diagnostics, decided".

Still not covered by the spike, by design: nested resolution (a dictionary whose own field
constraints need solving), coherence *ownership* (the module-ownership rule is asserted in the
algorithm and only simulated here by `canonical: Bool`), and anything law-shaped.

## The diagnostics, decided (2026-11-22)

`error.Reason` (`packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam`) now
carries selection failures, named after what the pass checks instead of after Haskell's
vocabulary. `debug.render_reason`/`debug.hint` give each a message and a hint, and
`elaborate.to_reason` converts a pass failure into these. Re-check:
`grep -n Dictionary packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam`
plus the tests `class_dictionary_reasons_test` (debug_test) and `dictionary_reasons_test`
(elaborate_test).

| reason | what it says |
| --- | --- |
| `MissingDictionary(class, head)` | nothing named `<class>_<head>` or `<class>_any` was in scope; the message prints the name to define |
| `AmbiguousDictionary(class, head, ids)` | more than one candidate was in scope; `ids` is the candidate list, in scope order, so the message is stable |
| `UndeterminedDictionary(class)` | the value type the class is used at was never pinned at the use site, so there is no head to index by |
| `DictionaryMismatch(class, reason)` | the type at the hole is not of the class' shape at all (`plus_one(monoid)`) |
| `DictionaryNotAMember(class, instance, reason)` | a candidate was chosen but its fields do not fit the class row; `reason` is an ordinary unification reason |

- `fits` unifies (class row, instance) - the row is *expected*, the program's value is
  *given*. The exact strings are now pinned in `not_a_member_test` and `missing_field_test`:
  a `{empty: "zero", append: (a, b) -> { a }}` dictionary reads
  `type mismatch given: String expected: Integer`, and a record missing a field reads
  `missing row '<the field it lacks>'`. The other argument order reverses the mismatch
  reading; the row label is right either way, because `rewrite_row` reports the label the
  *other* side ran out of.
- The pass keeps its own `Failure` type and exposes `to_reason`, because `Unresolved` holds
  the second inference pass's list of tree-path/reason pairs, which `Reason` cannot carry; the
  paths are dropped and the pass does not try to re-point them. `Malformed` in `Failure`
  records the internal invariant that the annotated and source trees have the same shape and
  renders as `error.Todo`.
- Reasons leave their types as inference wrote them. A caller that still holds the binding
  store can call `error.resolve`; the pass does not, because `binding.resolve` asserts a
  binding exists for every index and the store need not survive a failure.
- `NotACanonicalOwner` is deliberately *not* emitted. The pass has no module provenance, so it
  cannot decide the ownership half of coherence, and a reason that reads like a verdict for a
  check that never ran would be wrong. What it needs: hub metadata naming the module that
  declared the class and the module that declared the head constructor.

### Cross-module canonical instances, decided (2026-11-22)

The pass takes canonical instances from other modules: `elaborate.External(name,
reference)` names the instance and the module whose *entry value* is the dictionary, and
`rewrite` emits that `ir.Reference` - an existing node, no new IR, no syntax change.

- **No ownership check, still.** A published instance is accepted for whichever
  (class, head) the caller's table lists. The pass records where a dictionary came from -
  in the `Selection` and in a report (`monoid_int@<cid>`) - but does not decide whether
  that module *may* provide it, for the provenance reason above. What is new: a
  contradiction inside one table is reported. Two published entries under one name are
  `Ambiguous`, because nothing here prefers one module over another (`
  two_published_entries_under_one_name_are_ambiguous_test`, the only way that report is
  reachable now).
- **A published entry never overrides the program.** A name the program has in scope wins,
  and a broken local instance stays fatal rather than falling back to the table
  (`a_published_entry_does_not_hide_a_local_one_test`). The table fills a gap.
- **An instance is a module's entry value, not one of its fields.** Reaching a field of a
  larger module would mean emitting `Select` over `Reference`, which the pass does not do:
  a dictionary meant to be shared is published as a module whose entry value is that
  record. The CLI therefore names instances by content id - the pass rewrites to the
  reference it was given, and inference types references from the content-keyed table it
  is handed, so an `@package` name would have to be resolved to a cid before selection.
- **Hygiene, re-argued.** The hygiene argument in
  notes/metatheory-class-dictionaries.md is that the pass invents no names, so nothing can
  be captured. A `Reference` keeps that: it introduces no binder and no free variable, it
  is a closed term named by content id, so no program name can be captured by it and no
  name inside the published module can be captured by the program. The new coupling is
  that the published module is inferred separately: its dictionary is *that module's* value
  at the class row. That is why `fits` unifies the class row against the reference's own
  generalised type before rewriting, and why the second pass re-derives the whole program
  rather than trusting the table.
- **Depth between modules is not ordered.** Specificity (exact beats blanket) is stated
  within one table; between a program's scope and the published table the rule is locality
  (program first). There is no rule for two *modules* offering the same (class, head), and
  inventing one is the provenance problem, not a selection problem.

## What the generative tests pin (2026-11-22)

The tests in `test/eyg/analysis/class_/elaborate_test.gleam` build programs by cross
product out of named pools (`value_forms`, `bad_dictionaries`, `extra_fields`) rather than
from a random generator, so a red case reproduces in CI with no seed to recover. The
properties asserted over every case, and the behaviours checked by running them:

- **the rewritten program is still an ordinary program**: for each generated program the
  final inference pass reports no errors at all on the tree the pass returned, and the
  selection is the one the naming convention predicts from the head constructor of the
  value type the arguments pin at the hole.
- **nothing is invented**: the tree keeps the same skeleton and the same binders, every
  name it mentions was already written by the program, and the class label is gone - the
  hole now names a binding the program has. So generated labels cannot capture anything.
- **resolution is a function of the program**: the same source elaborates the same way
  twice, and an instance table that adds classes the program never mentions changes nothing.
- **eligibility is subsumption, not exact shape**: an instance with extra fields is
  accepted, for every extra field type.
- **a bad instance is always refused**: missing field, wrong shape, fields that cannot
  agree, all end in `NotAMember` with an ordinary reason - never a silent selection.
- **scope decides the report**: no instance -> `Missing`; the exact one -> selected;
  only a blanket one -> that one; both -> `Ambiguous` listing the candidates in scope
  order.
- **shadowing is the same shadowing inference uses**: a later definition of the instance
  name wins, so `bad; good` selects the good dictionary and `good; bad` reports the bad
  one. This is `list.find` on an innermost-first environment, matching `list.key_find`
  at `contextual.gleam:323` and `Lambda` prepending `[#(x, scheme_x), ..env]`.
- **a constraint inside a generic function is reported, not deferred**: `Undetermined`,
  because the caller decides the value type and this pass cannot see it. It is not pushed
  up into the function's dictionary argument - there is no such argument in the surface
  language (see "The inference fork").
- **laws are not part of eligibility**: `{empty: 0, append: (a, b) -> { a }}` - left
  identity, not a monoid - is accepted. The class row constrains the *shape and types* of
  an instance, never its equations; the law half stays in the "Laws, two tiers" section
  and is checked, if at all, by separate tooling.

The same behaviours, stated as rules with progress, preservation, determinism, hygiene and
coherence proofs, are in `notes/metatheory-class-dictionaries.md`.

## Open questions carried forward

- Where do class and instance declarations live without an IR node? A package convention is
  enough for the spike, but a published package needs the hub to know a module is a class.
- Does a blanket instance over `List t` need instance-local scope, or is table lookup by head
  constructor enough? The spike covers one level, not nested resolution.
- Ambiguity reporting: solved - `error.AmbiguousDictionary` carries the candidate list and
  `debug.hint` says how to disambiguate (see "The diagnostics, decided").

## Verdict, piece by piece

Each row's evidence is a command that was run on 2026-11-21, not an intention.

| piece | state | evidence |
| --- | --- | --- |
| Class as a record type, instance as an ordinary value, dictionary passing as the only mechanism | **works now**, in library code, no compiler change | `eyg run -c '...'` prints `10 24 9` (command above): two dictionaries over `Int`, explicit passing, wider dictionary accepted |
| Composition by row extension (the thing MPTCs and fundeps paper over in Haskell) | **works now**, with a representation rule | the `10 24 9` command at the value level; `wider_dictionary_is_accepted_for_a_parent_class_test` and `dictionary_missing_a_required_field_is_rejected_test` at the type level - both need an open class tail and a closed instance row |
| Coherence: one canonical instance per (class, head), everything else a named value | **spike-demonstrated** | `canonical_dictionary_is_selected_at_a_call_site_test`, `two_canonical_instances_for_one_type_are_ambiguous_test` (packages/gleam_analysis, 110 tests pass on javascript/bun and in the erlang container, re-measured 2026-11-23) |
| `via` as a scoped override that never leaks | **spike-demonstrated** | `via_dictionary_overrides_locally_and_does_not_leak_test`: the scope dictionary wins, the next call sees the canonical one |
| Canonical found by the inferred type, not the call's syntax; head constructor as an index only | **spike-demonstrated** | `blanket_instance_is_found_by_unification_test`: used for `String`, refused for `Integer` by the key check |
| Elaborating the dictionary into the term (inserting the implicit argument) | **not possible without an elaboration pass before analysis** | `contextual.gleam:131,161` `strict_zip` original to annotated tree; option (A) in the design section keeps that invariant, option (B) breaks it |
| Associated types as record fields (`type Elem c`) | **not possible without a kinded type layer** | `grep -c "TypeApp" packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam` is `0`; `!capture` commented out at `contextual.gleam:626`; cost = the seven exhaustive case expressions listed above |
| Higher-kinded classes (`Functor (f : Type -> Type)`) | **not possible without the same kinded type layer** | same `TypeApp` absence: there is no type-level application in `Type(var)` |
| Refinement/SMT-checked laws | **needs research** | no equation shape in `type_/binding/error.gleam`; `spec/README.md` records `!fix` as giving "no guarantees about memory usage", so there is no decidable fragment to lower into |
| Counterexample-search laws | **needs research, cheapest next step** | nothing evaluates during analysis; the work is a value generator per head constructor plus a build-time-vs-on-demand policy |
| Proof-obligation laws with erasure (QTT-style) | **not possible without a proposition layer, an erasure pass and multiplicities in inference** | none of the three exists in `packages/gleam_analysis` or `packages/gleam_compiler` |
| `@derive` boilerplate generation | **not possible without elaborator work** (belongs there, not in a macro layer) | `packages/gleam_parser` is a fixed grammar and `spec/README.md` states the IR is the interface: there is no macro system to hook, and generation needs field types, i.e. the analysis |
| Resolution or law strategy as user-written compile-time code | **needs research**, model is elaborator reflection, not a pre-elaboration expander | deferred in the design section until elaboration is settled |

The short version: the half of the plan that is about *values* (classes as records, scoped
coherence, composition by rows) already works in this language and the spike shows selection
can be specified over the existing monotype representation. The half that is about *types*
(associated types, higher-kinded classes) is blocked on one decision - add a kinded type layer
- and the half that is about *laws* has nothing to check against yet.

