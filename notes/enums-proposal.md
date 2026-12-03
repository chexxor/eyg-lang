---
name: enums-proposal
description: Reminder that a real enum type has never been proposed for EYG, what it would have to do to tags, the IR and the proof, and the questions to settle before anyone writes a proposal. Not a decision - nothing here has been designed or measured.
date: 2026-12-03
---

# Why this is a note and not a feature

EYG has tags and `match`, but no enum. A tag is just a constructor applied to a value
(`guides/syntax.md`, "Tags (Variants)": `Ok`, `Error("something went wrong")`), and `match` only
deconstructs tagged values. Nothing names a *closed* set of variants, so nothing can say "these are
the only ones" or reject an unhandled case at compile time. A bare `Ok` is a tagged value, not a
member of a type.

# What exists already

- IR nodes: `Tag(label: String)`, `Case(label: String)`, `NoCases` in
  `packages/gleam_ir/src/eyg/ir/tree.gleam:35-37`.
- `match` has an else branch (`| (_) -> ...`), so exhaustiveness is a runtime concern, not a
  static one.
- Built-in tag values `True`, `False`, `Eq`, `Lt`, `Gt` are hard-coded in the interpreter and the
  JS compiler.

# Questions a proposal must answer before any code

1. Is an enum a new IR node, or sugar over `Tag`? A new node changes the IR, and the IR is the
   declared stable interface (`spec/README.md`) and the thing published modules are content
   addresses of. Adding a constructor is a compatibility event, not a syntax change.
2. Where does exhaustiveness live? The class-dictionary pass in `packages/gleam_analysis` and the
   Lean mirror in `formal/lean/Theorems.lean` cite `notes/metatheory-class-dictionaries.md` by line
   number. A new node means a new rule, a new mirror definition, and re-derived citations in the
   same commit.
3. Do enum members get CIDs? A published `@name` reference resolves to the latest version of a
   package; a closed set of values has to be addressable like any other value or it cannot be
   passed across a reference.
4. Does it need an effect? It should not. Tags already reach the runtime through existing nodes.

# Status

Open. Nobody has written a proposal, measured the cost, or decided this is worth doing. If it is
taken up, the shape is: decide the IR question first (1), then the proof obligation (2), then the
surface syntax last.
