# editors/perf — trunk T3 perf harness

Baseline measurements of the five phases every structured editor shares, over
the benchmark corpus in `editors/corpus/`. This harness is the effort's
cost-measuring script (AGENTS.md: no repo-wide cost script exists yet); all
numbers it prints are wall time, `@measured` the date in its header.

## Usage

```
cd editors/perf
gleam run                    # all 30 programs
gleam run -- small           # one size class
gleam run -- medium lists    # class + exact feature from the manifest
gleam run -- large lets      # selection is forwarded to the child processes
```

A run takes ~1-2 minutes: each measured pass runs in a fresh node process.

## Phases

| column | what is timed | entry point |
|---|---|---|
| parse | `.eyg` text -> IR | `parser.all_from_string` |
| editable | IR -> morph `Editable` | `editable.from_annotated` + `open_all` |
| check | IR type inference | `editable.to_annotated` + `infer.pure()/check` (reference lookups fail closed, as in `packages/morph/test/morph/property_test.gleam`) |
| walk | navigation step cost | `walk_steps` (200) x `navigation.next` from `navigation.first`; column is ms **per step** |
| render | IR -> morph/lustre elements | `morph/lustre.top` with no errors |

The check phase measures inference completion, not its verdict: programs with
known type errors (e.g. `09_hole`, `10_extern`) still exercise the full pass.

## Protocol

- `passes` (3) measured passes, **each in a fresh node process**
  (`EYG_PERF_CHILD=1` children print machine-readable `RESULT` lines; the
  parent renders the report). Process isolation is deliberate: heap growth and
  JIT state must not carry between passes, because inter-pass repeatability is
  the learn-or-kill question.
- Within a pass: one discarded warmup pass over the whole suite (V8 compiles
  parser/inference/navigation/render during it), then per phase: a warmup op,
  a probe op batch that sizes windows to ~5 ms (`target_window_ms`), then the
  median of `windows_for` (9 small, 7 others) windows. Per-op time = window /
  batch.
- Repeatability verdict: per-program totals and per-phase spreads across the
  passes, threshold ~10% (`repeatability_threshold`). Phases whose fastest
  observed time is below `noise_floor_ms` (0.05 ms) are reported but excluded
  from the verdict: they are under the harness's timer/GC noise floor, and a
  spread measured there is not a measurement.
- Panics in any phase are caught (FFI `attempt`) and recorded as findings; one
  bad program cannot take the run down.

## Known limitations (measured 2026-12-15, host under load)

1. **Morph walk closure is O(n^2) and grows superlinearly.** The screen-order
   walk (navigation.next until a projection is revisited — the property-test
   walk) does not close within 500 steps on `large/04_big_list`, and step cost
   grows from ~10 ms to ~40 ms as the seen-list fills. The harness therefore
   measures raw step cost, not closure. Closure/coverage itself is proven by
   the T2 property tests. Any editor that needs a full visible-list walk must
   not use the seen-list dedup on large documents — that is a morph extension
   item, flagged to the operator.
2. **Sub-0.05 ms phases are below the noise floor** on this host: their
   spreads are meaningless at this protocol. The editors' sub-ms budgets
   (keystroke latency on small programs) need a different measurement
   technique, not this harness.
3. **Allocation-heavy phases on a loaded host vary 10-70% between passes**
   (e.g. `01_chain` parse 13-25 ms). The report prints host load (1m) in its
   header; rerun on a quiet host for tighter numbers. CPU pinning
   (`taskset -c N`) does not remove the variance — it is V8 GC/JIT behaviour
   under repeated ~3000-node tree allocation, not core contention alone.
4. The walk column's per-step numbers are ~microseconds; three decimals show
   them as `0.000ms`. Read them as "under the floor", not as zero.

## Learn-or-kill outcome (trunk.md T3)

Recorded in `docs/plan/structured-editors/trunk.md` Review: measurements are
repeatable at suite level and for phases >= noise floor on a quiet host
(mostly <= ~10%); on the loaded host of 2026-12-15 the verdict is NOT
REPEATABLE for allocation-heavy phases, and the reasons above are recorded
before any editor optimises against these numbers.