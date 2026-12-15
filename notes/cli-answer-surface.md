---
name: cli-answer-surface
description: The shape of the eyg run --answer surface - why run-only, why --policy does not combine yet, and why link refusals travel as words
date: 2026-12-15
---

# The CLI answer surface (option D)

`eyg run --answer <name>=<source>` (repeatable) supplies host answers to a
module's externs. `loam/link.plan` checks coverage and ascriptions before any
module code runs; the filled IR then goes through the ordinary `block_tracked`
path, so run semantics (the produced-nothing rule, runtime diagnostics) are
unchanged. Without `--answer`, `eyg run` behaves exactly as before.

Decisions the code does not show:

- **run only, v1.** eval is a pure loop - externs that perform effects do not
  belong there; script passes positional args to the script, and a runner flag
  there needs the `--policy`-style carve-out extended across three source
  forms. The parse pattern (`take_answers` then the source-form match)
  extends mechanically when a consumer asks.
- **`--answer` does not combine with `--policy` yet.** The policy path
  (policy_runner) links separately; composing means teaching it the answer
  list. The parser refuses the pairing with a usage line rather than dropping
  either flag silently.
- **Link refusals travel as `report.words`, not positioned diagnostics.** The
  position in a link refusal names a spot in the *answer's* source, not the
  module file the reader has open; a caret site would point at the wrong text.
  `link.report` is self-contained (extern, ascription, found, position), so
  words on the one channel is the honest encoding (ADR-007, ADR-008).
- **The module is parsed twice**: once through `parse_diagnostic` for rich
  syntax errors, once inside `plan` for the declaration table. Linking is
  rare; diagnostic quality wins over the second parse.
- **The produced-nothing rule still applies** to a linked run, because the
  filled IR goes through `block_tracked`: a linked module that performs no
  observable effect still exits 1 with the info report.
- **Where the surface is pinned:** the refusal wording is a pinned example in
  `guides/reading_error_messages.md` (run by `reading_guide_test.gleam`, whose
  parser learned `--answer` pairs in the same commit); the flag semantics live
  in `guides/extern.md` "From the command line". The success path is not
  pinned there - that suite only documents failures - it is pinned by
  `extern_test.gleam`'s `run_with_an_answer_links_and_runs_test`.