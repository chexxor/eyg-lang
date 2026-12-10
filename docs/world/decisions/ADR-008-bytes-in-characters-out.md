---
id: ADR-008-bytes-in-characters-out
type: adr
owner: human
status: accepted
verified_at: 2026-12-10
verify: "grep -q 'pub fn position_at' packages/gleam_parser/src/eyg/parser/location.gleam && grep -q 'location.position_at' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && grep -q 'location.line_at' packages/touch_grass/src/touch_grass/source.gleam && grep -q 'string.to_graphemes' packages/gleam_parser/src/eyg/parser/location.gleam"
confidence: high
sources: [packages/gleam_parser/src/eyg/parser/location.gleam, packages/gleam_parser/src/eyg/parser/diagnostic.gleam, packages/touch_grass/src/touch_grass/source.gleam, packages/touch_grass/test/touch_grass/source_test.gleam, packages/gleam_parser/test/eyg/parser/location_test.gleam, packages/loam/test/error_corpus_test.gleam, guides/cli.md]
supersedes: null
superseded_by: null
---

# ADR-008: byte offsets internally, characters only where a reader looks

**Spans are byte offsets everywhere inside the tools; one walk converts them to the line and character
column a reader counts, and it is the same walk that draws the caret.**

## Context

Two geometries lived inside one message. Spans are byte offsets - the lexer counts bytes, and a byte
offset is the only position that survives an `é` or a `🏃`. Line numbers were counted by slicing
characters. On a file with emoji before the failure the frame said line 4 while the excerpt printed
under it said line 3 (`bn6`, fixtures `G1`-`G3`), and a caret column computed in bytes landed past the
thing it was meant to point at (`A9`). A UTF-8 file the reader cannot see through is not an edge case
in a language whose own syntax allows emoji identifiers.

## Decision

One unit inside the tools, one conversion, at the print boundary:

- `Span` is a byte range from the lexer to the renderer. Nothing in `eyg_parser`, `eyg_analysis`,
  `eyg_interpreter` or `loam` converts it.
- `location.position_at(source, offset)` is the one walk that turns a byte offset into a 1-based line
  and a 1-based character column: bytes to count line endings, graphemes to count columns. `line_at`
  and `column_at` delegate to it, `source_context` cuts the excerpt rows at the same byte boundaries
  the span names, `touch_grass.line_at` delegates rather than counting again, and `diagnostic.to_json`
  takes its `line`/`column` from it. A header naming a line, the excerpt under it, the caret under that
  and a machine reading a column cannot disagree, because there is one counter.
- A `\r\n` is one line ending of two bytes, and an offset landing between the `\r` and the `\n` belongs
  to the line the pair ends. That behaviour was already right and is now pinned by tests rather than
  inherited.
- Prose keeps byte positions: `expected \`=\` after let binding name at position 6` names the byte the
  parser found, because the parse reason's numbers are byte offsets too. Only the caret, the line and
  the column are character geometry.

## Alternatives rejected

- Converting spans to character offsets at the parser boundary: the lexer's numbers are byte offsets,
  and a unit change there means every span-carrying consumer (interpreter frames, node spans from a
  decoded document, the compiler's capability check) converts too - which is how the two geometries
  disagreed in the first place.
- Counting columns by slicing the source with a byte offset: a slice can cut a codepoint in half, and a
  combining mark counts twice. `walk_position` walks graphemes with a byte budget instead.
- Reporting characters for spans in the machine form: a reader that opens the file and takes
  `span.0..span.1` wants bytes; the character position it wants is already there as `line` and `column`.

## Consequences

A diagnostic's `span` and its `line`/`column` disagree on purpose, and
[`guides/cli.md`](../../../guides/cli.md) says so with a measured example (`span [20, 35]`, `column 16`,
because two emoji before the call occupy 7 bytes and count once each). A new stage or a new renderer
calls `position_at` rather than writing its own counter. The agreement itself is asserted, not only
pictured: `frame_and_excerpt_lines_agree` in `packages/loam/test/error_corpus_test.gleam`, and
`packages/gleam_parser/test/eyg/parser/location_test.gleam` plus
`packages/touch_grass/test/touch_grass/source_test.gleam` pin the units, the zero-width caret and
CRLF.
