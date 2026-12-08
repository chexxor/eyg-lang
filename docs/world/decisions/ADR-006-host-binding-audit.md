---
id: ADR-006-host-binding-audit
type: adr
owner: delegate
status: accepted
verified_at: 2026-12-08
verify: "grep -q 'pub const max_host_arity = 4' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q 'entry.arity < 1 || entry.arity > max_host_arity' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q 'name an export the module does not export' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q 'a_declaration_above_the_arity_limit_is_refused_before_the_run_test' packages/gleam_cli/test/eyg/cli/ffi_test.gleam && grep -q 'the_grant_audit_lists_every_missing_export_test' packages/gleam_cli/test/eyg/cli/ffi_test.gleam && grep -q 'This decision does not decide item 6' docs/world/decisions/ADR-006-host-binding-audit.md"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/internal/contract.gleam, packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam, packages/gleam_cli/test/eyg/cli/ffi_test.gleam, packages/gleam_cli/test/fixtures/ffi/ladder.eygffi.json, notes/ffi-research-host-bindings.md, notes/ffi-presentation-host-ffi-dependency.md, notes/ffi-backlog.md, notes/ffi-plan.md, docs/world/entities/cli.ffi-declaration.md, docs/world/decisions/ADR-005-grant-precedence.md, guides/ffi_overview.md]
supersedes: null
superseded_by: null
---

# ADR-006: a host binding is audited before the program runs

## Context

`notes/ffi-backlog.md` item 15 and `notes/ffi-plan.md` milestone 15 ask one question: an IR module
can name a host function the machine running it does not have. What does the language promise, and
what does it say when the promise is not met?

The machinery for the answer already existed in one place. For every `--ffi` module the CLI reads
the declaration - from `--certificate`, from a sibling `<stem>.eygffi.json`, or from the module's own
`__eygFfi` export - and compares each declared `export` against the module's actual export list
before any of the program runs. Two things were wrong with it:

- it reported **the first** miss only (`[missing, ..]`), so a certificate with two bad names took two
  runs to fix;
- the declared `arity` was decoded with no bound
  (`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:238` at HEAD `418a1b1`), while
  `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234` builds a marshalling ladder with
  cases for 1, 2, 3, 4 and a fallback arm that silently applies one argument. A certificate declaring
  arity 5 was accepted by the checker and mis-executed by the machine.

The two are the same decision wearing different hats: **a declaration the host cannot honour is a
refusal at the point the grant is accepted, not a surprise at the point the function is called.**

## Decision

**1. Every host binding a run names is audited before the run starts.** For each `--ffi` module, the
CLI reads the declaration and the module's export list. If any declaration names an export the module
does not have, the grant is refused and nothing is executed. There is no first-call failure for a
declared binding.

**2. The failure names every missing binding, not the first one.** One message lists each offending
declaration, the export it expects, the file the declaration came from, and what the module actually
exports. A caller fixes the certificate in one pass.

**3. A declared arity must be one the runtime can build: 1 through 4.** The bound is checked where
the declaration is decoded (`max_host_arity`, `contract.gleam:68`, applied in `decode_entries` at
`:585-588`), so it holds for all three declaration sources. An arity-5 certificate never reaches the
interpreter. Zero and negative arities are refused by the same rule.

**4. What a consumer may assume about a published module.** A published CID is a term. Nothing beside
it records which host bindings the term needs. So the guarantee is scoped to the invocation, not to
the document: *a program runs only on a host whose grant supplies every name it uses, and the audit
that proves it covers the declarations the invocation names.* A module pulled from the hub finds out
one name at a time, at the first call site the checker reaches
(`packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam:87`), and a name that reaches the
machine without an implementation breaks with `UndefinedBuiltin`
(`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:125`). Recording the requirement next to
the CID is a separate decision (items 5 and 8), not a consequence of this one.

