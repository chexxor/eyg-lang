---
name: Error reporting in EYG
description: The maintainer's page for the error-reporting work - problem, design space, chosen design, how an error is calculated, complications, what an IR frontend ties into, source mapping, open problems, packaging.
date: 2026-12-09
---

# Error reporting in EYG

This page is the map for a maintainer reviewing the error-reporting work. The end-user face of it
is [guides/reading_error_messages.md](../guides/reading_error_messages.md) (every message family,
drift-pinned by a test) and [guides/cli.md](../guides/cli.md) (the machine form). The research
behind the design is kept out of the published tree; each section below summarises it.

## The problem

EYG has one pipeline from text to a running program, and historically every stage failed in its own
voice: the parser said `unexpected )`, the checker dumped an internal type index, the interpreter
printed a `Partial(...)` structure, and some failures were not failures at all - a program that
produced nothing exited `0` in silence, and a loader abort said `failed to ...` in a quoted internal
string. The starting point of the work was a corpus, not a theory: the corpus under
`spec/error_corpus/` (every entry's input inline in its snapshot test) checks in 32 real failing
programs with the verbatim message each one
produced, classified clear / misleading / unlocatable / crash / silent, and a bottleneck list (bn1-
bn15) ties each bottleneck to the captured message and the line of code that produces it. A working
table pairs every row with the current behaviour, the ideal, a cost and a status.

## The design space

The design laid out the options and what each would change: one diagnostic shape carried all the
way out versus a shape per
stage; spans with real ends versus point positions; recovery and multiple errors versus one error
per program; hints as actions versus hints as prose; reporting the cause versus the machine state.
The corpus fixes the ranking: a message that is structurally perfect but blames the wrong thing is
worse than a rough message with a real caret, which is why the work went position-first and
vocabulary-second.

## The chosen design

Five decisions carry the whole design, each with a world-model claim and a verify command:

1. **One report, two encodings.** Every failing command writes one report to standard error, in
   whichever encoding `--format` asks for (text or json) - ADR-007, `ADR-007-one-report-two-encodings`
   on the world-model branch. The report is a `Diagnostic` container: `stage`, `severity`
   (`error`/`warning`/`info`), `message`, `cause`, `hint`, `sites`.
2. **Bytes in, characters out.** Spans are byte offsets everywhere inside the tools; one walk
   converts them to the line and character column a reader sees (ADR-008).
3. **One diagnostic shape, one renderer.** Every stage - parser, check, compile, run, host - hands
   the CLI the same `Diagnostic`
   ([packages/gleam_parser/src/eyg/parser/diagnostic.gleam](../packages/gleam_parser/src/eyg/parser/diagnostic.gleam)),
   and exactly one code path prints it ([report.gleam](../packages/gleam_cli/src/eyg/cli/report.gleam)).
4. **The required type before the supplied one.** A type mismatch names the type the position needs
   before the type the value has, and every side carries what set it (a frame site).
5. **Every reason the tools produce is explained.** The gate that runs in the normal suite is the
   drift test, which runs every example in the reading guide and pins its exit code and first line.
   A second gate - a script that fails if a reason constructor is unexplained by the guide - exists
   but is kept as an internal note (branch `notes/coverage-guide`), not run in the suite yet.

## How an error is calculated

The path, in one paragraph: text is read by
[touch_grass/source.gleam](../packages/touch_grass/src/touch_grass/source.gleam), which tries the IR
decoder first and the text parser second; each stage fails with its own reason vocabulary (parser
`Reason`, check `error.Reason`, compile `capability.Reason`, run `break.Reason`); the CLI converts
the reason into the one `Diagnostic` container, choosing message, hint and sites; one renderer
writes text or JSON and the process exits non-zero. Positions travel with the term as node metadata
from the start - the lexer stamps bytes, the parser and checker keep them, and the caret is drawn
from the blamed node's span, in characters, by one conversion walk. A failure keeps its position
across module imports: a failure inside an imported module's own top level is reported in the
imported file, not on the import.

## Complications

The bottleneck notes are the honest list. The ones that shaped the work:

- **Four vocabularies, no shared shape** (bn9): each stage invented its own failure type; the work
  did not merge the vocabularies - a parser reason should not look like a checker reason - it put a
  shared container over them.
- **The caret follows structure, not cause** (bn3, bn4): reasons did not carry positions, so the
  tool had to reverse-engineer blame. Reasons now carry spans where the raise site has them, and
  the checker blames the child the reader has to fix.
- **Silence was a success code** (bn15): `eyg run` tracked whether the program performed an effect
  of its own; a program that produced nothing now tells the reader with an `info` message and exits
  non-zero. The compiled-dead-code
  case stays open as a wire-format question (see Open problems).
- **The abort channel is overloaded**: the runtime aborts a dependency that could not load *and* an
  author can `perform Abort(...)`, and the TUI decodes the flat string. The loader's reasons are
  translated by prefix into a `caused by:` layer without changing the wire shape.
- **Gleam traps** that bit during the work: the two that matter
  to a reviewer: adding a constructor to `diagnostic.Severity` shadows `Result.Error` in pattern
  position, and every consumer that branches on a parser `Reason` variant (not just the renderers)
  must be checked when a variant is reframed.

## How another language that compiles to the IR ties in

EYG's IR is the interface, not the syntax: an IR document is a
valid EYG program in exactly the same way a text program is, and the source reader tries the IR
decoder before the text parser. A frontend for another language therefore produces IR JSON, and the
error system meets it at three seams, all already built:

1. **Position from a document.** A node read out of a document carries the span of the bytes it was
   written with (world-model claim
   `invariant.ir.position-from-a-document-the-tool-can-read`), so a failure inside an IR document
   reports at that document's positions without the frontend doing anything.
2. **Runtime failures.** Execution of an IR document fails with the same `break.Reason` vocabulary
   and the same renderer; nothing in the runtime knows or cares where the IR came from.
3. **The IR-JSON fallback.** Near-IR text input is refused with a report that says it read as IR
   JSON and why it failed (`this input also reads as IR JSON, but it has no ... field`), which is
   also the message a frontend author debugging a malformed document sees.

What a frontend does *not* get for free is source mapping for **published** modules - see below.

## Source mapping

Published modules are stored as term blocks; a module that arrived as a CID or a `@name` has no
source to report against (bn2). Six mechanisms were costed for getting a published module back to
its source lines; none is decided. What landed: a `.eyg.json` document the reader can
open is blamed at its own bytes, so the common case (a local IR file) reports precisely; the
published-by-CID case stays an open decision.

## Open problems

- **Compiled dead code**: a compiled program with no effects at all runs on the host and exits `0`
  in silence. Answering it would change the emitted contract; it is a wire-format question, not a
  reporting question, and stays open on purpose.
- **Recovered parse**: one error per program still holds; `InsideOpen` names every construct left
  open, but reporting the *first* error while continuing to parse is a P2 row.
- **Builtins and published names in the near-miss hint**: the missing-variable candidates cover
  names bound in scope; builtins and published names are open.
- **Published-module source mapping** (above), and the `hole-vs-unreadable` decision (proposed on
  the world-model branch) for what a missing or unreadable node should say.
- **The TUI's abort surface** still shows the decoded loader string rather than the diagnostic; a
  separate surface, recorded in the cause-layer note.

## Packaging

The shared container lives in the parser package
([diagnostic.gleam](../packages/gleam_parser/src/eyg/parser/diagnostic.gleam)) so every stage can
build one and the CLI renders one; the reason vocabularies stay in their own packages and are
converted, not merged. The machine form is a **CLI contract, not a wire format**: fields may be
added (severity and cause were), the JSON shape is not promised stable across versions. The
drift test that keeps the user docs true - every example in the reading guide, run with its exit
code and first line pinned - runs in the normal suite, so an example that drifts cannot land
without the guide changing in the same change; the reason-coverage script is an internal note for
now (branch `notes/coverage-guide`). The corpus entries carry their input inline in the Gleam
tests, with two snapshot layers and `spec/error_corpus/reproduce.mjs`, and `eyg script entry.eyg`
runs every package suite from the repository root.