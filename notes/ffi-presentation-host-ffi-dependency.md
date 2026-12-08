---
name: ffi-presentation-host-ffi-dependency
description: Decision brief for backlog item 15 / milestone 15 - what EYG guarantees when a published IR module names a host binding the machine running it does not have. The three candidate designs inline, the exact error wording, the recommendation, what the owner has to decide. Persuasion only: no code is shipped, and nothing here implies authorisation.
date: 2026-12-07
---

# Presentation: what does a module promise about the host it needs?

**Backlog item 15. The decision in one sentence:** when a published EYG document names a builtin the
running machine does not provide, does the run fail before it starts, at the first call, or never because
the document carried its own definition?

**Status, 2026-12-07.** Decided by `docs/world/decisions/ADR-006-host-binding-audit.md`: the grant audit
(option B) with option C's wording, and a declared arity bounded to 1..4 at the point the declaration is
read. The implementation is partial - the audit sees the declarations the invocation names, not the names
a published CID needs. Item 6 is not decided by it.

**The ask.** One sentence of policy and one error message. No code has to exist for the decision to be
made; the decision is what tells the code what to do when someone writes it.

## 1. What happens today, measured

Branch `modula`, HEAD `864e68d`, 2026-12-07, from the repository root.

| situation | what actually happens | where |
| --- | --- | --- |
| a program names a builtin the contract does not grant | `check` reports `error: missing builtin '!nope'`, one name, with the offending line | `packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam:87` |
| a `--ffi` module is given with a certificate naming an export the module does not have | the grant is refused before anything runs, and every such declaration is named at once, with the file the declaration came from and what the module exports | `packages/gleam_cli/src/eyg/cli/internal/contract.gleam:420-456,515-569` |
| a term reaches a builtin the runtime does not have | the reference machine breaks with `UndefinedBuiltin(identifier)` at the call | `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:125`, `:225` |
| the same term is compiled to JavaScript | `throw {eygBreak: {UndefinedBuiltin: exported}}` at the call | `packages/gleam_compiler/src/eyg/compiler/js.gleam:200`, `:316` |

So the machinery for the friendly answer already exists in one place. The grant-time audit is exactly
Wasmtime's `Linker` policy: check the declared imports against what the host defines, refuse before the
guest runs. It is applied only to `--ffi` modules passed on the command line, it reports one miss rather
than all of them, and it says nothing about *where a binding was expected* beyond the module path.

What is missing is the record. A CID pulled from the hub is a term. Nothing next to it says "this program
expects `!fetch` from a browser host". A consumer finds out one name at a time, at the first call site the
checker reaches.

## 2. The three candidate designs

### A. Bundle the FFI code with the IR package

The certificate - name, export, arity, type - travels with the document. The code cannot travel; a
browser-targeted module's `!jQuery` is not a thing you can ship as bytes.

- **Cost.** A second root in the CAR. The hub rejects that today: `packages/hub/src/hub/modules/bundle.gleam:13-34`
  errors "bundle must contain single root". So it is either a hub change or a second object to fetch.
- **Consequence.** The document is no longer the whole story, which the repository already accepts for the
  performance manifest (`invariant.manifest-outside-the-term`). It also means a source map, a manifest and a
  contract are three sidecars that need one container - so this is item 8's decision wearing a different hat.
- **What it cannot do.** It can never tell a consumer what *their* machine provides. Bundling states an
  expectation; it does not check one.

### B. A pre-run presence check

Collect every `ir.Builtin` name in the term, intersect with the granted set, refuse the run if anything is
missing, and list all the misses at once.

- **Cost.** One walk of the term. `check` already walks it, so the cheapest honest version is: make the
  existing grant audit report every missing name instead of the first, and extend it from "the `--ffi`
  modules on the command line" to "the names this document needs".
- **Consequence.** The guarantee is real: no run starts with a binding it cannot satisfy. This is Rust's
  link-time completeness and Wasmtime's instantiation check, at the granularity EYG already has.
