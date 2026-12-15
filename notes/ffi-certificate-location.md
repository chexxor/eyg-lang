---
name: ffi-certificate-location
description: Why the CLI reads certificates from the host filesystem instead of through the program's effect surface, and what that costs.
date: 2026-12-06
---

# Where a host declaration lives, and why the CLI reads it from disk

A granted foreign function needs a declaration: name, export, arity, type, kind, callbacks. The
question nobody answered in ADR-003 is where that declaration is *stored*.

Three places are possible, and the CLI accepts all three, in this order, for each `--ffi` module:

1. a file named by `--certificate <path>`;
2. a sibling file `<stem>.eygffi.json` next to the module;
3. the module's own `__eygFfi` export.

A certificate that carries a `"module"` field needs no `--ffi` flag. That is the whole point of
allowing (1) and (2): a module you did not write can be granted without editing it.

**The trade-off.** A declaration written beside the code can disagree with the code. So the CLI
loads the module and reads its export list before granting the name; a certificate naming an export
the module does not have is a declaration error at startup, not a `require` failure on the first
call. The cost is that the host is loaded twice - once to read the declaration, once to call it -
which is why `ffi_ffi.mjs` caches the loaded module.

**Why the read is host-side, not through `ReadFile`.** It would be more EYG-ish to read the
certificate as an effect: the program performs `ReadFile`, the checker types it, everything is one
surface. Rejected, for two reasons.

- A program that could read the file it is checked against could rewrite the rules. The grant is
  the outer bound (ADR-005); reading it through the program's own effect surface puts the bound
  inside the thing it bounds.
- Tests then need a sandbox filesystem containing the fixture. Reading with `simplifile` lets a test
  point at `test/fixtures/ffi/host.mjs` on the real disk, which is what makes
  `packages/gleam_cli/test/eyg/cli/ffi_test.gleam` able to assert on declaration errors at all.

The boundary is that the certificate is never read by the program; it is read by the host that runs
the program.

## The one adapter that cannot be avoided

Plain JavaScript has no tagged union. A host function whose declared return type is a union has to
write the grammar form by hand: `{tagged: {label: "Just", value: "the"}}`. Both sides normalise it,
including the inner value, which is ordinary JS - a host that writes the grammar by hand still writes
a raw string inside it. See `toGrammar` in
`packages/gleam_interpreter/src/eyg/interpreter/ffi_ffi.mjs` and `plainToEyg` in
`packages/gleam_compiler/src/eyg/compiler/js.gleam`. They must agree; `spec/evaluation/ffi_suite.json`
is what makes them agree.
