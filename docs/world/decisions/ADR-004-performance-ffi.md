---
id: ADR-004-performance-ffi
type: adr
owner: delegate
status: current
verified_at: 2026-12-08
verify: "grep -q 'Header(version: Int, roots: List(v1.Cid))' packages/gleam_ir/src/eyg/ir/car.gleam && grep -q 'Number.isSafeInteger(result)' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'integer.is_safe(return)' packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam && grep -q 'Unrepresentable' spec/evaluation/builtins_suite.json && ! eyg eval -c '!int_multiply(4503599627370496, 2)' >/dev/null"
confidence: high
sources: [packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_ir/src/eyg/ir/integer.gleam, packages/gleam_ir/src/eyg/ir/car.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/loam/src/loam/system.gleam, spec/builtins.json, notes/ffi-research.md, notes/ffi-plan.md, notes/integer-precision-on-javascript.md, docs/world/decisions/ADR-002-ffi-two-axes.md, docs/world/proposed/ir-outbox.md]
supersedes: null
superseded_by: null
---

# ADR-004: performance FFI - a manifest beside the document, never inside it

## Context

[ADR-002](ADR-002-ffi-two-axes.md) decided that a fast implementation of an existing definition is a
build-time table outside the IR. It did not say what the table is keyed by, where it lives, when it
wins, or what evidence an entry may claim. Those five questions are this page.

The need is not hypothetical. The compiler already ships a host fast path, and it used to diverge
from the reference interpreter. `packages/gleam_compiler/src/eyg/compiler/js.gleam:410-411` emits

```
"int_multiply" -> "let int_multiply = (x) => (y) => { ... }"
```

while `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:91-99` guards the same operation
with `integer.is_safe` and breaks with `Unrepresentable`. Run on 2026-12-05:

```
$ eyg eval    -c '!int_multiply(4503599627370496, 2)'   -> error: integer out of range   exit 1
$ eyg compile -c 'let x = !int_multiply(4503599627370496, 2) ...'  -> let int_multiply = (x) => (y) => x * y;
```

**That divergence is closed.** As of 2026-12-06 the backend emits the same guard the interpreter runs -
`Number.isSafeInteger(result)`, throwing `Unrepresentable(builtin, args)` - so the one fast path that
exists today refines rather than contradicts the declared definition. The lesson the example carries is
the rule: an unguarded replacement is new behaviour, not a faster one.

## Decision

**1. The manifest is keyed by `(implementation key, backend)`, and there are two kinds of key.**
This is the distinction the earlier drafts glossed over.

| key kind | what names the definition | example | why it is different |
| --- | --- | --- | --- |
| a published definition | the CID of its IR | a function in `eyg_packages/standard` | CIDs are content addresses, so the key is exact and self-verifying |
| a declared builtin | a name in `spec/builtins.json` | `!int_add` | builtins have no CID: `Builtin(identifier: String)` carries only a label, and `cid.gleam:8-22` hashes the term, so the name alone is the key |

A builtin key is therefore `(contract CID, name)` - the CID of the published contract plus the name -
not a definition CID. Mixing the two without saying so would let a manifest entry name something that
no document can refer to.

**2. The table lives in the CAR envelope, not the term.**
`car.gleam:15-22` is `Car(header: Header, blocks: List(#(v1.Cid, BitArray)))` with
`Header(version: Int, roots: List(v1.Cid))`, and `cid.gleam:8-22` hashes only the term block. The
envelope is therefore the place where a fact about a document can sit without changing the document's
identity. The counter-argument - that hub metadata is the natural home - is recorded in
[ir-outbox](../proposed/ir-outbox.md); the decision here is the envelope because a consumer that
fetches a CAR must be able to read the manifest from the CAR, not from a second endpoint.

**3. Precedence is explicit, and the anchor is pinned behaviour, not a second body.**
An entry may be used only if all of these hold:

- the backend named in the entry is the backend actually compiling;
- the precondition in the entry is discharged by the checker at the call site;
- the definition's observable behaviour is pinned in `spec/evaluation/` as cases the fast body must
  also pass.

