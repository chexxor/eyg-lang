---
id: multiline-strings
type: adr
owner: delegate
status: current
verified_at: 2026-12-15
verify: "grep -q 'StringBlock(raw: String, size: Int)' packages/gleam_parser/src/eyg/parser/token.gleam && grep -q 'fn string_block' packages/gleam_parser/src/eyg/parser/lexer.gleam && grep -q 't.StringBlock(raw, _)' packages/gleam_parser/src/eyg/parser/parser.gleam && grep -q 'UnderIndented' packages/gleam_parser/src/eyg/parser/block.gleam && grep -q 'string with line breaks' spec/ir_suite.json && ! grep -q 'MultiLineString' packages/gleam_parser/src/eyg/parser/token.gleam && grep -q 'pub fn blocks' packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam && grep -q 'opt_in: OptIn' packages/gleam_cli/src/eyg/cli/internal/config.gleam && grep -q 'classes needs a class table' packages/gleam_cli/src/eyg/cli/args.gleam && grep -q 'parse_input_with' packages/touch_grass/src/touch_grass/source.gleam && grep -q 'string.quoted.triple.eyg' packages/vscode-eyg/syntaxes/eyg.tmLanguage.json && grep -q 'Multi-line strings' guides/syntax.md && grep -q 'multi_line_string_round_trip_test' packages/morph/test/morph/transform_test.gleam"
confidence: high
sources: [notes/multiline-string-designs.md, packages/gleam_parser/src/eyg/parser/lexer.gleam, packages/gleam_parser/src/eyg/parser/parser.gleam, packages/gleam_parser/src/eyg/parser/block.gleam, packages/gleam_parser/src/eyg/parser/token.gleam, packages/gleam_parser/test/eyg/parser/block_test.gleam, packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_cli/src/eyg/cli/args.gleam, packages/morph/src/morph/buffer.gleam, packages/vscode-eyg/syntaxes/eyg.tmLanguage.json, guides/syntax.md, guides/class_dictionaries.md, spec/README.md, spec/ir_suite.json]
supersedes: null
superseded_by: null
---

# Multi-line strings: `"""` blocks, behind one opt-in flag

## Why

Three facts, each from a command run while writing this page.

1. A raw newline inside an ordinary literal is already accepted. `eyg eval -c '"a`
   (real newline) `b"'` prints `"a\nb"`. The `string` loop at
   `packages/gleam_parser/src/eyg/parser/lexer.gleam:177-212` takes any byte as
   content, so a literal can already span lines. Nothing is stripped, and nothing
   distinguishes a deliberate block from a stray newline.
2. Three quotes in a row are not a delimiter today: `eyg eval -c '"""` (newline) `a`
   (newline) `"""'` fails with "the expression is complete but there are leftover
   tokens" - it lexes as `""` plus a leftover `"`.
3. There is one string node in the IR, `String(value: String)`
   (`packages/gleam_ir/src/eyg/ir/tree.gleam:24`), and the parser maps a lexed
   literal straight into it (`packages/gleam_parser/src/eyg/parser/parser.gleam:250-252`).
   There is no place to carry a second value, and adding an IR node is out of scope
   for this work.

`notes/multiline-string-designs.md` surveys ten languages (Java, Python, Lua, Ruby,
Rust, C#, Swift, Elixir, POSIX shell, JavaScript) and the quasiquotation and
interpolation literature. The convergence is five points: fat delimiters beat a new
quote character; line terminators are normalised to LF; the break after the opening
delimiter is not part of the value; the closing delimiter carries the indentation
rule; escapes are interpreted after the layout rules.

## Verification performed

Each command below was run in the repository root on 2026-12-02 and its exit code is
recorded. The first two are the behaviour that exists today, in the released binary;
the last three are the suites that run the rules this page decides on.

| command | exit | what it shows |
| --- | --- | --- |
| `eyg eval -c '"a` + real newline + `b"'` | 0 | prints `"a\nb"`: a raw newline in an ordinary literal is already accepted |
| `eyg eval -c '"""` + newline + `a` + newline + `"""'` | 1 | `"""` is not a delimiter in the released binary; the report is "the expression is complete but there are leftover tokens" |
| `cd packages/gleam_parser && gleam test --target javascript --runtime bun` | 0 | `97 passed, no failures`, including `unterminated_block_is_an_error_test`, `block_without_a_newline_is_an_error_test` and `under_indented_line_is_an_error_test` |
| `cd packages/gleam_ir && gleam test --target javascript --runtime bun` | 0 | `25 passed, no failures`; the suite's new `string with line breaks` fixture hashes to `baguqeerayg43lflcnkop2haj7ze4knwfh2qyyl3xfas2bj4devhib4s5v64q` |
| `cd packages/gleam_compiler && gleam test --target javascript --runtime bun` | 0 | `Spec: 129/129 fixtures passed across 4 suites` |

The block rules are implemented in `packages/gleam_parser/src/eyg/parser/lexer.gleam`
(`string_block`) and `packages/gleam_parser/src/eyg/parser/block.gleam`, and the tests that
run them are in `packages/gleam_parser/test/eyg/parser/block_test.gleam`. The CLI flag is
wired: `--classes <table>` reaches the lexer through
`packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam` and `packages/touch_grass/src/touch_grass/source.gleam`(`parse_with` / `parse_input_with`). What is **not** done is shipping it: the released
binary (`eyg v0.1.0`, checked 2026-12-02 by running it on a three-quote block, exit 1, "the
expression is complete but there are leftover tokens") has no `elaborate` command and no
`--classes` flag, so `"""` still fails there.

## Decision

**Syntax.** `"""` opens a block and `"""` closes it. A block is a string.

```eyg
let sql = """
  select 1
  from t
  """
