---
id: analysis.reentrancy-check
type: entity
owner: delegate
status: current
verified_at: 2026-12-07
verify: "grep -q 'Why partial application is the mechanism' guides/ffi_overview.md && grep -q 'callback_is_within_declaration' guides/ffi_overview.md && [ \"$(grep -c '\\\"kind\\\": \\\"reentrant\\\"' spec/builtins.json)\" = 4 ] && [ \"$(grep -c '\\\"callbacks\\\": \\\"all\\\"' spec/builtins.json)\" = 4 ] && grep -q 'callback_is_within_declaration' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam && grep -q 'UnallowedCallback' packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam && grep -q 'Partial(v.Builtin(\"list_fold\")' packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam && test -f notes/reentrancy-rule.md && grep -qi 'milestone 14' notes/ffi-plan.md && bun packages/gleam_cli/bin/eyg-dev.mjs check -c '!list_fold([1, 2], 0, (x, acc) -> { !int_add(acc, x) })' >/dev/null"
confidence: high
sources: [guides/ffi_overview.md, spec/builtins.json, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_cli/src/eyg/cli/internal/contract.gleam, packages/touch_grass/src/touch_grass/harness/computer.gleam, notes/reentrancy-rule.md, notes/ffi-plan.md]
supersedes: null
superseded_by: null
---

# analysis.reentrancy-check

Four builtins re-enter the machine, the contract declares how far a callback may go, and the
checker has a rule that today cannot be used. `guides/ffi_overview.md` tells that story; this page
is the gate that stops the story from drifting from HEAD.

## The four, and why they are the four

`fix`, `binary_fold`, `list_fold` and `fixed` take an EYG function and call it back
(`spec/builtins.json`, `kind: "reentrant"`; `fixed` sits in `internal`, so no program can name it).
Re-entry is a machine event, not a host call: `do_list_fold`
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:296-314`) resumes the fold by
pushing `Apply(Partial(Builtin("list_fold"), [rest]), env)` onto the continuation stack, and
`do_fix` (`:27-28`) applies the builder to `Partial(Builtin("fixed"), [builder])`. Everything else
in the contract is a leaf.

`guides/ffi_overview.md:118-` states this and the consequence: the callback resumes with the row in
scope at the call site, so the bound has to be declared rather than inferred. Three tests pin the set:
`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:181`, `:208`, and
`packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam:359`.

## What is enforced

After unification, the `Apply` branch calls `callback_is_within_declaration`
(`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:450`, the rule at
`:738-768`). It finds the builtin on the function spine, reads `callbacks`, and errors with
`error.UnallowedCallback(builtin, label)`
(`packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam:15`) on the first label the
declaration did not list. `"all"` decodes to the sentinel `["*"]`; `[]` also means no restriction.

## What is not workable yet

Narrowing rejects programs whose callback performs nothing, because the row the rule inspects is the
ambient granted surface, not the callback's own. Measured on HEAD with a contract that copies
`spec/builtins.json` and changes only `list_fold`'s `callbacks`: `["StandardOut"]` errors naming
`AppendFile` for both a `StandardOut`-performing callback and an inert one; `["AppendFile"]` with a
`StandardOut` callback errors naming `StandardOut`; `["StandardOut", "AppendFile"]` with an inert callback
errors naming `CreateKey`; a list of all 22 harness labels, spelled as the harness spells them
(`packages/touch_grass/src/touch_grass/harness/computer.gleam:24-45`, which includes `CWD`, `DecodeJSON`
and `EYGParse`), and `"all"` both check.
`callback_row` (`contextual.gleam:705-711`) is the hook where the restriction should land and today
returns the declared type unchanged in both branches.

The claim's `verify` checks the guide's phrasing, the four-entry set, the four `"all"` declarations, the
presence of the rule and its error type, that the decision note exists and milestone 14 is on the
roadmap, and that the reentrant call still checks under the shipped contract. It fails the moment the
reentrant set changes size, a declaration stops saying `"all"`, the rule is removed from the checker, or
the guide stops saying how re-entry works.

## Not this

This page does not claim narrowing works. It claims the field exists, the set is pinned, the check
exists, and the check's row selection is wrong - four different facts, each with its own source
above. `notes/reentrancy-rule.md` records why the rule was declared before it was enforced and what
it would take to make narrowing usable; the sequencing is milestone 6 in `notes/ffi-plan.md`, not a
property of the code. Whether a narrowed row should be carried in the declared type or checked after
unification is open, and deciding it belongs to the owner of `docs/world/decisions/`.
