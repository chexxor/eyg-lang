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

A store's checkout flow needs two things the flow itself does not own: the
payment processor that authorizes the charge, and the receipt delivery that
sends the confirmation. Which processor and which delivery are the host's
business — production links the real gateway, CI links deterministic doubles —
so the module declares both as externs and uses them as it would any other
value:

```eyg
-- checkout.eyg
extern charge : (Integer) -> String
extern send_receipt : (String) -> String

let checkout = (amount_cents, email) -> {
  let auth = charge(amount_cents)
  let body = !string_append("Receipt for ", email)
  let line = !string_append(body, !string_append(" | ", auth))
  perform StandardOut(send_receipt(line))
}

checkout(2500, "ada@example.com")
```

The module never says whether `charge` is a live gateway call, a sandbox, or a
test double. It says what `charge` must look like: callable with an `Integer`
(the amount in cents), returning a `String` (an authorization code). That
declaration table is machine-readable, and it is what the loader checks its
answers against.

Externs fit where imports and effects do not. The implementation varies per
host, so it cannot be an import: imports are content-addressed and fixed
inside the module. And a checkout that cannot charge should refuse to run at
all, not fail halfway through the flow — externs are checked at load time,
before any module code runs, while effects are a module's runtime negotiation
with its host (see [What externs are not](#what-externs-are-not) below).

## Unfilled modules fail loudly

Run the module as it stands:

```sh
eyg run checkout.eyg
```

```text
error: tried to run a todo
hint: replace the todo with an expression before running the program

→ in checkout.eyg:1
 1 | extern charge : (Integer) -> String
            ^^^^^^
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
   link error: undefined symbol: send_receipt
   ```

2. **Ascriptions** — each answer is checked against its extern's parsed
   ascription, before any module code runs and even when the module body
   never uses the extern. A function ascription must be answered with
   something callable to the ascription's depth, and its result must not
   contradict the residual type; a leaf ascription must be answered with
   something non-callable whose literal does not contradict it. A wrong
   answer fails the load:

   ```text
   link error: the answer for `charge` at 1:1 does not fit its ascription `(Integer) -> String` (found a string)
   ```

   The position is the line and character column, in the answer's own source,
   of the part that does not fit — `1:1` here because the whole answer
   `"no charge"` is the mismatch; an answer that is a lambda down to a wrong
   body points at the body's construct, not the lambda's head. The loader
   renders byte spans through the same bytes-in-characters-out walk the CLI's
   carets use, so no internal offset reaches the message.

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
import loam/link
import touch_grass/source

let answers = [
  #("charge", "(amount) -> { !string_append(\"AUTH-\", !int_to_string(amount)) }"),
  #("send_receipt", "(text) -> { !string_append(\"[sent] \", text) }"),
]

case link.plan(checkout_source, source.Inline, answers) {
  // The module linked: `filled` is the module's IR with the answers
  // substituted. The host evaluates it in its own loop - effects and all -
  // as the embedding guide describes; this page's pinning test runs it
  // through loam's tracked path, the same one `eyg run` uses.
  Ok(filled) -> ...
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
-- answer.charge
(amount) -> { !string_append("AUTH-", !int_to_string(amount)) }
```

```eyg
-- answer.send_receipt
(text) -> { !string_append("[sent] ", text) }
```

Linking `checkout.eyg` with them prints:

```text
[sent] Receipt for ada@example.com | AUTH-2500
```

## The same module, two loaders

This is where externs earn their keep: the checkout source never changes, but
two loaders link it differently. The CI loader answers with deterministic
doubles — CI must never reach a real payment processor:

```eyg
-- mock.charge
(amount) -> { !string_append("MOCK-", !int_to_string(amount)) }
```

```eyg
-- mock.send_receipt
(text) -> { !string_append("[captured] ", text) }
```

```text
[captured] Receipt for ada@example.com | MOCK-2500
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
eyg run \
  --answer 'charge=(amount) -> { !string_append("AUTH-", !int_to_string(amount)) }' \
  --answer 'send_receipt=(text) -> { !string_append("[sent] ", text) }' \
  checkout.eyg
```

```text
[sent] Receipt for ada@example.com | AUTH-2500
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