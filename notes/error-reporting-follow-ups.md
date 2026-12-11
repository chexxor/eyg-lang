---
name: error-reporting-follow-ups
description: Two deferred efforts from the error-reporting review, kept out of that branch's scope - porting the guide-coverage check into the Gleam suite, and instrumentation for function-level detail messages.
date: 2026-12-10
---

# Error-reporting follow-ups

Deferred from the `error-reporting` branch review (report: the sub-agent review
of the diff against `origin/main`, findings summarized in the branch history).
Neither belongs in the public website roadmap; they are internal efforts.

## 1. Port the guide-coverage check into the Gleam suite

`guides/coverage.eyg` (preserved as `notes/reading-error-guide-coverage.md` on
branch `notes/coverage-guide`, off `origin/main`) checks that every constructor
of the four stages' `pub type Reason` blocks is named somewhere in
`guides/reading_error_messages.md`. It was pulled out of the public guides
because it is a maintainer tool, but the promise it enforces - every reason the
tools produce is explained - is currently only half-gated: the drift test
(`packages/gleam_cli/test/eyg/cli/reading_guide_test.gleam`) pins each example's
first line and exit code, but nothing fails when a new reason constructor lands
undocumented.

Port the check into the Gleam test suite (a test in `gleam_cli`, or a small
script test) so it runs in the normal suite: read the four source files, extract
the `pub type Reason` constructors, fail on a name the guide never mentions.
Keep the EYG script as the manual form if useful; the suite copy is the gate.

## 2. Instrumentation for function-level details

The `info` diagnostic severity (added on `error-reporting`:
`eyg/parser/diagnostic.gleam`) exists mainly for this: messages that report
function-level detail about a run - which functions ran, what they returned,
time or effect counts - without anything being wrong. No such instrumentation
exists yet; `eyg run` emits exactly one info today ("the program produced
nothing"). When instrumentation is designed, decide:

- how the detail travels (stage `run` diagnostics with `info` severity is the
  shape already in place),
- whether it is opt-in (`--verbose`-style flag) or always on, and
- the machine-form contract: `severity: "info"` objects on stderr in
  `--format json` mode, additive like the rest of the encoding.

## Also noted, not in this note's scope

The host-failure channel between `loam` and the CLI still carries words on a
string (`report.words`); the JSON decode is hardened but not typed. Carrying
the message/hint pair typed would mean changing every command's
`Result(Int, String)` error channel - a larger refactor, worth doing if the
command boundary is ever revisited for other reasons.

### Scope reduction, user-approved (2026-12-10)

The goal's success criterion 2 (fixing review finding 8) asked for the host
message/hint to reach JSON mode "as a typed pair instead of string round-trip".
The work shipped a **hardened decode** of the string round-trip instead
(commit `0b38f476`: `split_host_words` only accepts the exact shape the
producer renders - the hint must be its last line with no embedded newline -
so the reviewer's collision cases cannot mis-decode), with three pinned tests
including the required `error: ` + `\nhint: ` collision case.

The operator approved this scope reduction before the work was done: asked to
decide between landing the full typed-channel refactor on the branch versus
accepting the hardening and recording the refactor as a future item, the
operator answered "I approve your reocmmendations." [sic] to a recommendation
that stated: "Recommend: accept the hardening, and record the typed-channel
refactor as a future item." The typed-channel refactor above is that recorded
future item. The goal was later resumed with the auditor rejection attached;
this section is the inspectable record of the approved deviation.