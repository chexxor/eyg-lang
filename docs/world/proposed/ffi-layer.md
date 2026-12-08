---
id: ffi-layer
type: adr
owner: delegate
status: superseded
verified_at: 2026-12-08
verify: "test -f spec/builtins.json && grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && node -e 'const fs=require("fs");const d=JSON.parse(fs.readFileSync("spec/builtins.json","utf8")).builtins.map(b=>b.name).sort();const a=fs.readFileSync("packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam","utf8").match(/^    #\("[a-z_]+",/gm).map(m=>m.trim().slice(3,-2)).sort();if(JSON.stringify(a)!==JSON.stringify(d)){console.log("contract and checker differ");process.exit(1)}' && grep -q '"never" ->' packages/gleam_compiler/src/eyg/compiler/js.gleam && ! grep -q '"fixed" ->' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'readStdin' packages/loam/src/loam/system.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, spec/builtins.json, packages/gleam_compiler/test/eyg/compile/builtin_contract_test.gleam, packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam, packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/touch_grass/src/touch_grass/interface.gleam, packages/loam/src/loam/platform/computer.gleam, packages/loam/src/loam/system.gleam, spec/README.md, spec/evaluation/builtins_suite.json, notes/ffi-research.md, docs/world/proposed/capability-records.md, docs/world/proposed/release-attestation.md]
supersedes: null
superseded_by: ADR-002-ffi-two-axes
---

# ffi-layer

**Superseded by [ADR-002-ffi-two-axes](../decisions/ADR-002-ffi-two-axes.md).** The decision
below still holds - `spec/builtins.json` is the builtin contract and the tables are tested
against it - but the frame around it was wrong: options A-D were scored as if there were one
thing called "an FFI". There are two, capability and performance, and they want opposite
guarantees. Read the successor for the axis; read this page for the contract decision and the
evidence that `never` was really broken.

**Decided 2026-12-04, kept by the successor: option A is adopted.** The boundary is a contract in `spec/builtins.json`
and the tables that give `!name` its meaning are checked against it by tests. The rest of this
page records what the boundary was, what a redesign had to preserve, and the options that were
turned down.
## Why

