---
name: ffi-benchmark-baseline
description: Backlog item 1: the first repeatable measurement of the reference interpreter against the emitted JavaScript - the harness, the numbers, and exactly what those numbers do and do not bound.
date: 2026-12-07
---

# The measurement that milestone 11 needs

`notes/ffi-plan.md` milestone 11 says a fast body has to earn its guard, and earning it is a
measurement. There was no measurement. This note is the first one, and the harness that
produces it is in the repository so the number can be re-run rather than trusted.

## The command

From the repository root, after `gleam build` in `packages/gleam_cli`:

```
node packages/gleam_cli/bin/bench.mjs --reps 11 --n 2000
```

The harness is `packages/gleam_cli/bin/bench.mjs`. `packages/gleam_cli/bin/eyg-dev.mjs` is the
CLI entry point it uses - the Gleam dev build run by node, so the measurement runs against the
source at HEAD instead of against a stale `dist/eyg`. Point it at a built binary with
`EYG_BIN=./packages/gleam_cli/dist/eyg`.

For each builtin the harness runs the *same* IR twice:

| side | command | what runs |
| --- | --- | --- |
| reference | `eyg eval -c '<program>'` | the Gleam reference interpreter |
| backend | `eyg compile -c '<program>'`, then `node` on the emitted file | the JavaScript the compiler emits |

Each program calls the builtin N times inside a fold. The median over `--reps` runs is reported,
with each side's own startup subtracted (measured by running the same command on a bare
integer). The programs actually run are written to
`packages/gleam_cli/build/bench/sources.txt` so a row can be audited.

## The numbers

Run on 2026-12-07, AMD Ryzen 7 5800X3D, 16 logical cores, node v24.22.1, dev build of the CLI
at HEAD `588591a`:

```
builtins measured 5  calls per run 2000  reps 11
baseline: `eval -c '1'` 200.2 ms, node of a bare integer 26.3 ms

  builtin          reference ms   backend ms   delta ms   us per call   same result
  --------------------------------------------------------------------------
  int_add                48.4         6.1      42.3        21.15      yes
  int_multiply           45.7         6.4      39.3        19.67      yes
  list_fold              12.0         0.0      12.0        48.07      yes
  string_append          45.4         6.3      39.1        19.53      yes
  binary_concat          57.4        10.4      46.9        23.46      yes

result mismatches between the two runtimes: 0
```

A second run minutes later gave 42.9, 44.1, 19.1, 39.9, 46.8 ms of delta on the same rows; the
`list_fold` row is the noisiest because it is the smallest. So read the deltas as "within a
few ms of 40 ms for a 2000-call fold", not as exact.

## What the number is

It is whole-process wall time minus that process's startup. On the reference side that
includes parsing, elaborating, the IR rewrite and the interpretation of the fold. On the
backend side it is only running the emitted JavaScript - compiling was a separate, untimed
call. So the delta is **the cost of evaluating the term in the reference machine rather than
in the host**, for these five programs. It is not a measurement of one builtin call, and it
does not isolate the guard from the arithmetic.

The bound, stated plainly: one machine, one day, five programs, N = 2000 calls, median of 11
reps, ulimit 3 GB and a 120 s timeout per subprocess. The Erlang target, the hub path, `--ffi`
grant overhead and cold caches are not covered. The "same result" column compares the printed
value of one program per builtin after normalising the two printers; it is a parity check on
five programs, not equivalence.

Nothing here reaches a proof. It is the number milestone 11 asks for, with its bound attached.

## Why those builtins and not the ones the goal named

The plan and the backlog name `!string_concat` and `!binary_slice`. Neither is declared:
`spec/builtins.json` declares 29 names and `string_concat` and `binary_slice` are not among
them. The nearest declared names are `!string_append` and `!binary_concat`, and those are what
the harness measures. The error is in the note, not in the code.

## Two things the harness found on the way

1. **A literal list of 300 integers is a term the dev build cannot rewrite.** `!list_fold`
   over a literal list dies at 300 elements with `RangeError: Maximum call stack size exceeded`
   in `packages/gleam_ir/build/.../eyg/ir/tree.mjs`'s `rewrite` (`recur` at line 733 of the
   generated JS). The bun-compiled `dist/eyg` handles a 2000-element literal on the same
   machine. So the depth limit is node's stack in the dev build, not a rule of the language,
   and it is why every row but `list_fold` folds over a binary built from one string literal:
   the data is then one IR node however long it is. This is the same class of failure as the
   unbounded memory the printer produced in the previous goal - term depth is not bounded
   anywhere, and nothing in the checker says how deep a term may be. Worth a trap entry.

2. **The emitted JavaScript already guards integer arithmetic.** `eyg compile -c
   '!int_multiply(4503599627370496, 2)'` emits
   `if (!Number.isSafeInteger(result)) throw {eygBreak: {Unrepresentable: {builtin: "int_multiply", args: [x, y]}}};`,
   and running it gives `break Unrepresentable {args: [...], builtin: int_multiply}` while the
   reference side gives `error: integer out of range in !int_multiply`. `notes/ffi-plan.md`
   milestone 8 says the emitted JavaScript does not guard. It does. What is missing is not the
   guard but the *discharge*: the guard is emitted unconditionally, so the checker never
   proves a call site is inside the range. That is the real content of backlog item 4.
