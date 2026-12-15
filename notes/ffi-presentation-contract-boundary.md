---
name: ffi-presentation-contract-boundary
description: Presentation for the owner on backlog item 6 - whether the builtin contract describes the language or the platform that runs it. All 42 @external declarations enumerated inline, the consequence of each framing, a recommendation. This page does not decide anything; the owner decides.
date: 2026-12-07
---

# Presentation: where does the contract end?

**Backlog item 6. The decision in one sentence:** is the contract the set of names a program may
write, or the set of functions a runtime is allowed to call underneath those names?

**The ask.** One sentence in `spec/builtins.json`'s `how_to_read`, and the consequences that sentence
carries. It costs no code and it gates milestone 2.

## 1. What is already written down

`spec/builtins.json` already splits the world into three lists and says what each means. Verbatim:

> `"why": "A builtin is the only place an EYG program reaches outside the IR. Its name is a bare
> string in the program, so the set of names, their types and their arity are the contract a runtime
> has to keep. This file is that contract as data. The reference interpreter, the type checker and
> the JavaScript backend each keep a table; the parity tests read this file and fail when a table no
> longer matches it."`

and, in the same file's `internal` / `backend_helpers` sections:

- `internal` - functions the reference runtime needs and a program cannot name. Today: `fixed` only.
- `backend_helpers` - `bind`, `handle`: definitions the JavaScript backend injects for the effect
  runtime, explicitly not part of the language.

Below those names sits a layer nothing regulates. Count it:

```
$ find packages -path '*/build' -prune -o -path '*/test' -prune -o -name '*.gleam' -print \
    | xargs grep -h '^@external' | wc -l
42
$ find packages -path '*/build' -prune -o -path '*/test' -prune -o -name '*.gleam' -print \
    | xargs grep -h '^@external' | awk -F'"' '{print $4}' | sort -u | wc -l
37
```

42 declarations, 37 distinct external names, in 12 files. (An earlier version of this note said 39;
that number was wrong and is corrected here.) Every one of them is listed below, so the boundary is
not an abstraction.

**The language and its runtime — 12 declarations.**

| where | external | what it is under |
| --- | --- | --- |
| `gleam_ir/src/eyg/ir/integer.gleam:14` | `isSafeInteger` | the precondition of `!int_add`, `!int_subtract`, `!int_multiply`, `!int_parse` (`builtin.gleam:71, 83, 96, 131`) |
| `gleam_interpreter/src/eyg/interpreter/ffi.gleam:26,29,32,35,38` | `registerFfi`, `readFfi`, `exportsOf`, `ffiRegistry`, `callFfi` | the host-FFI registry itself - the machinery `--ffi` and `--certificate` are built on |
| `gleam_x/src/gleam/dynamicx.gleam:7,14` | `identity` (x2) | dynamic coercion used by the CLI and the hub, not by a declared builtin |
| `gleam_x/src/gleam/stringx.gleam:19,22,29,32` | `foldGraphemes` (x2), `byte_slice_from`, `byte_slice_range` | grapheme and byte-level string operations |

**The host platform — 30 declarations.** These sit under *effects*, not under builtins: they are what
`perform ReadStdin(...)` and the CLI's terminal handling eventually reach.

| where | externals |
| --- | --- |
| `loam/src/loam/system.gleam:416, 419` | `readStdin`, `readAtOffset` |
| `loam/src/loam/internal/bun_platform.gleam:50` | `waitForRedirect` |
| `pal/src/pal/system.gleam:467, 470, 479` | `href`, `show_save_directory_picker`, `downloadFile` |
| `plinthx/src/plinthx/node/process.gleam:5, 8` | `get`, `env` |
| `plinthx/src/plinthx/node/tty.gleam:11-69` | `get`, `stdin`, `stdout`, `isTTY` (x2), `isRaw`, `setRawMode`, `resume`, `pause`, `onData`, `onText`, `onEnd`, `onError` (x2), `columns`, `rows`, `onResize` - 17 in one file |
| `gleam_cli/src/eyg/cli/tui.gleam:25, 28` | `setTimeout`, `clearTimeout` (direct `node:timers`) |
| `gleam_cli/src/eyg/cli/version.gleam:6` | `version` |
| `website/src/website/guide_highlight.gleam:83, 86` | `supportsLanguage`, `highlight` |

