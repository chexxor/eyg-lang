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

Run from the repository root with the CLI in this repository (`packages/gleam_cli`):

```
$ eyg check -c 'perform StandardOut("x")'   -> {}                       exit 0
$ eyg check -c 'perform Log("x")'           -> error: missing row 'Log' exit 1
$ eyg check -c '!int_add(1, 2)'             -> Integer                  exit 0
$ eyg check -c '!not_a_builtin(1)'          -> error: missing builtin   exit 1
```

(The published `eyg` binary is older than this repository and does not yet read a contract; the
commands above are what the code here does.)

The effect list is fixed by the runtime you run in. The CLI harness is 22 labels
(`packages/touch_grass/src/touch_grass/harness/computer.gleam:49-73`): the filesystem
(`ReadFile`, `WriteFile`, `AppendFile`, `DeleteFile`, `MakeDirectory`, `ReadDirectory`), the terminal
(`StandardOut`, `StandardIn`, `StandardError`), `Fetch`, `Env`, `Now`, `Random`, `Flip`, `Sleep`,
`Exit`, `Hash`, `Sign`, `DecodeJSON`, `EYGParse` and `CreateKey`. `Log` is not one of them, and the
checker refuses it before the program runs. The names a program may write with `!` are a separate
contract in `spec/builtins.json`: 29 builtins, 28 of them total, one (`!fix`) deliberately not.

## A function the host declares

This is the part of the boundary that now works. `--ffi <module.mjs>` tells the CLI which host
modules it is willing to run, and each one must declare what it exports:

```js
export const __eygFfi = [
  { name: "word_count", export: "wordCount", arity: 1, kind: "pure", callbacks: "all",
    type: { t: "fun", arg: { t: "string" }, effect: { t: "empty" }, ret: { t: "integer" } } },
];
```

Three things follow from that declaration, and none of them is inferred from the program:

- `!word_count` type checks. `!word_count({})` is a check error, not a run-time break.
- A name the host never declared is refused statically: `error: missing builtin '!slug'`, with a
  hint naming the contract.
- The export must exist, and the declared arity has to be one the runtime can build. Both are
  checked before the program runs, and both are reported in full rather than one at a time.

**The export audit lists every miss.** A certificate with two declarations naming exports the module
does not have (measured 2026-12-07 on HEAD `5329630`, repository root):

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --certificate packages/gleam_cli/test/fixtures/ffi/missing_exports.json check -c '1'
error: --ffi packages/gleam_cli/test/fixtures/ffi/ladder.mjs: 2 declarations name an export the module does not export
hint: packages/gleam_cli/test/fixtures/ffi/ladder.mjs exports 4 names: four, one, three, two; the declaration is in packages/gleam_cli/test/fixtures/ffi/missing_exports.json
  !alpha expects export alpha
  !beta expects export beta
```

Two names, not the first one, and the message says which file the declaration came from and what the
module actually exports. Before this, the audit reported one miss per run.

**The arity is bounded at the point the declaration is read.** `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234` marshals a host call through cases for 1, 2, 3 and 4 arguments; anything else was accepted by the checker and silently truncated by the machine. Now `max_host_arity` (`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:68`) refuses what the runtime cannot build:

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --certificate packages/gleam_cli/test/fixtures/ffi/arity_too_high.json run -c '!five(1, 2, 3, 4, 5)'
error: !five declares arity 5; a host function declares between 1 and 4 arguments
hint: the reference runtime builds a marshalling ladder for 1..4, so a declaration outside it is checked against one type and called with another; fix the declaration in packages/gleam_cli/test/fixtures/ffi/arity_too_high.json
```

Arity 1, 2, 3 and 4 run; 5, 0 and -1 are refused, with every out-of-range entry named in the same
message (`packages/gleam_cli/test/eyg/cli/ffi_test.gleam:163-196`). The bound applies to every
declaration source - `--certificate`, the sibling file, the module's own `__eygFfi` - because they all
pass through the same decoder. Nothing in `spec/builtins.json` is affected: its entries declare 1, 2
or 3 arguments. Removing the `Arity1..Arity4` ladder entirely is a different, unauthorised piece of
work (milestone 14 in `notes/ffi-plan.md`); this is the fence around it. The policy behind both is
[ADR-006](../docs/world/decisions/ADR-006-host-binding-audit.md).

