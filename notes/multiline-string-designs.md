---
name: multiline-string-designs
description: survey of how real languages denote multi-line strings, what each design chose and why, and the quasiquotation/interpolation literature behind them; the evidence base for the multi-line-string ADR
date: 2026-12-02
---

Every claim below points at the language's own reference, spec or proposal
page. The designs marked **[read in full]** were fetched as whole pages in this
session (Java, Lua, Swift, Ruby, C#); the rest are from the official page's own
text as returned by the search API — same URL, shorter excerpt, so treat those
as the doc's wording and not as a quotation of the whole page.

## The three problems every design has to answer

Reading the designs side by side, a multi-line string literal is not one feature
but three decisions that get bundled:

1. **Delimiter.** How is the literal closed, and what has to be escaped inside it?
2. **Newlines.** Are the line breaks in the source part of the value?
3. **Indentation.** Is the indentation that the source needs for readability part of
   the value, and if not, who removes it and when?

Then a fourth, separable decision: **does the literal interpolate?** Every language
that answers "yes" to that question pays for it in the lexer.

## Designs

### 1. Java text blocks — `"""` with a normative re-indentation algorithm **[read in full]**

Source: https://openjdk.org/jeps/355 (JEP 355, owner Jim Laskey, delivered in JDK 13;
follow-ons JEP 368 and JEP 378; predecessor JEP 326 "Raw String Literals", withdrawn).

Stated goals: "make it easy to express strings that span several lines of source
code, while avoiding escape sequences in common cases", and "enhance the readability
of strings ... that denote code written in non-Java languages".

Non-goals, stated explicitly: no new reference type distinct from `String`; no new
operators; **no interpolation** ("Text blocks do not directly support string
interpolation"); and **not raw** ("strings which intend no processing of their
characters whatsoever").

The three compile-time steps, in this order:
1. line terminators normalised CR/CRLF → LF, so the value is identical across
   platforms;
2. incidental white space removed by the re-indentation algorithm;
3. escape sequences interpreted **last**, so that `\n`, `\f`, `\r` can be used for
   vertical layout without affecting step 1, and `\b`, `\t` for horizontal layout
   without affecting step 2.

The re-indentation algorithm (also exposed as `String::stripIndent`): split at LF;
take the *non-blank* lines as the determining lines; if the last line (the one with
the closing delimiter) is blank, add it to the determining lines — the JEP calls this
the "significant trailing line policy"; compute the common leading-whitespace prefix
of the determining lines; strip it from every non-blank line; then strip trailing
whitespace from every line. Blank lines are kept, collapsed to empty.

The position of the closing `"""` is therefore the escape hatch: move it left and
the common prefix drops to zero, i.e. opting out of stripping. The JEP notes that
trailing whitespace **cannot** be opted out of, and shows `\040` as the workaround
for Markdown's two-trailing-spaces line break.

Why fat delimiters (`"""` rather than a new quote character): "Fat delimiters were
chosen so that `"` characters could appear unescaped, and also to visually
distinguish a text block from a string literal." Three quotes in a row still need
one escaped quote.

The alternatives section is the most useful part for us. "Do nothing" is rejected
because multi-line string literals have "consistently been one of the most
requested features". "Allow a string literal to span multiple lines" is rejected
because it does nothing about `\"` being the most frequent escape after `\n`. And
the Goetz quote is the discipline we should adopt: "the approach of 'just do what
language X does' is intrinsically irresponsible; nearly every feature of every
language is conditioned by other features of that language ... the game is to learn
from how other languages do things, assess the tradeoffs they've chosen (explicitly
and implicitly), and ask what can be applied to the constraints of the language we
have."

Also from JEP 355: a text block is a constant expression, interned like a literal,
and the class file does not record whether a `CONSTANT_String_info` came from a text
block. The value is indistinguishable. That is the property an EYG multi-line string
should also have: it should produce the *same* IR node, not a new one.

On interpolation, the JEP's own worked example shows why concatenation around a text
block is awkward (the inserted `+ type +` forces a run of whitespace into the block),
and its answer is a library method (`String::formatted`, `String::replace`) rather
than syntax.

### 2. Python — triple-quoted strings, `r`-prefix raw strings, `f`-strings **[read in full]**

Source: https://docs.python.org/3/reference/lexical_analysis.html (§2.5).

Triple-quoted literals: "Strings can also be enclosed in matching groups of three
single or double quotes." Inside them, unescaped quotes of the same kind are allowed
except three in a row, and "unescaped newlines are also allowed and retained". So
Python's answer to indentation is: **none** — the literal is exactly what is written.
There is no stripping step. The formal grammar is
`'"""' ( !'"""' longstringitem )* '"""'` with `longstringitem: stringitem | newline`.

