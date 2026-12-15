---
name: metatheory-class-dictionaries
description: Sequent-form rules, progress, preservation, determinism and hygiene for the class-as-record dictionary selection elaboration landed on the modula branch, and the parts deliberately left unproved. Load-bearing, not a scratch note: this is the normative rule source that formal/lean/Theorems.lean mirrors, and the line numbers cited there and in the guide and formal/README.md are re-derived by formal/lean/check.sh, so deleting this note or re-flowing these lines fails the gate.
date: 2026-11-22
---

# Scope

This note describes the one new piece of functionality on `modula`: the elaboration
pass `eyg/analysis/class_/elaborate.gleam` that resolves class-name holes to record
dictionaries. It adds no parser form, no IR node and no spec change, so "the new
language" is a relation on existing IR, not a new grammar.

The rules below are read off the implementation (`elaborate`, `hole`, `solve`,
`fits`, `rewrite`, `instance_name`), not written from a separate specification -
they are the implementation's own definition, so they cannot drift from it while
the module is the only implementation. Each theorem says which half is a hand
argument and which half is pinned by a named test.

For a reader coming to this from the proof side: the machine-checked mirror of these rules is
`formal/lean/Theorems.lean`, its entry point is [`formal/README.md`](../formal/README.md), and
[`guides/understanding_the_formal_proof.md`](../guides/understanding_the_formal_proof.md)
explains what is proved at which layer, and what is not.

# Judgements

Everything is written in the single-conclusion style EYG already uses: one
judgement, one answer, no backtracking. The store `θ : Meta ↦ Mono` is the
`Dict(Int, binding.Binding)` the analysis threads through every rule; `Γ` is the
value environment (a list of `(label, scheme)`, innermost first, as `contextual`
builds it); `C` is the class table; `Δ` records per-node annotations.

```
Γ ; θ ⊢ e ⇓ τ ; θ' ; ε        (base inference, contextual.gleam)
```

reads: in scope `Γ` and store `θ`, expression `e` synthesises the monotype `τ`,
updating the store to `θ'` and producing an outcome `ε ∈ {Ok, Error(reason)}`.
`Δ` is the tree of `(ε, τ, effect, quantified variables)` pairs, i.e. exactly
`ir.Node(Meta)`. Nothing here changes this judgement.

The extension adds one relation, read as "this node is a class hole and this
dictionary solves it":

```
C ; Γ ; θ ⊢ c ▹ i @ h          (selection, solve + fits)
```

and one relation on whole programs, the elaboration itself:

```
C ⊢ e ⇒ e' ; {i₁ … iₙ}         (elaborate)
```

The base rules used below, abbreviated to the three that matter:

```
                     x : σ ∈ Γ, first such (innermost)
  (Var)  ---------------------------------------------
                     Γ ; θ ⊢ x ⇒ Inst(σ) ; θ' ; Ok

                      c ∉ dom(Γ), α fresh meta
  (Hole)  --------------------------------------------------
          Γ ; θ ⊢ c ⇒ α ; θ ; Error(MissingVariable(c))

          Γ, x : Poly(τ) ; θ ⊢ e₁ ⇓ τ₁ ; θ₁ ; _     θ₁ ⊢ body ⇓ …
  (Let)  -------------------------------------------------------------
          Γ ; θ ⊢ let x = e₁ in body ⇒ …
```

`(Hole)` is the whole reason the extension is expressible at all: `contextual`
gives an unbound identifier a fresh meta and records the reason, it does not
stop. A class name is therefore a legal program that has a type, and that type
is what selection keys on. `Poly(τ)` is the generalisation `Lambda` and `Let`
do in `contextual.gleam`; nothing about generalisation is changed.

# The selection rules

`C` is a list of classes; `class c(a) { r } ∈ C` means a `canonical.Class` with
label `c`, one quantified parameter at index `a`, and dictionary row `r` with an
open tail so instances may be wider than the class asks for.

A table entry is checked before it is used. `well_formed(r, a)` is the side
condition `elaborate` added on 2026-11-22:

```
   a occurs inside r          a differs from every row-tail index of r
  -------------------------------------------------------------------   (WellFormed)
   class c(a) { r } is instantiated at a hole; otherwise IllFormedClass(c, problem)
```

`problem ∈ {NotARecordRow, UnusedParameter, ParameterIsRowTail}`. Without it a class
whose parameter does not occur in its row instantiates to a row that says nothing
about the use site, and a parameter bound to a row tail lets any record fit. Those
are the only two shapes `(Pin)` and `(Fits)` silently relied on. The check runs per
hole inside `solve` (`well_formed`, `occurs_in`, `occurs_in_row`, `row_tail_indices`,
`tails_in_row`), so an unused bad entry cannot break an unrelated program. Pinned by
`an_ill_formed_class_entry_is_reported_test`.

```
   Γ ; θ ⊢ c ⇓ α ; θ₀ ; Error(MissingVariable(c))      class c(a) { r } ∈ C
   p fresh                                        (α is the hole's annotation)
   r* = instantiate(r, a := p)
   θ₁ = unify(r*, θ₀ α)                                (Pin; failure -> ClassMismatch)
   τ = resolve(p, θ₁)
  --------------------------------------------------------------------------
   the class is being used at τ
```

`instantiate` is `elaborate.instantiate`: the class parameter becomes one known
meta `p` rather than a fresh one, which is what lets the parameter be read back
after unification. Any other quantified variable gets a fresh meta. Unifying the
row against the hole's annotation is the only place the parameter is pinned;
there is no type-level syntax for it, and the class row never mentions the
dictionary that will be chosen.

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

`(Specificity)` is the rule `candidates` adopted on 2026-11-22: an entry written for
this exact head hides the class' blanket entry of the same scope, at any depth. Before
it, `matched` was `candidates` and two visible entries were `Ambiguous`. The rule is
depth-blind because that is all the scope can say - see theorem 4.

"in scope order" and "first such" are **innermost-first**: `Γ` is built by prepending
in `contextual`, so the nearest binding of a label is the one tried. `elaborate.candidates`
uses `list.find` over that list, `contextual.gleam:323` `key_find` uses the same order for
ordinary variables, and `canonical.resolve` was fixed to match it on 2026-11-22 (it used to
`list.reverse` the scope and then take the head, i.e. outermost-first - two modules with
opposite rules). That order decides which binding of one *label* is used; it does not rank
two different labels against each other, which is why `(Specificity)` is stated without
depth. Pinned by
`the_nearest_local_dictionary_is_the_one_tried_test`,
`a_nearer_binding_of_the_instance_name_wins_test`, and
`an_exact_instance_wins_whichever_is_nearer_test`.

```
   (i, σ) ∈ Γ, first such                                   (the same (Var) lookup)
   d = instantiate(σ)                    unify(r*, d) succeeds
  ---------------------------------------------------------------------------      (Fits)
   fits(i, r*, Γ) = Ok
```

```
   C ; Γ ; θ ⊢ c ▹ i @ h        e' = e[hole at pre-order position p := Var i]
   ⊢ e' ✓  (second inference pass, all_errors = ∅)
  ----------------------------------------------------------------------------     (Elab)
   C ⊢ e ⇒ e' ; {…}
```

Reading `(Elab)`: the last premise is what `elaborate` runs literally -
`j.check_with_references(context, references, rewritten)` then
`j.all_errors(second) == []`. The pass never claims a rewritten program is well
typed without re-deriving it.

# Theorems

## 1. Progress (the pass is total, it never gets stuck)

For every IR `e`, class table `C`, context and reference table, `elaborate`
returns either `Ok(#(e', σ))` or `Error(f)` with `f` a non-empty list.

Proof sketch, by case analysis on the code: `list.strict_zip` yields `Ok` or
`Error(Nil)`, mapped to `[Malformed]`; `solve` is a `try_fold` whose every
failure branch constructs exactly one `Failure`; `rewrite` is structural and
total; the final case yields `Ok` or `[Unresolved(errors)]`, and `Unresolved`
is only built when `errors ≠ []`. The pass never returns `Error([])`. ∎