`Builtin(identifier: String)` is a bare label in the IR
(`packages/gleam_ir/src/eyg/ir/tree.gleam:42`). Its meaning lives in three tables that are
not derived from one another: behaviour in the reference interpreter
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:393-433`), types in the
analysis (`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:604-608`),
and JavaScript source in the compiler
(`packages/gleam_compiler/src/eyg/compiler/js.gleam:215`). They disagreed: `never` was typed
and implemented but had no JS clause, so a compiled program emitted
`render_break("UndefinedBuiltin", "never")` where the interpreter raised `IncorrectTerm`. That
is the drift the decision below removes.

A program's CID pins its text but not the contract its names resolve against. That is the
breakage risk: an implementation can change underneath a program with no signal in the
document. The effect system already solves the equivalent problem for side effects - a
missing effect label fails *statically* at check time
(`packages/gleam_cli/src/eyg/cli/check.gleam:35`, `unify.gleam:203`) and a platform can be
narrowed with `interface.take`
(`packages/touch_grass/src/touch_grass/interface.gleam:21-29`). Builtins got a type check but
no narrowing, no version and no single place that says what is declared.

## What the survey says (see `notes/ffi-research.md` for sources)

Every language that crosses a boundary has the same three pieces, and EYG has only the first:

1. a declared type for the operation;
2. marshalling glue whose correctness the compiler cannot check (Gleam's `@external`,
   LuaJIT's FFI: "there's no way to detect misdeclarations of C functions");
3. a way to narrow, replace or version the implementation (WASI capabilities, Erlang NIF
   fallbacks, C symbol versioning, CPython's Limited API).

Verified FFI work - VeriFFI (POPL 2025), Melocoton - proves the boundary by generating a
specification from the high-level type and requiring the foreign implementation to satisfy
it. The mirror in `formal/lean/Theorems.lean` can only mirror what is in the IR; builtins
are a shallow embedding, so nothing in the proof corpus talks about them.

## Decision (2026-12-04)

**Adopt A: the builtin set is data in `spec/builtins.json`, and every table that means a
builtin is tested against it.** Two questions were blocking, and both are answered here.

**1. Where does the contract live? `spec/`, not `eyg_packages/`.**
`spec/README.md:1-3` says the spec exists so that alternative implementations can be checked;
the reference interpreter already runs `spec/evaluation/*_suite.json` as its conformance test
(`packages/gleam_interpreter/test/eyg/interpreter_test.gleam:173`) and the compiler runs the
same files and evaluates the JavaScript it emits
(`packages/gleam_compiler/test/eyg/compile/spec_test.gleam:152-175`). A contract a runtime
cannot read is not a contract: EYG packages are source that needs the parser, the CLI and the
hub to resolve, so a second runtime cannot consume them. JSON next to the suites can.

**2. How is an unknown builtin rejected? It already is - what was missing is the definition of
"declared".** Measured, not assumed:

```sh
eyg check -c '!not_a_real_builtin'   # error: missing variable '!not_a_real_builtin', exit 1
eyg run  -c '!not_a_real_builtin'    # error: builtin undefined: !not_a_real_builtin
```

`check` fails because inference writes `MissingBuiltin` into the node metadata
(`contextual.gleam:477-483`) and `check.gleam` collects every metadata error and exits non-zero
when the list is not empty. `run` never runs inference at all - `cli/run.gleam` goes straight to
`execute.block` - so the interpreter's dynamic `UndefinedBuiltin` break is the fallback for a
runtime with no checker, and `spec/evaluation/builtins_suite.json` pins it. Keeping both is the
decision: the checker is the static gate, the interpreter break is the fallback, and "declared"
now means "listed in `spec/builtins.json`". The parity tests fail if a table and the contract
disagree, which is the part that was not enforceable before.

One consequence of the decision is now visible: `never` was typed, implemented and missing from
the JavaScript backend, so a compiled program broke with `UndefinedBuiltin` where the
interpreter broke with `IncorrectTerm`. The backend has a clause for it
(`packages/gleam_compiler/src/eyg/compiler/js.gleam:271`) and two tests pin both sides.

## Options

- **A - generate the tables from one contract in `spec/`.** No IR change, no new effect. The
  contract states name, type, arity and totality; the interpreter table, the analysis types
  and the compiler shims are derived from it, and `spec/evaluation/builtins_suite.json`
  already is the cross-runtime conformance test.
- **B - move non-core operations to effects.** Matches `spec/README.md:96-110` ("Builtins
  must behave the same way for all implementations", "Functionality like inspecting terms
  should be implemented as effects"). Costs: purity, and one label per `handle`.
- **C - a new `Foreign` IR node.** Most expressive; touches every runtime, `spec/ir_suite.json`
  and the hashing rules. See `docs/world/decisions/adding-an-ir-node`-style cost in the map.
- **D - class dictionaries as the boundary.** Pluggable by construction, but needs the row
  arithmetic that [record-merge](record-merge.md) and [capability-records](capability-records.md)
  both identify as unsolved.

## Recommendation

A now (done), B for growth. A is the only option that makes "what is the type of `!int_add`,
and which implementation is it guaranteed to match" answerable by a command. Revisit C only if
the contract cannot express what runtimes need. D waits for the typing work. The milestones are
in `notes/ffi-plan.md`.

## Open questions

- **Answered.** Can an effect `Interface` carry a pure entry? It can - purity is a property of who
  handles the label, not of the interface. See
  [ADR-002](../decisions/ADR-002-ffi-two-axes.md), "The open purity question, answered".
- **Still open.** Is an implementation's identity a name plus version, or the CID of the contract
  plus a hub attestation (see [release-attestation](release-attestation.md))?
- **Still open.** Do the runtime's own Gleam externals
  (`packages/loam/src/loam/system.gleam:416`) fall inside the contract, or below the language?
  Tracked as `notes/ffi-backlog.md` item 6.

## Verification performed

Run 2026-12-04 from the repository root:

```sh
grep -c 'dict.insert(' packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam
grep -c '" ->' packages/gleam_compiler/src/eyg/compiler/js.gleam
grep -n '"never"' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam
grep -n '"never" ->' packages/gleam_compiler/src/eyg/compiler/js.gleam
```

The first two count the tables; the third finds `never` typed at
`contextual.gleam:618`; the fourth returns nothing, so the compiler has no clause for it.