The declaration does not have to live in the module. For each `--ffi` the CLI looks for, in order: a
file given with `--certificate`, a sibling `<stem>.eygffi.json`, then the module's own `__eygFfi`
export. A certificate that names its own module in a `"module"` field needs no `--ffi` at all, so a
module you did not write can be granted without editing it. `--contract <file>` points the run at a
different builtin contract than `spec/builtins.json`.

The values that cross the boundary use the same JSON grammar `spec/evaluation/` uses
(`{"integer": 3}`, `{"string": "x"}`, `{"list": [...]}`, `{"tagged": {"label": ..., "value": ...}}`).
Ordinary JavaScript numbers, strings, arrays and objects are read as the matching value; a tagged
union has to be written by hand, because JavaScript has no tagged unions.

There is an example that runs. Build the CLI from this repository first
(`packages/gleam_cli/bin/compile` writes `dist/eyg`; the published `eyg` binary is older and has no
`--ffi`):

```
$ cd examples/ffi_composition
$ ../../packages/gleam_cli/dist/eyg --ffi ./word_stats.mjs run ./demo.eyg
9 words
most frequent: the
```

That is 26 bytes on stdout, with no trailing newline after `the`. The same program through the
backend writes the same 26 bytes:

```
$ ../../packages/gleam_cli/dist/eyg --ffi ./word_stats.mjs compile ./demo.eyg | bun -e "$(cat)"
9 words
most frequent: the
```

`examples/ffi_composition/demo.eyg` calls two granted host functions, raises its own effect `Log`,
and discharges it with `handle Log` - the handler turns each line into `StandardOut`, which the
runner performs. The emitted runner writes `StandardOut` with `process.stdout.write`, not
`console.log`, precisely so the two runtimes do not disagree by a newline.

**Parity, stated with its tier.** `spec/evaluation/ffi_suite.json` pins four cases: a host call that
returns an integer, one that returns the declared union, the demo's handler-plus-granted-call
composition, and an ungranted name that must break. Both the reference runtime and the emitted
JavaScript run that file - 120 evaluation fixtures in the reference runtime, the same fixtures through
the backend in `packages/gleam_compiler/test/eyg/compile/spec_test.gleam` (142 cases there, because
it also runs the 22 IR round-trips in `spec/ir_suite.json`). That is `checked`, bounded to those
fixtures. It is not a proof, and nothing here claims one.

## Re-entrancy: a builtin that calls back into the machine

Four declared entries take an EYG function and *call it back*: `!fix`, `!binary_fold`,
`!list_fold`, and `fixed` - the internal helper `!fix` uses, which a program cannot name.
Every other builtin is a leaf: it computes a value and returns it.