**5. This decision does not decide item 6.** Whether a host binding sits *inside* the contract or
*below the language* changes where the audit should live - in the grant, or in the CLI. The audit
decided here lives in the CLI. If item 6 is answered the other way, decision 1 moves package, not
policy: the same refusal, in the grant instead of the argument handling.

## The evidence

Five languages, each quoted from its own documentation or reproduced on this machine on 2026-12-07.
Full sources: `notes/ffi-research-host-bindings.md`.

| language | when it fails | all of it up front | what the message names |
| --- | --- | --- | --- |
| Erlang (OTP 29.1.3, `erl_nif`) | at the call, when the NIF never loaded | no - every NIF must have an Erlang fallback | the function, and a reason the author wrote |
| Node v24.22.1 | at the first unresolved import | no | the specifier, the importer, the require stack |
| Python 3.15.2 | at `import` or at `CDLL()` | no | the module or file, plus the OS reason |
| rustc 1.100.0 | at link time, before the program exists | yes | the symbol, and the flag that would supply it |
| WASM component model (Wasmtime `component::Linker`) | at instantiation, before the guest runs | yes | the import name and the type mismatch |

Only Rust and Wasmtime refuse before any code runs; only Erlang and Node write an error a human can
act on. This decision takes the check from Wasmtime - EYG's certificate is already the component
model's import list - and the wording from Node: name every miss, and name where the host looked.

Erlang's rule (every native binding needs a pure fallback) is **not** adopted. EYG's builtins are one
granted set, not per-module native code, so a per-binding fallback is a different mechanism. The
transferable part is the timing: refuse the grant, not the call.

## Reproduced, on HEAD `5329630`, 2026-12-07, repository root

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --certificate packages/gleam_cli/test/fixtures/ffi/arity_too_high.json run -c '!five(1, 2, 3, 4, 5)'
error: !five declares arity 5; a host function declares between 1 and 4 arguments
hint: the reference runtime builds a marshalling ladder for 1..4, so a declaration outside it is checked against one type and called with another; fix the declaration in packages/gleam_cli/test/fixtures/ffi/arity_too_high.json
exit 1
```

The same certificate before the bound existed reached the machine and mis-executed
(`notes/ffi-plan.md` milestone 14, and commit `864e68d`'s quoted transcript):

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --ffi five.mjs --certificate five.eygffi.json eval -c '!five(1, 2, 3, 4, 5)'
error: function expected got: [1, {}, {}, {}, {}]
```

Two declarations naming exports the module does not have, in one message:

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --certificate packages/gleam_cli/test/fixtures/ffi/missing_exports.json check -c '1'
error: --ffi packages/gleam_cli/test/fixtures/ffi/ladder.mjs: 2 declarations name an export the module does not export
hint: packages/gleam_cli/test/fixtures/ffi/ladder.mjs exports 4 names: four, one, three, two; the declaration is in packages/gleam_cli/test/fixtures/ffi/missing_exports.json
  !alpha expects export alpha
  !beta expects export beta
```

Exit 1; nothing ran.

Pinned by tests, not by the transcript above:
`packages/gleam_cli/test/eyg/cli/ffi_test.gleam:163` (arity 5 refused, message names the entry, the
arity and the limit), `:175` (arity 0 and -1 named together in one message), `:183` (arity 1, 2, 3 and
4 all run), `:199` (two missing exports listed together with what the module exports).

## What is still open

- **The ladder itself stays.** `ffi.gleam:211-234` still has the fallback arm. It is now unreachable
  rather than wrong: the decoder refuses what the runtime cannot build. Removing `Arity1..Arity4`
  altogether is backlog item 10 / milestone 14's second half, and it is blocked on milestone 6's
  callback rule being narrowed.
- **The audit covers declarations, not documents.** Extending it to the names a CID needs requires a
  record beside the CID (items 5 and 8) and a term walk whose depth problem is item 12.
- **`run`, `eval` and `compile` do not check.** The audit runs when the grant is built, which every
  command does, so an out-of-range arity or a missing export is refused by all of them. A name the
  contract does not grant is still only a static error in `check`, per ADR-005.
