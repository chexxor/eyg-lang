# The error corpus

Thirty-two real failing EYG programs, the message each one actually produces, and the
label the research goal gave each one. The narrative and the classification live in
[notes/error-message-corpus.md](../../notes/error-message-corpus.md); this directory holds
the *inputs* and the checks that hold the tool to what was recorded.

Every program is a file here. Reproduce any entry from the repository root:

```sh
eyg eval  spec/error_corpus/fixtures/A3.eyg
eyg check spec/error_corpus/fixtures/B1.eyg
eyg run   spec/error_corpus/fixtures/C4.eyg
eyg run   spec/error_corpus/fixtures/D1.bad_effect.eyg.json
```

`fixtures/` holds the inputs. A file named `lib.eyg` is an imported helper: it is pinned
through the file that imports it (`A11/main.eyg`, `C6/caller.eyg`), not on its own.

## What pins what

| id | command | exit | label | pinned by |
| --- | --- | --- | --- | --- |
| A1 | `eval fixtures/A1.eyg` | 1 | clear | snapshot (CLI) |
| A2 | `eval fixtures/A2.eyg` | 1 | clear | snapshot (CLI) |
| A3 | `eval fixtures/A3.eyg` | 1 | unlocatable | snapshot (CLI) |
| A4 | `eval fixtures/A4.eyg` | 1 | unlocatable | snapshot (CLI) |
| A5 | `eval fixtures/A5.eyg` | 1 | clear | snapshot (CLI) |
| A6 | `eval fixtures/A6.eyg` | 1 | clear | snapshot (CLI) |
| A7 | `eval fixtures/A7.eyg` | 1 | clear | snapshot (CLI) |
| A8 | `eval fixtures/A8.eyg` | 1 | clear | snapshot (CLI) |
| A9 | `eval fixtures/A9.eyg` | 1 | clear | snapshot (CLI) |
| A10 | `eval fixtures/A10.eyg` | 1 | clear | snapshot (CLI) |
| A11 | `eval fixtures/A11/main.eyg` | 1 | clear | snapshot (CLI) |
| B1 | `check fixtures/B1.eyg` | 1 | clear | snapshot (CLI) |
| B2 | `check fixtures/B2.eyg` | 1 | clear | snapshot (CLI) |
| B3 | `check fixtures/B3.eyg` | 1 | clear, whole-call span | snapshot (CLI) |
| B4 | `check fixtures/B4.eyg` | 1 | clear | snapshot (CLI) |
| B5 | `check fixtures/B5.eyg` | 1 | clear, batched | snapshot (CLI) |
| B6 | `check fixtures/B6.eyg` | 1 | clear | snapshot (CLI) |
| C1 | `run fixtures/C1.eyg` | 1 | clear | snapshot (loam, CLI) |
| C2 | `run fixtures/C2.eyg` | 1 | clear | snapshot (loam, CLI) |
| C3 | `run fixtures/C3.eyg` | 1 | clear | snapshot (loam, CLI) |
| C4 | `run fixtures/C4.eyg` | 1 | clear | snapshot (loam, CLI) |
| C5 | `run fixtures/C5.eyg` | 1 | clear | snapshot (loam, CLI) |
| C6 | `run fixtures/C6/caller.eyg` | 1 | clear | snapshot (CLI) |
| C7a | `run fixtures/C7a.eyg` | 1 | clear, was **silent** | snapshot (loam, CLI) |
| C7b | `run fixtures/C7b.eyg` | 1 | clear, was **silent** | `reproduce.sh` |
| D1 | `run fixtures/D1.bad_effect.eyg.json` | 1 | unlocatable | snapshot (CLI) |
| D2 | `run fixtures/D2.bad_builtin_arg.eyg.json` | 1 | unlocatable + dump | snapshot (CLI) |
| D3 | `run fixtures/D3.missing_import.eyg.json` | 1 | misleading + unlocatable | snapshot (CLI) |
| D4 | `check fixtures/D1.bad_effect.eyg.json` | 1 | unlocatable | snapshot (CLI) |
| D5 | `run fixtures/D5.eyg` | 1 | clear | `reproduce.sh` |
| E1 | `compile fixtures/E1.eyg` | 1 | clear | snapshot (CLI) |
| E2 | `compile fixtures/E2.eyg` | 1 | clear | snapshot (CLI) |
| E3 | `compile fixtures/E3.eyg` then `bun` the output | 0 | clear, was **silent** | `reproduce.sh` |
| G1 | `eval fixtures/G1.multiline_multibyte.eyg` | 1 | bn6 geometry | snapshot (loam, CLI) |
| G2 | `eval fixtures/G2.four_byte_multibyte.eyg` | 1 | bn6 geometry | snapshot (loam, CLI) |
| G3 | `eval fixtures/G3.heavy_multibyte.eyg` | 1 | bn6 geometry | snapshot (loam, CLI) |
| G4 | `eval fixtures/G4.two_unclosed_brackets.eyg` | 1 | bn7, bn10 | snapshot (CLI) |

