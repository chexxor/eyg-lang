---
id: ADR-007-one-report-two-encodings
type: adr
owner: human
status: suspect
verified_at: 2026-12-11
verify: "grep -q 'pub type Format' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'pub fn to_json' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && grep -q 'take_format' packages/gleam_cli/src/eyg/cli/args.gleam && grep -q 'diagnostic.host(' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'split_host_words' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'pub type Severity' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && test -f guides/cli.md && grep -q '\"stage\"' guides/cli.md"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/report.gleam, packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_parser/src/eyg/parser/diagnostic.gleam, guides/cli.md, packages/gleam_cli/test/eyg/cli/machine_form_test.gleam]
supersedes: null
superseded_by: null
---

# ADR-007: one report, two encodings, chosen by a flag on the tool

**A failing command writes one report, to standard error, in whichever encoding `--format` asks for
(text or json).**

## Context

Four stages produced four vocabularies, and only one of them (`check`) wrote to stdout - so a tool
driving the CLI had to know which command it was running before it could read the failure
(`bn13`, `bn9`). The research question was whether machine-readable diagnostics deserve their own
entry point (`eyg --json check ...`, a `diagnostics` subcommand, a per-command
`--diagnostic-machine` flag) or are the same report in a different encoding.

A second axis: a machine reading a report reads a *stream*. Putting JSON on stdout would mean a tool
choosing a stream per command, and a failing command that also emitted a partial artefact would mix
two things in one pipe.

## Decision

One container (`eyg/parser/diagnostic`), one renderer (`diagnostic.render`), one channel writer
(`eyg/cli/report.write`), and `--format text|json` as a flag **on the tool**:

- The report always goes to standard error; standard output always carries only what the command
  produced. A failing command produces nothing on stdout (`report.halt_on` stops a `compile` before a
  byte of JavaScript is written).
- `--format` chooses the encoding, never the stream. It is taken out of the argument list first -
  first position, or straight after a known command word - and refused anywhere else. Past that
  position the token belongs to the program being run, and a flag that silently means something else
  is worse than one that says where it belongs.
- The JSON form is the same list, not a second model: `stage`, `severity`, `message`, `cause` (`null`
  when the message is the whole story), `hint` (`null` when there is no action), and the sites with
  role, label, byte span, mapping state and 1-based line/column. A boundary failure that only has
  words (`Words`) is written as its own text in text mode and as one `host` diagnostic with
  `sites: []` in JSON, so a tool always reads one kind of thing.
- `severity` tells an error from a warning: `Error` when the command could not do what the reader
  asked, `Warning` when the command completed but the result deserves attention. Today one report is
  a warning - `eyg run` of a program that performed no effect of its own (`warning: the program
  produced nothing`), which exits non-zero so a script can notice even though the program did not
  fail. The field was added to the container, not around it: the encoding is a CLI contract, not a
  wire format (below), so an additive field travels with the tools that print it. `cause` arrived the
  same way, one field per layer the reports grew.

## Alternatives rejected

- A `diagnostics` subcommand, or `--diagnostic-machine` per command: every command would need its own
  machine variant, and a tool would still have to learn one convention per command. A flag on the tool
  is one rule for all of them.
- JSON on stdout: stdout is what a command *produced* (an inferred type, a value, IR, generated
  JavaScript, a CID). Mixing the report in would force a reader to know which stream holds the failure
  for which command - the exact disagreement this decision removes.
- Wrapping every boundary's words in a `Host` diagnostic in text mode: `loam/system.format_file_error`
  and hub calls already render their own `error:`/`hint:` rows, so the renderer would decorate them
  twice. The platform pair was routed through the container anyway on 2026-12-09 - `file_error` answers
  a read failure as the pair the container carries, with the hint chosen per cause - but text mode
  still writes the boundary's words as it stands, and the machine form decodes them back into the
  container's `message` and `hint` fields, so neither mode decorates twice.
- A per-site `code` field in JSON: a whole file per site makes the machine form larger than the text it
  replaces. The container carries the code in memory (that is what draws the excerpt); the encoding
  emits `label` plus `span` instead.

## Consequences

[`guides/cli.md`](../../../guides/cli.md) documents the array and the flag position rule, and
`packages/gleam_cli/README.md` points at it. Adding a command means calling `report.write`, not
choosing a stream - that is `invariant.cli.diagnostic-channel`, whose verify greps the writer and the
commands that use it. `machine_form_test.gleam` drives real commands and asserts the array parses with
stdout empty; `diagnostic_test.gleam` pins the encoding field by field.

The encoding is deliberately not a wire format: it names local files by the path the reader would type,
and it is a CLI contract, free to change with the tools that print it. That freedom is what let
`cause` and `severity` join the container as additive fields without a migration: a reader that only
knows the old fields still reads the new reports, because the contract grows with the tools that print
it. The warning channel is part of that growth - a report is not only a failure, and the channel does
not care: one report, one stream, two encodings.
