---
name: cli
description: The eyg command line - what each stream carries, and the machine-readable diagnostic form chosen by --format.
group: Tooling
order: 270
---

# The `eyg` command line

`eyg help` lists every command and flag; this page is about the two rules that hold across all of
them - which stream carries what, and how to ask for the report as data. What each message says once
you have it is [reading error messages](/guides/reading-error-messages).

```sh
eyg [--format text|json] [<command> [<args>]]
```

## One rule about the streams

- **Standard output is what the command produced.** The inferred type from `check`, the value from
  `eval`, IR JSON from `parse`, generated JavaScript from `compile`, a CID from `share`.
- **Standard error is why it did not.** Every failing command writes its whole report there and exits
  non-zero, so silencing one stream silences every command the same way:

```sh
eyg check -c 'missing_thing' 2>/dev/null   # prints nothing
eyg check -c 'missing_thing' 1>/dev/null   # prints the report
```

- A command that fails produces **nothing** on standard output. Capturing `compile` on a program it
  refuses gives an empty file and a report, never half a program.
- The exit status is the failure signal: `0` produced something, `1` reported something, and the
  report is already on the channel. `eyg script` is the exception: it exits with the program's own
  integer, whatever that is.

## `--format text|json`

`--format` chooses the *encoding of the report*, not the stream. The default is `text`; `json` prints
the same diagnostics as a JSON array on standard error.

The flag belongs to the tool, so it goes first or straight after the command word:

```sh
eyg --format json check -c 'missing_thing'
eyg check --format json -c 'missing_thing'
```

Anywhere else it is refused rather than quietly treated as one of the program's own arguments - a flag
that silently means something else is worse than one that says where it belongs.

A successful command is unaffected: `eyg check --format json -c '3'` still prints `Integer` on standard
output and exits `0`. `--format json` changes the shape of a failure only.

## The machine form

The file-path examples in this guide name programs the corpus pins:
`packages/gleam_cli/test/eyg/cli/error_corpus_test.gleam` holds each entry's input inline (B3, C6,
E1), so the transcripts below are reproducible from the test.

The array holds one object per diagnostic, in the order the stage found them (the checker reports every
error it can, so a batch is several objects):

```json
[{"stage":"check","severity":"error","message":"type mismatch: Integer required, String supplied",
 "cause":null,
 "hint":"the value at the caret is not the type this position needs",
 "sites":[{"role":"primary","label":"prog.eyg",
           "span":[22,27],"mapping":"text","detail":null,"line":1,"column":23},
          {"role":"frame","label":"prog.eyg",
           "span":[10,18],"mapping":"text","detail":"needs Integer","line":1,"column":11}]}]
```

