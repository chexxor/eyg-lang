---
name: macros-and-limits
description: Whether EYG supports hygienic macros, where hygiene actually matters here, and the verified limits of EYG that bound that answer and the classes-as-records design.
date: 2026-11-22
---

# Why this note

A reader coming from Lisp, Scheme or Rust asks two questions at once: does EYG have
hygienic macros, and does it need them. The answers are "no", and "less than you expect,
but the one place hygiene matters is currently unguarded". The limits below are stated as
facts with the command that re-derives each, so they can be re-checked instead of trusted.

Short answer:

- EYG has **no macro system** and the design replaces the need for one with a stable IR.
- Hygiene in EYG is not an expander problem, it is a **name-generation problem for
  anything that emits IR**, and there is no discipline for that today.
- The classes-as-records design (`notes/classes-as-records.md`) needs **no** macro system:
  selection is keyed on type structure, and deriving is an ordinary function.
- What EYG genuinely cannot do today is reflection over code and types, and any syntax
  that binds names for you. Both are gates that a macro system would not unlock by itself.

## There is no macro system, by design

| fact | where | re-check |
| --- | --- | --- |
| The word "macro" does not appear in the specification. In `guides/` it appears only where a guide says EYG has no macro system: the class guide sends readers here, and the proof guide explains why the pass needs no hygiene machinery. | `spec/`, `guides/class_dictionaries.md`, `guides/understanding_the_formal_proof.md` | `grep -ril macro spec \| wc -l` prints `0`; `grep -ril macro spec guides` prints `guides/class_dictionaries.md` and `guides/understanding_the_formal_proof.md` and nothing else (which is why the whole-tree count is no longer `0`) |
| The parser is a fixed grammar: lexer, token, location, parser, one pass, 1341 lines, no extension points. | `packages/gleam_parser/src/eyg/parser/` | `wc -l packages/gleam_parser/src/eyg/parser/*.gleam \| tail -1` |
| The IR, not syntax, is the public interface: "EYG does not have an official syntax, instead the IR is the front-end for the language tooling", and "Want your own syntax? Build a parser to target the IR". | `spec/README.md` | `grep -n 'no syntax\|Build a parser to target the IR' spec/README.md` |
| The IR is machine-readable dag-json with a stable node table, so a front-end can be swapped without touching analysis, interpretation or compilation. | `spec/README.md`, `spec/ir_suite.json` | `test -f spec/ir_suite.json && grep -c '"0"' spec/ir_suite.json` |

Consequence: the *outcome* a macro gives you - arbitrary generated code that gets the real
type checker, interpreter and compiler - is already available, as an external front-end.
The cost is that nothing in-language lets a program generate or transform code.

## Where hygiene actually bites

Hygiene is the property that generated names cannot capture, or be captured by, names the
programmer wrote. In EYG that risk lives entirely in IR labels.

| fact | where | re-check |
| --- | --- | --- |
| Labels are free-form strings: variables, record fields, variant and effect names share one namespace, and the only rule is non-empty with no whitespace. | `spec/README.md` line 38 | `grep -n 'nonempty and contain no whitespace' spec/README.md` |
| Binding is by name with shadowing: lookup is `list.key_find(env, x)` over an env that grows by prepending, so a later binding with the same label hides the earlier one. | `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` lines 323, 345, 441 | `grep -n 'key_find(env\|\[#(x, scheme_x), ..env\]\|\[#(label, sch_value), ..env\]' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` |
| Shadowing is accepted, not rejected: `let x = 1 let x = 2` then `x` evaluates to `2`. | any `.eyg` | `eyg run -c 'let x = 1 let x = 2 perform StandardOut(!int_to_string(x))'` prints `2` |
| There is no fresh-name or gensym helper anywhere in the IR or analysis packages: no definition named for one. | `packages/gleam_ir/src`, `packages/gleam_analysis/src` | `grep -rnE 'pub fn [a-z_]*(gensym\|fresh\|unique)' packages/gleam_ir/src packages/gleam_analysis/src \| wc -l` prints `0`. Grepping the *words* instead prints 9 lines (re-checked 2026-11-23): 8 in `class_/elaborate.gleam` - five comments naming where a fresh name would be needed, `fn unique(candidates…)` at :586, which dedupes candidates and invents no name, and its two `|> unique` uses at :559 and :576 - plus `list.unique()` at `type_/binding/error.gleam:64`. `grep -rn gensym packages/gleam_ir/src packages/gleam_analysis/src` prints the single comment line at `class_/elaborate.gleam:31`. Scope the grep to definitions, or the check is false; grepping without `src` also matches build artefacts. |