**Why partial application is the mechanism.** A reentrant builtin does not call its callback the way
host code calls a function. It pushes the rest of the computation onto the machine's own stack as a
partially applied builtin. `!list_fold`'s implementation
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:296-314`) calls the callback on the
head element and puts `Apply(Partial(Builtin("list_fold"), [rest]), env)` on the continuation stack;
`!fix` (`:27-28`) calls its builder with `Partial(Builtin("fixed"), [builder])`. Re-entry is therefore
an ordinary application in the CEK machine, not a Gleam recursion. That is the reason the rule is
hard: the callback resumes with the environment and the effect row that were in scope *at the call
site*, and no builtin can know in advance which row its callback will need.

**Why it is a capability question.** The callback is EYG code, so it can `perform`. The labels it may
perform are exactly the labels its effect row admits. Left unchecked, a fold's callback inherits the
whole surface the host granted, which is why `callbacks` exists in the contract: it is the bound on
what a re-entered function is allowed to do. It is not a performance note - it decides what a program
can reach, so it belongs on the capability axis.

**What is declared.** `spec/builtins.json` carries `kind` and `callbacks` per entry. Exactly four
entries are `kind: "reentrant"`, and all four declare `"callbacks": "all"` - `"all"` means "the row in
scope at the call site", which is today's behaviour written down. `fix`, `binary_fold` and `list_fold`
are in `builtins`; `fixed` is in `internal`, and the CLI does not decode `internal` at all
(`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:136-139`), so a program cannot name it and
cannot narrow it. Three tests pin the set against the runtime and the backend
(`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:181`, `:208`, and
`packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam:359`).

**What the checker actually does.** In the `Apply` branch of
`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:450`, after unification,
`callback_is_within_declaration` (`:738-768`) walks the function spine to find the builtin name, reads
the declared `callbacks`, and rejects the first label in the callback's inferred row that the
declaration did not list. Both `"all"` (decoded to the sentinel `["*"]`) and `[]` mean "no
restriction". The error is `error.UnallowedCallback(builtin, label)`
(`packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam:15`):

```
error: '!list_fold' resumes with row 'AppendFile', which its declaration does not allow
hint: a re-entrant builtin only resumes into the effect labels its declaration lists; check the callbacks field of '!list_fold'
```

**Why the rule was written before it was enforced.** The field came first (commit `1deaf3a`,
2026-12-05: "declare kind and callbacks on every builtin entry, and test them against the runtime"); the check came the next day (commit `8615288`, 2026-12-06). Declaring first made the reentrant
set testable before the semantics had teeth, and it forced the runtime's four reentrant entries to be
named rather than guessed. Enforcing it second means the contract could state the rule while the
checker was still learning it - which is exactly the state the repository is in.

**The defect, so you do not mistake the field for a guarantee.** Narrowing does not narrow what a
callback may do; it rejects programs whose callback performs nothing. Take a contract copied from
`spec/builtins.json` with only `list_fold`'s `callbacks` changed, and check
`!list_fold([1, 2], 0, (acc, x) -> { let _ = perform StandardOut("step") acc })` (measured 2026-12-07 on
HEAD `864e68d`, `bun packages/gleam_cli/bin/eyg-dev.mjs --contract <copy> check -c '<that program>'`):

| `list_fold`'s `callbacks` | the callback performs | `eyg check` says |
| --- | --- | --- |
| `["StandardOut"]` | `StandardOut` | error, names `AppendFile` |
| `["StandardOut"]` | nothing | error, names `AppendFile` |
| `["StandardOut", "AppendFile"]` | nothing | error, names `CreateKey` |
| `["AppendFile"]` | `StandardOut` | error, names `StandardOut` |
| every label the host grants - all 22, spelled as the harness spells them (`CWD`, `DecodeJSON`, `EYGParse`) | the `StandardOut` callback above | checks, `Integer` |
| `"all"` | anything | checks, `Integer` |

The row the test inspects is the row *in scope at the call site*, not the callback's own row. The
callback's row variable is unified with the ambient surface, so every label the host granted shows up
in it, and the subset test fails on the first one the declaration did not list. `callback_row`
(`contextual.gleam:705-711`) is the place the restriction should be applied to the callback's type, and
today both of its branches return the declaration's type unchanged - it is a hook, not a rule.

So the honest statement is this: the re-entrancy rule is declared, the set is pinned, the check
exists, and narrowing is unusable until the check inspects the callback's own row. Until then the only
declarations that pass are `"all"`, `[]`, and a list that already contains every label the host granted -
which is not a narrowing. Every shipped entry uses `"all"`. Closing that is the remaining half of
milestone 6 in `notes/ffi-plan.md`, and it is what milestone 14 (arity) is waiting on.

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
  (a map of `Alert`, `Ask`, `Log`, `StandardOut`); `publish` uploads the parsed IR without running
  any analysis. Making all five use one grant is a milestone in `notes/ffi-plan.md`, not a property
  of the code.

A label the emitted handler has no entry for is a break, not a crash. The backend emits the handler
as a map so the runtime can ask whether a label has an entry, and a label with none raises
`UnhandledEffect` carrying the value the program lifted - the same break the reference machine
raises. `spec/evaluation/effects_suite.json` pins it: `perform Foo(1)` with no handler breaks with
`{"UnhandledEffect": {"label": "Foo", "value": {"integer": 1}}}` in both runtimes.

## What "the same thing faster" means here

The compiler ships one host fast path, and it is the case that taught the rule. It used to diverge
from the reference interpreter:

```
$ eyg eval    -c '!int_multiply(4503599627370496, 2)'   -> error: integer out of range   exit 1
$ eyg compile -c '!int_multiply(4503599627370496, 2)'   -> let int_multiply = (x) => (y) => x * y;
```

The interpreter guarded the operation with a range check and broke when the result was out of range;
the emitted JavaScript did not. That is the reason the performance rule is stated as *refinement under
a precondition* rather than equality: a fast body may show a subset of the original behaviours, never
more, and only when the checker can prove the precondition holds. The divergence is closed - the
backend now emits the same guard (`Number.isSafeInteger(result)`, throwing `Unrepresentable`), so the
one fast path in the repository refines rather than contradicts.

The guard can now be *discharged*. `packages/gleam_analysis/src/eyg/analysis/precondition.gleam` is
the checker's rule: a call site is provably inside the precondition when it is fully applied and both
arguments are integer literals whose result the target represents exactly. Where that holds the
backend emits the operator and drops the guard; where it does not, the guard stays:

```
$ eyg compile -c '!int_multiply(6, 7)'
(6 * 7)
$ eyg compile -c '!int_multiply(4503599627370496, 2)'
let int_multiply = (x) => (y) => { const result = x * y;
  if (!Number.isSafeInteger(result)) throw {eygBreak: {...}}; return result; };
