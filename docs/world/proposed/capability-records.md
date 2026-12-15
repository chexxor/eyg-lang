---
id: capability-records
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-15
verify: "eyg check -c 'perform StandardOut(\"x\")' | grep -qx '{}' && ! eyg check -c 'perform Log(\"x\")' >/dev/null 2>&1 && grep -q 'with_effects(interface.types(computer.effects()))' packages/gleam_cli/src/eyg/cli/check.gleam"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/check.gleam, packages/touch_grass/src/touch_grass/interface.gleam, packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam, packages/touch_grass/src/touch_grass/policy.gleam, guides/syntax.md, guides/advanced_effects.md, notes/classes-as-records.md, docs/world/proposed/record-merge.md, docs/world/decisions/ADR-003-capability-ffi.md]
supersedes: null
superseded_by: null
---

# capability-records

Proposal under consideration: should an EYG program name the effects it needs as a
*record value*, the way early PureScript's extensible-effects work wanted
`main :: Effect { Console, HTTP }`, with the platform obliged to supply handlers for
exactly those labels? Nothing here is decided.

## Why

That PureScript design exists because the language had no effect handlers: the record of
handlers *was* the injection mechanism, the only way a program's requirements could meet a
platform's capabilities. EYG has handlers (`guides/syntax.md:379-387`,
`guides/advanced_effects.md`), so the question is not "should we copy it" but "does
reifying the effect set as a value buy anything the row machinery does not already give
us". The motivating use is the same one from [record-merge](record-merge.md): a default
record of handlers, merged with a partial custom one, then used to run a computation.

## What already exists, and is stronger

The architecture is already in EYG - as an effect *row*, checked against the platform, not
as a record value.

- A function's type carries an open effect row: `eyg check -c 'let f = (_) -> { perform
  Log("x") } f'` prints `(7 <Log(↑String ↓8), ..9>) -> 8`. The `..9` is the row tail, so
  "what this function needs" is already a first-class, extensible set.
- The top-level row is closed by the harness at check time:
  `packages/gleam_cli/src/eyg/cli/check.gleam:35` runs
  `infer.pure() |> infer.with_effects(interface.types(computer.effects()))`, and
  `interface.types` (`packages/touch_grass/src/touch_grass/interface.gleam:44-51`) turns
  each harness entry's `lift_type`/`lower_type` into a row entry. A script that performs an
  effect the platform lacks fails *statically* with `missing row 'Log'`
  (`unify.gleam:203`), and `perform StandardOut("x")` checks clean.
- At run time dispatch is by label into the harness: `interface.cast`
  (`packages/touch_grass/src/touch_grass/interface.gleam:32-41`) returns
  `break.UnhandledEffect(label, input)` when the platform has no such handler.
- A platform can be narrowed: `interface.take` (`interface.gleam:21-29`) filters a harness
  by labels, and the overlay gates `Perform` per policy
  (`packages/touch_grass/src/touch_grass/policy.gleam:233-251`).
- Overriding a handler is already expressible: nested `handle` expressions, innermost wins.

So the PureScript guarantee - "the platform must implement what `main` uses" - holds today
and earlier, at check time rather than at injection time.

## What reifying it as a record would add

One thing: a set of handlers becomes a value you can store, pass, swap for a test double,
or hand to a runner. That is real ergonomics for dependency injection and for the
class-dictionary direction in `notes/classes-as-records.md`.

## What it would cost

- Reification: nothing enumerates a record's fields, and types are not values - `!capture`
  is present in the spec's type but commented out in analysis
  (`contextual.gleam:626`). Turning a program's effect row into a record value needs both.
- Installation: `handle` binds one label per expression, and effect labels are uppercase
  while record labels are lowercase (`{Alert: 1}` is a parse error), so a record of
  handlers needs a bulk-install form and a label translation.
- Typing: tying the record's row to the computation's effect row is the same row-level
  computation [record-merge](record-merge.md) needs, and it is not expressible in the
  kindless `isomorphic.Type` today.
- A new IR node plus every runtime and the cross-runtime suite.

## Options and recommendation

- **A - do not reify.** Keep the row as the interface. Buy only the dictionary ergonomics
  from [record-merge](record-merge.md), and use nested `handle` for overrides.
- **B - capability records as a library convention.** A record of plain functions passed
  explicitly, which is what `guides/class_dictionaries.md` does now. No language change;
  the effects still go through `perform`, so the record is a naming convention, not the
  dispatch path.
- **C - reify: a bulk `handle` over a record value.** Only worth doing after the row-level
  typing problem is solved for its own sake; otherwise it duplicates the row machinery in
  user land and loses the static "is this label handled" guarantee.

Recommendation: A now, B freely, C not until the typing work exists. Revisit when the
class-dictionary pass shows dictionaries being combined in bulk more than once per module.

## Relation to ADR-003

[ADR-003](../decisions/ADR-003-capability-ffi.md) decides the other half of the capability question
this page never covered: the primitives. A `perform Log(...)` is a label the row already gates; an
`!int_add` is a name the checker resolves from a literal table with no grant to narrow. ADR-003
adds the analogue of `with_effects` for builtins. That does not change the recommendation here - it
makes option A stronger, because the set of things a program can reach is now named in two places
instead of one, and neither of them is a record value.

## Verification performed

Run on 2026-11-23 from the repository root, `eyg v0.1.0`.

```sh
eyg check -c 'perform StandardOut("x")'   # {} , exit 0
eyg check -c 'perform Log("x")'           # error: missing row 'Log', exit 1
```

The open row on a function, and the closed row at the top level, come from the same rule:

```sh
eyg check -c 'let f = (_) -> { perform Log("x") } f'
```

prints `(7 <Log(↑String ↓8), ..9>) -> 8`, exit 0.

Innermost handler wins, so defaults-plus-override needs no record:

```sh
eyg run -c 'let h = (t) -> { (m, resume) -> { let _ = perform StandardOut(t) resume({}) } }
handle Log(h("outer"), (_) -> { handle Log(h("inner"), (_) -> { let _ = perform Log("x") "done" }) })'
```

prints `inner`, exit 0. Uppercase record labels are a parse error:
`eyg eval -c '{Alert: 1}'` exits 1.
