---
name: IR semantics reference
description: The evaluation rules of EYG - the IR node taxonomy, effect algebra, builtins, and the guarantees every implementation shares.
group: Semantics
order: 600
---

# IR semantics reference

This page is a reference: it describes the language's evaluation rules
precisely, and it is meant for looking things up, not for reading end to end.
It is informal but comprehensive, the way the
[Rust Reference](https://doc.rust-lang.org/reference/) is; the tutorial is
[first program](/guides/first-program).

**Normative status.** The suites are the contract; this page explains them.
Where prose and suite disagree, the suite is right:

- [`spec/ir_suite.json`](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/ir_suite.json)
  - IR encoding, decoding and hashing (every implementation must pass).
- [`spec/evaluation/core_suite.json`](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/evaluation/core_suite.json)
  - evaluation of the core language.
- [`spec/evaluation/effects_suite.json`](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/evaluation/effects_suite.json)
  - effect raising and handling.
- [`spec/evaluation/builtins_suite.json`](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/evaluation/builtins_suite.json)
  - behaviour of every builtin.

To build against these suites, see [Implementing EYG](/guides/implementing-eyg).

## The IR is the interface

EYG has no official syntax. The intermediate representation is a minimal tree
stored as content-addressed JSON (a [dag-json](https://ipld.io/docs/codecs/known/dag-json/)
structure; bytes per the DAG-JSON spec; references encoded as CIDs). The node
type is the value under the `"0"` key; every field specified for a node is
required; an incomplete program is represented with the `vacant` node. Tools
can target the IR directly without parsing any surface text - the
curly-brace syntax is a convenience parsed into this tree.

## Node taxonomy

The table lists every node code with a suite entry or a codec implementation
(`packages/gleam_ir/src/eyg/ir/dag_json.gleam`, `tree.gleam`).

| Code | Node | Fields | Suite family |
| ---- | ---- | ------ | ------------ |
| `v` | variable | `l` label | variable |
| `f` | lambda | `l` label, `b` body expression | function |
| `a` | apply | `f` function, `a` argument | apply |
| `l` | let | `l` label, `v` value, `t` then | let |
| `x` | binary | `v` bytes (DAG-JSON encoded) | binary |
| `i` | integer | `v` integer | integer |
| `s` | string | `v` string | string |
| `ta` | tail (empty list) | - | empty list |
| `c` | cons | children | list cons |
| `z` | vacant | `c` comment (optional in practice) | vacant |
| `u` | empty record | - | empty record |
| `e` | extend record | `l` label | extend record |
| `g` | select field | `l` label | select field |
| `o` | overwrite field | `l` label | (codec; core suite overwrite cases) |
| `t` | tag | `l` label | tag |
| `m` | case (match) | `l` label | match |
| `n` | no cases | - | no match |
| `p` | perform effect | `l` label | perform effect |
| `h` | handle effect | `l` label | handle effect |
| `b` | builtin | `l` identifier | add integer builtin |
| `#` | content reference | `l` CID | cid reference |
| `@` | package / release reference | `p` package, `r` version, `l` CID | release |

Two cautions, because `spec/README.md` is ahead of neither the suite nor the
codec here:

- `spec/README.md` currently prints code `a` for let and `#` for release. The
  suite and the codec use `l` and `@`; the suite is right. (The `r` field on
  `@` survives from when it was called the release field - see the comment in
  `dag_json.gleam`.)
- `spec/README.md` lists a `shallow` node (`hs`). No such node exists in the
  IR tree type or the codec; treat that line as stale.

A `label` is a variable, record field, union variant, builtin identifier or
effect identifier. The only requirement is that it is nonempty and contains no
whitespace.

## Evaluation rules

Mirroring `core_suite.json`, family by family:

- **Literals evaluate to themselves.** Strings preserve HTML characters and
  line terminators exactly; binaries, integers, the empty string, the empty
  list and the empty record are values like any other.
- **Records.** `extend` adds a labelled field, `select` reads one (select
  first, select second), `overwrite` replaces one (overwrite first, second).
- **Matching.** `tag` wraps a value under a variant label; `case` selects by
  label; `no cases` is the empty match. Match first / match second / match
  otherwise cover the selection order.
- **Let.** A block is a sequence of `let` bindings evaluated in order; the
  block's value is its last expression. Let assignment, let shadowing and
  nested let all follow from that.
- **Functions.** A lambda captures its environment (environment capture);
  arity is carried by the application, so identity, ignored parameters and
  multi-parameter functions are all ordinary applications. Parameters are in
  scope in the body; a function variable is contained - using an unbound name
  is a failure case (`break`), as is incomplete code and a missing variable.
- **Failure.** Failures are recorded in the suites as `break` entries; an
  implementation must fail where the suite says fail, with the reason the
  suite names.

## Effect algebra

Mirroring `effects_suite.json` and the surface forms in
[syntax](/guides/eyg-syntax-guide):

- `perform EffectName(value)` raises an effect. Effect names start with an
  uppercase letter. Raising order is observable: multiple performs in a let
  block, and in an apply, are recorded in the order raised.
- `handle EffectName` installs a handler for one effect label. The handler
  receives the request with a `resume` continuation, and the computation runs
  under it:
  - **resumption**: `resume(value)` continues the suspended computation
    (handle raised effect with resumption; multiple resumption - a handler
    may resume more than once).
  - **early return**: the handler may answer instead of resuming
    (early return from handler with value); the handler is still applied
    after resumption, and after other effects (handler will be applied after
    resumption / after other effects).
  - **scope**: a handler does not affect code in the rest of the enclosing
    let statement (handler does not effect code in rest of let statement).
    Handlers nest; the check stack is maintained between the handler's
    execution function and the outside (handle exec function cases).
- `Abort` is handled by the runtime rather than listed as a CLI effect; the
  convention is `!never(perform Abort(reason))`. A test harness such as
  [aok](/guides/writing-tests-with-aok) catches `Abort` per test and reports
  the reason.

## Builtins

Builtins are runtime-provided functionality, marked `!name`. The set is as
small as possible so that consistency across implementations is achievable:
**every builtin behaves the same way in every implementation**, and that is
what `builtins_suite.json` checks (including failure cases such as a missing
builtin). Builtins are not the standard library - a larger library lives in
the [`@standard` package](/guides/json). The `fix` builtin introduces
recursion, so a general EYG program has no memory-usage or termination
guarantee; a program without `fix` is total. Inspecting terms is an effect,
not a builtin, so the `Debug` effect may differ between runtimes.

## References

A `#` node references a module by its content identifier - the IR is content
addressed, so the same program has the same CID everywhere. An `@` node
references a published package, a version of one, or a pinned release. For
unpublished modules under development, see
[workspace modules](/guides/workspace-modules).

## Guarantees

What every implementation must share, and what each suite enforces:

| Shared (normative) | Suite | Runtime-variable |
| ------------------ | ----- | ---------------- |
| IR encoding, decoding, hashing, CIDs | `ir_suite.json` | which effects a runtime implements |
| core evaluation rules | `core_suite.json` | how an effect is implemented (e.g. `Debug` may differ) |
| effect raising/handling rules | `effects_suite.json` | host-side policy gating (not part of the language) |
| builtin behaviour | `builtins_suite.json` | tooling and diagnostics wording |

In this repository the suites are run by the implementations themselves:
`packages/gleam_interpreter/test/eyg/interpreter_test.gleam` loads the three
evaluation suites, `packages/gleam_ir/test/eyg/ir/dag_json_test.gleam` loads
`ir_suite.json`, and `packages/gleam_compiler/test/eyg/compile/spec_test.gleam`
does the same for the compiler target.

## Effects authority map

The effects model is documented in several places; this page says which is
authoritative for what:

- [syntax](/guides/eyg-syntax-guide) - the surface form of `perform`/`handle`.
- [CLI effects reference](/guides/cli-effects-reference) - which effects the
  CLI implements, each one's policy field and gate class.
- [advanced effects](/guides/advanced-effects) - handler patterns (state and
  others).
- **this page** - the evaluation semantics of effects, and the guarantees.
- [builtins reference](/guides/builtins-reference) - builtin signatures.

## Rule families and where each is documented

Every family in `ir_suite.json`, and the section of this page that explains
it:

| `ir_suite.json` family | Section |
| ---------------------- | ------- |
| variable | Node taxonomy; Evaluation rules |
| function | Node taxonomy; Evaluation rules (functions) |
| apply | Node taxonomy; Evaluation rules (functions) |
| let | Node taxonomy; Evaluation rules (let) |
| binary | Node taxonomy; Evaluation rules (literals) |
| integer | Node taxonomy; Evaluation rules (literals) |
| string | Node taxonomy; Evaluation rules (literals) |
| empty list | Node taxonomy; Evaluation rules (lists via tail/cons) |
| list cons | Node taxonomy; Evaluation rules (lists via tail/cons) |
| vacant | Node taxonomy |
| empty record | Node taxonomy; Evaluation rules (records) |
| extend record | Node taxonomy; Evaluation rules (records) |
| select field | Node taxonomy; Evaluation rules (records) |
| tag | Node taxonomy; Evaluation rules (matching) |
| match | Node taxonomy; Evaluation rules (matching) |
| no match | Node taxonomy; Evaluation rules (matching) |
| perform effect | Node taxonomy; Effect algebra |
| handle effect | Node taxonomy; Effect algebra |
| add integer builtin | Node taxonomy; Builtins |
| cid reference | Node taxonomy; References |
| release | Node taxonomy; References |