```

Four fixtures in `spec/evaluation/builtins_suite.json` assert both the result *and* the emitted text,
so the discharge is pinned rather than guessed from a value that looks the same either way. One of
them puts a discharged call next to a guarded call in the same program: the first is inlined, the
guarded one keeps the definition. The rule is written generically - a builtin, its operator, its
precondition - but only `int_multiply` has a row today; `int_add` and `int_subtract` are one row each
away. Nothing about the discharge reaches the IR term: a discharged call has the same CID as a
guarded one, because the term is the address (see `docs/world/invariants.md`).

A definition may be replaced **only if its observable behaviour is pinned** in the shared suite in
`spec/evaluation/`. It is not required to have an EYG body written in EYG - no builtin does today.
The pinning is the anchor, because the meaning of a name in EYG lives in the contract and the
conformance cases, not in any one implementation.

How much is pinned: 120 evaluation fixtures across four suites (`core`, `builtins`, `effects`, `ffi`),
13 of them asserting a break. A break can now carry its payload - `Unrepresentable(builtin, args)` and
`IncorrectTerm(expected, got)` are expressible in the suite, and the reference runtime and the emitted
JavaScript both run the same file. The range-guard break above is one of those pinned cases.

## How much evidence a replacement has

Each replacement is supposed to carry a tier: `proved`, `checked`, or `attested`. A bounded test is
`checked`, not `proved`. Today every entry in the repository - including the `int_multiply` line
above - is `attested`: someone says it is equivalent, and nothing checks it. Nothing in this
repository currently claims a `proved` replacement.

## What is not built yet

Labelled plainly, so it is not mistaken for behaviour:

- the host-binding audit covers the declarations the invocation names - `--ffi` modules and their
  certificates. A published CID carries no record of the bindings its term needs, so a module fetched
  from the hub still finds out one name at a time at the first call site the checker reaches;

- there is no `--grant` flag that narrows the effect surface; `--ffi` grants primitives, not effects;
- `run`, `eval` and `compile` apply the same grant as `check`, but `publish` still uploads the parsed
  IR without running any analysis;
- there is no manifest file, no attestation record, and no differential mode;
- every entry in `spec/builtins.json` is `attested` except the four pinned by tests in
  `packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam` and
  `packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam`, which are `checked`.

Those are tracked in `notes/ffi-backlog.md` and sequenced in `notes/ffi-plan.md`.

## Where to read the reasoning

| question | page |
| --- | --- |
| why are there two axes? | `docs/world/decisions/ADR-002-ffi-two-axes.md` |
| how is a capability declared and checked? | `docs/world/decisions/ADR-003-capability-ffi.md` |
| when may a fast body replace a definition, and on what evidence? | `docs/world/decisions/ADR-004-performance-ffi.md` |
| who wins when the program and the host disagree? | `docs/world/decisions/ADR-005-grant-precedence.md` |
| when is a host binding checked, and what if it is not there? | `docs/world/decisions/ADR-006-host-binding-audit.md` |
| what is the ordered plan? | `notes/ffi-plan.md` |
| what is still unresolved? | `notes/ffi-backlog.md` |
