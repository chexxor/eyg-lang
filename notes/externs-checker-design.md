---
name: externs-checker-design
description: The C0 design pass for Change C - how the extern declaration table enters the type checker, what C1 flips, and which route questions the v7 spike evidence settles
date: 2026-12-14
---

The C0 design pass for Change C (`spike/module-as-lambda/CHANGE-C-PLAN.md`,
on `feat/extern-check`). The code does not show these choices; this note is
the written decision that must precede any analysis diff. Conventions:
**[FACT]** verified with a command against `chexxor` @ `d091b0a9` (merged
mainline incl. Change B), **[INFERENCE]** reasoning, **[OPEN]** unresolved.

## The gap, restated with its single producer

`eyg check` on a module with `extern`s exits 1 with `code incomplete`
(v7 verdict 1). The verdict has exactly one producer **[FACT]**:
`ir.Vacant` in `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:789`
gives the binding a fresh type variable and `Error(error.Todo)`. A grep of
`error.Todo` across `packages/gleam_analysis/src` finds only the definition
(`binding/error.gleam:6`) and that one producer. C1's sweep is therefore one
site, not a hunt - the plan's "more than one place" risk is measured and
closed.

## Decision 1 - C1 is the Route N verdict flip, and Route F's open question is already settled

C1's evidence is verdict 1: a module with externs checks clean before any
answers exist. Only Route N (checker-native declared holes) closes that;
Route F (fill-then-check) cannot check an unfilled module by definition.
So C1 teaches the checker that a declared hole is a hole, not unfinished
code.

The plan's first [OPEN] ("can the checker consume a filled IR node?") is
settled by reading the entry point **[FACT]**: `eyg check` runs on IR -
`packages/gleam_cli/src/eyg/cli/check.gleam` parses to `ir.Node(source.Location)`
and calls `infer.check(context, source)`; there is no source round-trip.
So C3's fill-then-check pass can run over Change B's IR-level fill directly
(`packages/gleam_ir/src/eyg/ir/link.gleam` `fill`), and Route F is a live
option for C3 even after Route N lands.

## Decision 2 - the table enters analysis as a side input on `Context`, consumed at the `Let` site

The declaration table (`parse.Declaration`: name, normalised ascription text,
span) is parser output, not tree content **[FACT]**: `block_with_declarations`
returns it beside the expression, and only `loam/link.plan` consumes it
(`packages/loam/src/loam/link.gleam:67`). It is not in the IR tree and not in
`dag_json` (Vacant serialises as `"z"`).

Design: add the table to `infer.Context` (a `Dict(String, Mono)` of name to
declared type, beside `env`/`eff`/`bindings`/`expected_type` - the record
already carries constructor helpers, `contextual.gleam:14-53`), and consume
it where the label is known: the `ir.Let(label, ir.Vacant, ..)` case. When
the label is declared, the binding gets the declared type and `Ok(Nil)`
meta instead of `Error(error.Todo)`. The `Vacant` node itself stays
anonymous - the name only ever lives on the `Let` **[FACT]**.

Alternatives rejected:

- **A new IR node or field carrying the table.** Breaks the IR-preserving
  constraint (AGENTS.md), changes `dag_json` and every IR consumer, and the
  tree does not need it - the correlation is name-on-Let, available locally.
- **Typing the Vacant node itself (`Vacant -> ExternType(type)`).** Changes
  the node shape `link.fill` matches on (`#(ir.Vacant, _)`,
  `gleam_ir/src/eyg/ir/link.gleam:110`) and the `"z"` encoding; bigger blast
  radius for the same verdict flip.
- **A pre-pass rewriting Vacants into typed holes before checking.** A new
  pass with no consumer today; the `Let`-site check is the same logic with
  one fewer mechanism.

## Decision 3 - the checker reads a parsed type, not the ascription text; the parse lives in analysis

The ascription is text in the minimal grammar `name | ( ascription )` with
`->` chains, whitespace-normalised by Change A **[FACT]**
(`packages/gleam_parser/src/eyg/parser/parser.gleam`, `ascription`/
`ascription_simple`; type names read as uppercase tokens). The checker needs
structure, so C1 parses it to `binding.Mono` in the analysis package:
`Unit` is `Record(Empty)` **[FACT]** (`isomorphic.gleam` `pub const n =
Record(Empty)`), `String` is `t.String`, `Integer` is `t.Integer`, paren
groups and `->` chains map to `t.Fun` currying as the grammar reads.

The parser stays text-only for C1: it has no type representation, and adding
one would put a type concept in the wrong package for a grammar this small.
The CLI check path obtains the table the way `loam/link.plan` already does -
a `block_with_declarations_from_string` parse beside the module parse - or
via a widened source bridge if C1 finds the double parse unacceptable; that
is an implementation choice inside the decision, not a design fork.

## Decision 4 - value semantics do not move

The flip is checker-side only. `eyg run` on an unfilled module must still
fail with "tried to run a todo" (the runtime's Vacant handling is untouched),
and the declaration table stays parser-side data the module value never sees
- the plan's risk note ("the table is runtime data") is satisfied by keeping
it out of the tree entirely. An undeclared `todo` still reports `code
incomplete`: only names in the table flip.

## C1 evidence, as the plan fixes it

- A test where `eyg check`-equivalent analysis of a declared-hole module
  yields no `Todo` report fails on `chexxor` and passes after (gleam_analysis
  or the CLI suite where the verdict is produced).
- `spike/module-as-lambda/v7/service.eyg` checks clean (exit 0) under the
  dev CLI; unfilled `eyg run` still fails with "tried to run a todo".
- The Todo sweep (one producer, above) is recorded in the commit message.

Out of scope here, unchanged: answer checking (C2), loader integration (C3),
message quality (C4).