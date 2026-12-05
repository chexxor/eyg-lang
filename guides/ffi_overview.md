---
name: FFI overview
description: One page explaining how an EYG program touches the outside world, what is decided and what is still a plan.
---

# The foreign boundary, in one page

## Why this guide exists

EYG has no syntax for calling anything outside the language, so a reader cannot see from a program
how `!int_add` or `perform Fetch(...)` actually reach the machine. The rule behind that reach is
written down in four decision pages, spread across `docs/world/decisions/`, and it is easy to
mistake a plan for a property. This page states, in one screen, what the boundary is, what is
enforced today, and what is only agreed on paper. Every sentence here is either a command someone
ran or a reference to a decision; nothing is presented as a guarantee the code does not yet give.

## The one distinction everything else follows from

There are two different things people mean by "FFI", and they need opposite guarantees:

- **Capability** - the program does something it could not do before: read a file, make a request,
  print to the terminal. This goes through the effect system: `perform Label(value)`, typed by the
  effect row, discharged by a handler the runtime installs.
- **Performance** - the program does the same thing faster: a host implementation replaces a
  definition the language already has. This never appears in the program. It is a build-time choice
  recorded beside the module, keyed by `(contract, name, backend)`.

Conflating them is what makes optimisers unsound: a replacement that is allowed to *add* behaviour
is not an optimisation, it is a new capability wearing one. This split is
[ADR-002](../docs/world/decisions/ADR-002-ffi-two-axes.md).

## What an EYG program can touch today

Run from the repository root on 2026-12-05:

```
$ eyg check -c 'perform StandardOut("x")'   -> {}                       exit 0
$ eyg check -c 'perform Log("x")'           -> error: missing row 'Log' exit 1
$ eyg check -c '!int_add(1, 2)'             -> Integer                  exit 0
$ eyg check -c '!not_a_builtin(1)'          -> error: missing variable  exit 1
```

The effect list is fixed by the runtime you run in. The CLI harness is 22 labels
(`packages/touch_grass/src/touch_grass/harness/computer.gleam:49-73`): the filesystem
(`ReadFile`, `WriteFile`, `AppendFile`, `DeleteFile`, `MakeDirectory`, `ReadDirectory`), the terminal
(`StandardOut`, `StandardIn`, `StandardError`), `Fetch`, `Env`, `Now`, `Random`, `Flip`, `Sleep`,
`Exit`, `Hash`, `Sign`, `DecodeJSON`, `EYGParse` and `CreateKey`. `Log` is not one of them, and the
checker refuses it before the program runs. The names a program may write with `!` are a separate
contract in `spec/builtins.json`: 29 builtins, 28 of them total, one (`!fix`) deliberately not.

## Who decides what the program may do

**The host grant is the outer bound.** A program may ask for a narrower surface, never a wider one.
If a declaration names an effect the host does not grant, `eyg check` fails - it does not silently
intersect the two. This is [ADR-005](../docs/world/decisions/ADR-005-grant-precedence.md).

Two consequences worth knowing:

- `handle Label(...)` does not grant anything. It intercepts the effect inside the program; the
  host never sees it. A program cannot give itself a capability by handling a label that does not
  exist.
- The four commands do not yet agree. `check` applies the effect row; `run` and `eval` do not type
  check, so `eyg run -c 'perform Log("x")'` fails at run time with `unhandled effect` instead of at
  check time; `compile` does not check at all and emits the JavaScript backend's own handler
  (`Alert`, `Ask`, `Log`); `publish` uploads the parsed IR without running any analysis. Making all
  five use one grant is a milestone in `notes/ffi-plan.md`, not a property of the code.

## What "the same thing faster" means here

The compiler already ships one host fast path, and it already diverges from the reference
interpreter:

```
$ eyg eval    -c '!int_multiply(4503599627370496, 2)'   -> error: integer out of range   exit 1
$ eyg compile -c '!int_multiply(4503599627370496, 2)'   -> let int_multiply = (x) => (y) => x * y;
```

The interpreter guards the operation with a range check and breaks when the result is out of range;
the emitted JavaScript does not. That is the reason the performance rule is stated as *refinement
under a precondition* rather than equality: a fast body may show a subset of the original
behaviours, never more, and only when the checker can prove the precondition holds.

A definition may be replaced **only if its observable behaviour is pinned** in the shared suite in
`spec/evaluation/`. It is not required to have an EYG body written in EYG - no builtin does today.
The pinning is the anchor, because the meaning of a name in EYG lives in the contract and the
conformance cases, not in any one implementation.

How much is pinned: 70 builtin cases, 68 with an expected value, 2 with an expected break - and the
suite can only express `UndefinedBuiltin` and `UndefinedVariable` breaks. The range-guard break
above cannot be pinned yet, which is why the shared suite work comes before any fast path is
allowed. See [ADR-004](../docs/world/decisions/ADR-004-performance-ffi.md).

## How much evidence a replacement has

Each replacement is supposed to carry a tier: `proved`, `checked`, or `attested`. A bounded test is
`checked`, not `proved`. Today every entry in the repository - including the `int_multiply` line
above - is `attested`: someone says it is equivalent, and nothing checks it. Nothing in this
repository currently claims a `proved` replacement.

## What is not built yet

Labelled plainly, so it is not mistaken for behaviour:

- no `--grant` or surface flag exists on any command;
- builtins are not grant-checked; the checker rejects unknown names but does not know about a
  narrower set;
- there is no manifest file, no attestation record, and no differential mode;
- the re-entrancy rule for `!list_fold` (which effects a callback may use) is undecided.

Those are tracked in `notes/ffi-backlog.md` and sequenced in `notes/ffi-plan.md`.

## Where to read the reasoning

| question | page |
| --- | --- |
| why are there two axes? | `docs/world/decisions/ADR-002-ffi-two-axes.md` |
| how is a capability declared and checked? | `docs/world/decisions/ADR-003-capability-ffi.md` |
| when may a fast body replace a definition, and on what evidence? | `docs/world/decisions/ADR-004-performance-ffi.md` |
| who wins when the program and the host disagree? | `docs/world/decisions/ADR-005-grant-precedence.md` |
| what is the ordered plan? | `notes/ffi-plan.md` |
| what is still unresolved? | `notes/ffi-backlog.md` |