This is the "progress" half of the claim: a program in the extended language
either elaborates or gets a reason, never silence and never a crash. The second
disjunct is a *report*, and `elaborate.to_reason` maps it into the ordinary
`error.Reason` type, so a caller that prints type errors prints these too.

## 2. Preservation (elaboration does not break the type)

If `C ⊢ e ⇒ e' ; {…}` then `e'` is a program of the **base** language that
type-checks: `⊢ e' ✓` with no errors at all.

Proof, by construction: `(Elab)`'s last premise is that check. ∎ — and that is
the honest proof: the rule is defined as elaborate-then-check.

The non-vacuous statement worth keeping is *why the check ever succeeds*.
Suppose the hole at `p` had annotation `α`, selection pinned `α := r*[p := τ]`
in the store, and `fits` gave `Inst(Γ(i)) ⊑ r*[p := τ]`. `rewrite` changes only
the node at `p`, replacing `Var c` with `Var i`, and keeps every annotation.
The second pass re-derives `Var i` by `(Var)` with a fresh instantiation of
`Γ(i)`, and the surrounding context asks that node for a type compatible with
`r*[p := τ]`; `fits` is exactly a unification of that pair, so the same
unification succeeds again. The one thing the second pass adds is that it
re-derives everything *outside* `p` too, which catches the case where the first
pass's errors elsewhere depended on the hole being unconstrained. ∎

Consequence: **type safety of the extension reduces to the base theorem**. The
extended language has no new reduction rule, no new IR node, and no new value
form: `rewrite` produces a base-language term, so progress and preservation for
programs containing class holes are the base language's theorems applied to
`e'`. Anything that could go wrong must go wrong in the base language.