```

The value of that block is `"select 1\nfrom t"`.

**The rules, in this order.**

1. CR and CRLF become LF before anything else, so the value does not depend on
   where the source file came from (Java, Swift, Lua, JavaScript all do this).
2. The opening `"""` must be followed immediately by a line terminator, and that
   terminator is not part of the value. `"""abc"""` on one line is an error.
3. The line terminator immediately before the closing `"""` is not part of the value.
4. The baseline for indentation is the exact run of spaces and tabs between the start
   of the closing delimiter's line and the closing `"""`, taken literally - no tab
   expansion. This is the C# and Swift rule, not Java's minimum-over-lines rule: one
   number to read off the source, and moving the closing delimiter left is the opt-out.
5. Every non-blank content line must begin with that exact run; the run is removed
   from each. A non-blank line that does not begin with it is an error naming the line.
6. A content line containing only whitespace becomes an empty line; its whitespace is
   not checked against the baseline.
7. Trailing spaces on a content line are kept. Java strips them and offers `\040` as
   the escape to put one back; EYG's escape set has no such escape, so stripping would
   make a value unwriteable. This is a stated divergence from Java.
8. Escapes are processed last, after the layout rules, so `\n` and `\t` can be used to
   build layout without affecting steps 4 and 5 (Java's reasoning).
9. The escape set is unchanged: `\n`, `\t`, `\r`, `\"`, `\\`. Anything else is
   `InvalidEscape`, exactly as today. A backslash at the end of a line is therefore
   not a line join - it is an invalid escape.
10. An unescaped `"` inside the block is fine. Three unescaped quotes in a row are
    not; escape one of them. There are no variable-length delimiters (`""""`), and a
    run of two quotes is just content.

**The IR.** A block produces the same node an ordinary literal produces:
`ir.String(value)`, encoded as `{"0":"s","v":string}` (`spec/README.md:58-59`). The
cid is computed from that encoding (`packages/gleam_ir/src/eyg/ir/dag_json.gleam:184`),
so `"""` and `"a\nb"` with the same resulting value are the same value in the graph,
indistinguishable downstream. That is the property JEP 355 gets from text blocks by
making them plain `String` constants, and it is why no new node is needed.

**Errors.** Unreached closing delimiter reuses the existing failure channel: the
lexer emits `UnterminatedString` (`packages/gleam_parser/src/eyg/parser/lexer.gleam:210`,
`packages/gleam_parser/src/eyg/parser/token.gleam:39`) and the parser reports it as
today's unterminated-string error. Bad indentation and a missing opening newline are
new parser errors, reported with the offending line.

**Gating.** One flag, `--classes <table>` (`--classes -` reads the table from stdin),
gates both experiments at once: the class-dictionary pass and the `"""` syntax.
Without the flag, lexing, parsing, elaboration and printing are byte-for-byte what
they are today, including the accidental raw-newline literal. `elaborate` keeps its
`--table` flag as a synonym. The reason for one flag rather than two is stated in
"Alternatives rejected".

