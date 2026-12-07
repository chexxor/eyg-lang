---
name: reentrancy-rule
description: Why the re-entrancy bound is declared in spec/builtins.json before it is enforced in the checker, why the check cannot live in the declared type, and what has to change before narrowing `callbacks` is usable.
date: 2026-12-07
---

# Declaring a rule before the machine can enforce it

Trade-off recorded so the next session does not read `callbacks` as a guarantee.

## What re-entrancy is, and why the row cannot be in the type

`fix`, `binary_fold`, `list_fold` and `fixed` take an EYG function and call it back. They do it by
pushing a continuation: `do_list_fold`
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:296-314`) resumes with
`Apply(Partial(Builtin("list_fold"), [rest]), env)`, `do_fix` (`:27-28`) with
`Partial(Builtin("fixed"), [builder])`. Re-entry is a normal application in the CEK machine, so the
callback runs in the environment - and therefore the effect row - that was in scope at the call site.

A declared builtin type is a row-polymorphic arrow: `list_fold`'s callback is
`fun(a, row, ret b)` with the row a quantified variable
(`spec/builtins.json`, the `type` of `list_fold`). The value of that variable is decided by the
program, not by the builtin. So "the callback may perform only these labels" cannot be written in the
declaration; it can only be checked once the row is inferred. That is why the rule sits in the
`Apply` branch (`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:450`,
`callback_is_within_declaration` at `:738-768`) rather than in the contract's type.

## The ordering decision, and why it was right

Two commits, one day apart:

- `1deaf3a` (2026-12-05) - `kind` and `callbacks` appear on every contract entry, with tests pinning
  the reentrant set against the runtime and the backend.
- `8615288` (2026-12-06) - the checker enforces the declared grant, and the host-declared FFI runs.

Declaring first made the set testable before the rule had teeth: the four reentrant entries had to be
named, and `pure_entries_declare_no_callbacks_test`
(`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:208`) makes a pure entry
impossible to mislabel. Declaring costs a field and a test; enforcing costs a unification-site change
and a decision about what a row subset means. Shipping the field first meant milestone 6 could be
half done and still be honest - the contract states the rule, the guide says the rule is not enforced.

The cost of that ordering is the confusion the guide has to argue against: a reader sees
`"callbacks": "all"` and assumes the field is a policy that could be tightened per entry. Today it is
one value.

## The defect: the wrong row is inspected

`callback_is_within_declaration` filters the labels of `binding.resolve(effect_of_callback_row)`
against `allowed`. The callback's row variable unifies with the row threaded through the call site,
so the resolved row is the ambient granted surface plus whatever the callback performs. Measured on
HEAD (`bun packages/gleam_cli/bin/eyg-dev.mjs --contract <copy of spec/builtins.json with list_fold
narrowed> check <file>`):

| `list_fold` `callbacks` | callback performs | result |
| --- | --- | --- |
| `["StandardOut"]` | `StandardOut` | error naming `AppendFile` |
| `["StandardOut"]` | nothing | error naming `AppendFile` |
| `["StandardOut", "AppendFile"]` | nothing | error naming `CreateKey` |
| `["AppendFile"]` | `StandardOut` | error naming `StandardOut` |
| all 22 harness labels, spelled as the harness spells them | anything the grant admits | checks |
| `"all"` | anything | checks |

A callback that performs nothing is rejected, which is the opposite of the rule stated in the code
comment at `contextual.gleam:733-737`: "the rule is not 'the callback must perform exactly those
labels' - an inert callback performs none".

## What closing it takes

`callback_row(grant)` (`contextual.gleam:705-711`) is already where the declared restriction should
attach: both branches currently return `grant.type_`. The change is to build the callback's row from
the declared labels instead of leaving it to the ambient row - extend `t.Empty` with an
`EffectExtend` for each allowed label, and let unification fail if the callback performs anything
outside it. The post-unification filter can stay as a backstop, but the subset test on the ambient
row is what makes narrowing reject valid programs.

Two open questions the change has to answer, both design rather than bug fixes:

1. **Row identity.** An effect row is a linked structure with lift/lower types per label, not a set.
   A declared label list fixes names; it does not fix the lift/lower pairs. Do they come from the
   host grant (ADR-005: the host grant is the outer bound), or does a narrowed callback get a row the
   host cannot satisfy?
2. **Which row, at partial application.** `!list_fold(xs)` is a value, not a call, and only the last
   argument's row is inspected at each `Apply`. Where the restriction binds - the last argument, or
   the builtin as soon as it is applied - is entangled with the `Arity1..Arity4` wrappers, which is
   why milestone 14 waits on this one.

Not authorised; this is the remaining half of milestone 6 in `notes/ffi-plan.md`.
