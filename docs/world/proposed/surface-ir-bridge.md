---
id: surface-ir-bridge
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-04
verify: "! grep -q 'gleam_parser' formal/lean/Theorems.lean && grep -q 'No theorem connects source text to IR' formal/README.md && grep -q 'would be a \*parser\* theorem' guides/understanding_the_formal_proof.md && [ \"$(grep -cE '^theorem ' formal/lean/Theorems.lean)\" = 126 ] && [ \"$(grep -cE '^theorem .*Expr' formal/lean/Theorems.lean)\" = 38 ] && [ \"$(grep -c 'Mirrors ' formal/lean/Theorems.lean)\" = 89 ] && [ \"$(wc -l < formal/lean/Theorems.lean)\" = 3711 ] && grep -q 'opt_in.gleam:122' docs/world/proposed/surface-ir-bridge.md && grep -q '126 / 126 / 89 / 3711' docs/world/proposed/surface-ir-bridge.md"
confidence: high
sources: [formal/README.md, guides/understanding_the_formal_proof.md, formal/lean/Theorems.lean, packages/gleam_parser/src/eyg/parser/parser.gleam, spec/README.md, notes/formal-proof-plan.md, notes/metatheory-class-dictionaries.md]
supersedes: null
superseded_by: null
---

# surface-ir-bridge

**Claim, not proved:** no theorem in `formal/lean/Theorems.lean` connects EYG source text to
the IR, and no theorem in the repository connects a source string to any tree. The Lean file
proves properties of the class pass **as a function on the IR** and stops there.

This page records that gap as a scope decision rather than an oversight, and lists the three
ways it could be closed with the measured cost of each. What was done is option A; options B
and C stay open, and choosing between them belongs to the human owner of
`docs/world/decisions/`.

## Why

A reader who finds the guide cannot tell whether the missing bridge is a hole in the proof or
a deliberate boundary. It is a boundary, and `spec/README.md:8-9` is the reason:

> The intermediate representaion of EYG is the stable interface for the language. There is
> "no syntax" for the EYG language.

Layer 1 (syntax) is explicitly not promised to be stable; layer 2 (the IR) is. Proving at
layer 2 is therefore proving about the language, and a parser bug is outside the proof by
design. `guides/understanding_the_formal_proof.md:288-299` states both halves of the
consequence: the theorems are *stronger* than any surface language (they range over trees no
EYG parser can produce) and *weaker* in exactly one way (a parser bug is unreachable).

Without a claim in the world model, the next session has to rediscover this, and a proof round
that adds a parser theorem would silently make the docs wrong. This claim is the gate that
catches that.

## The gap, stated so it can be re-checked

- `grep -c gleam_parser formal/lean/Theorems.lean` prints `0`: no definition in the Lean file
  cites the parser at all. Every `Mirrors` citation resolves to
  `packages/gleam_analysis/src/eyg/analysis/**`.
- 38 of the 126 theorem statements mention `Expr`, the mirror of `ir/tree.gleam#Expression`;
  the rest are list, fuel or naming lemmas. None takes a string as input.
- The pass is entered from already-parsed IR
  (`packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam:122`).

`verify` fails the moment a parser citation appears in `Theorems.lean`, or the two sentences
that name the gap are removed. A round that quietly closes the gap trips the claim and forces
the docs to change in the same commit.

## Decision taken, and what is still open

Taken: **A, record the gap.** The guide and `formal/README.md` already say the bridge does not
exist, and this claim turns that statement into a gate that fails if it ever stops being true.
No Lean definition was added, so the census stays 126 / 126 / 89 / 3711 and
[formal.lean-proof](../entities/formal.lean-proof.md) needs no change.

Still open: whether to close the gap. B and C are each a real change to the proof, and the
cost of each is measured below. The recommendation is to leave it open, because closing it at
the parser layer buys a theorem about one adapter that `spec/README.md:8-9` declares unstable.

## Options

| option | what it gives | measured cost | machine-checked? |
| --- | --- | --- | --- |
| A. record the gap | a claim that stays honest as the proof grows | docs only; the `verify` above | n/a — nothing new is proved |
| B. IR-only self-consistency theorems | theorems about the mirror itself, e.g. `nodes` and `rewrite` agreeing on shape | a few definitions; changes the 126 / 126 / 89 / 3711 census and both `formal.*` claims' `verify` strings in the same commit | yes — but about the mirror, not the parser |
| C. mirror the parser | a real `text → IR` bridge | `packages/gleam_parser/src` is 1674 Gleam lines across 7 files: `parser/parser.gleam` 665, `lexer.gleam` 429, `parser/block.gleam` 134, `location.gleam` 111, `parser.gleam` 107, `token.gleam` 106, `debug.gleam` 122 | yes, *if* the mirror is faithful — which is the same cited obligation, never a checked fact |

C does not remove the faithfulness problem, it moves it. `notes/formal-proof-plan.md` §5 says
the correspondence itself can only be machine-checked by a second development (a parser for
the Gleam side, or extraction from Gleam to Lean), not by a stronger tactic here. A 1674-line
mirror is a multi-session project, and its theorems would be as conditional on
citation honesty as the existing 126 already are.

## What is already settled, whichever option is chosen

- The class spelling is ordinary syntax: `total(monoid, steps)` is an unbound identifier plus
  an application. `class` appears in no file under `packages/gleam_parser/src`
  (`grep -c class packages/gleam_parser/src/eyg/parser/parser.gleam` and the same on
  `token.gleam` both print `0`).
- The pass rewrites IR using only constructors that already exist:
  `class_/elaborate.gleam:752-753` emits `ir.Variable` and `ir.Reference`. No new IR node is
  introduced, which is what keeps inference's `strict_zip` of annotations
  (`contextual.gleam:131`, `:161`) from crashing.

Those two facts are why option A is defensible today: the layer that is proved is the layer the
spec calls the language, and the layer that is not proved is declared unstable by the same
spec.

## Verification performed

Run in `/home/chexxor/Git/eyg-lang` on branch `modula`, 2026-11-25:

```
grep -c gleam_parser formal/lean/Theorems.lean        # 0   (exit 1: no match)
grep -c 'Mirrors ' formal/lean/Theorems.lean          # 70  (exit 0)
grep -c '^theorem ' formal/lean/Theorems.lean         # 84  (exit 0)
grep -cE '^inductive (WellFormed|Pin|Index|Select|Fits|Elab) :' formal/lean/Theorems.lean  # 6
sh formal/lean/check.sh                               # exit 0
```

The `verify` field's own command exits 0 at this HEAD and is re-run by
`world_verify --all`. It now pins the counts this page quotes: the theorem count, the
`Expr`-mentioning subset, the `Mirrors` citation count and the file's line count, so a proof
round that changes them has to change this page in the same commit. The 38-of-126 `Expr` count
was computed by scanning each theorem statement for the word; it is not a scan of bodies. The judgement relations added on this branch name rules, not syntax: every one of
the six takes `Expr`, `Class`, `Ty` or `Store` as an argument, so the gap between source text
and IR is still exactly where it was.
