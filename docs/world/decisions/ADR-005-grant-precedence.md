---
id: ADR-005-grant-precedence
type: adr
owner: delegate
status: accepted
verified_at: 2026-12-15
verify: "grep -q 'the host grant is the outer bound' docs/world/decisions/ADR-005-grant-precedence.md && grep -q 'Any interface in the harness not mentioned by a rule is filtered out' packages/touch_grass/src/touch_grass/policy.gleam && eyg check -c 'perform StandardOut(\"x\")' >/dev/null && ! eyg check -c 'perform Log(\"x\")' >/dev/null"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/check.gleam, packages/gleam_cli/src/eyg/cli/overlay.gleam, packages/touch_grass/src/touch_grass/policy.gleam, packages/touch_grass/src/touch_grass/interface.gleam, packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, packages/loam/src/loam/execute.gleam, docs/world/decisions/ADR-003-capability-ffi.md, docs/world/proposed/ir-outbox.md, docs/world/proposed/surface-envelope.md, notes/ffi-backlog.md]
supersedes: null
superseded_by: null
---

# ADR-005: grant precedence - the host grant is the outer bound

## Context

[ADR-003](ADR-003-capability-ffi.md) decided that a builtin is a capability entry and that the
checker should receive a granted set rather than the whole table. It left one question open, stated
verbatim in its "Open questions" section: *when a program's declared surface and the host's grant
disagree, which wins?*

Two proposals depend on the answer. [ir-outbox](../proposed/ir-outbox.md) wants the surface declared
by the program as a policy node in the IR; [surface-envelope](../proposed/surface-envelope.md) wants
it declared in the CAR header. Both note the same objection in passing: the runner is free to ignore
a declaration. Neither can be built until the repository says what happens when the two disagree.

The repository already answers most of the question in code. The decision here is to make that
answer explicit, because a rule enforced only by accident is not a rule.

## What the code already decides

Run from the repository root on 2026-12-05; each line is a command and its real output.

| fact | where | what it proves |
| --- | --- | --- |
| the row the checker knows is the harness the host installs | `packages/gleam_cli/src/eyg/cli/check.gleam:35`, `infer.with_effects(interface.types(computer.effects()))` | a label outside the harness is not merely disallowed, it is unknown |
| an unknown label fails statically | `packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam:203` | `eyg check -c 'perform Log("x")'` -> `error: missing row 'Log'`, exit 1 |
| the host can filter the harness before inference | `packages/touch_grass/src/touch_grass/policy.gleam:44` `match_rules`; its own comment at `:43`: "Any interface in the harness not mentioned by a rule is filtered out and will not appear in type inference it can never be called" | narrowing is already a host-side, pre-check operation |
| a label in the harness with no rule is unavailable, not bypassed | `packages/touch_grass/src/touch_grass/policy.gleam:249`, `Error(Nil) -> evaluation.Done(Unavailable)` | the absence of a grant is a refusal, not a default allow |
| delimiting does not grant | `packages/touch_grass/src/touch_grass/interface.gleam:21-29` `take`, and `handle` semantics | `eyg check -c 'handle Log((x, resume) -> { resume(x) })'` checks, exit 0, but nothing ever reaches the host |
| the last line of defence is the handler | `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263` `Empty -> Error(break.UnhandledEffect(label, arg))`, caught by the harness in `packages/loam/src/loam/execute.gleam:75-76` | a label that does reach the host without a handler is a runtime break, which is exactly what the rule above prevents |

So today widening is impossible, narrowing is real, and the program has no way to declare anything.
The gap is the third thing: once a program *can* declare a surface, the declaration must not be able
to enlarge the grant.

## Decision

**1. The host grant is the outer bound.** The set of labels a program can reach is the harness the
host installs, filtered by the host's rules. Nothing a program writes can add a label to that set.

**2. A declared surface may only narrow inside it.** The effective grant is the intersection of the
host grant and the declared surface. Narrowing is enforced at check time, which is where the
overlay path already does it (`packages/gleam_cli/src/eyg/cli/overlay.gleam:432-437`).

**3. Widening is a static error, never a silent intersection.** A declaration naming a label the
host does not grant fails `eyg check` with the message the checker already produces for an unknown
label. Silently intersecting would let a program believe it has `Fetch` and discover at run time
that it does not; that is the failure mode the effect row exists to prevent.

**4. Delimiting is not granting.** `handle` removes a label from the row inside the program. A
delimited label never reaches the host's handler, so a program cannot manufacture capability by
handling a label the host never installed. This is a consequence of decision 1, stated separately
because it is the one place a program currently appears to name an effect it does not have.

**5. Precedence lives in the checker, not the runner.** The runner may still refuse an effect the
checker allowed - the grant is the bound, not a promise. What the checker guarantees is only that a
program cannot use a label outside its effective grant.

**6. The declaration stays outside the document.** Per [ADR-001](ADR-001-ir-as-the-stable-interface.md)
and ADR-002 decision 2, nothing about the grant enters the IR term, so precedence costs nothing in
address terms. Which container holds it - CAR header or a separate record - is still open (see
surface-envelope and `notes/ffi-backlog.md` item 8).

## The two disagreement shapes

| declared vs granted | today | under this decision | CID consequence |
| --- | --- | --- | --- |
| declared inside the grant | no mechanism exists | allowed; the checker uses the narrower row | none - the declaration is outside the IR |
| declared outside the grant | impossible, `missing row` at check | static error, unchanged | none |
| nothing declared | today's behaviour | the grant alone | none |

## Why the other direction was rejected

If the declaration were the grant, a published module could carry its own authority and any host
that honoured it would widen itself. That is the ambient-FFI model this repository moved away from:
the host's own rules already filter the harness before the program is ever typed, and the
interpreter's `UnhandledEffect` is the backstop that a self-grant would bypass. A capability a
program can hand itself is not a capability.

## What this decision does not do

It does not add a CLI flag, does not change the IR, does not make `spec/builtins.json` mean anything
new, and does not decide where a declared surface is stored. It fixes the ordering only: host first,
program second, intersection as the answer.

## Surfaces this touches

| surface | change | CID consequence | who must change it |
| --- | --- | --- | --- |
| syntax | none - a declaration is not written in EYG source | none | none |
| semantics | the effective grant becomes the intersection of host grant and declared surface | none - the grant is outside the term | `gleam_analysis` (the checker), `gleam_cli` (passing the grant to every command) |
| IR | none; the declaration is not a node | none - this is why the rule is affordable | none |
| commands | `check`, `run`, `eval`, `compile` and `publish` must all use the same grant; today they do not (see ADR-003's surfaces table) | none | `gleam_cli` |
| CLI flags | a flag to state the requested surface; none exists (`args.gleam`) | none | `gleam_cli` (`args.gleam`) |
| hub metadata / CAR envelope | the declared surface, if it is stored at all, sits in the unhashed header (`car.gleam:15-22`) | none - the header is not hashed | `gleam_ir` (`car.gleam`), `gleam_hub` |
| Lean mirror | nothing to mirror: precedence is a property of the checker, not of an IR node | none unless a grant is claimed as a theorem | `formal/lean/Theorems.lean` |

## Verification performed

Run 2026-12-05 from the repository root:

```
$ eyg check -c 'perform StandardOut("x")'   -> {}                       exit 0
$ eyg check -c 'perform Log("x")'           -> error: missing row 'Log' exit 1
$ eyg check -c 'handle Log((x, r) -> { r(x) })' -> checks, exit 0
```

The anchors are `grep` hits in the files named above; the transcript is recorded in
`notes/ffi-research.md`.
