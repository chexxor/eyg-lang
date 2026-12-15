# The benchmark fixture

`solve.eyg`, `sort.eyg` and `input.txt` are a copy of a real program, vendored so the
measurements in [`RESULTS.md`](../RESULTS.md) can be reproduced from the repository alone.

Provenance: copied on 2026-12-03 from `~/Git/AOC_2026_EYG/day01/` (an Advent of Code 2026
solution: 88 source lines, 1990 input lines, 7 distinct hub references, one local import).
Two edits were made so it runs from this directory: the local import path became `./sort.eyg`
and the input path became `/input.txt` relative to the working directory. Nothing else
changed.

Run it:

```sh
cd spike/perf/fixtures && eyg run solve.eyg
```

Expected output:

```
bottom three values: : 276, 768, 741
top three values: : 892, 793, 975
```

`../scaling.sh` truncates `input.txt` to measure how evaluation time grows with input volume.
