---
name: EYG overview
description: What EYG is, why it is effects-only, who it is for, and where to read next.
group: Start here
order: 5
---

# EYG overview

This page is an explanation: it says what EYG is and why it is shaped the way it
is. It is neither a tutorial nor a reference. To build something, follow the
[reading order](#reading-order) below; for precise answers, use the reference
pages it names. This page is also the hub: it links every other guide, each
with a one-line purpose.

## What EYG is

EYG - "Eat Your Greens" - is a type-safe scripting language with managed
effects, plus the toolchain around it: a CLI, a package hub, and several
runtimes. Three properties define it:

- **Everything is an expression.** There are no statements. A program is a
  tree of expressions, and the value of every binding is the last expression
  of its block. The surface is small on purpose.
- **The IR is the interface.** EYG has no official syntax. The intermediate
  representation - a minimal tree stored as content-addressed JSON - is the
  stable interface of the language, and
  [`spec/ir_suite.json`](https://github.com/CrowdHailer/eyg-lang/blob/main/spec/ir_suite.json)
  is the suite every implementation must pass. The curly-brace text you type
  is a convenience parsed into that IR; tools can target the IR directly
  without parsing anything.
- **Effects are the only channel.** A program reaches the outside world only
  by performing effects, and each runtime declares its own set of them.

The name is the thesis: every project in this toolchain introduces extra
constraints over ordinary languages and tools, and in return the systems built
on them get more guarantees. The benefit arrives later, the way eating
vegetables does.

## Why effects-only

An effect separates the **declaration** of an action (`perform ReadFile(...)`)
from its **implementation** (provided by the runner). That single split buys
four things:

1. **Portability.** The same program runs on any runtime that implements the
   effects it uses - the browser, the BEAM, an embedded host - because the
   program never touches a system call directly.
2. **Testability.** A test can record the effects a program performs, in
   order, and assert on them: that is what
   [aok](/guides/writing-tests-with-aok) does, and it only works because
   effects are the only channel.
3. **Governance.** A host policy module can decide every effect before the
   host performs it, and a refused effect leaves nothing behind. This is how
   [overlay agents](/guides/pi-codemode-agent) run EYG with a bounded reach
   into the world.
4. **Substitutability.** Runtimes may differ in how they implement an effect
   (a `Debug` effect may vary); what every implementation must share is the
   IR and the builtins. The split between the shared contract and the
   runtime-variable part is documented in the IR semantics reference.

## Who it is for

- **Practitioners** writing scripts, tools and agents that need guarantees
  about what a program can actually do to the world.
- **Embedders** adding a small, checkable scripting layer to a Gleam or
  Erlang program.
- **Implementers** building an alternative runtime or compiler against the IR
  and its suite.

It assumes you have programmed before, in any language. If you already write
Gleam, start with the [delta page](/guides/eyg-for-gleam-users) instead.

## What you can do after reading this page

- Explain what EYG is, and why its programs can only reach the world through
  effects.
- Explain the three axes of this documentation: the overview (this page), the
  syntax (the syntax reference), and the semantics (the IR semantics
  reference, which documents the IR and the effect algebra).
- Find the right guide for a task in [the doc set](#the-doc-set) below, and
  know the order to read them in.
- Install the CLI and run your first program - the
  [first program](/guides/first-program) takes five minutes.

## Non-goals

- EYG is not trying to be a formal-specification language. The IR and its
  test suite are the contract; the prose guides explain them. Where prose and
  suite disagree, the suite is right.
- The builtins are deliberately minimal and are **not** the standard library.
  A larger library of functionality lives in the `@standard` package.
- EYG is not trying to grow a large surface: no metaprogramming, no infix
  operators, a small set of keywords. If a feature needs a new effect, that is
  a language decision, not a library pull request.
- This page does not replace the reference pages it links to, and it does not
  teach the language - the tutorial does that.

## Reading order

1. **Install** the CLI: [prebuilt binary](/guides/install-a-prebuilt-binary)
   or [from source](/guides/install-from-source).
2. **First program** - the tutorial: install check, expressions, effects,
   scripts.
3. Keep the [syntax reference](/guides/eyg-syntax-guide) and the
   [builtins reference](/guides/builtins-reference) open while you build; they
   are for looking things up, not for reading end to end.
4. **Effects**: the [CLI effects reference](/guides/cli-effects-reference) for
   what the CLI can do, then [advanced effects](/guides/advanced-effects) for
   handler patterns.
5. **Testing**: [writing tests with aok](/guides/writing-tests-with-aok).
6. **Going deeper**: [file resolution](/guides/file-resolution), the
   [embedding guides](#embedding), and the [IR semantics reference](/guides/ir-semantics-reference)
   for the evaluation rules and the guarantees contract; implementers should
   read [Implementing EYG](/guides/implementing-eyg).

## The doc set

One line per guide, grouped as the website navigation groups them.

### Start here

- [install a prebuilt binary](/guides/install-a-prebuilt-binary) - how to
  install the `eyg` CLI from a prebuilt binary.
- [install from source](/guides/install-from-source) - how to compile and
  install the `eyg` CLI from source.
- [first program](/guides/first-program) - tutorial: install and write your
  first program in five minutes.
- [writing scripts](/guides/writing-scripts) - how to write scripts that run
  on your computer, including entryfiles and shebangs.
- [EYG syntax guide](/guides/eyg-syntax-guide) - reference: the text
  representation, construct by construct.
- [EYG for Gleam users](/guides/eyg-for-gleam-users) - what is different when
  you already know Gleam.

### Language

- [builtins reference](/guides/builtins-reference) - reference: every builtin
  function, with signatures.
- [file resolution](/guides/file-resolution) - how imports and relative paths
  resolve, and why modules are pure.
- [workspace modules](/guides/workspace-modules) - reference unpublished
  modules by relative path while developing.
- [Externs and link](/guides/externs-and-link) - how modules declare
  dependencies with `extern`, and how a loader supplies answers at link time.
- [json](/guides/json) - encode, decode and parse JSON with EYG.

### Effects

- [CLI effects reference](/guides/cli-effects-reference) - reference: every
  effect the CLI implements, its policy field and gate class.
- [advanced effects](/guides/advanced-effects) - handlers, state and other
  patterns.
- [explore the file system](/guides/explore-the-file-system) - list, find and
  read files with the `fs` module.
- [modifying text files](/guides/modifying-text-files) - write, append and
  patch files with the `edit` module.
- [http fetch](/guides/http-fetch) - create and dispatch HTTP requests.
- [locate me](/guides/locate-me) - answer location-specific queries from a
  script.

### Semantics

- [IR semantics reference](/guides/ir-semantics-reference) - reference: the IR
  node taxonomy, evaluation rules, effect algebra, builtins and the guarantees
  every implementation shares.
- [EYG type system reference](/guides/eyg-type-system-reference) - reference:
  the type taxonomy, inference, type variables, mismatch semantics and effect
  typing.
- [Implementing EYG](/guides/implementing-eyg) - how-to: build a runtime or
  compiler against the IR and the conformance suites.

### Tooling

- [cli](/guides/cli) - what each stream carries, and the machine-readable
  diagnostic form chosen by `--format`.
- [reading error messages](/guides/reading-error-messages) - every message
  family the tools produce, with runnable examples.
- [error index](/guides/error-index) - every corpus error with its program and
  message (generated).
- [writing tests with aok](/guides/writing-tests-with-aok) - assertions and
  ordered effect expectations.
- [managing signatories](/guides/managing-signatories) - create, protect and
  use publishing identities.
- [Pi codemode agent](/guides/pi-codemode-agent) - run a pi agent whose only
  coding tool is EYG, gated by a host policy module.

### Integrations

- [github](/guides/github) - call the GitHub API from EYG programs.
- [dnsimple](/guides/dnsimple) - call the DNSimple API from EYG programs.
- [netlify](/guides/netlify) - call the Netlify API from EYG scripts.
- [ollama](/guides/ollama) - talk to a local Ollama instance from EYG scripts.
- [tavily](/guides/tavily) - run web searches against the Tavily API.
- [vimeo](/guides/vimeo) - call the Vimeo API from EYG programs.

### Embedding

- [Embedding EYG in Gleam programs](/guides/embedding-eyg-in-gleam-programs) -
  EYG as an embedded scripting language in Gleam.
- [Embedding EYG in Erlang programs](/guides/embedding-eyg-in-erlang-programs) -
  using EYG types, effects and packages from Erlang.