Pinned by: `accepted_programs_still_type_check_test` (every generated
program's rewritten tree has `j.all_errors == []`), plus `wider_dictionaries_are_accepted_test`,
`elaboration_is_deterministic_for_generated_programs_test`,
`instances_that_are_not_values_of_the_class_are_rejected_test`,
`scope_shape_decides_missing_and_selection_test`,
`a_later_definition_of_the_instance_name_wins_test`,
`nothing_is_invented_for_generated_programs_test`,
`a_constraint_inside_a_generic_function_is_undetermined_test`,
`a_colliding_instance_name_is_refused_by_the_row_check_test`.

## 3. Determinism (selection is a function)

`C ⊢ e ⇒ e' ; σ` and `C ⊢ e ⇒ e'' ; σ'` imply `e' = e''` and `σ = σ'`.

Proof sketch: holes are located by a left fold over `nodes(e)`, a fixed
pre-order traversal of a fixed tree, so the hole list is fixed. `solve` is a
fold in that list's order that threads the store on success and restores it on
failure, so each hole sees exactly the store the earlier successful ones
produced; every step is a pure function of that
store (`instantiate`, `unify`, `binding.resolve`, `canonical.head_of`,
`candidates`, `fits`), and `rewrite` is a function of the pick list. Two runs on
the same input therefore pick the same dictionaries at the same positions. ∎

Corollary (class-table monotonicity): a class whose label no hole mentions
cannot change the result, since `hole` matches on `class.label` and
`candidates` builds names from that label only. Pinned by
`elaboration_is_deterministic_for_generated_programs_test`.

## 4. Coherence (at most one dictionary per (class, head) in a scope)

For a fixed scope `Γ` and head `h`, `candidates(c, h, Γ)` has length at most 1, so
`(Select)` never sees `n > 1` and `Ambiguous` cannot come out of one scope.

Proof sketch: the only labels that can match are the two distinct labels `c_h` and
`c_any` (`wanted`), so `matched ⊆ {c_h, c_any}` with each name at most once - a label
repeated in `Γ` (a shadowing chain) contributes one entry, and `fits` reads it with
`list.find`, the innermost binding of that label. `(Specificity)` then returns
`[c_h]` when `c_h` is a member, otherwise `matched` minus it, which is `[]` or
`[c_any]`. Every branch has length ≤ 1. ∎

The other half of coherence is that a (class, head) pair has one name to look for at
all: `instance_name(c, h)` is a function of `(c, h)`, so two entries of one class for
one head cannot sit under two different labels. Identity of a dictionary *is* its
label, and two bindings of one label is ordinary shadowing, which theorem 3 already
resolves deterministically. Collision in the other direction - two heads sharing one
name - is harmless because eligibility is decided by `(Fits)`, not by the name
(theorem 7).

What changed on 2026-11-22, and what it costs. The old rule reported `Ambiguous`
when both `c_h` and `c_any` were visible, whichever depth each sat at. The new rule
prefers the exact entry wherever the two sit. Depth between *different* labels is not
available to the pass: `contextual` hands each hole one flat
`List(#(String, binding.Poly))`, innermost first with no boundary marker, and the
order in that list only says which binding of a label a lookup takes - so "the nearer
one wins" between `monoid_any` and `monoid_int` is not expressible over what the pass
reads. The rule is therefore stated at the level it can be proved at: one scope, exact
hides blanket; between scopes there is no rule, which is the open case `Ambiguous` is
kept for (see "Not proved", cross-module canonical tables). `Ambiguous` and
`error.AmbiguousDictionary` stay in the code as the report for that case, so its text
should be revisited when a provenance rule exists - no program in the current
language can print it.

Pinned by: `an_exact_instance_hides_the_blanket_one_test` (`c_h` and `c_any` in one
scope select `c_h`); `a_broken_exact_instance_is_not_rescued_by_the_blanket_test`
(specificity is a commitment, not a search - `NotAMember` names the exact entry even
with a fitting blanket beside it, the same discipline as
`a_broken_local_does_not_fall_back_to_the_table_test`); and
`an_exact_instance_wins_whichever_is_nearer_test` (flat, blanket nearer, exact nearer
- all three select `c_h`). Shadowing on one label is unchanged:
`a_later_definition_of_the_instance_name_wins_test`,
`a_nearer_binding_of_the_instance_name_wins_test`.

There is no coherence *check*: nothing here asks which module declared the
class or the head constructor, so "the visible instance is the one in scope"
is the whole rule. That is a decision, recorded in
notes/classes-as-records.md ("The diagnostics, decided"), and the reason
`NotACanonicalOwner` is not emitted.

The rule is one lookup, not two: `canonical.resolve` and `elaborate.candidates` both
read `Γ` innermost-first now. Related decision, pinned by
`a_broken_local_does_not_fall_back_to_the_table_test`: a named local dictionary that
does not fit is fatal (`NotAMember`), the pass does not quietly try the canonical
table behind it. A fallback would make the diagnostic name a dictionary the program
never asked for.

## 5. Hygiene (no capture, no invented names)

`rewrite(e, picks)` preserves the shape of `e`, its binders, and its
annotations; the only labels it introduces are labels already in `Γ` at that
node, i.e. labels the program already wrote.

Proof sketch: `rewrite` maps each IR case to the same IR case with children
recursively rewritten, and the only expression it replaces is
`Variable(c) -> Variable(i)` with `i` an instance name found in that node's
scope, or `Variable(c) -> Reference(r)` for a published instance the caller
resolved. `nodes`/`rewrite` count pre-order positions identically, so position
`p` in the source is position `p` in the result. No `Lambda` or `Let` label is
added, and a `Reference` is a closed term named by content id - it carries no
binder and no free variable - so neither a program name nor a name inside the
published module can be captured. ∎

This is the reason the extension needs no hygiene machinery, and it is the
boundary stated in notes/macros-and-limits.md: a macro-style expansion that
*introduces* binders would need renaming; this pass never introduces one. The
one place a fresh label would be needed is the deferred-constraint case -
lifting a hole into an implicit parameter of the enclosing function - and that
feature is not implemented (see below).

Pinned by: `nothing_is_invented_for_generated_programs_test` (same skeleton,
same binders, every name already written, class label absent after the rewrite).

## 6. Termination

`solve` recurses structurally over a finite list of holes; `instantiate`,
`head_of`, `candidates` and `rewrite` recurse over the finite type/tree
structures; `unify` termination is inherited from the base analysis and not
re-proved here. Row unification in EYG terminates because rows are finite and
monotypes built by `!fix` are reached, not unfolded, by the existing
`unify`. ∎ (the inherited half: assumed, as everywhere in this repo.)

## 7. The naming convention is an index, not a test

`instance_name(c, h)` is *not* injective: `record_x_y` is the name of both
`{x : Int, y : Int}` and `{x_y : Int}`, because `row_suffix` sorts labels and
joins them with `_` while labels themselves may contain `_`. Labels may not
contain whitespace (`spec/README.md`), but may contain `_`, so the collision is
reachable.

The convention stays sound because eligibility is never decided by the name:
`(Fits)` re-unifies the class row at the *real* pinned type. A dictionary under
a colliding name is refused with `NotAMember`. Pinned by
`a_colliding_instance_name_is_refused_by_the_row_check_test`.

The general statement: for any `τ`, selection either names a binding whose
instantiation is a value of `c`'s row at `τ`, or reports. It never selects a
dictionary that is not a value of the class at the type in use. ∎

# Not proved, and why not

- **Laws are outside this system.** `{empty: 0, append: (a, b) -> { a }}` is
  accepted as a `monoid` value: the row constrains the shape and the types of an
  instance, never its equations. There is no proposition layer, so there is no
  law judgement to prove soundness for; the two-tier plan for laws lives in
  notes/classes-as-records.md ("Laws, two tiers").
- **No superclass/exactly-once resolution.** Selection is one level deep: a
  constraint inside a dictionary's own field types is not solved. The rules
  above have no premise for "solve the sub-constraints of the chosen instance".
- **Deferred constraints.** A hole whose class parameter is not determined at
  the use site is `Undetermined`, not pushed up into the enclosing function.
  There is no implicit-parameter form in the surface language, and adding one
  would be the first place a gensym label is needed, which would put the
  hygiene theorem above out of reach. The rule is: report, don't invent.
- **Ownership of a (class, head) pair across modules.** Published instances are
  selectable now: `External` names one, `fits` checks it against the reference's own
  generalised type, and `rewrite` emits the `Reference`. What is not proved, because it is
  not implemented, is which module *may* provide one: two published entries under one name
  are reported `Ambiguous` rather than resolved, and a program's own binding always wins
  over a published one. That needs hub provenance, not another selection rule - see
  notes/classes-as-records.md, "Cross-module canonical instances, decided".
- **Reporting is complete per hole, but there is no partial rewrite.** Every
  unsolvable hole gets its own report, in pre-order, and a failed attempt leaves
  the store as it was, so a later hole is answered from the store it would have
  seen without the failing one (`every_unsolvable_hole_is_reported_test`,
  `one_outcome_per_hole_test`, `a_failing_hole_leaves_the_others_alone_test`).
  What is still not done: the pass will not rewrite a program in which any hole
  failed, so a program with two bad holes and one good one gets three answers
  and no rewritten term, and the reports carry no tree path - `error.Reason`
  cannot hold one, which is also why `to_reason` leaves the types inside
  `ClassMismatch`, `NotAMember` and `Unresolved` as inference wrote them.
- **The base system's own progress and preservation** (EYG's inference, rows,
  effects) are not proved anywhere in this repository, machine-checked or
  otherwise. Everything above is conditional on them.

