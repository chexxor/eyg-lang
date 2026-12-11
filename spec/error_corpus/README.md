# The error corpus

Thirty-two real failing EYG programs and the message each one actually produces. The corpus
started as a research artefact - every entry was captured verbatim, classified, and held to
until the message was honest. Every entry is **clear** today; the table below records what each
one was when it was captured. The maintainer's map of the whole effort is
[docs/error-reporting.md](../../docs/error-reporting.md); the end-user face of the messages is
[guides/reading_error_messages.md](../../guides/reading_error_messages.md).

The inputs are no longer files. Each entry's program lives **inline in the test that pins it**
and is echoed verbatim into that test's birdie pin between `<<<` and `>>>` markers, so a pin is
self-contained for review and editing an input fails the pin. That convention replaces the
fixture directory and the co-location convention it briefly had: a new entry adds one pin file
instead of a fixture plus a pin, which is the point - the corpus grows, and the file count per
entry should not.

## What pins what

| id | command | exit | label at capture | pinned by |
| --- | --- | --- | --- | --- |
| A1 | `eval` | 1 | clear | snapshot (CLI) |
| A2 | `eval` | 1 | clear | snapshot (CLI) |
| A3 | `eval` | 1 | unlocatable | snapshot (CLI) |
| A4 | `eval` | 1 | unlocatable | snapshot (CLI) |
| A5 | `eval` | 1 | clear | snapshot (CLI) |
| A6 | `eval` | 1 | clear | snapshot (CLI) |
| A7 | `eval` | 1 | misleading | snapshot (CLI) |
| A8 | `eval` | 1 | misleading | snapshot (CLI) |
| A9 | `eval` | 1 | misleading | snapshot (CLI) |
| A10 | `eval` | 1 | misleading | snapshot (CLI) |
| A11 | `eval` | 1 | clear | snapshot (CLI) |
| B1 | `check` | 1 | clear | snapshot (CLI) |
| B2 | `check` | 1 | clear | snapshot (CLI) |
| B3 | `check` | 1 | clear, whole-call span | snapshot (CLI) |
| B4 | `check` | 1 | clear | snapshot (CLI) |
| B5 | `check` | 1 | clear, batched | snapshot (CLI) |
| B6 | `check` | 1 | clear | snapshot (CLI) |
| C1 | `run` | 1 | clear | snapshot (loam, CLI) |
| C2 | `run` | 1 | clear | snapshot (loam, CLI) |
| C3 | `run` | 1 | clear | snapshot (loam, CLI) |
| C4 | `run` | 1 | clear | snapshot (loam, CLI) |
| C5 | `run` | 1 | clear | snapshot (loam, CLI) |
| C6 | `run` | 1 | clear | snapshot (CLI) |
| C7a | `run` | 1 | clear, was **silent** | snapshot (loam, CLI) |
| C7b | `run` | 1 | clear, was **silent** | `reproduce.mjs` |
| D1 | `run` | 1 | unlocatable | snapshot (CLI) |
| D2 | `run` | 1 | unlocatable + dump | snapshot (CLI) |
| D3 | `run` | 1 | misleading + unlocatable | snapshot (CLI) |
| D4 | `check` | 1 | unlocatable | snapshot (CLI) |
| D5 | `run` | 1 | clear | `reproduce.mjs` |
| E1 | `compile` | 1 | clear, was a **crash** | snapshot (CLI) |
| E2 | `compile` | 1 | clear | snapshot (CLI) |
| E3 | `compile` then `bun` the output | 0 | clear, was **silent** | `reproduce.mjs` |
| G1 | `eval` | 1 | geometry guard | snapshot (loam, CLI) |
| G2 | `eval` | 1 | geometry guard | snapshot (loam, CLI) |
| G3 | `eval` | 1 | geometry guard | snapshot (loam, CLI) |
| G4 | `eval` | 1 | one message, names its bracket | snapshot (CLI) |

Thirty-two corpus entries, 33 commands: `D4` is `check` run on the `D1` input, the same failing
block seen by a second command. `G1`-`G4` are extra reproductions kept as regression guards:
`G1`-`G3` are the multibyte geometry cases - the frame line and the excerpt line used to disagree
because byte offsets and character counts were mixed, and the loam layer now asserts they agree -
and `G4` is two unclosed brackets producing one message that names the bracket it does name.

Multi-file programs (`A11`, `C6`) inline each file under its label; the sandbox sees them under
`/corpus/<label>` so a relative `import "./lib.eyg"` resolves the way it does on disk, and the
imported helper is pinned through the file that imports it. IR inputs (`D1`-`D3`) inline the
`.eyg.json` document the same way.

## The two layers

- `packages/loam/test/error_corpus_test.gleam` - the runtime failure rendered by
  `execute.render_error`. Where the frame line, the excerpt line and the caret column are
  computed. Pins C1-C5, C7a and G1-G3 at the renderer level.
- `packages/gleam_cli/test/eyg/cli/error_corpus_test.gleam` - the whole command, driven
  through the loam sandbox: the text, the stream each line landed on, and the exit status.
  Pins every entry except the three below, parse errors included: the corpus once had a
  parser-level layer, but it was folded into this one, so a single entry drives the real
  command end to end.

Each entry in either layer is a birdie snapshot in that package's `test/birdie_snapshots/`.
The pin carries the input and the output together, so the pin is the drift guard: change an
input in the test and the pin fails, change the tool's message and the pin fails.

## Division of labour with `reproduce.mjs`

`spec/error_corpus/reproduce.mjs` is not a second driver of the corpus - it pins exactly the
three entries a snapshot test structurally cannot hold, and its header states the rule:

- `E3`: the defect is in the JavaScript the compiler emits - the suite does not run emitted
  programs, so the script writes the inline program to its scratch directory, compiles it,
  greps the emitted effects table and runs the result with `bun`;
- `C7b` and `D5`: a named package reference reaches the configured hub - a unit test must not
  depend on the network, so the script drives the real CLI instead.

The split moves in one direction: `E1` and `E2` left the script on 2026-12-08 when the compiler
started reporting instead of crashing, and became snapshots like everything else. An entry
leaves `reproduce.mjs` as soon as it becomes snapshotable.

## Adding a new entry

A new entry is a **self-contained snapshot entry**, and all of its pieces land in one commit:

1. the input inline in the CLI suite's entry list (and in the loam suite when the defect is a
   runtime rendering one) - a plain string for a single program, one labelled pair per file for
   a multi-file program, the IR document verbatim for a `.eyg.json` input;
2. the entry wired by id in the suite;
3. its birdie pin, accepted from the real output - the pin echoes the input, so pieces 1 and 3
   cannot land apart.

The one exception: an entry that is structurally unsnapshotable may live in `reproduce.mjs`,
with its input inline there, and its case comment must cite which of the two reasons above
applies. There is no other placement, and no expected-output file beside a pin - the pin is
the expectation, and it says what the tool says today.

## Re-baselining deliberately

When a fix legitimately changes a recorded message, change the code, then let the snapshot
fail and accept the new one:

```sh
cd packages/loam && gleam test --target javascript --runtime bun
cd packages/loam && gleam run --target javascript --runtime bun -m birdie accept
```

A pin records what the tool says today, and the table above says what was wrong with it when it
was captured. A snapshot going green again after a fix is only meaningful together with that
history - "unlocatable" becoming "clear" is the point, and `reproduce.mjs` fails on purpose when
a pinned defect stops reproducing.