Physical-line rule from §2.1.2: CR, LF and CRLF are each "replaced by a single ASCII
LF ... (This is done even inside string literals.)" — normalisation happens, unlike
in Lua and Ruby but like Java and Swift.

Raw strings (`r`/`R` prefix) treat backslashes as literal characters; a raw literal
cannot end in a single backslash because the backslash would escape the closing
quote. Unrecognised escapes in a normal string are left in the result unchanged —
"Unlike in Standard C, all unrecognized escape sequences are left in the string
unchanged" — with a `SyntaxWarning` since 3.12.

Interpolation is a separate literal kind: `f`-strings (added 3.6, formalised in
PEP 701), `t`-strings (added 3.14). Note the interaction Python has to document:
"newlines are possible in triple-quoted f-strings", and expressions inside
replacement fields can themselves contain newlines and comments. That is the cost of
combining multi-line with interpolation: the tokenizer needs `FSTRING_START`,
`FSTRING_MIDDLE`, `FSTRING_END` tokens and a split of work between lexer and parser.

### 3. Lua — long brackets `[[ ]]`, `[=[ ]=]` **[read in full]**

Source: https://www.lua.org/manual/5.4/manual.html §3.1.

"Literal strings can also be defined using a long format enclosed by long brackets."
An opening long bracket of level n is `[` + n `=` + `[`; the closing bracket is the
mirror. A long literal "starts with an opening long bracket of any level and ends at
the first closing long bracket of the same level. Literals in this bracketed form can
run for several lines, **do not interpret any escape sequences**, and ignore long
brackets of any other level."

Two decisions worth copying:
- "Any kind of end-of-line sequence (CR, LF, CRLF, or newline followed by carriage
  return) is converted to a simple newline."
- "When the opening long bracket is immediately followed by a newline, the newline is
  not included in the string."

Lua has no indentation stripping at all: the delimiter is what makes the literal
closeable without escaping, and the content is byte-for-byte (modulo newline
normalisation). Lua also uses the same long-bracket form for comments, which is a
nicety EYG could not reuse since `[[` is not in its token set.

### 4. Ruby — heredocs `<<DELIM`, `<<-DELIM`, `<<~DELIM` **[read in full]**

Source: https://docs.ruby-lang.org/en/3.4/syntax/literals_rdoc.html (§ "Here Document Literals").

"The heredoc starts on the line following `<<HEREDOC` and ends with the next line that
starts with `HEREDOC`. The result includes the ending newline." So the terminator is a
line, not a delimiter pair, and the trailing newline is *included*.

Three variants, each answering a different problem:
- `<<DELIM` — content always treated as flush left; indenting the content puts those
  spaces in the value.
- `<<-DELIM` — the closing identifier may be indented, but the content is still flush
  left.
- `<<~DELIM` (squiggly) — "The indentation of the least-indented line will be removed
  from each line of the content." Empty lines and lines of only literal tabs/spaces
  are ignored when measuring the indentation; *escaped* tabs and spaces count as
  content. A tab is counted as "a sequence of one to eight spaces such that the column
  position corresponding to its end is a multiple of eight" — Ruby's tab rule, borrowed
  from Python §2.1.8's indentation rule.

Raw-ness is expressed by quoting the identifier: `<<-'EXPECTED'` disables both
interpolation and escaping. Backtick-quoted identifiers make the heredoc a shell
command (`Kernel#\``). Interpolation is `#{...}` in double-quoted strings.

Note the method-call trick Ruby documents: `<<-EXPECTED.chomp` puts the call on the
opening line.

### 5. Rust — `r"..."` and `r#"..."#`

Source: https://doc.rust-lang.org/reference/tokens.html (§ "Raw string literals").

Grammar: `RAW_STRING_LITERAL → r " RAW_STRING_CONTENT " SUFFIX? | r # n:1..=255 ^ "
RAW_STRING_CONTENT_HASHED " # n`. "Raw string literals do not process any escapes."
The body "can contain any sequence of Unicode characters other than U+000D (CR)", and
is terminated only by `"` followed by the same number of `#` that opened it.

Rust's answer to "what if the content contains the delimiter" is the variable-length
`#` escape, which is the same idea Lua's `[=[ ]=]` level solves. Rust forbids CR
inside the literal outright rather than normalising it.

### 6. C# — raw string literals `"""..."""`, optionally `$"""..."""` **[read in full]**

Source: https://learn.microsoft.com/en-us/dotnet/csharp/fundamentals/strings/raw-string-literals
and https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/tokens/raw-string

"A raw string literal is delimited by three or more double quotes. Inside the
delimiters, every character is taken literally. Quotes and backslashes don't need
escaping, and newlines are preserved as written." The docs say outright: "The C#
syntax is closest to Java's text blocks, with extra rules for variable-length
delimiters and interpolation."