If any fails, the entry does not apply and the runtime's ordinary implementation runs. Erlang's rule -
"Each NIF must have an implementation in Erlang to be invoked if the function is called before the NIF
library is successfully loaded" ([erl_nif](https://www.erlang.org/doc/man/erl_nif.html)) - is the
precedent for a mandatory fallback. EYG does not adopt it: the meaning of a name here already lives
outside any single implementation, in the contract and the conformance cases. A name that reaches the
host and is pinned by nothing is a capability, and it belongs to
[ADR-003](ADR-003-capability-ffi.md), not to this axis.

**4. Every entry carries an evidence tier.** `proved`, `checked`, or `attested`. A bounded
differential test is `checked`, not `proved`. Today, every entry in the repository - including the
`int_multiply` line above - is `attested`.

**5. The claim is refinement under a precondition, not equality.**
Alive2 checks refinement: a target shows a subset of the source's behaviours; it may remove
non-determinism, not add it
([PLDI 2021](https://users.cs.utah.edu/~regehr/alive2-pldi21.pdf)). For `!int_add` the precondition
is decidable - the result lies in `-(2^53-1) .. 2^53-1` - and `packages/gleam_ir/src/eyg/ir/integer.gleam:14`
already has the predicate as a Gleam `@external` to JavaScript. Where the checker cannot discharge
it, the entry does not apply.

## What replaces the reference body, stated head-on

The rule that every replaceable definition must keep a pure EYG body is **removed**. It was the wrong
anchor for two reasons.

First, no builtin has an EYG body today. `spec/builtins.json` declares 29 names and types; the only
implementations are Gleam functions in the interpreter and JavaScript text in the backend. Under the
old rule the performance axis could not begin at all.

Second, EYG already records meaning outside any implementation. `spec/evaluation/` carries 113
fixtures across four suites - `builtins` 73, `core` 27, `effects` 10, `ffi` 3 - and 9 of them assert a
break. That is what refinement is measured against: a fast body is legal when it passes the same cases,
under the precondition the checker can discharge.

The cost this axis used to have is now paid. The suite's `break` expectation was a flat dictionary of
strings, so only `UndefinedBuiltin` and `UndefinedVariable` could be expressed and the range guards
that make refinement interesting - `Unrepresentable("int_multiply", ...)` - could not be pinned at all.
Milestone 4 of `notes/ffi-plan.md` is done: a break carries its payload in the same value grammar as a
result, and the fixtures run in the reference runtime and in the emitted JavaScript alike. What is
still missing is the record that says *which* body a module used.

## Worked example: the JavaScript path

Today, pseudo-code of what the compiler does:

```
key: ("builtins.json", "int_multiply"), backend: javascript
body: (x) => (y) => x * y
tier: none        precondition: none        reference body: none
```

The entry the design requires:

```
key: ("builtins.json", "int_multiply"), backend: javascript
body: (x) => (y) => x * y
tier: none        precondition: none        pinned cases: none
```

The entry the design requires:

```
key: ("builtins.json", "int_multiply"), backend: javascript
body: guarded_multiply        precondition: abs(result) <= 2^53 - 1
tier: checked                 pinned cases: builtins_suite, out-of-range break
```

where the out-of-range break is expressible only after milestone 4.

and the emitted JavaScript would be

```
let int_multiply = (x) => (y) => {
  let r = x * y;
  return Number.isSafeInteger(r) ? r : {__break: "Unrepresentable"};
};
```

That is the same shape the interpreter already has, so the fast path stops being a second
implementation and becomes the same implementation written in the target language. Where the
precondition is discharged statically, the guard can be dropped; that is the only place a guard is
allowed to disappear, and the manifest records which of the two was emitted.

## The C route, in the shape the repository already has

EYG has no C target. A C implementation enters through the runtime's own Gleam boundary, which is
`@external(javascript, "./system_ffi.mjs", "readStdin")` at
`packages/loam/src/loam/system.gleam:416`, or the Gleam-side `@external(javascript, "./integer_ffi.mjs",
"isSafeInteger")` at `packages/gleam_ir/src/eyg/ir/integer.gleam:14`. A C body would therefore be
*another backend entry for the same key*: the Erlang target's native mechanism, a NIF, reached as a
Gleam function whose body is a NIF loaded at `on_load`.

The consequences that follow from that shape, and which the manifest must state per entry, are the
ones Erlang documents: a native function runs "as a direct extension of the native code of the VM",
"A native function that crashes will crash the whole VM", and a long-running native function
"degrades responsiveness of the VM" ([erl_nif](https://www.erlang.org/doc/man/erl_nif.html)). Those
are not arguments against a C entry; they are the reason an entry's tier and precondition are not
optional fields. A C body is the highest-risk way to satisfy the same invariant, so it claims the
same tier, the same precondition and the same pinned cases as a JavaScript body.

## Surfaces this touches
| surface | change | CID consequence | who must change it |
| --- | --- | --- | --- |
| syntax | none - a substitution is invisible in source | none | none |
| semantics | a call may be answered by a fast body when a precondition holds; observable results are unchanged, measured against pinned cases | none | `gleam_interpreter` (`builtin.gleam:70,82,95,130`), `gleam_compiler` (`js.gleam:215-276`) |
| IR | no node change; no rewrite node | none - this is the whole point of the envelope | none |
| commands | `compile` already reads the backend table implicitly (`compile.gleam:18`, `js.gleam:215-276`); `run` and `eval` go through the interpreter (`run.gleam:21`, `eval.gleam:23-24`); `check` must discharge the precondition, and today it does not; `publish` runs no analysis at all - it uploads the IR as parsed (`publish.gleam:33`, `share.gleam:55`) | none - the document is unchanged; the manifest sits beside it | `gleam_cli` (`check.gleam`, `compile.gleam`, `run.gleam`, `eval.gleam`, `publish.gleam`), `gleam_analysis` (precondition discharge) |
| CLI flags | none exist yet for a manifest. `args.gleam` parses `-c/--code`, `-/--stdin` and `--classes/--table` only | none - a flag selects a backend, it does not change the term | `gleam_cli` (`args.gleam`) |
| hub metadata / CAR envelope | a new unhashed envelope field holding the manifest and its tier. The header is already separate from the hashed root (`car.gleam:15-22`, `cid.gleam:8-22`) | none - the header is not hashed, so the address is unchanged | `gleam_ir` (`car.gleam`), `gleam_hub` (`client.gleam:177-188`, `schema.gleam`) |
| Lean mirror | no new node to mirror; the refinement claim is a separate theorem, not an IR property | mirror gains a hypothesis only if a tier is claimed as `proved` | `formal/lean/Theorems.lean` |

One entry in that table is a fact about today, not a plan: `eyg compile -c 'perform Log("x")'` emits
the backend's own effect handler (`js.gleam:18-19`: `Alert`, `Ask`, `Log`) while `eyg run -c
'perform Log("x")'` fails with `unhandled effect`, exit 1. Two backends already have two effect
surfaces and no record of the difference. That is the manifest's first job.

This page is scored against the six tests in `notes/judging-a-language-change.md` §"The six tests
applied to the two FFI decisions": 1, 3, 4 and 6 pass; 2 and 5 fail until milestone 4 lands.

## Deliberately still open

- **The tier each entry claims.** The repository cannot decide this without deciding who does the
  work; see `notes/ffi-backlog.md` item 5.
- **Envelope or hub metadata.** `ir-outbox` is still a proposal and carries the opposing argument.
- **Whether a representation change can ever be admitted without a precondition.** Under refinement,
  no. That is blocked on `notes/integer-precision-on-javascript.md`.

## Verification performed

Run 2026-12-05 from the repository root: the three `grep` anchors in the `verify` field all match,
and `eyg eval -c '!int_multiply(4503599627370496, 2)'` exits 1 with `integer out of range` while
`eyg compile` of the same expression emits the unguarded multiplication. Re-checked 2026-12-06: the
backend now emits the same guard, so the second half of that transcript is history and the `verify`
field asserts the guard instead of the absence of one. The Erlang NIF quotations
were fetched from the page linked above and are verbatim; the Alive2 refinement sentence was
fetched in the pass recorded in `notes/ffi-research.md` §14.
