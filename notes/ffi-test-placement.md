---
name: ffi-test-placement
description: where the FFI grant is tested, why entry.eyg's count changed, and the runtime probe that must not be repeated
date: 2026-12-07
---

# Where the grant is tested

The grant is data in `spec/builtins.json`, and the code that reads it is Gleam. So the
tests that prove the contract are Gleam tests, not EYG tests:

- `packages/gleam_cli/src/eyg/cli/internal/contract_test.gleam` - the CLI parses the
  contract file and the runtime table it builds from it matches it.
- `packages/gleam_analysis` - the checker infers against the granted set, and the
  declared `kind`/`callbacks` fields agree with the analysis table.
- `packages/gleam_interpreter` - the reference runtime's builtin table equals the
  declared set (`builtin.language()`), and the reentrant names behave as declared.
- `packages/gleam_compiler` - the emitted JavaScript keeps the same set.
- `spec/evaluation/ffi_suite.json` - fixtures run through *both* the reference
  interpreter and the emitted JS, so the parity claim has a named bound: the two
  runtimes agree on these fixtures, which is `checked`, not `proved`.

`eyg script entry.eyg` cannot see any of that. Its count comes from the suites in
`eyg_packages/`, and the `eyg` package's own suite was commented out because it did
not run: `eyg_packages/eyg/ast.eyg` and `client.eyg` imported `../json/index.eyg.json`,
a file that does not exist (the json package's module is `index.eyg`). Fixing the path
makes the suite run and adds 56 tests.

The six tests in `eyg_packages/eyg/test/ffi_test.eyg` are the part of the grant an EYG
package can genuinely assert: a granted host function is encoded as the builtin node,
applied like any other function, and the handler around it is the ordinary handle node.
That is the boundary constraint - the grant adds names, not IR nodes - stated as a
round trip through the IR library.

Count after this change: **149 passed, 0 failed**.

# A probe that must not be repeated

Writing a source-level reentrancy test in the EYG suite does not work with the
published binary, and it is not a small failure. This program

```eyg
handle Log((line, resume) -> {
  resume(!string_length(line))
},
  (_) -> {
    !list_fold(["a", "bb"], 0, (acc, item) -> {
      let _ = perform Log(item)
      !int_add(acc, !string_length(item))
    })
  })
```

makes the runtime build a value the CLI's printer cannot inspect: Bun's `inspect`
recurses through the nested continuation lists and dies with
`RangeError: Out of memory`, after the process has grown to tens of gigabytes. Reproduce
with a cap so it cannot take the machine:

```
ulimit -v 2000000
timeout 30 eyg run -c '<the program above>'
```

Two things follow. First, reentrancy at the source level is a property of the runtime
that the Gleam fixtures pin, not something the EYG package suite can assert yet. Second,
if a future change makes a script's result a continuation-shaped value, the CLI prints
it and prints it badly - that is a real bug in the value printer, worth filing rather
than working around.