| field | meaning |
| --- | --- |
| `stage` | `parse`, `check`, `run`, `compile` or `host` - which part of the pipeline failed |
| `severity` | `error` when the command could not do what the reader asked, `info` when the command completed and simply has a fact to tell, `warning` for a completed command whose result deserves attention (no message uses it today) - `eyg run` of a program that performed no effect says `info: the program produced nothing` and exits non-zero |
| `message` | the stage's own words; wording stays per stage |
| `cause` | what broke under the message, in the author's vocabulary, or `null` when the message is the whole story - today only the runtime's loader aborts carry one |
| `hint` | what to do about it, or `null` when there is no action to suggest |
| `sites` | the places to look, innermost first; each has a `role`: `primary` marks the construct to fix and `frame` the calls that led to it - the primary is marked, not put first, so it is not necessarily `sites[0]` |
| `label` | the file the reader would type, or `<inline>` for `-c` source |
| `span` | `[start, end]` **byte** offsets into that file, half open: the bytes of the construct to fix |
| `mapping` | `text` (the tool has that file's text, so `line`, `column` and a caret are real), `no_text` (it does not - a body fetched by CID), `no_position` (nothing to point at) |
| `detail` | extra context for a frame, e.g. the argument a frame was called with; usually `null` |
| `line`, `column` | 1-based **character** position of the span's start, `0` when the mapping has no text |

The source text of a site is deliberately not included: a whole file per site makes the machine form
larger than the text it replaces. `label` plus `span` is enough to open the file and select the
construct.

## Bytes for spans, characters for line and column

`span` is byte offsets - the unit the lexer, the parser and the runtime all carry internally, so a
position survives a multi-byte character. `line` and `column` are what a reader counts, computed by the
same walk that pads the caret under the text form, so the two never disagree: a span, a frame header
and a caret all agree with the same file position, `é` and `🏃` count once, and a `\r\n` is one line
ending of two bytes.

```sh
eyg eval --format json -c 'let ok = "🏃 ✅" !int_add(ok, 1)'
```

The call that failed is `span [20, 35]` in bytes and `line 1, column 16` in characters - the two emoji
before it occupy 7 bytes and count once each, which is exactly where the caret row of the text form
lands:

```
error: unexpected term, expected: Integer got: "🏃 ✅"
hint: check the value passed to this operation has the expected shape

→ in <inline>:1
 1 | let ok = "🏃 ✅" !int_add(ok, 1)
                    ^^^^^^^^^^^^^^^
```

## Reading it from a program

The report is on standard error, so redirect stdout away to keep the array clean:

```sh
eyg --format json run some.eyg 2>&1 1>/dev/null | bun -e '
  const report = JSON.parse(await Bun.stdin.text());
  for (const d of report) {
    const site = d.sites.find((s) => s.role === "primary") ?? d.sites[0];
    console.log(`${d.stage}: ${d.message}`);
    if (site) console.log(`  ${site.label}:${site.line}:${site.column} bytes ${site.span}`);
  }
'
```

A failure from a boundary that has no position - a missing file, a hub call - arrives as one `host`
diagnostic with `sites: []` and its `message` carrying the boundary's own words, so a tool reads one
kind of thing rather than JSON sometimes and prose other times.

## A failure of each stage, as data

Parse (`eyg eval --format json -c 'let x 5'`) - the parser knows offsets and not files, so it
leaves the site label empty and the reader that read the source fills it in:

```json
[{"stage":"parse","severity":"error","message":"expected `=` after let binding name at position 6",
  "cause":null,
  "hint":"let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`",
  "sites":[{"role":"primary","label":"<inline>","span":[6,7],"mapping":"text","detail":null,"line":1,"column":7}]}]
```

Run, with the frame that led to it (`eyg run --format json c6/caller.eyg`) -
the failure is in the imported file, and the frame names the call that reached it:

```json
[{"stage":"run","severity":"error","message":"no cases matched for: 1",
  "cause":null,
  "hint":"add a matching case branch or an otherwise branch for this tag",
  "sites":[
   {"role":"primary","label":"c6/lib.eyg","span":[21,31],"mapping":"text","detail":null,"line":2,"column":3},
   {"role":"frame","label":"c6/caller.eyg","span":[49,55],"mapping":"text","detail":"1","line":3,"column":3}]}]
```

Compile (`eyg compile --format json e1.eyg`) - the construct the compiler
has no shape for, blamed at the whole `match`, and nothing written to standard output:

```json
[{"stage":"compile","severity":"error","message":"this match has no branch",
  "cause":null,
  "hint":"add a branch, e.g. `match x { Ok(a) -> { a } }`",
  "sites":[{"role":"primary","label":"e1.eyg","span":[0,10],"mapping":"text","detail":null,"line":1,"column":1}]}]
```

## What pins this

`packages/gleam_parser/test/eyg/parser/diagnostic_test.gleam` pins the encoding field by field,
including a byte span next to the character column it maps to for a source with emoji.
`packages/gleam_cli/test/eyg/cli/machine_form_test.gleam` drives real commands and asserts the array
parses, including a stdout that stays empty.
`spec/error_corpus/` holds the failing programs themselves; the CLI snapshots pin each one's report in
the text form, and the machine form test pins the same commands as arrays.