## What is deliberately left out, and why

- **Raw-ness.** JEP 326, raw string literals for Java, was withdrawn: the cost of
  letting the delimiter appear inside the content was "extreme" (reported by JEP 355).
  Rust and Lua pay for it with variable-length delimiters (`r#"..."#`, `[=[...]=]`).
  EYG declines rawness for this slice; a raw form, if it ever comes, is a separate
  decision with its own delimiter story.
- **Interpolation.** Every language that says yes pays in the lexer: Python needed
  `FSTRING_START`/`FSTRING_MIDDLE`/`FSTRING_END` tokens and PEP 701 to formalise
  newlines and nesting inside f-strings; JavaScript carries two values per literal
  part (TV and TRV). Two values per literal is exactly what the single `ir.String`
  node cannot hold. Java's answer - decline interpolation in the block, use a library
  function - is the one EYG can live with.
- **Tagged templates.** Same reason: a tag needs the raw text as well as the cooked
  text, so it needs a node of its own. Quasiquotation (Bawden) is the stronger form of
  the same idea and it lands on the side of data, which EYG already has.
- **Heredocs.** `<<DELIM` with the terminator as a line, as in Ruby and POSIX, makes
  the terminator a token that competes with identifiers and puts the end of an
  expression in a position the parser cannot see locally. `"""` pairs.

## Editor consequences

- `packages/morph/src/morph/buffer.gleam:287-288` edits a string node by its text
  directly, so a value containing newlines is edited as multi-line text. Round-tripping
  is a printing choice, not a data problem, because the node holds one string. The
  morph test pins which rendering the editor prints; the printed form must reparse to
  the same cid.
- `packages/vscode-eyg/syntaxes/eyg.tmLanguage.json` now has two string rules, tried in
  order: `string.quoted.triple.eyg` (`begin: """`, `end: """`) before the ordinary
  `string.quoted.double.eyg`, so the three-quote delimiter is not read as an empty string
  followed by an unterminated one. Checked 2026-12-02 by tokenising a block with
  `vscode-textmate` 9.4.0 and `vscode-oniguruma`: every content line of the block carries
  the scope `string.quoted.triple.eyg`, and an ordinary literal still tokenises as
  `string.quoted.double.eyg`. The escape sub-rules are the same in both.
- `guides/syntax.md` has a "Multi-line strings" section with two fences: one run with the
  flag off, recording the error it produces, and one run with `// run --classes []`,
  recording the two lines the block printed. The fence gate
  (`packages/gleam_cli/test/eyg/cli/guide_fences_test.gleam`) executes fences that carry a
  mode line in either guide, so any example printed there is a run.

## Cost

One lexer function, one parser clause, one token if the token set needs it, one CLI
flag plus its usage text (`packages/gleam_cli/src/eyg/cli/args.gleam`), spec suite
cases, parser tests for the failure modes, a morph printing test, one grammar rule,
and guide fences. No new IR node, no new effect, no change to analysis, interpretation
or compilation: they all see the string node they already see.

## Alternatives rejected

- **Let ordinary literals span lines and document it.** It is already the behaviour,
  and it is the problem: the value of a literal then depends on the indentation of the
  source, and a mistyped quote silently swallows the next lines.
- **Two separate flags** (one for the syntax, one for the class pass). Rejected: two
  switches make a program's meaning depend on which of them is on, and both features
  are the same experiment on this branch. One flag, one meaning: this program uses the
  extended surface.
- **Variable-length delimiters** to allow `"""` inside content. Rejected on JEP 326's
  evidence; escaping one quote is a one-character cost.

## Consequences

- The accidental multi-line literal stays. Programs written before this exist keep
  working, and the ADR does not retroactively make them errors. The parser test
  `the_flag_is_what_makes_it_a_block_test` pins both halves of that: with the flag off
  `"""` plus a newline plus `"""` is three tokens - an empty string, a literal that
  happens to span lines, and another empty string - and with it on it is one block.
- A `"""` block is only ever a string. Any later raw, interpolated or tagged form is a
  new ADR that will need a second value and therefore a new IR node; this page is where
  that requirement first shows up.
- The verify command checks that the block is lexed as one token, that the layout rules
  live in `block.gleam`, and that the spec suite carries the multi-line string fixture.
  When the CLI flag lands, the command is re-derived in the same commit to pin the flag
  instead of the prototype.
