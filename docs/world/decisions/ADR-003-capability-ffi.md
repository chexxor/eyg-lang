---
id: ADR-003-capability-ffi
type: adr
owner: delegate
status: accepted
verified_at: 2026-12-08
verify: "grep -q 'infer.with_builtins' packages/gleam_cli/src/eyg/cli/check.gleam && grep -q 'pub fn with_builtins' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam && node -e 'const c=require(\"./spec/builtins.json\"); if (c.builtins.some(b => !b.kind || b.callbacks === undefined)) process.exit(1)' && grep -q 'UnallowedCallback' packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam && grep -q 'callback_is_within_declaration' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam"
confidence: high
sources: [packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_cli/src/eyg/cli/check.gleam, packages/gleam_cli/src/eyg/cli/internal/contract.gleam, packages/touch_grass/src/touch_grass/interface.gleam, spec/builtins.json, notes/ffi-research.md, notes/ffi-plan.md, notes/ffi-certificate-location.md, docs/world/decisions/ADR-002-ffi-two-axes.md, docs/world/proposed/capability-records.md]
supersedes: null
superseded_by: null
---

# ADR-003: capability FFI - a granted primitive set, not an ambient one

## Context

[ADR-002](ADR-002-ffi-two-axes.md) split the foreign boundary into two axes and sent capability to
the effect system. That is correct for *observable* host reach: `Fetch`, `ReadFile`, `Now`. It left
one mechanism unregistered. `!int_add` is not an effect. It never appears in the effect row, it
cannot be narrowed, and nothing records which set of names a program was checked against.

There are three kinds of crossing, and only two are designed:

| kind | example | declared today | narrowable |
| --- | --- | --- | --- |
| effect-shaped reach | `perform Fetch(...)` | the effect row, `check.gleam:35` | yes, `interface.take` |
| pure host primitive | `!int_add(1, 2)` | nothing; a Gleam literal | no |
| performance replacement | the emitted `x * y` | nothing yet | see ADR-004 |

The builtins are the residue of an older design in which they *were* the capability mechanism. The
author's own comments are the evidence
(`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:608-632`): `debug`
("debug is an effect because the format is not fully specified"), `eval` written as a builtin
carrying an effect row and then commented out, `serialize`, `capture`, `to_javascript`,
`encode_uri`, `base64_encode` ("These should be in EYG or effects if needed"). The capability half
was deliberately moved to effects; what remains is arithmetic, strings, binary and lists.

What remains is still not a clean grant. Three entries re-enter the machine
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:24-27` `fix`, `:33-42` `fixed`,
`:293-310` `list_fold`, `:362-379` `binary_fold`) and resume with whatever effect row happens to be
in scope. A primitive that can resume the program is a capability, and it is currently an ambient one.

## Decision

**1. A builtin is a capability entry, and a capability entry is declared.** Each entry in
`spec/builtins.json` gains `kind`:

```
kind: pure | reentrant | effect-shaped
```

`pure` takes no EYG function argument and never resumes the machine. `reentrant` does.
`effect-shaped` is a name kept only because the effect system does not yet cover it; the plan
is to move it (milestone 5 of the plan).

**2. The checker receives a granted set, not the whole table.**
`check.gleam:35` already does `infer.with_effects(interface.types(computer.effects()))`. The
primitive grant is the same shape: `infer.with_builtins(granted)`, where `granted` is a list of
names derived from the runtime interface. A name outside the grant fails *statically*, in the same
way `perform Log("x")` fails with `missing row 'Log'`.

**3. Re-entrancy is stated per entry, not assumed.** `callbacks: none | labels(...)`. A
`reentrant` entry that resumes into a label outside its declared set is an error, not a silent
fall-through. The precedent is OCaml's `caml_callback` rule and WasmFX's `barrier`.

**4. The contract version is pinned outside the term.** The grant's identity is the CID of
`spec/builtins.json` as published, recorded in the CAR envelope (see `ir-outbox`). A program does
not name its grant in the IR, because naming it in the IR changes the program's CID.

### Where each decision is enforced

Decisions 1, 2 and 3 are in the code as of 2026-12-06; decision 4 is not.

| decision | enforced by | how it is checked |
| --- | --- | --- |
| 1, every entry declares `kind` and `callbacks` | `spec/builtins.json` | `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam` and `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam` read the file and fail if a table drifts |
| 2, the checker infers against a granted set | `infer.with_builtins(grant)` in `packages/gleam_cli/src/eyg/cli/check.gleam`, built by `packages/gleam_cli/src/eyg/cli/internal/contract.gleam` | `packages/gleam_cli/test/eyg/cli/ffi_test.gleam` and `check_test.gleam` |
| 3, a callback may only resume in its declared labels | `callback_is_within_declaration` in the `Apply` branch of `contextual.gleam`, error `UnallowedCallback` | `ffi_test.gleam`, the three re-entrancy cases |
| 4, the contract version is recorded beside the module | not built | - |

A grant cannot be expressed as a declared type: an effect row is not a set, and row unification can
say "this function performs at least these labels" but not "at most these". Decision 3 is therefore a
subset test on the row inferred *after* unification. That is a design choice worth recording: it is
why the rule lives in the inference walk rather than in the contract's type grammar.

## Worked examples

What works today. The effect half, with the published `eyg` binary:

```
$ eyg check -c 'perform StandardOut("x")'  -> {}                                 exit 0
$ eyg check -c 'perform Log("x")'          -> error: missing row 'Log'          exit 1
$ eyg check -c '!int_add(1, 2)'            -> Integer                           exit 0
$ eyg check -c '!not_a_builtin(1)'         -> error: missing variable           exit 1
```

The primitive half, with the CLI in this repository (`packages/gleam_cli`, not the published binary):

```
$ eyg check -c '!not_granted(1)'           -> error: missing builtin '!not_granted'
                                             hint: the builtin contract for this run does not
                                             grant '!not_granted'   exit 1
