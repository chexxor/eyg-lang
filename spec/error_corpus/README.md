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
| A1 | `eval fixtures/A1.eyg` | 1 | clear | snapshot (parser, CLI) |
| A2 | `eval fixtures/A2.eyg` | 1 | clear | snapshot (parser, CLI) |
| A3 | `eval fixtures/A3.eyg` | 1 | unlocatable | snapshot (parser, CLI) |
| A4 | `eval fixtures/A4.eyg` | 1 | unlocatable | snapshot (parser, CLI) |
| A5 | `eval fixtures/A5.eyg` | 1 | clear | snapshot (parser, CLI) |
| A6 | `eval fixtures/A6.eyg` | 1 | clear | snapshot (parser, CLI) |
| A7 | `eval fixtures/A7.eyg` | 1 | misleading | snapshot (parser, CLI) |
| A8 | `eval fixtures/A8.eyg` | 1 | clear | snapshot (parser, CLI) |
| A9 | `eval fixtures/A9.eyg` | 1 | misleading | snapshot (parser, CLI) |
| A10 | `eval fixtures/A10.eyg` | 1 | misleading | snapshot (parser, CLI) |
| A11 | `eval fixtures/A11/main.eyg` | 1 | misleading | snapshot (parser, CLI) |
| B1 | `check fixtures/B1.eyg` | 1 | clear | snapshot (CLI) |
| B2 | `check fixtures/B2.eyg` | 1 | clear | snapshot (CLI) |
| B3 | `check fixtures/B3.eyg` | 1 | clear, whole-call span | snapshot (CLI) |
| B4 | `check fixtures/B4.eyg` | 1 | misleading | snapshot (CLI) |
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
| G4 | `eval fixtures/G4.two_unclosed_brackets.eyg` | 1 | bn7, bn10 | snapshot (parser, CLI) |

Thirty-two corpus entries, 33 commands: `D4` is `check` run on the `D1` input, the same failing
block seen by a second command. `G1`-`G4` are the extra reproductions recorded in
[notes/error-message-bottlenecks.md](../../notes/error-message-bottlenecks.md): `G1`-`G3` are the
geometry ones - the frame line (4, 3, 6) and the excerpt line (3, 2, 5) disagree because byte offsets
and character counts are mixed - and `G4` is two unclosed brackets producing one message that names
neither. 38 files: `A11/lib.eyg` and `C6/lib.eyg` are imported helpers, the rest are entries.

## The three layers

- `packages/gleam_parser/test/eyg/parser/corpus_test.gleam` - the parse reason rendered by
  `parser.format_error`. Where caret geometry and bracket spans live.
- `packages/loam/test/error_corpus_test.gleam` - the runtime failure rendered by
  `execute.render_error`. Where the frame line, the excerpt line and the caret column are
  computed.
- `packages/gleam_cli/test/eyg/cli/error_corpus_test.gleam` - the whole command, driven
  through the loam sandbox: the text, the stream each line landed on, and the exit status.

Each entry in the CLI layer is a birdie snapshot in `test/birdie_snapshots/`. A completeness
test in each of the parser and CLI suites fails if a fixture appears in this directory
without a snapshot, so the corpus cannot drift silently. The parser suite pins exactly the
fixtures the parser itself rejects; the CLI suite pins everything else except the three below.

Three entries are pinned by `spec/error_corpus/reproduce.sh` instead, and the reasons are
listed in that file and in `pinned_elsewhere` in the CLI suite: one defect lives in the
JavaScript the compiler emits (the suite does not run emitted programs), and two entries
resolve a named package against the configured hub (a unit test must not depend on the
network). `E1` and `E2` moved out of this list on 2026-12-08: they were here because the
compile path crashed, and a panicking test fails the suite instead of snapshotting. The
compiler reports now, so they are snapshots like everything else - which is also why
`reproduce.sh` no longer mentions a Gleam panic.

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