And a third kind, which the count misses entirely: the JavaScript the backend writes as a string.
`packages/gleam_compiler/src/eyg/compiler/js.gleam` emits `Number.isSafeInteger(result)` directly -
not a Gleam `@external`, not in any contract, and now discharged by
`packages/gleam_analysis/src/eyg/analysis/precondition.gleam` at call sites the term proves safe.

**The behaviour claim that rests on all this** is in `guides/builtins_reference.md`: "Builtins have
the same behaviour over all EYG implementations." What makes it checkable is `spec/evaluation/`: 120
fixtures across four suites, 13 of them asserting a break, 7 of those carrying a payload. That is the
whole of the evidence, and it is `checked`, bounded to those fixtures.

## 2. The three framings

### A. The contract is the language

Names, types, arity, totality, kind. Everything below is platform: the Gleam implementation, the
`@external` body, the emitted JavaScript. A platform may implement a builtin however it likes as long
as it passes the pinned cases.

- **Consequence.** The contract stays a document a program can read and a checker can use. The
  platform boundary is invisible to programs, so it needs no program-facing rule.
- **Consequence for the wording.** "Same behaviour" then means "same observable results on the pinned
  cases", and the repository has to say that out loud. It already half does; the sentence does not yet
  carry the boundary.
- **Cost.** The guarantee is exactly as strong as the fixture set, and the `@external` layer stays
  unregulated: a bug there is invisible to a program until it shows up as a wrong value.

### B. The contract is the platform

Every function reachable from a builtin's implementation is inside the contract: `isSafeInteger`,
`readStdin`, the FFI registry, all 42.

- **Consequence.** Auditing happens where bugs actually live. A new backend must declare its foreign
  boundary as part of being a backend.
- **Cost.** Target-specific facts leak into the language. `Number.isSafeInteger` is a JavaScript
  property; Erlang has bignums - `integer.gleam:15-16` literally returns `True` on that target. A
  contract that names per-target predicates stops being a language contract, and `builtins.json`'s
  own note that "a runtime may implement effects any way it likes" would have to be reversed.
- **Cost, concretely.** 42 declarations to write into a contract file, 17 of them in a terminal
  handling module that has nothing to do with builtins.

### C. Two documents, one shape

The contract names what a program may write. The platform declaration is a *separate* record, written
in the shape the repository already built for `--ffi`: a module, its exports, their arities and types
(`cli.ffi-declaration`). The runtime's own bindings get the same treatment as a user's FFI module.

- **Consequence.** The language stays clean and the platform becomes inspectable without inventing a
  mechanism: the declaration format exists, the registry exists, the parity tests exist.
- **Cost.** Someone has to write the platform's own declaration, and a second runtime then has to
  match it or declare a different one. That is work the repository does not need until a second
  backend exists.

## 3. Recommendation

**A now. C when a second backend is real. Not B.**

The reason is the evidence ladder in `notes/ffi-research.md`: nothing in the repository currently
rises above `checked`, and naming the platform in the contract would claim a precision the fixtures
do not support. Option C is the only route to a platform contract that does not bend the language
contract, and it is cheap because the declaration machinery is already built.

Say it in one sentence in `spec/builtins.json`'s `how_to_read`:

> "Same behaviour" means the pinned cases in `spec/evaluation/`. What sits below a builtin - its
> Gleam body, its `@external`, the JavaScript the backend emits - is the platform's business until a
> platform declaration exists.

Then two small fixes follow from the framing, and neither is a code change:

- `internal: [fixed]` - does it mean "runtime-private" or "not part of the language"? Those are
  different claims, and the file currently asserts the first while behaving like the second.
- `backend_helpers` - a third category, or a platform declaration in disguise? Under A it is the
  latter, and saying so is one line.

## 4. What this gates

Milestone 2 of `notes/ffi-plan.md` (generate the tables from the contract) has an undefined boundary.
If the platform is inside the contract, then generating the runtime's table from `builtins.json` is
not enough - the 42 `@external` declarations would also have to be generated from it. That is a
different project, and it is the one this decision either authorises or closes.
