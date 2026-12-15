---
name: reading_error_messages
description: How to read an EYG error message, and every message family the tools produce - parser, checker, compiler, runtime, host - each with a runnable example and its recorded output.
group: Tooling
order: 280
---

# Reading error messages

Every failing `eyg` command says the same three things, in the same place: what is wrong (`error:`),
what to do about it (`hint:`), and where it is (`→ in file:line` with the source and a caret). The
stream rules and the machine-readable encoding are in [the command line guide](/guides/cli); this page is
the other half - every message the tools can produce, what it means, and a runnable example with its
recorded output.

The messages were recorded from the development build on 2026-12-08; a released build may word things
differently until it carries these fixes. Where a message quotes a position, it is a **byte** offset
into the source; `line` and `column` in the machine form are 1-based character positions.

## Common confusions

The failures readers mix up most, each answered where it is explained:

- **Which half of a type mismatch is the requirement?** The first. `Integer required, String
  supplied` means the position needs an `Integer` and the value at the caret is a `String`. The
  frame site at the bottom says where the requirement came from.
- **Is `?a.element` an inference number?** No. `?` names a type the checker cannot pin down, and
  `.element` says what owns it: the element type of `a`. The hint glosses every name it uses.
  A number in a type position is a leak this guide does not carry.
- **Why does `let todo = 1 todo` complain about a keyword?** `todo` is reserved. It is never a name,
  so a declaration never shadows it and a use always reads as the keyword.
- **Is `missing variable '!no_such_thing'` about a variable?** It reads that way on purpose: a
  `!name` the builtins do not have is a `MissingBuiltin`, and the message says which builtins it
  checked. The name shape is the builtin's, not a variable's.
- **Did my program exit non-zero because it printed nothing?** Only `eyg run` applies the rule, and
  it is about the program's own effects, not its output: a program that performs no effect of its
  own gets `the program produced nothing` and exit `1`; `perform StandardOut("hi")` prints and exits
  `0`. `eval` always prints the inspected value, and `script` keeps its own exit-code protocol.
- **`error:` or `info:`?** The `severity` prefix says how to weigh it: `error:` means the command
  could not do what you asked; `info:` means the command completed and simply has a fact to tell -
  nothing went wrong and nothing needs fixing, though `eyg run` of a program that did nothing still
  exits `1` so a script can notice.
- **The caret is under the wrong token.** The caret sits on the construct to fix; the last frame
  line says where the requirement came from when the two differ. If the caret and the frame disagree
  about which line you should edit, the frame wins for the *why*, the caret for the *what*.
- **My input looks like JSON and was refused as code.** Near-IR input is refused with a message that
  says it read as IR JSON and why it failed - that is the IR-JSON fallback, not a text-syntax claim
  about your program.

## How to read a message

Every message the tools print is one entry in a list; a single failure usually prints as one block:

```sh
eyg check -c '!int_add(1, "2")'
```
```text
error: type mismatch: Integer required, String supplied
hint: the value at the caret is not the type this position needs

→ in <inline>:1
 1 | !int_add(1, "2")
                 ^^^
  in <inline>:1 (needs Integer)
```

Read it part by part:

- **`error:`** - the stage's own words. The required type is named first, then the supplied one: the
  position needs an `Integer`, and the value at the caret is a `String`.
- **`hint:`** - what to do about it, when there is an action that is not obvious from the message.
- **`→ in <inline>:1`** - the frame: which file, which line. `<inline>` is `-c` source; a file says
  the path you would type.
- **the excerpt and caret** - the source line the caret sits under, covering the bytes the failure is
  about. The caret is at the construct to fix: here, the argument `"2"`.
- **the last line, `  in <inline>:1 (needs Integer)`** - a *frame site*: where the requirement came
  from. This failure needs an `Integer` because of the `!int_add` use the caret's own line carries;
  the frame names the type the position needs. A frame line has no excerpt - the excerpt belongs to
  the one line you have to fix.