So an IR emitter - a structural editor, the TUI, a future elaborator, a code generator in
any language - must invent labels by hand, and a generated label that a programmer also
wrote will capture, because resolution is nearest-name-wins. Nothing in the tooling can
see the difference between a generated label and a written one.

The cheap version of a hygiene story, if one is wanted:

- a label convention for machine-generated bindings (legal today: labels may contain any
  non-whitespace character, so `#tmp7` needs no spec change) plus a lint that user-facing
  surfaces never display or accept such labels;
- a check that an elaboration pass emits labels that cannot collide with labels present in
  the input. The class-dictionary elaboration that landed on `modula` sidesteps this
  entirely: it rewrites a hole into a binding the program already has and emits no label
  at all, so capture is impossible (`nothing_is_invented_for_generated_programs_test`,
  and the hygiene theorem in `notes/metatheory-class-dictionaries.md`). The pass that
  would need the check is the deferred-constraint one, which adds an implicit parameter to
  an enclosing function - not implemented, and the reason the theorem above stays simple.

The expensive version - a staged, quoting, expanding macro system inside the language -
would need a phase that runs after types exist, and it forks the language unless that phase
is the elaborator itself. It is not the short path to anything currently wanted.

## Why classes-as-records need no macros

| argument | evidence |
| --- | --- |
| Dictionary selection is keyed on the head constructor of the inferred type, never on a name, so no generated name can change which dictionary is chosen. | `resolve` over `isomorphic.Type` heads, `packages/gleam_analysis/src/eyg/analysis/class_/canonical.gleam` |
| Deriving a compound instance is an ordinary function from dictionaries to dictionaries. Haskell needs `deriving via`, `newtype` and Template Haskell there because its instances are entries in a global name-indexed table; in EYG an instance is a value in scope. | the composition commands at the end of `guides/class_dictionaries.md` (`sub = {empty: coll.empty, append: coll.append, sum: 1}`, then `use(sub)` prints `1`) and the same pair in `notes/classes-as-records.md`, "Composition by row extension" |
| A consumer that needs two fields accepts a dictionary carrying three, so class extension is record extension: a value operation, not generated code. | `rewrite_row` in `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam` |
| Resolution and law checking must not be done by source generation: both are type-directed, and before analysis they would re-implement the search that belongs inside the type system. | design decision recorded in `notes/classes-as-records.md`, "The macro boundary" |

## The limits, each with its check

These are the boundaries a macro discussion keeps hitting. They are limits of EYG today,
not of the class design.

| limit | where | re-check |
| --- | --- | --- |
| No in-source spelling for a hole. `vacant` is an IR node with no textual syntax; the parser only produces it when a `let` is the last line of a block. So a generated placeholder cannot be written by hand either. | `guides/syntax.md` "Vacant"; `ir.Vacant` in `packages/gleam_ir/src/eyg/ir/tree.gleam` | `grep -n 'no textual syntax' guides/syntax.md`, and `eyg eval -c 'vacant'` reports `variable undefined: vacant` - the word is an identifier, not a hole |
| No type annotations and no type-level application: the type language has one kind, and the header comment names it - "isomorphic as the opposite of kinded, all types have the same kind". `f : Type -> Type` and associated types are inexpressible. | `packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam` | `grep -c TypeApp packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam` prints `0` |
| Reflection over code and types exists only as a commented-out idea: `t.ast()` builds an AST type, and `capture : a -> ast`, `eval` and `serialize` are commented out with an open question about whether `eval` should be an effect. Field-name-level deriving therefore has no substrate. | `isomorphic.gleam` line 62; `contextual.gleam` line 626 | `grep -n 'pub fn ast' packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam` and `grep -n '"capture"' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` shows it commented |
| Inference is node-for-node: analysis zips meta against the original tree, so a pass that inserts nodes must run *before* analysis, not inside it. This is why elaboration, not in-analysis rewriting, is the shape of the class work. | `contextual.gleam` lines 131 and 161 | `grep -n strict_zip packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam` |
| Nothing to check a law against: the analysis error type has no equation-shaped case and analysis never evaluates; `!fix` gives general recursion, so there is no decidable fragment to hand a prover. | `packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam` | `grep -c 'Equation\|Law' packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam` prints `0`. Do not use the constructor count as the check: `grep -c '^  [A-Z]'` on that file printed `8` before the class work and `15` after it, because a new pass adds named `Reason` variants rather than reusing a catch-all, so that count only ever grows. |
| No control-flow syntax to wrap. EYG has no `try`, `for` or pipeline form; the answer to early exit and iteration is `!fix`, `!list_fold` and effects. A macro system would be asked to invent exactly the syntax the language deliberately omits. | `guides/syntax.md` "Recursion", "Fold", "Effects" | `grep -n 'no loop or each construct' guides/syntax.md` |

