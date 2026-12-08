---
id: cli.ffi-declaration
type: entity
owner: delegate
status: current
verified_at: 2026-12-08
verify: "test -f packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q '__eygFfi' packages/gleam_interpreter/src/eyg/interpreter/ffi_ffi.mjs && grep -q 'eygForeign' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'pub const max_host_arity = 4' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q 'missing_export_error' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && test -f spec/evaluation/ffi_suite.json && (cd packages/gleam_cli && gleam test --target javascript 2>&1 | tail -1 | grep -q 'no failures')"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/internal/contract.gleam, packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_cli/test/eyg/cli/ffi_test.gleam, packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam, packages/gleam_interpreter/src/eyg/interpreter/ffi_ffi.mjs, packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/gleam_cli/test/eyg/cli/ffi_test.gleam, spec/evaluation/ffi_suite.json, examples/ffi_composition/word_stats.mjs, notes/ffi-certificate-location.md]
supersedes: null
superseded_by: null
---

# cli.ffi-declaration

A foreign function is callable because the host wrote it down. `--ffi <module.mjs>` names a module
the CLI is willing to run; the module (or a certificate beside it) names the function, the export,
the arity, the kind and the type. Nothing is inferred from the program that calls it.

Three surfaces read the same declaration, and that is the whole mechanism:

- `packages/gleam_cli/src/eyg/cli/internal/contract.gleam` builds the grant the checker infers
  against, rejects a clash with a builtin, and audits every declared export against the module's
  real export list before the grant is accepted - all the misses in one message, naming the file the
  declaration came from and what the module does export (`missing_export_error`, `:515-562`);
  `max_host_arity` (`:68`) bounds a declared `arity` to 1..4, checked in `decode_entries` (`:585-588`),
  which is where every declaration source meets (ADR-006);
- `packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam` registers the module so the name is
  callable in the reference runtime;
- `packages/gleam_compiler/src/eyg/compiler/js.gleam` rewrites `Builtin(name)` to `Variable(name)`
  and emits the wrapper that calls the host.

Resolution order per `--ffi` module: `--certificate <file>`, then sibling `<stem>.eygffi.json`, then
the module's own `__eygFfi` export. A certificate with a `"module"` field needs no `--ffi`. All three
paths go through the same decoder, so the arity bound and the export audit hold whichever one a
declaration arrives from.

Values cross in the grammar `spec/evaluation/` uses. A tagged union has to be written by hand,
because JavaScript has none.

## Not this

Not the effect surface - that is `cli.effect-surface`, and `--ffi` grants primitives, not effects.
Not the performance axis either: a host body that *replaces* an existing definition is ADR-004, and
this page is only about names the program could not have used before. Not a proof of parity:
`spec/evaluation/ffi_suite.json` pins three cases in both runtimes, which is `checked` and bounded to
those cases.
