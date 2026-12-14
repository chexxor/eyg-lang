---
name: Implementing EYG
description: How to build an alternative runtime or compiler against the EYG IR and its conformance suites.
group: Semantics
order: 610
---

# Implementing EYG

This page is a how-to: it guides you through building a new implementation -
an interpreter, a compiler, a runtime with its own effects, or an editor that
works structurally - against EYG's stable interface. It assumes the
[IR semantics reference](/guides/ir-semantics) is open next to you; this page
does not repeat the evaluation rules.

EYG's premise is that the IR is the interface: EYG has no official syntax, and
any implementation that evaluates the IR correctly and passes the suites is a
valid EYG. That is what makes the toolchain swappable - a runtime with a
unique set of effects, your own syntax, your own type system - while the
packages and the editor keep working.

## The conformance bar

An implementation conforms when it passes all four suites:

| Suite | What it pins |
| ----- | ------------ |
| `spec/ir_suite.json` | IR encoding, decoding, hashing, CIDs |
| `spec/evaluation/core_suite.json` | evaluation of the core language |
| `spec/evaluation/effects_suite.json` | effect raising and handling |
| `spec/evaluation/builtins_suite.json` | behaviour of every builtin |

The suites are JSON lists of named cases; four entry shapes cover them:

- `{name, source, cid}` - evaluate/encode `source` and it must hash to `cid`
  (ir_suite).
- `{name, source, value}` - evaluating `source` must produce `value`
  (core_suite).
- `{name, source, effects, value}` - evaluating `source` must produce `value`
  while raising exactly the recorded `effects`, in order (effects_suite).
- `{name, source, break}` - evaluating `source` must fail with the recorded
  reason (failure cases in any suite).

Passing means every entry, in every suite. There is no subset: the suites are
the contract, and a partial pass is not a conformance claim.

## Steps

1. **Get the IR.** Either build the JSON directly (the node taxonomy and the
   dag-json encoding rules are in the
   [semantics reference](/guides/ir-semantics#the-ir-is-the-interface)), or
   parse surface text with `packages/gleam_parser` - the curly-brace syntax is
   a convenience over the IR, nothing more. References in the IR are CIDs;
   fetch them from the hub (`packages/gleam_hub`) or from the local store.
2. **Evaluate.** Implement the rules in the
   [semantics reference](/guides/ir-semantics#evaluation-rules), then the
   effect algebra - raising order, resumption, early return, handler scope -
   against `effects_suite.json`. Builtins must match `builtins_suite.json`
   exactly, including failure reasons.
3. **Declare your runtime's effects.** A runtime declares the effects it
   implements; that set is runtime-variable by design (the guarantees table in
   the [semantics reference](/guides/ir-semantics#guarantees)). Common effect
   definitions (types, decoders, encoders) live in `packages/touch_grass`; a
   complete computer implementation to copy from is
   `packages/loam/src/loam/platform/computer.gleam`. If your runtime hosts
   programs under a policy gate, run them through
   `eyg run --policy <module.eyg>` as described in the
   [Pi codemode agent](/guides/pi-codemode-agent) guide.
4. **Run the suites against your implementation.** The in-repository precedents
   are `packages/gleam_ir/test/eyg/ir/dag_json_test.gleam` (ir_suite),
   `packages/gleam_interpreter/test/eyg/interpreter_test.gleam` (the three
   evaluation suites) and
   `packages/gleam_compiler/test/eyg/compile/spec_test.gleam` (compiler
   target). Any host language can do the same: read the JSON, evaluate
   `source`, compare against `value` / `effects` / `break` / `cid`.
5. **Diagnostics, if you build a tool.** One report, on standard error, in
   the encoding `--format` asks for; positions are byte offsets. The rules are
   in [cli](/guides/cli) and [reading error messages](/guides/reading-error-messages),
   and `spec/error_corpus/` keeps the messages honest - every entry is a real
   failing program and its recorded message.

## Embedding instead of implementing

If you do not need a new runtime but want EYG inside a host program, you are
embedding, and there are two guides for the two common hosts:

- [Embedding EYG in Gleam programs](/guides/embedding-in-gleam-programs)
- [Embedding EYG in Erlang programs](/guides/embedding-in-erlang-programs)

## What conformance does not cover

The suites pin language behaviour, not your choices: which effects your
runtime implements, how each is implemented (a `Debug` effect may differ),
host-side policy, and tooling wording. Those are yours to decide - and the
suites will not tell you about them.