## Two syntax traps that any code generator will hit

Both were found by writing programs, and both matter for anyone emitting source or IR.

1. A function body that *is* a record literal must be double-braced. `(s) -> { {a: s} }`
   works; `(s) -> { a: s }` is a parse error.
   re-check: `eyg eval -c 'let g = (s) -> { {a: s} }
   g(3).a'` prints `3`, and the same line with one brace pair fails with
   "unclosed function body".
2. A block is a chain of `let` bindings terminated by exactly one bare expression. A bare
   expression followed by `let` fails with "the expression is complete but there are
   leftover tokens".
   re-check: `eyg run -c 'perform StandardOut("a")
   let x = 1
   perform StandardOut("b")'` fails.

Neither rule is written down in `guides/syntax.md`, which is itself a documentation gap;
the guide shows blocks and records separately and never their interaction.

## Unresolved: `handle` in the CLI does not match the guide

`guides/advanced_effects.md` shows a handler as `handle Label(on_effect, finish)(state)`
where `on_effect` returns `(state) -> { resume(new_state)(value) }`. Probing the CLI
runtime with that exact shape:

- the second `perform` in the same computation never reaches the handler - only
  `handled: one` is printed for a computation that performs `Trace` twice;
- the value the `handle` expression produces is not the computation's result: comparing it
  to `"done"` gives `False`, and an earlier probe that printed the value's shape reported
  `fn(_) { ... }`, i.e. the finish function itself.

re-check (deterministic; stdout is the single line `handled: onev is not done`, because the
handler prints without a newline):

```sh
eyg run -c 'let h = (c) -> { handle Trace(
  (msg, resume) -> { (_) -> { let _ = perform StandardOut(!string_append("handled: ", msg)) resume({}) } },
  (_) -> { c({}) }
)({}) }
let v = h((_) -> { let _ = perform Trace("one") let _ = perform Trace("two") "done" })
match !equal(v, "done") {
  False(_) -> { perform StandardOut("v is not done") }
  True(_) -> { perform StandardOut("v is done") }
}'
```

The cause is not established: it may be that this runtime's `resume` is not a multi-shot
continuation, or that the guide's shape drifted. Recorded rather than explained, because a
handler is how a class-free capability story is told in this language (see "Classes are for
type-indexed behaviour... the handler *is* an implicitly scoped dictionary" in
`notes/classes-as-records.md`), so if handler semantics are unstable that argument is
weaker than it looks.

## Verdict

| question | answer |
| --- | --- |
| Does EYG support hygienic macros? | No: no macro system, fixed grammar, no code-as-data builtins. |
| Is the macro *outcome* available? | Yes, as an alternative front-end targeting the stable IR. |
| Is hygiene needed for classes-as-records? | No for selection (type-structural); yes as an internal discipline for the elaboration pass that inserts names. |
| Is there a hygiene mechanism today? | No - free-form labels, nearest-name shadowing, zero gensym helpers. |
| Cheapest fix for the gap | A generated-label convention plus a collision check; no spec change needed. |
| What would a real macro system buy that nothing else does | Field-name-level deriving and binding-shape syntax - both gated on reflection (`capture`/`ast`) and an elaboration phase, not on hygiene. |
| What should not be a macro | Dictionary resolution and law checking: both are type-directed and belong after types exist. |