# Evidence

The claim "these rules are the implementation" is the module itself; the claim
"the implementation behaves as the rules say" is `test/eyg/analysis/class_/elaborate_test.gleam`,
where generated programs are cross-products of named pools (`value_forms`,
`bad_dictionaries`, `extra_fields`) rather than a random generator, so a red
case reproduces without a seed. Gate: `gleam format --check src test`,
`gleam build --target javascript --warnings-as-errors`,
`gleam test --target javascript --runtime bun` in `packages/gleam_analysis`
(108 tests, no failures, re-measured 2026-11-23; among the additions since the 89-test state are
`the_nearest_local_dictionary_is_the_one_tried_test` and
`a_broken_local_does_not_fall_back_to_the_table_test` in `canonical_test`, and
`a_nearer_binding_of_the_instance_name_wins_test`,
`an_exact_instance_wins_whichever_is_nearer_test`,
`an_exact_instance_hides_the_blanket_one_test`,
`a_broken_exact_instance_is_not_rescued_by_the_blanket_test`,
`a_published_instance_fills_a_hole_test`,
`a_published_entry_does_not_hide_a_local_one_test`,
`a_published_blanket_entry_fills_a_hole_test`,
`a_published_exact_entry_hides_a_published_blanket_test`,
`two_published_entries_under_one_name_are_ambiguous_test`,
`an_unresolved_published_entry_is_reported_test`,
`every_unsolvable_hole_is_reported_test`, `one_outcome_per_hole_test`,
`a_failing_hole_leaves_the_others_alone_test`,
`an_ill_formed_class_entry_is_reported_test`,
`an_unrelated_type_error_is_still_reported_test`,
`the_class_pass_reasons_are_honest_test`,
`references_and_effects_do_not_change_selection_test` in `elaborate_test`, and
`the_guide_programs_select_as_documented_test`, which runs the two guide programs
through the pass and asserts their selections. `ambiguous_test` and
`blanket_and_specific_are_ambiguous_whichever_is_nearer_test` are gone: `(Specificity)`
makes their expectation unreachable, and the tests above pin what replaced it. `head_naming_test` is not in this list
because it came with `92f998b`, inside the 89-test state. The count is checked again on
2026-11-23 for both targets: javascript/bun and the erlang container.

# Where the machine-checked proofs go

notes/formal-proof-plan.md is the plan for turning the seven theorems above into
machine-checked ones: which prover to use (Lean 4, with the reachability and packaging
facts measured on this host for each candidate), how the encoding mirrors this note's rules
(one Lean `def` per Gleam function, each citing the file and blob sha it mirrors), and what
the implementation round must not do (no `sorry`, no `axiom`, no `native_decide`).

The implementation round ran on 2026-11-23 and 2026-11-24 with the installed Lean 4.36.0, and
the file has grown since; the current counts are those the plan note quotes and
`sh formal/lean/check.sh` prints, 3711 lines and 126 theorems at this revision. The file is
built and checked the same way: one `#print axioms` per
theorem, none naming the unproved-goal marker, and every definition citing the Gleam
function it mirrors. Which of the seven theorems above that covers, and which it does not,
is written in the plan note; the mirror is a cited reading of this module, never a checked
fact. `sh formal/lean/check.sh` re-runs the whole audit and exits 0 or fails loudly.

This note stays the place where the rules are written; if the two ever disagree, this note
is right about the implementation and the plan is right about what has and has not been
proved.


## Status of this note

This note is not disposable. `formal/lean/Theorems.lean` cites these rules by line
(`Rules notes/metatheory-class-dictionaries.md:NNN (RuleName)`), and `formal/lean/check.sh`
re-reads the note to check that each cited line still carries a rule and that all seven rule
names are cited; `formal/lean/check_citations.sh` checks the line numbers the guide and
`formal/README.md` quote. A missing note fails the gate outright —
`FAIL notes/metatheory-class-dictionaries.md is missing`.

So treat the rule blocks as an interface rather than as prose. Adding a rule is normal work and
its citation is added in the same commit. Re-flowing or deleting an existing rule line changes
the proof's citations: the gate fails, and every `:NNN` in the Lean file, the guide,
`formal/README.md` and `notes/formal-proof-plan.md` has to be re-derived with it.