Thirty-two corpus entries, 33 commands: `D4` is `check` run on the `D1` input, the same failing
block seen by a second command. `G1`-`G4` are the extra reproductions recorded in
[notes/error-message-bottlenecks.md](../../notes/error-message-bottlenecks.md): `G1`-`G3` are the
geometry ones - the frame line (4, 3, 6) and the excerpt line (3, 2, 5) disagree because byte offsets
and character counts are mixed - and `G4` is two unclosed brackets producing one message that names
neither. 38 files: `A11/lib.eyg` and `C6/lib.eyg` are imported helpers, the rest are entries.

## The two layers

- `packages/loam/test/error_corpus_test.gleam` - the runtime failure rendered by
  `execute.render_error`. Where the frame line, the excerpt line and the caret column are
  computed. Pins C1-C5, C7a and G1-G3 at the renderer level.
- `packages/gleam_cli/test/eyg/cli/error_corpus_test.gleam` - the whole command, driven
  through the loam sandbox: the text, the stream each line landed on, and the exit status.
  Pins every entry except the three below, parse errors included: the corpus once had a
  parser-level layer, but it was folded into this one, so a single entry drives the real
  command end to end.

Each entry in the CLI layer is a birdie snapshot in `test/birdie_snapshots/`. The
completeness test at the bottom of the CLI suite fails if a fixture appears in `fixtures/`
without an entry here or in `pinned_elsewhere`, so the corpus cannot drift silently.

## Division of labour with `reproduce.sh`

`spec/error_corpus/reproduce.sh` is not a second driver of the corpus - it pins exactly the
three entries a snapshot test structurally cannot hold, and its header states the rule:

- `E3`: the defect is in the JavaScript the compiler emits - the suite does not run emitted
  programs, so the script compiles the fixture, greps the emitted effects table and runs the
  result with `bun`;
- `C7b` and `D5`: a named package reference reaches the configured hub - a unit test must not
  depend on the network, so the script drives the real CLI instead.

The CLI suite's `pinned_elsewhere` list mirrors those three ids, and the drift guard excludes
eactly them. The split moves in one direction: `E1` and `E2` left the script on 2026-12-08
when the compiler started reporting instead of crashing, and became snapshots like everything
else. An entry leaves `reproduce.sh` as soon as it becomes snapshotable.

## Adding a new entry

A new entry is a **self-contained snapshot entry**, and all of its pieces land in one commit:

1. the input under `fixtures/` - a single `<id>.eyg`, a directory for a multi-file program
   (`A11/`, `C6/`), or a `.eyg.json` for IR input;
2. the entry wired by id in the CLI suite (and in the loam suite when the defect is a runtime
   rendering one);
3. its birdie pin, accepted from the real output.

The drift guard fails the suite if a fixture appears without an entry, so the pieces cannot
land apart. The one exception: an entry that is structurally unsnapshotable may live in
`reproduce.sh`, and its case comment must cite which of the two reasons above applies. There
is no third placement, and no expected-output file beside a fixture - fixtures are inputs,
the expectation lives with the test that pins it.

## Re-baselining deliberately

When a fix legitimately changes a recorded message, change the code, then let the snapshot
fail and accept the new one:

```sh
cd packages/loam && gleam test --target javascript --runtime bun
cd packages/loam && gleam run --target javascript --runtime bun -m birdie accept
```

Fixtures are the input, never the expectation: an accepted snapshot records what the tool
says today, and the corpus labels say what is wrong with it. A snapshot going green again
after a fix is only meaningful together with the label - "unlocatable" becoming "clear" is
the point, and `reproduce.sh` fails on purpose when a pinned defect stops reproducing.