Unresolved types are named by what owns them, never by an inference number: `?a.element` is the
element type of `a`, and the hint says so (`?a.element is the element type of `a``). A type the
checker cannot name at all reads `an unknown type`.

Some failures have no position at all - an unexpected end of input, for instance. Then there is no
excerpt, only the frame row:

```sh
eyg eval -c 'let x ='
```
```text
error: unexpected end of input
hint: program must end with valid expression

→ in <inline>
```

The same list, as data, is `--format json` on standard error: one object per message with `stage`,
`severity`, `message`, `cause`, `hint`, and `sites` - each site with `role` (`primary` or `frame`),
`label`, byte `span`, `mapping`, `detail`, and 1-based `line`/`column`. [The command line guide](/guides/cli)
has the field table and how to read it from a program.

The `stage` says which part of the pipeline spoke, and with it the vocabulary below:

| stage | words come from | commands |
| --- | --- | --- |
| `parse` | the parser | `eval`, `check`, `run`, `compile` - before anything else |
| `check` | the type checker | `check` |
| `compile` | the compiler | `compile` |
| `run` | the runtime | `run`, `eval` |
| `host` | the boundary the tool runs on | any command |

## Parse failures

The parser reads tokens into one expression. Every reason says what it expected and where; the
positions are byte offsets, and the caret covers the offending token or the opener that was left
open. A parse failure stops the command before any type checking, on every command that reads source.

The shape of a parse failure, for `let x 5` - the `=` is missing, and the caret marks where it
should be:

```sh
eyg eval -c 'let x 5'
```
```text
error: expected `=` after let binding name at position 6
hint: let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`

→ in <inline>:1
 1 | let x 5
           ^