- **The friction.** The term walk is the same recursion roadmap item 12 is about - a 300-element literal
  list already overflows node's stack. An audit that runs before every run inherits that problem.

### C. A startup error that says what it looked for and where

Keep the lazy failure, make the message good.

- **Cost.** Wording, plus one piece of data the grant does not currently carry: the *source* of each
  granted builtin (which `--ffi` module, which contract file). Without it the message cannot say where the
  host looked.
- **Consequence.** Node's kindness without Rust's completeness. A program that never reaches the missing
  function still runs - which is Erlang's accidental virtue, and not a bad one for a language whose modules
  are assembled from other people's code.
- **The friction.** "Startup" is doing work it cannot do: without an audit there is no moment at which the
  whole set is known, so the error arrives mid-run.

## 3. What the other languages do

Full evidence with sources in `notes/ffi-research-host-bindings.md`. The short version:

| language | when it fails | checks everything up front | what the message names |
| --- | --- | --- | --- |
| Erlang | at the call, if the NIF never loaded | no | the function, and a reason the author wrote |
| Node | at the first unresolved import | no | the specifier, the importer, the require stack |
| Python | at import or at `CDLL()` | no | the module or file, plus the OS reason |
| Rust | at link time | yes | the symbol, and how to supply it |
| WASM components | at instantiation | yes | the import name and the type mismatch |

The two designs that fail before any code runs are Rust's and Wasmtime's. The two that are kindest to the
person reading the error are Erlang's and Node's.

## 4. Recommendation

**B, worded like C, with Erlang's rule applied only where it is cheap.**

- The audit (B) is what makes the guarantee true. It already exists for `--ffi`; extending it is a
  reporting change, not a new mechanism.
- The wording (C) is what makes the failure usable. A check that fails with "builtin undefined" is not a
  friendly check.
- Erlang's rule - every native binding needs a pure fallback - is not portable to EYG, because EYG's
  builtins are one granted set rather than per-module native code. The transferable part is the timing:
  refuse the *grant* when it names something the host cannot supply, not the call.

The wording, in the CLI's existing `error:` / `hint:` shape, for the audit:

```
error: this program needs 2 host bindings that this machine does not provide
hint: '!jQuery' expects export `jQuery` (--ffi ./browser.mjs was not given);
      '!fetch' expects export `fetch` (--ffi ./browser.mjs exports 3 names, none of them `fetch`)
```

and for a single miss, keeping the current sentence and adding the source:

```
error: missing builtin '!nope'
hint: the builtin contract for this run does not grant '!nope'; this run grants 29 builtins from
      spec/builtins.json and 1 host module (--ffi ./host.mjs)
```

Two properties the wording must keep, and both come from Node's `ERR_MODULE_NOT_FOUND`: it names **every**
missing binding, not the first, and it names **where the host looked**.

## 5. What the owner actually has to decide

1. **When the failure is allowed to happen.** Before the run (B), or at the call (today's C). This is the
   whole decision; the rest follows.
2. **Is a host binding part of the contract or below it?** That is backlog item 6, and it is a prerequisite:
   if the contract is the language, then a module that names `!fetch` is naming something outside the
   language and the audit belongs in the CLI; if the contract is the platform, the audit belongs in the
   grant and `check` should not know about it.
3. **Does a published module record its host needs?** ADR-004 already decided facts about a document live
   beside it, not inside it. If the attestation record is adopted, a "requires these bindings" entry is the
   same shape and should not be designed twice.
4. **What a consumer may assume.** One sentence, in `docs/world/decisions/`, that says whether a published
   module is runnable on any EYG host or only on hosts that satisfy its declared bindings.

## 6. What this page does not claim

It does not claim the audit is cheap: it is a term walk, and the term walk has a known depth problem
(roadmap item 12). It does not claim the `--ffi` audit is wrong - it is the best thing in the repository on
this subject, and the recommendation is to extend it, not replace it. It does not decide item 6, and it
does not authorise anything.