Indentation: "The whitespace handling rules for raw string literals use the closing
delimiter's leading whitespace as the baseline for trimming common indentation from
all content lines, so content lines with less indentation than the closing delimiter
violate this trimming algorithm and indicate incorrect formatting." So unlike Java
(minimum over determining lines), C# fixes the baseline at the closing delimiter.

Interpolation is attached by prefixing `$` (C# 11). The delimiter length is
variable: more quotes in the run means the content may contain that many quotes.

### 7. Swift — `"""` with the closing delimiter as the indent baseline

Source: https://docs.swift.org/latest/documentation/the-swift-programming-language/lexicalstructure/ (§ "String Literals").

"A multiline string literal is surrounded by three double quotation marks ... Unlike
a single-line string literal, a multiline string literal can contain unescaped double
quotation marks, carriage returns, and line feeds. It can't contain three unescaped
double quotation marks next to each other."

"The line break after the `"""` that begins the multiline string literal isn't part of
the string. The line break before the `"""` that ends the literal is also not part of
the string." — the same convention as Java, and the same convention as Lua's
long-bracket rule.

"A multiline string literal can be indented using any combination of spaces and tabs;
this indentation isn't included in the string. The `"""` that ends the literal
determines the indentation: Every nonblank line in the literal must begin with exactly
the same indentation that appears before the closing `"""`; there's no conversion
between tabs and spaces." Line breaks are normalised to LF. A backslash at the end of
a line "omits that line break from the string. Any whitespace between the backslash
and the line break is also omitted" — explicit line joining, like Python's.

Swift's rule is stricter than Java's and simpler to state: the closing delimiter's
indentation is the amount removed, and content that is less indented is an error.

### 8. Elixir — heredocs and sigils

Source: https://hexdocs.pm/elixir/sigils.html.

"Sigils also support heredocs, that is, three double-quotes or single-quotes as
separators." Interpolation and escaping are turned off by using the uppercase sigil:
`~s` allows `\x26` and `#{...}`, `~S` allows neither. The documented motivation is
documentation strings: writing escape characters inside `@doc """..."""` "would soon
become error prone because of the need to double-escape some characters. By using
`~S`, this problem can be avoided altogether."

That is the raw-ness argument stated as a real maintenance problem: nested literals
inside documentation.

### 9. Bash / POSIX — here-documents

Source: https://pubs.opengroup.org/onlinepubs/9699919799/utilities/V3_chap02.html §2.7.4.

The delimiter is a *word*, and the here-document "shall be treated as a single word
that begins after the next NEWLINE token and continues until there is a line
containing only the delimiter" (with `<<-` allowing leading tabs). If any part of the
delimiter word is quoted, "the here-document lines shall not be expanded"; otherwise
lines are expanded for parameter expansion, command substitution and arithmetic
expansion, and behave "as the inside double-quotes".

POSIX's raw-ness is expressed by quoting the delimiter, exactly Ruby's `<<'DELIM'`.

### 10. JavaScript — template literals, and the two-values lesson

Source: https://tc39.es/ecma262/multipage/ecmascript-language-lexical-grammar.html and
https://tc39.es/proposal-template-literal-revision/.

`TemplateCharacter :: $ [lookahead ≠ {] | \ EscapeSequence | LineTerminatorSequence |
SourceCharacter but not one of ` or \ or $ or LineTerminator`. Line terminators are
allowed directly in the literal; there is no indentation stripping.

The design lesson is the *two values*: a substitution part has both a **TV** (the
cooked value) and a **TRV** (the raw value). The 2018 "Template Literal Revision"
proposal notes "LineTerminatorSequences are normalized to `<LF>` for both TV and
TRV. An explicit EscapeSequence is needed to include a `<CR>` or `<CR><LF>` sequence."
Tagged templates are what the raw value exists for: `String.raw` gets the unprocessed
text and does its own interpretation.

That is the trap for a structured editor: if a literal can be read as both cooked and
raw text, printing it back is not unique. See the decision in the ADR.

## The quasiquotation and interpolation literature

- **Alan Bawden, "Quasiquotation in Lisp"**, ACM SIGPLAN Workshop on Partial
  Evaluation and Program Manipulation (PEPM 1999).
  https://3e8.org/pub/scheme/doc/Quasiquotation%20in%20Lisp%20(Bawden).pdf —
  "Quasiquotation is the technology commonly used in Lisp to write program-generating
  programs. This paper explains how quasiquotation works, why it works well, and what
  its limitations are. A brief history of quasiquotation is included."
  The relevance for us: quasiquote is the other way to get a literal that spans
  source lines — a *quasi*-literal that is a code quotation with holes. It is what
  EYG's tagged-template idea is adjacent to, and the paper's point is that the
  benefit comes from the literal being *data*, not text. EYG already has data
  structures; a string with holes is the weaker version of that.
- **TC39, "Template Literal Revision"** — https://tc39.es/proposal-template-literal-revision/ —
  the record of why the TV/TRV split was changed, and why line terminators were
  normalised in both.
- **PEP 498, "Literal String Interpolation"** — https://peps.python.org/pep-0498/ —
  cited by the Python reference as the origin of f-strings; **PEP 701, "Syntactic
  formalization of f-strings"** — https://peps.python.org/pep-0701/ — the record of
  what f-strings cost once newlines and nesting are allowed inside them.
- **JEP 326, "Raw String Literals"** (withdrawn) — https://openjdk.org/jeps/326 —
  JEP 326's own conclusion, reported by JEP 355: "while raw string literals could
  easily span multiple lines of source code, the cost of supporting unescaped
  delimiters in their content was extreme. This limited the effectiveness of the
  feature in the multi-line use case." A raw-and-multi-line design that has to
  support its own delimiter inside its content is the expensive one.

## What the survey converges on

1. **Fat delimiters beat new quote characters.** `"""` is universal (Java, C#, Swift,
   Python, Elixir) because it lets a single `"` appear unescaped and is visually
   distinct from a normal string. Rust and Lua solve the same problem with a
   variable-length delimiter instead (`r#"..."#`, `[=[...]=]`). JEP 326's withdrawal
   is the evidence for choosing the version that does not need variable-length
   delimiters.
2. **Newlines in the literal should be normalised to LF.** Java, Swift, Lua and
   JavaScript all do it; the stated reason in every case is that the value must not
   depend on which platform the source came from. Rust instead forbids CR outright.
3. **The first newline after the opening delimiter is not part of the value.** Java,
   Swift, Lua, and Elixir all adopt this so that the content can start on its own
   line without an accidental leading `\n`.
4. **Indentation stripping needs a single, checkable rule.** Java: minimum over
   determining lines, with the closing line counting. C#: the closing delimiter's own
   indentation. Swift: the closing delimiter's indentation exactly, and less-indented
   content is an error. Ruby: the least-indented non-blank line. Python: no stripping
   at all. Every language that strips gives the *closing delimiter* a role; that is
   the opt-out mechanism users need.
5. **Escapes are processed after the layout rules.** Java states the reason
   explicitly; it is what makes `\n` usable for vertical layout without confusing the
   indentation algorithm.
6. **Interpolation is the expensive add-on.** Java declined it outright (JEP 355
   non-goal). Python's f-strings needed a separate token set and a 3.12 change to
   allow nesting. JavaScript's template literals carry two values per part. Elixir's
   answer is a sigil prefix rather than new syntax in the literal.
7. **Raw-ness is best expressed as a property of the delimiter or a prefix, not as a
   second literal kind.** Python `r`, Rust `r`, Elixir `~S`, Ruby `<<'X'`, POSIX
   quoted delimiter.

## Consequences for EYG

- EYG's IR already has a `String` node whose value is a plain string. Every design
  above that keeps the value indistinguishable from a normal literal (Java, Swift)
  lets the multi-line form reuse that node. The designs that add a *second* value
  (JavaScript's TRV) are exactly the ones that need a node of their own. So the
  choice of semantics decides whether the IR needs a new node — and the out-of-scope
  rule for this work is "no new IR node".
- The structured editor (`packages/morph`) prints the IR. If the value is a single
  string, printing is only a question of choosing a rendering, not of preserving two
  values. Uniqueness of the rendering is what the editor tests must pin down.
- The lexer in `packages/gleam_parser/src/eyg/parser/lexer.gleam` already reports
  `UnterminatedString` and `InvalidEscape` as tokens and the parser turns them into
  errors, so the unterminated-delimiter failure mode has an existing home.
- **EYG already accepts raw newlines inside an ordinary `"..."` literal.** The
  `string` lexer loop's fallthrough takes any byte, newline included, and
  `parser.gleam` turns `t.String(value)` straight into `ir.String(value)`. So
  today the multi-line case is an accident of the lexer, not a design:
  `eyg eval -c '"\n  a\n  b\n"'` (with real newlines) returns `"\n  a\n  b\n"` —
  the newlines and the indentation are kept verbatim, nothing is stripped, and
  there is no way to tell a deliberate multi-line string from a stray one. Three
  quotes in a row are lexed as `""` followed by a leftover `"` and the parser
  reports "the expression is complete but there are leftover tokens". The ADR is
  therefore about making the intent explicit and giving it the layout rules the
  survey says users expect, not about inventing a value the language cannot
  already hold.
