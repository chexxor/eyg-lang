# Where the time goes when you run EYG

Measured 2026-12-03 on this host (Node 24, the prebuilt `eyg` CLI). Every number is the median
of 3-5 runs produced by a script in this directory; run the scripts to reproduce them.

## The fixed cost of a run

| measurement | median | script |
| --- | --- | --- |
| `eyg eval -c '1'` | 64-88 ms | `one.sh` |
| `eyg parse -c '1'` | 72-84 ms | `one.sh` |
| `eyg eval -c 'let a = @standard.integer in 1'` (reference bound, never used) | 69-82 ms | `baseline.sh` |
| `eyg eval -c '@standard.integer.add(1, 2)'` (reference applied) | 1081-1141 ms | `baseline.sh` |

**References are resolved lazily.** Binding a package reference costs nothing; the first time it
is applied the CLI fetches the module. The cache is per process — `run.gleam:20` builds the state
with `cache.empty()`, and `Cache` in `packages/gleam_hub/src/eyg/hub/cache.gleam:161-166` is a set
of in-memory dicts. Nothing is written between runs, so every invocation pays the fetch again.

## Parsing and inference are not the problem

`./scaling_infer.sh` runs a pure chain of `let` bindings with no references at all:

| nodes | parse | parse+infer | run |
| --- | --- | --- | --- |
| 10 | 69 ms | 68 ms | 68 ms |
| 100 | 77 ms | 77 ms | 77 ms |
| 400 | 103 ms | 105 ms | 102 ms |

Inference of a 400-node program costs about 2 ms. So the ~1 s overhead in a real program is
reference resolution plus type-checking each dependency module, not the language.

## A real program: `~/Git/AOC_2026_EYG/day01/solve.eyg`

`./split.sh` (88 source lines, 7 distinct references, one local `import`, 1990-line input):

```
parse         99 ms
parse+infer  1930 ms
run          1604 ms
```

Both `check` and `run` type-check (a type error is reported by `eyg run` too). The difference
between them is the dependency walk, not the evaluation.

## Evaluation grows faster than the input

`./scaling.sh` runs the same program against a truncated input:

```
   1 input lines:   2495 ms
   5 input lines:   2490 ms
  20 input lines:   2524 ms
  50 input lines:   2596 ms
 100 input lines:   2888 ms
 250 input lines:   4509 ms
 500 input lines:   8943 ms
```

The real 1990-line input takes 48-52 s. Reading the curve: ~2.5 s fixed (startup + fetch +
type-checking the dependencies), then evaluation grows superlinearly with input volume. Between
100 and 500 lines the time goes from 2.9 s to 8.9 s — 5× the data for 3× the lines is not a
linear increase.

## The hot spots, named

1. **Reference resolution** — ~1.05 s for the first applied reference to a hub package, paid
   every invocation because the cache is in-process only.
2. **Dependency type-checking** — each referenced module is inferred (`check.gleam:125`
   `infer.Lookup(reference:, resume:)`, `:153` re-checks each dependency).
3. **Interpreter data structures** — the superlinear part. The interpreter represents values as
   Gleam data and records/environments as cons chains
   (`packages/gleam_interpreter/src/eyg/interpreter/state.gleam`, `value.gleam`), so field lookup
   and list building are proportional to chain length.

What this means for the backend question: a compiling backend would attack (3), not (1). And (1)
is fixable without a backend at all — a persistent reference cache is a few dozen lines in
`gleam_hub`.