```

Every reason the parser raises:

**`UnexpectedToken`** - a token where the grammar expected something else.

```sh
eyg eval -c ')'
```
```text
error: unexpected `)` at position 0
hint: view the syntax guide
```

**`Expected`** - a token where the grammar knew what it expected: the reason carries the expectation
as data, and the message names both the missing construct and the token found in its place. The
shared raise sites attach it - a pattern position wants a name, a destructuring field wants a comma
or `}`, an argument list wants a comma or `)`, a match subject wants `{`, and so on. Reserved words
make the case clearest: `todo` is a keyword, not a name, so `let todo = 1 todo` says that the
pattern position needed a name, with `todo` named as what was found.

```sh
eyg eval -c 'let f = () -> { 1 } f(1)'
```
```text
error: expected a name or `{` to destructure, found `)` at position 9
hint: view the syntax guide

→ in <inline>:1
 1 | let f = () -> { 1 } f(1)
              ^
```

An empty parameter list is the natural way to write a nullary function in some languages, but EYG
lambdas bind at least one name - the syntax guide's *Zero-Argument Functions* section shows the
form: discard the parameter with `_`, as in `(_) -> { body }`.

**`UnexpectEnd`** - input ran out mid-expression. There is no position to point at, so there is no
caret.

```sh
eyg eval -c 'let x ='
```
```text
error: unexpected end of input
hint: program must end with valid expression
```

**`MissingEquals`** - a `let` binding without its `=`.

```sh
eyg eval -c 'let x 5'
```
```text
error: expected `=` after let binding name at position 6
hint: let bindings use the form `let name = expression`, names are lower snake_case such as `star_count`
```

**`MissingArrow`** - a function without `->` or its opening `{`.

```sh
eyg eval -c '(x) { x }'
```
```text
error: expected `->` followed by `{` in function definition at position 4
hint: functions are written as `(arg) -> { body }`
```

**`UnclosedFunctionBody`** - a function body whose `}` never arrives. The caret marks the `{` that
was left open, not where input ran out.

```sh
eyg eval -c '(x) -> { 5'
```
```text
error: unclosed function body — expected `}` to close the `{` opened at position 7
hint: every `{` in a function body must be closed with `}`
```

**`UnclosedBracket`** - a `[` or `{` never closed; same rule as above, the caret marks the opener.

```sh
eyg eval -c '[1, 2'
```
```text
error: unclosed list — expected `]` to close the `[` opened at position 0
hint: every `[` must be closed with a `]`
```

**`ExpectedEffectName`** - `perform` or `handle` not followed by an uppercase effect name.

```sh
eyg eval -c 'perform 5'
```
```text
error: expected an uppercase effect name after `perform` at position 8
hint: effect names must start with an uppercase letter, e.g. `perform Log`
```

**`ExpectedBuiltinName`** - `!` not followed by a lowercase builtin identifier.

```sh
eyg eval -c '!5'
```
```text
error: expected a builtin identifier after `!` at position 1
hint: builtins use lowercase names, e.g. `!int_add`
```

**`InvalidCidReference`** - `#` followed by something that is not a valid base32 CID.

```sh
eyg eval -c '#notacid'
```
```text
error: invalid content identifier (CID) at position 1
hint: CID references use a valid base32-encoded CID, e.g. `#bafyreig...`
```

**`InvalidReleaseVersion`** - `@name:` not followed by an integer version.

```sh
eyg eval -c '@pkg:x'
```
```text
error: expected an integer release version after `:` at position 5
hint: pin a release with `@package:N` (e.g. `@tandard:3`) or omit `:` to track the latest
```

**`InvalidImportPath`** - `import` not followed by a string literal.

```sh
eyg eval -c 'import 5'
```
```text
error: expected a string path after `import` at position 7
hint: import paths must be string literals, e.g. `import "./module.eyg.json"`
```

**`TrailingTokens`** - the expression is complete and tokens remain; EYG has no statements, so this
is usually a missing function call. A bare name between operands is a leftover token unless a
`let infix` declaration made it an operator (the syntax guide's *Infix Operators* section).

```sh
eyg eval -c '5 6'
```
```text
error: unexpected `6` at position 2 — the expression is complete but there are leftover tokens
hint: write the operation as a call (e.g. !int_add(a, b)), or declare the operator with `let infix` to write it between operands
```

**`MistypedKeyword`** - the whole input is one bare name that is one edit away from a keyword:
the name is the mistake, and the tokens after it are noise. The caret blames the name, not the
leftover. Below the edit-distance bar no candidate is offered, and the ordinary trailing-token
error stands.

```sh
eyg eval -c 'perfom log'
```
```text
error: `perfom` at position 0 — did you mean `perform`?
hint: keywords start a call, e.g. `perform Log("x")`; a bare name reads as an expression
```

**`UnboundImport`** - a bare `import` completed the block and `let` follows: the import was never
bound, and the leftover is not the mistake. The caret blames the import, not the `let`, because the
fix is the binding form the syntax guide shows - binding the import chains the lets that follow
into one expression. The trigger is narrow: only a relative `import` and only a `let` leftover; any
other leftover keeps the ordinary trailing-token error.

```sh
eyg eval -c 'import "./lib.eyg" let go = (x) -> { x }  go(1)'
```
```text
error: the import `./lib.eyg` at position 0 completed the block - `let` cannot follow an expression
hint: bind the import: `let lib = import "./lib.eyg"` - the lets that follow chain into one expression
```

**`InfixChain`** - a non-associative (`infix`) operator followed by another operator of the same
precedence: `a op b op c` has no single grouping, so the parse stops and names both operators.
Operators of different precedence nest by strength as usual, and a `name(` is a prefix application,
not an operator, so it never chains.

```sh
eyg eval -c 'let infix 6 add = (x, y) -> { !int_add(x, y) }  let infix 6 sub = (x, y) -> { !int_subtract(x, y) }  1 add 2 sub 3'
```
```text
error: `add` is non-associative, so `sub` (precedence 6) cannot follow it at position 109
hint: declare the two operators at different precedences, or group the expression with parentheses

→ in <inline>:1
 1 | let infix 6 add = (x, y) -> { !int_add(x, y) }  let infix 6 sub = (x, y) -> { !int_subtract(x, y) }  1 add 2 sub 3
                                                                                                                  ^^^
```

**`InvalidCharacter`** - a character the lexer does not know, such as a backtick.

```sh
eyg eval -c 'let x = `hi`'
```
```text
error: invalid character '`' at position 8
hint: remove or replace this character — EYG does not use it
```

**`UnterminatedStringLiteral`** - a `"` that never closes.

```sh
eyg eval -c '"abc'
```
```text
error: unterminated string literal at position 0
hint: close the string with a double-quote `"`
```

**`InvalidEscapeSequence`** - a `\` inside a string that is not one of `\n \t \r \" \\`. The caret
is at the escape itself, not at the string that holds it.

```sh
eyg eval -c '"a\q"'
```
```text
error: invalid escape sequence `\q` in string at position 2
hint: valid escapes are \n (newline), \t (tab), \r (carriage return), \" (quote), \\ (backslash)
```

**`IntegerLiteralOutOfRange`** - an integer literal outside the JavaScript safe range; the parser
refuses it where it was written rather than letting the runtime wrap it.

```sh
eyg eval -c '9007199254740993'
```
```text
error: integer literal `9007199254740993` is out of range at position 0
hint: on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)
```

**`InsideOpen`** - the parse failed while constructs were still open. The reason carries both the
failure itself and a stack of every construct open at the point of failure; the message says the
inner failure first, then names each open construct with its position, in the order the constructs
were opened. A stack can hold more than one entry - the innermost failure names the innermost
construct, the rest join the clause:

```sh
eyg eval -c '[1, [2'
```
```text
error: unclosed list — expected `]` to close the `[` opened at position 4; still open: the list opened at position 0
hint: every `[` must be closed with a `]`
```

Any failure inside an open construct carries the stack, not only the unclosed ones: a `let` where a
list element belongs gets the message `unexpected `let` at position 14; still open: the list opened at
position 8`, so the message for the two-unclosed-brackets file (`G4` in the corpus) names the
bracket that was open instead of staying silent about it. The file's second bracket was never
reached by the parser; naming it needs a recovered parse, which EYG does not do yet.

The tool tries to read input as IR JSON first - the format published modules are written in - and
falls back to the text parser when that fails. When the input is valid JSON but not a valid IR term,
the message says so and why that reading failed; otherwise a hand-written IR document that is nearly
valid would be refused as a text syntax error with nothing saying it looks like IR JSON:

```sh
eyg eval -c '{"a": 1}'
```
```text
error: unexpected `"a"` at position 1; still open: the record opened at position 0
hint: view the syntax guide; this input also reads as IR JSON, but it has no `0` field
```

The text error keeps its message and its caret - the position belongs to the text reading - and the
IR reading joins the hint, naming the field the document is written without along its path (a field
missing inside `b` reads `it has no `b.0` field`); a document whose shape is not the shape of a term
at all gets `it is not the shape of an IR term`. Input that is not valid JSON has no IR reading to
fail, and the hint is the parser's own.

## Check failures

The checker runs on `eyg check` (and inside `eyg overlay`). It prints every error it can in one
batch, each at the construct the reader has to fix: an argument that disagrees, not the whole call.
The vocabulary is eight reasons; the first is the type mismatch this page opened with.

**`TypeMismatch`** - two types disagree at one construct. The message names the **required** type
first, then the **supplied** one - the type the position needs, then the type the value at the caret
has - and the frame line says where the requirement came from: the callee's parameter, the body use
that fixed a lambda's parameter, the first element of a list. When the disagreement is that the
callee is not a function at all, the message says so instead of naming two types. The type taxonomy
and how inference names the types a mismatch can carry are the
[EYG type system reference](/guides/eyg-type-system-reference).

```sh
eyg check -c '!int_add(1, "2")'
```
```text
error: type mismatch: Integer required, String supplied
hint: the value at the caret is not the type this position needs

→ in <inline>:1
 1 | !int_add(1, "2")
                 ^^^
  in <inline>:1 (needs Integer)
```

The same failure blamed on a callee that is not a function:

```sh
eyg check -c '1(2)'
```
```text
error: Integer is not a function, so it cannot be applied
hint: only a function can be applied to arguments; Integer is not one

→ in <inline>:1
 1 | 1(2)
     ^
  in <inline>:1 (Integer)
```

**`MissingVariable`** - a name that is not bound in scope. When a bound name is close to the
mistyped one, the hint offers it instead of restating the name:

```sh
eyg check -c 'let count = 1  counnt'
```
```text
error: missing variable 'counnt'
hint: did you mean 'count'?
```

Candidates are names one edit away - two edits when the shorter name is longer than five
characters - ranked nearest first and capped at three. A wrong guess is worse than none, so below
the threshold there are no candidates and the hint stays the generic one:

```sh
eyg check -c 'missing_thing'
```
```text
error: missing variable 'missing_thing'
hint: check 'missing_thing' is defined
```

```sh
eyg check -c 'let count = 1  coutn'
```
```text
error: missing variable 'coutn'
hint: check 'coutn' is defined
```

**`MissingBuiltin`** - a `!name` the builtins do not have. It reads as a missing variable because
from the reader's side it is one, prefixed with `!`. When the name is close enough to a builtin,
the hint offers it in the form the reader types it - with the `!` prefix; below the threshold it
stays the generic check.

```sh
eyg check -c '!no_such_thing'
```
```text
error: missing variable '!no_such_thing'
hint: check the builtin '!no_such_thing' exists
```

```sh
eyg check -c '!int_ad(1)'
```
```text
error: missing variable '!int_ad'
hint: did you mean '!int_add'?
```

**`MissingReference`** - an `import` or `#cid` reference the tool cannot reach.

```sh
eyg check -c 'import "./missing.eyg"'
```
```text
error: missing reference ./missing.eyg
hint: the referenced module is not available
```

**`MissingRow`** - a record or union row that is not there: the data-structure vocabulary. An
unhandled effect has its own reason and its own vocabulary - `MissingEffect` below.

```sh
eyg check -c '{}.name'
```
```text
error: missing row 'name'
hint: the record or union is missing 'name'
```

**`MissingEffect`** - an effect the program performs and nothing in scope handles. This is the
effect vocabulary the runtime uses for the same clash: `run` on the same program says
`unhandled effect Log("x")`, and the hint is the runtime's advice verbatim, so the two stages agree
on the words and on the fix. When the label is one edit away from an effect label the checker knows
- the ones the current runtime supports - the hint offers it instead of the advice:
`perform StandrdOut("x")` reads `did you mean 'StandardOut'?`.

```sh
eyg check -c 'perform Log("x")'
```
```text
error: unhandled effect 'Log'
hint: handle this effect or run the program in a runtime that supports it
```

**`Recursive`** - an expression whose type would have to contain itself. The checker refuses it
rather than looping.

```sh
eyg check -c '(x) -> { x(x) }'
```
```text
error: Recursive
hint: this expression has a recursive type which is not supported
```

**`Todo`** - a `todo` left in the program. Checking refuses it; the caret is at the `todo`.

```sh
eyg check -c 'todo'
```
```text
error: code incomplete
hint: this expression is not yet implemented
```

**`SameTail`** - two row tails that must be different turned out to be the same variable
(`the same row tail on both sides: X and Y`). Surface syntax cannot open a row tail, so no `-c`
program produces this; it comes from the unifier when programs are checked at the IR level.

## Compile failures

`eyg compile` produces a JavaScript program that runs on its own: there is no EYG host under it.
Two things follow, and the compiler says both before it emits anything - a failing compile writes
the messages and leaves standard output empty, so a captured program is never half-written.

**`EmptyMatch`** - a `match` with no branch has no shape in the backend. The caret covers the whole
`match`, the construct you have to fix.

```sh
eyg compile -c 'match 5 {}'
```
```text
error: this match has no branch
hint: add a branch, e.g. `match x { Ok(a) -> { a } }`

→ in <inline>:1
 1 | match 5 {}
     ^^^^^^^^^^
```

**`UnsupportedEffect`** - the program performs or handles an effect the emitted runtime does not
perform. The hint names the effects it does have, and says `eyg run` is the way to use the others.

```sh
eyg compile -c 'perform NoSuchEffect(1)'
```
```text
error: NoSuchEffect is not an effect this runtime compiles
hint: compiled code has no host: the effects it can perform are Alert, Log - run this program with `eyg run` to use the effects your runtime has

→ in <inline>:1
 1 | perform NoSuchEffect(1)
     ^^^^^^^^^^^^^^^^^^^^
```

**`ImproperRecord`** - fields added onto something that is not a record (`fields can only be added
to a record`). Record literals always extend the empty record, so surface syntax cannot produce
this; it guards IR input where an extension chain can end in a non-record tail.

## Run failures

`eyg run` (and `eyg eval`) evaluate the program; when evaluation breaks, the runtime says what it
tried to do and what it met. The caret is at the construct that failed, and a failure inside an
imported module carries the call frames that reached it. A failure in the imported module's own top
level is blamed where it happened: the reason carries its position across the import, so the caret is
in the file the failure is in, not in the file that imported it.

Values inside a message are described, never dumped: a partially applied operation reads as the
operation the program wrote (`!int_add(1)`), and a value nested deeper than the renderer's cap
elides with `…`. These reasons come from the runtime itself: `eyg run` evaluates without a prior type
check, so a program `eyg check` would refuse still reaches this vocabulary here.

The shape of a run failure with frames, from an imported module that matched
nothing. The two programs are printed inline - a file-path example runs against
the input files the guide carries, so nothing outside this page is needed:

```eyg
-- c6/caller.eyg
let lib = import "./lib.eyg"
let go = (x) -> {
  lib(1)
}
go(1)
```
```eyg
-- c6/lib.eyg
let bad = (x) -> {
  match x {}
}
bad
```

```sh
eyg run c6/caller.eyg
```
```text
error: no cases matched for: 1
hint: add a matching case branch or an otherwise branch for this tag

→ in c6/lib.eyg:2
 2 |   match x {}
       ^^^^^^^^^^
  in c6/caller.eyg:3 (1)
```

Every reason the runtime raises:

**`NotAFunction`** - applying something that is not a function (`function expected got: <value>`).

```sh
eyg run -c '1(2)'
```
```text
error: function expected got: 1
hint: only functions, builtins, and partially applied operations can be called
```

**`UndefinedVariable`** - a variable undefined at evaluation (`variable undefined: <name>`).

```sh
eyg run -c 'missing_thing'
```
```text
error: variable undefined: missing_thing
hint: check the variable name or add a `let` binding before it is used
```

**`UndefinedBuiltin`** - a builtin undefined at evaluation (`builtin undefined: !<name>`).

```sh
eyg run -c '!no_such(1)'
```
```text
error: builtin undefined: !no_such
hint: check the builtin name against the builtins reference
```

**`UndefinedReference`** - a reference undefined at evaluation. The words depend on the kind:
`reference undefined: #<cid>`, `package undefined: @<name>`, `version undefined: @<name>:<n>`,
`release undefined: @<name>:<n>:<cid>`, `relative location undefined: <path>`. The CLI fetches a
reference before evaluating, so a missing module usually surfaces as an abort instead - see
[host failures and aborts](#host-failures-and-aborts) for the recorded shape.

**`Vacant`** - a `todo` that evaluation reached (`tried to run a todo`). A bare `todo` at the top of
a program evaluates to nothing at all; applied to an argument, it breaks here.

```sh
eyg run -c 'todo(1)'
```
```text
error: tried to run a todo
hint: replace the todo with an expression before running the program
```

**`NoMatch`** - a `match` whose branches all missed (`no cases matched for: <value>`).

```sh
eyg run -c 'match 5 {}'
```
```text
error: no cases matched for: 5
hint: add a matching case branch or an otherwise branch for this tag
```

**`UnhandledEffect`** - an effect performed with no handler (`unhandled effect <Label>(<value>)`).
The checker raises the same clash at check time in the same vocabulary - `MissingEffect` in
[check failures](#check-failures) - so a program fails both stages in the same words. The `Abort`
label is the exception: it reads `Aborted with reason: <value>` - see
[host failures and aborts](#host-failures-and-aborts).

```sh
eyg run -c 'perform NoSuchEffect(1)'
```
```text
error: unhandled effect NoSuchEffect(1)
hint: handle this effect or run the program in a runtime that supports it
```

The value reads as the operation the program wrote, never as an internal structure:

```sh
eyg run -c 'perform Log(!int_add(1))'
```
```text
error: unhandled effect Log(!int_add(1))
hint: handle this effect or run the program in a runtime that supports it
```

**`IncorrectTerm`** - a value of the wrong shape for an operation (`unexpected term, expected: <t>
got: <value>`). The value the operation received is named, so the message points at the term that
broke:

```sh
eyg run -c 'let ok = "x" !int_add(ok, 1)'
```
```text
error: unexpected term, expected: Integer got: "x"
hint: check the value passed to this operation has the expected shape
```

An effect that takes no argument receives a record as `an empty record`:

```sh
eyg run -c 'perform Now({a: 1})'
```
```text
error: unexpected term, expected: an empty record got: {a: 1}
hint: check the value passed to this operation has the expected shape
```

**`MissingField`** - selecting or overwriting a record field that is not there
(`record <value> has no field: <label>`). The message names the record that broke, not only the
missing field, so you can see what the record actually holds:

```sh
eyg run -c '{}.nope'
```
```text
error: record {} has no field: nope
hint: check the record contains this field before selecting or overwriting it
```

```sh
eyg run -c 'let r = {name: "x"}  r.age'
```
```text
error: record {name: "x"} has no field: age
hint: check the record contains this field before selecting or overwriting it
```

**`Unrepresentable`** - an integer outside the safe range for the runtime (`integer out of range`);
the program computed a value no target can hold.

```sh
eyg run -c '!int_multiply(4503599627370496, 2)'
```
```text
error: integer out of range
hint: on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)
```

## When a program produced nothing

`eyg run` exits non-zero even when the program did not crash: a program that ran to completion
without performing one effect of its own had nothing to show, and a silent success is indistinguishable
from a program that was compiled down to nothing. The message is an `info`, not an `error` - nothing
went wrong and nothing needs attention, the program did not fail - but the exit code is non-zero, so a
script can notice.

```sh
eyg run -c '!int_add(1)(2)'
```
```text
info: the program produced nothing
hint: the program performed no effect, so it had nothing to show - print a value with perform StandardOut, or perform another effect
```

The same message as data:

```sh
eyg run --format json -c '!int_add(1)(2)'
```
```text
[{"stage":"run","severity":"info","message":"the program produced nothing","cause":null,"hint":"the program performed no effect, so it had nothing to show - print a value with perform StandardOut, or perform another effect","sites":[]}]
```

The rule is about the program's own effects, not about what reached standard output: a program that
performed an effect - even one that writes nothing - exits 0 as before. Module resolution is not the
program's own effect either: a program that only names a package has still done nothing itself.

## Host failures and aborts

Two families live outside the pipeline: failures of the boundary the tool runs on, and the runtime's
abort channel.

**Host failures** are words from a boundary with no position to name - reading a file, a hub call.
They carry the boundary's own `error:` and `hint:` rows, with no caret. The hint is chosen per cause:
a file that exists but is not valid UTF-8 is told to save it as UTF-8, not to check the path. In the
machine form they are one `host`-stage message with `sites: []`, and the boundary's words are
decoded back into the container's own fields - the message without its `error:` decoration, the hint
in a field of its own - so a tool reads one kind of thing:

```sh
eyg run /nonexistent-file.eyg
```
```text
error: no such file: /nonexistent-file.eyg
hint: check the path and that the file exists, relative to the current working directory
```

```sh
eyg check --format json /nonexistent-file.eyg
```
```text
[{"stage":"host","severity":"error","message":"no such file: /nonexistent-file.eyg","cause":null,"hint":"check the path and that the file exists, relative to the current working directory","sites":[]}]
```

**Aborts** are how the runtime stops for something only the host can answer. `perform Abort("boom")`
says the reason verbatim:

```sh
eyg run -c 'perform Abort("boom")'
```
```text
error: Aborted with reason: "boom"
hint: handle the abort effect or avoid performing it in this runtime

→ in <inline>:1
 1 | perform Abort("boom")
     ^^^^^^^^^^^^^^^^^^^^^
```

When the runtime aborts for a failure of its own - a module the program imports could not be
loaded - the message translates the loader's words into the author's vocabulary and sets them under
a `caused by:` layer. A missing import reaches the same channel:

```sh
eyg run -c 'import "./missing.eyg"'
```
```text
error: the program could not load a module it depends on
caused by: ./missing.eyg could not be read
hint: check that the module exists and the import path is correct

→ in <inline>:1
 1 | import "./missing.eyg"
     ^^^^^^^^^^^^^^^^^^^^^^
```

Both exit `1`. The `caused by:` row is the cause layer: the message says what stopped in the
vocabulary the author wrote the program in, and the cause says what broke under it. In the machine
form the cause is a `cause` field beside `message`, null when there is none.

One caveat: the abort channel is overloaded, and the tool cannot tell who performed the abort.
An abort you write yourself is quoted as written - no `caused by:` row - *unless* its text starts
with one of the loader's prefixes (`failed to read module from location: `,
`failed to parse source from location: `, `module not found for package: @`,
`failed to load module #`), which is translated the same way as a genuine loader failure.

## Link failures

A module that declares `extern`s links against answers its host supplies, and the linker checks
coverage and ascriptions before any module code runs. `eyg run --answer <name>=<source>` is the CLI's
answer surface: each `--answer` supplies one host answer, and a linked module that refuses to link
prints one of the wordings below on standard error and exits 1. The refusals still live outside the
stage table above: their position names a spot in the answer's own source, not the module file the
reader has open, so they travel as words rather than positioned diagnostics. A host that links EYG
from its own program reads them from `link.report`; the full picture, with runnable examples pinned
by a guide test, is in [Externs and link](/guides/externs-and-link). The two wordings:

- `link error: undefined symbol: <name>` - a declared extern got no answer.
- `link error: the answer for `<name>` at <line>:<column> does not fit its ascription
  `<ascription>` (found <found>)` - an answer contradicts its extern's ascription. The position is
  the line and character column, in the answer's own source, of the part that does not fit: the
  linker renders byte spans through the same bytes-in-characters-out walk the CLI's carets use, so
  no internal offset reaches the message. When the answer carries no position - an IR-JSON answer,
  say - the `at <line>:<column>` clause is absent rather than empty.

An answer that contradicts its ascription - `42` where the module ascribes a function - is refused
at link time, before any module code runs:

```eyg
-- link/checkout.eyg
extern charge : (Integer) -> String

perform StandardOut(charge(2500))
```

```sh
eyg run --answer charge=42 link/checkout.eyg
```
```text
link error: the answer for `charge` at 1:1 does not fit its ascription `(Integer) -> String` (found an integer)
```

Without `--answer` the command does not link at all: `eyg run` on a module with externs evaluates
it as it stands, and the Vacant binding refuses with the todo wording above. `--answer` repeats
once per extern, and does not combine with `--policy` yet.