$ eyg --ffi ./word_stats.mjs check -c '!word_count("a b c")'  -> Integer        exit 0
$ eyg --ffi ./word_stats.mjs eval  -c '!word_count("a b c")'  -> 3              exit 0
```

The grant already works for labels and now works for primitives. `!not_a_builtin` is rejected
(`missing variable '!not_a_builtin'`), so the checker was the right place: it already refuses unknown
names and already checks argument shape. The two runtimes catch the same mistake at different
strengths, which matters for the design: `eyg check -c '!never({})'` fails with `type mismatch given:
Never expected: {}`, while `eyg eval -c '!never({})'` only fails later, with `unexpected term,
expected: Never got: {}`. A grant is only useful if it is enforced at the first of those two, and
this decision puts it there.

Pseudo-code, not shipped. A narrowed grant for a sandbox:

```
grant = interface.take(computer.effects(), ["StandardOut"])
        |> builtins.grant(["int_add", "int_to_string"])
```

then `eyg check` against that grant fails on the primitive the grant does not contain, with the
message the checker already produces for a name it does not know: `missing variable '!int_to_string'`.
A non-granted builtin and a non-existent one are the same thing to the checker, and that is the point:
the failure is a compile-time failure, identical in shape to the row failure above.

## Surfaces this touches

Every surface is checked against the rule in [ADR-001](ADR-001-ir-as-the-stable-interface.md): if it
does not enter the IR term, no CID changes. The commands column records what each command does with
the surface *today*, because they do not agree yet.

| surface | change | CID consequence | who must change it |
| --- | --- | --- | --- |
| syntax | none; `!name` and `perform` stay as they are | none | none |
| semantics | builtins become a named grant; totality and re-entrancy become checkable | none - the grant is outside the term | `gleam_analysis` (`contextual.gleam:608-632`, `unify.gleam:203`) |
| IR | no node change; `Builtin(identifier: String)` is untouched | none | none |
| commands | `check` already receives the surface (`check.gleam:35`). `run` does not check - `eyg run -c 'perform Log("x")'` fails at run time with `unhandled effect`, exit 1. `compile` does not check either, and emits `js.basic`'s own handler (`js.gleam:18-19`), which grants `Alert`, `Ask` and `Log`. `publish` runs no analysis at all (`publish.gleam:33`, `share.gleam:30-55`) | none - all four already produce the same IR; only the *decision* differs | `gleam_cli` (`check.gleam`, `run.gleam`, `compile.gleam`, `publish.gleam`), `gleam_compiler` (`js.gleam`) |
| CLI flags | a grant needs a flag; none exists. `args.gleam` has `-c/--code`, `-/--stdin`, `--classes/--table` and nothing about the surface | none - a flag selects a grant, it does not change the term | `gleam_cli` (`args.gleam`), `loam` (the harness it installs) |
| hub metadata / CAR envelope | the contract version - the CID of `spec/builtins.json` as published - is recorded beside the module CID. The header is already separate from the hashed root (`car.gleam:15-22`, `cid.gleam:8-22`) | none - the header is not hashed, so the address is unchanged | `gleam_ir` (`car.gleam`), `gleam_hub` (`client.gleam`, `schema.gleam`) |
| Lean mirror | a theorem is needed only if a grant is claimed to constrain behaviour | mirror gains a hypothesis | `formal/lean/Theorems.lean` |

Precedence between the surfaces is not left open by this decision: it is settled in
[ADR-005](ADR-005-grant-precedence.md). The host grant is the outer bound; the declared surface may
only narrow inside it. Today the four commands disagree about the surface, which is the concrete
reason the disagreement matters.

This page is scored against the six tests in `notes/judging-a-language-change.md` §"The six tests
applied to the two FFI decisions"; it passes 1, 3, 4 and 6 and fails 2 and 5 for the reasons given
there.

## Open questions this leaves to the owner

- **Precedence.** **Decided** - see [ADR-005-grant-precedence](ADR-005-grant-precedence.md): the
  host grant is the outer bound, and a program's declared surface may only narrow inside it. The
  open part is where the declaration is stored, not which side wins.
- **Which tier each entry claims.** `pure` is a claim about behaviour, and today nothing in the
  code proves it. Every entry is currently `attested`.
- **The scope of Gleam `@external`.** `packages/loam/src/loam/system.gleam:416` is the runtime's own
  untyped FFI. It is either inside the contract or below the language; that decision is
  `notes/ffi-backlog.md` item 6.

## What this decision does not do

It does not remove builtins, does not change `!name` syntax, and does not add an effect. It adds a
declaration and a parameter. Nothing in the IR changes, so no program's CID changes, which is the
invariant [ADR-001](ADR-001-ir-as-the-stable-interface.md) protects.

## Verification performed

Run 2026-12-05 from the repository root. Exit codes are as recorded above. The line anchors are
`grep` hits in the files named: `pub fn builtins()` in `contextual.gleam`, `infer.with_effects`
in `check.gleam`, `state.call` re-entry in `builtin.gleam`. Full command transcript:
`notes/ffi-research.md` §18.
