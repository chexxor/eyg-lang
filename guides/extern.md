---
name: Externs and link
description: Modules declare dependencies with extern; a loader supplies answers at link time, checking coverage and ascriptions before any module code runs.
group: Language
order: 115
---

# Externs and link

An EYG module can declare the implementations it needs without saying where
they come from. `extern <name> : <type>` names a dependency and its
ascription; the module body uses the name as an ordinary value. Supplying the
implementation is the *loader's* business, not the module's — the same framing
as an object file with undefined symbols and a linker.

The examples on this page are pinned by
`packages/loam/test/loam/extern_guide_test.gleam`, which extracts them from
this file and runs them through the real loader.

## A module that names its dependencies

A greeting service needs two things it does not own: an HTTP fetch for the
greeting text and a clock for the timestamp. The module declares both, and
uses them as it would any other value:

```eyg
-- service.eyg
extern http : (Unit) -> String
extern clock : (Unit) -> Int

let fetch_greeting = (name) -> {
  !string_append(http({}), name)
}

let stamp = (message) -> {
  !string_append(!string_append("[t=", !int_to_string(clock({}))), !string_append("] ", message))
}

let announce = (name) -> {
  stamp(fetch_greeting(name))
}

announce("ada")
```

The module never says whether `http` is a live request, a recorded fixture, or
a test double. It says what `http` must look like: something callable with
`{}` that returns a `String`. That declaration table is machine-readable, and
it is what the loader checks its answers against.

## Unfilled modules fail loudly

Run the module as it stands:

```sh
eyg run service.eyg
```

```text
error: tried to run a todo
hint: replace the todo with an expression before running the program

→ in service.eyg:1
 1 | extern http : (Unit) -> String
            ^^^^
```

An `extern` desugars to a Vacant binding — the same placeholder `todo` uses —
so a module with unfilled externs cannot run, and the failure names the
condition rather than producing a wrong value. Where the implementation comes
from is decided at link time, not at authoring time.

## Linking: coverage, ascriptions, fill

A loader links a module by supplying one answer per extern; each answer is EYG
source for a value. Linking happens in a fixed order, and a module that
refuses to link never runs its code:

1. **Coverage** — every declared extern must have an answer. A missing answer
   fails the load with the linker's wording, before any module code runs:

   ```text
   link error: undefined symbol: clock
   ```

2. **Ascriptions** — each answer is checked against its extern's parsed
   ascription, before any module code runs and even when the module body
   never uses the extern. A function ascription must be answered with
   something callable to the ascription's depth, and its result must not
   contradict the residual type; a leaf ascription must be answered with
   something non-callable whose literal does not contradict it. A wrong
   answer fails the load:

   ```text
   link error: the answer for `clock` at 1:1 does not fit its ascription `(Unit) -> Int` (found a string)
   ```

   The position is the line and character column, in the answer's own source,
   of the part that does not fit — `1:1` here because the whole answer `"noon"`
   is the mismatch; an answer that is a lambda down to a wrong body points at
   the body's construct, not the lambda's head. The loader renders byte spans
   through the same bytes-in-characters-out walk the CLI's carets use, so no
   internal offset reaches the message.

   An ascription naming a type the checker does not know keeps the ordinary
   verdict — the category check (a function ascription answered with
   something callable, and vice versa), not a guess.

3. **Fill** — each answer replaces its named Vacant binding in the module's
   IR, and the filled module evaluates through the ordinary loop. References
   inside the module resolve through scope, as any import does. An extern left
   unanswered stays a todo, so an unfilled module still fails loudly.

Linking is a host operation: the host reads the module's declaration table and
supplies the answers. From a Gleam program that embeds EYG (see
[Embedding EYG in Gleam programs](/guides/embedding-eyg-in-gleam-programs)):

```gleam
import eyg/interpreter/expression
import loam/link
import touch_grass/source

let answers = [
  #("http", "(unit) -> { \"Welcome, \" }"),
  #("clock", "(unit) -> { 9000 }"),
]

case link.plan(service_source, source.Inline, answers) {
  Ok(filled) -> expression.execute(filled, [])
  // The module refused to link: link.report(failure) names the missing
  // symbol, or the answer that does not fit its ascription and where it
  // does not fit.
  Error(link.Refused(failure)) -> ...
  // The module source, or one of the answers, could not be read.
  Error(other) -> ...
}
```

The production answers above, as blocks:

```eyg
-- answer.http
(unit) -> { "Welcome, " }
```

```eyg
-- answer.clock
(unit) -> { 9000 }
```

Linking `service.eyg` with them produces:

```text
[t=9000] Welcome, ada
```

## The same module, two loaders

This is where externs earn their keep: the service source never changes, but
two loaders link it differently. The test loader answers with mocks:

```eyg
-- mock.http
(unit) -> { "MOCK " }
```

```eyg
-- mock.clock
(unit) -> { 0 }
```

```text
[t=0] MOCK ada
```

The module's dependency table is machine-readable, so a test can check
coverage up front: every extern the module declares must be answered, or the
load fails before a single line of the module runs. A module cannot
accidentally run against a partial or misshapen set of dependencies, and the
same source serves production and test without an edit.

## From the command line

`eyg run --answer <name>=<source>` is the CLI's answer surface. Each `--answer`
supplies one host answer — EYG source for a value — and repeats once per
extern. Coverage and ascriptions are checked before any module code runs, and
a refusal prints the linker's wording on standard error with exit 1:

```sh
eyg run --answer 'http=(unit) -> { "Welcome, " }' --answer 'clock=(unit) -> { 9000 }' service.eyg
```

```text
[t=9000] Welcome, ada
```

Two limits of v1. `--answer` belongs to `run`: `eval` is a pure loop, and
`script` passes its positional arguments to the script, so a runner flag there
needs a carve-out the source forms do not have yet. And `--answer` does not
combine with `--policy`: the policy path links separately, so the parser
refuses the pairing rather than dropping either flag. The refusals travel as
words, not positioned diagnostics — a refusal's position names a spot in the
answer's own source, not the module file the reader has open, so a caret would
point at the wrong text. The wordings are pinned in
[Reading error messages](/guides/reading-error-messages).

## What externs are not

- **Not effects.** Effects are a module's runtime negotiation with its host
  (see [Advanced effects](/guides/advanced-effects)); externs are load-time
  dependencies, resolved and checked before any code runs.
- **Not FFI.** Filling substitutes existing IR nodes — there is no C, no new
  runtime construct, and the module's IR is preserved.

## Status

The declaration syntax (Change A) and the loader's coverage, ascription
checking and fill (Changes B and C) are implemented. Answers are checked
against their parsed ascriptions at link time — before any module code runs,
and even for externs the module body never uses. Expressions of unknown type
(variables, applications) pass the link-time check by design; full inference
remains the checker's job. The CLI answer surface (Change D) lands `--answer`
for `eyg run`; the policy path does not take answers yet.

## Related guides

- [EYG syntax guide](/guides/eyg-syntax-guide) — the `extern` declaration in
  its full syntax context.
- [Advanced effects](/guides/advanced-effects) — when a dependency is a
  runtime negotiation rather than a load-time answer.
- [Embedding EYG in Gleam programs](/guides/embedding-eyg-in-gleam-programs)
  — running EYG from a host program, where linking happens.