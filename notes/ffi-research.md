---
name: FFI research
description: How other languages cross the foreign-function boundary, and what EYG's `!builtin` mechanism should become. Research notes with sources; the decisions are `docs/world/decisions/ADR-002-ffi-two-axes.md` and the two design ADRs it is followed by (ADR-003 capability, ADR-004 performance); the sequencing is `notes/ffi-plan.md`. Sections 15-18 are the three-kind taxonomy, the evidence that builtins are a legacy capability mechanism, and the commands that pin it.
date: 2026-12-05
---

**Status:** the decision this note fed into is taken. `docs/world/proposed/ffi-layer.md` is
superseded by `docs/world/decisions/ADR-002-ffi-two-axes.md`: the contract it decided (option A)
stands, the frame around it did not. Sections 1-9 are the original research, kept for its sources;
sections 10-14 are the second axis the first pass missed.

# The axis this note was missing

The research below answers "how do languages cross a foreign boundary" as though there were one
boundary. There are two, and every language that gets the boundary right ends up with two
different mechanisms, because the two want opposite guarantees.

- **Capability FFI.** The program can do something it could not do before: read a socket, call C,
  spawn a process. Nothing is preserved. The question is *who may do it, and how narrow the
  permission is*. OCaml `external`, Idris `%foreign`, Gleam `@external`, Deno `--allow-ffi`, WASI
  WIT imports.
- **Performance FFI.** The program computes the same value faster: `!int_add` on a machine word,
  `!string_length` on a host string. Nothing is new, something is *replaced*. The question is *what
  proves the replacement computes the same thing*. GHC `RULES`, Lean `@[implemented_by]` and
  `@[csimp]`, ACL2 `mbe`, Isabelle `code_printing`, Idris `%foreign_impl` and `%transform`, Alive2.

One diagnostic question separates them:

> Does the program do something it could not do before? That is a capability.
> Does the program do the same thing faster? That is a performance replacement.

Confusing them is a soundness problem, not a style problem. A capability needs no proof of
preservation and needs a permission; a replacement needs a proof of preservation and must not be
visible in the program at all. GHC states the price of treating a replacement as an ordinary
language feature: "GHC makes absolutely no attempt to verify that the LHS and RHS of a rule have
the same meaning. That is undecidable in general, and infeasible in most interesting cases. The
responsibility is entirely the programmer's!"

EYG has one mechanism, `Builtin(identifier: String)`, and it is being asked to be both. `!int_add`
is a performance replacement written as if it were a primitive; `Debug` and `Fetch` are capabilities
the spec already says should be effects (`spec/README.md:96-110`). That misregistration is what the
successor decision fixes.

# Why this note exists

EYG's "builtins" are the only place a program touches something outside the IR. They are
named by a bare string in the IR and given meaning by three separate hand-written tables.
The question this note answers is whether that mechanism should be redesigned as an
explicit, typed, versioned foreign function interface, and what a foreign boundary costs
in guarantees. Every statement about this repository was checked by a command run in the
repository; every statement about another language cites a source.

# 1. What EYG has today

## The boundary is a string

`Builtin(identifier: String)` is one of the 21 expression nodes (`packages/gleam_ir/src/eyg/ir/tree.gleam:42`),
and its JSON form is `{"0": "b", "l": label}` (`spec/README.md`). The label is any non-empty
string without whitespace. There is no arity, no type, no version and no reference to the
implementation in the document itself.

Because the label is the whole program-visible content, a program's CID says nothing about
which implementation it expects. Two runtimes can mean different things by `!string_length`
and nothing in the program records it.

## Three tables, not one

| where | what it defines | file |
| --- | --- | --- |
| reference interpreter | behaviour, 30 names, arity constructor `Arity1..Arity4` | `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:393-433`, `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:49-55` |
| analysis | polymorphic type per name, 30 entries | `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:604-608` |
| JS compiler | source text per name, 28 clauses | `packages/gleam_compiler/src/eyg/compiler/js.gleam:215` |
| cross-runtime suite | 70 behaviour cases | `spec/evaluation/builtins_suite.json` |

The tables are not derived from each other, so they drift. Two concrete divergences, both
found by grep:

- `never` had a type in the analysis (`contextual.gleam:618`, `pure1(t.Never, q(1))`) and an
  implementation in the interpreter, but no clause in `render_builtin`, so a compiled
  program that mentions it emitted `render_break("UndefinedBuiltin", "never")`
  (`js.gleam:122-125`) where the interpreter raised `IncorrectTerm`. Fixed 2026-12-04: the
  backend now has the clause, and each side is pinned by a test. `fixed`, the internal half of
  `!fix`, is still absent from the backend - the checker does not declare it, so no program can
  name it, and the contract lists it as internal rather than as a builtin.
- `bind` and `handle` exist only in the JS compiler as runtime helpers; the interpreter
  implements the same thing with `Kontinue` frames. The two runtimes do not agree on what
  the boundary is made of.

Unknown names fail in different places and with different strength. Analysis records
`error.MissingBuiltin` in the node metadata (`contextual.gleam:477-483`), and `eyg check`
collects every metadata error and exits non-zero, so an undeclared builtin *is* rejected
before anything runs. `eyg run` never runs inference at all - `cli/run.gleam` goes straight to
`execute.block` - so the interpreter's `break.UndefinedBuiltin`
(`state.gleam:125`, `state.gleam:225`) is the fallback for a runtime without a checker. What
neither has, until `spec/builtins.json`, is a definition of "declared" that a third
implementation can read.

## There is no way to supply an implementation

`builtin.default(scope)` is the only construction of the builtin dict
(`packages/loam/src/loam/execute.gleam` calls `block.execute`, which calls
`builtin.default(scope)`). A runtime that wants a different `!int_parse` has to patch the
interpreter. Only effects are pluggable: `interface.take` narrows a harness by label
(`packages/touch_grass/src/touch_grass/interface.gleam:21-29`) and `handle` overrides a
label.

## The effect system is already the extensible boundary

`spec/README.md:96-110` states the policy: builtins must behave the same in every
implementation, the set is deliberately minimal, and "Functionality like inspecting terms
should be implemented as effects", because implementations of `Debug` are allowed to differ.

Effects already carry everything an FFI needs:

- a declared name in the IR (`Perform`/`Handle`, `tree.gleam:39-40`);
- a typed interface: `Interface(name, lift_type, lower_type, decode)`
  (`packages/touch_grass/src/touch_grass/interface.gleam:11-18`);
- the same types feed the checker: `infer.with_effects(interface.types(computer.effects()))`
  (`packages/gleam_cli/src/eyg/cli/check.gleam:35`), so a program that performs an
  ungranted effect fails *statically* with `missing row 'Log'`;
- narrowing and gating: `interface.take`, and the overlay gates `Perform` per policy
  (`packages/overlay/src/overlay/policy.gleam`);
- a host side that is a Gleam function: `computer.extrinsic` maps each effect to a
  `system.Effect` (`packages/loam/src/loam/platform/computer.gleam:53-99`), and
  `loam/sandbox.gleam` implements the same effects against an in-memory model, which is
  how tests get determinism.

The one thing effects do not have is a *purity* story. Anything through `perform` has to be
handled, and handlers take a continuation, which is awkward for `!int_add`.

## There is already an untyped FFI, below EYG

`packages/loam/src/loam/system.gleam:416` binds `readStdin` with
`@external(javascript, "./system_ffi.mjs", "readStdin")`, and `packages/pal/src/pal/system.gleam:467-479`
does the same for the browser platform. These are Gleam externals: the runtime's own FFI,
invisible to EYG programs, unverified, and outside the spec suite. Any EYG-level FFI design
has to say where these sit.

# 2. How other languages cross the boundary

The pattern is consistent: a small set of *declared* types on the boundary, plus marshalling
glue whose correctness is not checkable by the language.

- **Gleam** `@external`: "The external code written in other languages cannot be analysed and
  type checked by the Gleam compiler, making bugs and runtime errors possible." Types are
  required, and trusted. Multi-target externals give one Gleam function several
  implementations, one per target - the closest existing precedent for "a name with several
  interchangeable implementations". <https://gleam.run/documentation/externals/>
- **Java**: JNI is restricted because native code can bypass access control; the FFM API
  (JEP 454, Java 22) replaces most of it with `MemorySegment` and arenas that are bounds
  checked on every access - "spatial safety" and "temporal safety", i.e. no use-after-free.
  What cannot be checked is declared unsafe and *restricted*: invoking it warns by default
  and requires `--enable-native-access`. <https://openjdk.org/jeps/454>
- **Lua/LuaJIT**: the FFI is explicitly "not safe for use by untrusted Lua code"; the docs
  state plainly that "there's no way to detect misdeclarations of C functions, since shared
  libraries only provide symbol names, but no type information". <https://luajit.org/ext_ffi_semantics.html>
- **Haskell**: the language splits the boundary in two, `safe` and `unsafe` FFI, on a
  property nobody can infer - whether the foreign code may call back into Haskell, and
  whether the GC may run during the call. The declaration is the safety contract; GHC 8.4+
  guarantees GC never runs during an `unsafe` call. <https://downloads.haskell.org/ghc/latest/docs/users_guide/exts/ffi.html>
- **Erlang**: a NIF that crashes crashes the whole VM, so modules declare a pure Erlang
  *fallback* for every NIF, and the compiler warns when inlining might drop it
  (`-nowarn_nif_inline` exists because the compiler "may inline NIF fallbacks by accident").
  <https://www.erlang.org/doc/man/erl_nif.html>
- **Rust**: there is no Rust ABI; only the C ABI is callable, and the wrapper's agreement
  with the real signature is not checked by the compiler. Community practice is to document
  the safety requirement of every `unsafe` block by hand, because the compiler cannot check
  it. <https://doc.rust-lang.org/embedded-book/interoperability/rust-with-c.html>
- **Go** `cgo`: the C types are visible as `C.size_t`, `C.putchar`, so the boundary is typed
  by the C declarations in the preamble - but Go's garbage collector cannot see C pointers,
  which is why there is a separate rules proposal for passing pointers between Go and C
  (a GC-visible invariant the type system cannot express).
  <https://pkg.go.dev/cmd/cgo>, <https://github.com/golang/go/issues/12416>
- **Julia** `ccall`: "It is critical to exactly match the declared C type with its declaration
  in Julia. Inconsistencies can cause code that works correctly on one system to fail or
  produce indeterminate results on a different system", and "no C header files are used
  anywhere in the process of calling C functions: you are responsible for making sure that
  your Julia types and call signatures accurately reflect those in the C header file". The
  signature must be a *literal* tuple, evaluated statically - the layout has to be known at
  compile time.
  <https://docs.julialang.org/en/v1/manual/calling-c-and-fortran-code/>
- **OCaml**: the C interface manual is a list of allocation and GC-tag rules that the
  primitive writer must get right; nothing in the language checks that a `caml_alloc` call
  matches the OCaml type the caller expects.
  <https://ocaml.org/manual/5.0/intfc.html>
- **Deno / Bun**: FFI is a first-class runtime feature with an explicit type table (`i8`,
  `usize`, `buffer`, `struct`) and, in Deno, a permission flag: "FFI requires explicit
  permission using the `--allow-ffi` flag, as native code runs outside of Deno's security
  sandbox"; the best-practice list ends with "Keep the FFI interface as small as possible to
  reduce the attack surface". Bun's docs note that "when passing to an FFI function (C ABI),
  type coercion is not performed".
  <https://docs.deno.com/runtime/fundamentals/ffi/>, <https://bun.com/reference/bun/ffi/FFIType>
- **WASI**: the boundary is capability-based. A component "starts with no access to the
  outside world and can only perform operations that the host explicitly grants", and in
  WASI 0.2+ the capability surface is written in WIT and is "statically inspectable in the
  component binary itself". Handles are unforgeable; link-time capabilities are interposable,
  so a host can virtualise or attenuate one by linking a different implementation.
  <https://wasi.dev/security>, <https://github.com/WebAssembly/WASI/blob/main/docs/DesignPrinciples.md>

The lesson for EYG is the last two: the useful FFI is not "call C", it is *a declared,
narrowed, inspectable set of operations whose implementation the host chooses*, and the
type of the boundary is a fact the checker can see before anything runs.

# 3. Gradual typing at the boundary

Gradual typing (Siek & Taha, "Gradual Typing for Functional Languages", 2006) is exactly the
shape of the problem: some of a program is statically typed, part of it is `Dynamic`, and
the system inserts casts at the places where the two meet. Their result is that a fully
annotated program behaves as if it were simply typed ("type safety for fully-annotated
terms"), and the cost of dynamism is pay-as-you-go.
<https://jsiek.github.io/home/siek06gradual.pdf>

EYG is already a gradual system in one place, and that is the place where safety leaks: an
unknown builtin gets a type variable and a meta error in the node metadata
(`contextual.gleam:477-483`) instead of being rejected, and the interpreter decides later.
A foreign boundary needs the opposite default: an operation whose type is *declared* must
be checked against the declaration, and an operation with no declaration must not be usable
at all.

## What EYG already has for a checked boundary

Two pieces of machinery exist that a redesign should use rather than replace.

- **The effect row carries both sides of the boundary.** `isomorphic.Type` has
  `EffectExtend(label, #(lift, lower), tail)`
  (`packages/gleam_analysis/src/eyg/analysis/type_/isomorphic.gleam:18`) - every effect has a
  type going in and a type coming out. The harness mirrors it at runtime:
  `Interface(name, lift_type, lower_type, decode)`
  (`packages/touch_grass/src/touch_grass/interface.gleam:11-18`). The declared types are fed to
  the checker (`packages/gleam_cli/src/eyg/cli/check.gleam:35`), and the `decode` function is
  the marshalling. Nothing proves that `decode` matches `lift_type`. That single missing link
  is the whole FFI safety problem, stated in EYG's own vocabulary.
- **Selection by fit already exists.** The class-dictionary pass
  (`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`) picks an implementation
  of a class by whether it fits the head type, deterministically, and that behaviour is the
  thing proved in `formal/lean/Theorems.lean`. An FFI is the same problem one level down: a
  name, a declared shape, several candidate implementations.
- **Marshalling as a value.** `eyg_packages/aok/source/expect.eyg:12-103` builds effect codecs
  as records `{label, wrap, unwrap}` in EYG itself, and `unwrap` reports a mismatch rather than
  silently coercing. That is the pattern a foreign boundary needs: the wrapper is data, and it
  fails loudly.

The other gradual-typing lesson is about higher-order casts. `!fix` gives EYG recursion and
`!list_fold` passes EYG functions into C loops inside the interpreter. A boundary that
accepts a function argument cannot be checked without a *wrapper* that re-checks the
argument on each call. Siek & Taha's cast machinery is the design, and Haskell's safe/unsafe
split is what it looks like in a language that ships it.

# 4. What breaks when an implementation changes

This is the failure mode the user named, and it is well documented outside EYG.

- A shared library's ABI is a contract: removing a symbol, changing a parameter type or
  shifting a struct field offset are "binary ABI breaks - existing compiled consumers
  malfunction when the library is updated". The mitigation is symbol versioning: keep the
  old symbol resolvable under an old version node while new consumers link the new one
  (DPDK's ABI versioning is a worked example: "The removal of symbols generally is an ABI
  break").
  <https://doc.dpdk.org/guides/contributing/abi_versioning.html>
- CPython tried to hide implementation details in the C API and "the change broke too many
  C extensions and had to be reverted before 3.8 final release" (PEP 620). Its answer was
  the Limited API / Stable ABI (PEP 384): a *subset* of the API that is binary-compatible
  across versions, versioned by year.
  <https://peps.python.org/pep-0620/>, <https://peps.python.org/pep-0384/>
- Erlang's NIF fallback mechanism is the mirror image: the implementation may be absent, so
  the language requires a pure equivalent that keeps the program working.

EYG has no ABI, so it cannot break that way; it breaks by *meaning*. A published module is
addressed by CID, so a program's text is stable, but `!string_length`'s meaning is not
pinned anywhere. If the reference runtime's grapheme count changed, every program using it
would change behaviour with no signal in the document. That is the risk to design against:
pin the *contract*, not the name.

# 5. Verification of an FFI

Two literatures matter.

**Verified FFI.** VeriFFI (Korkut, Stark, Appel, POPL 2025) connects Coq and C by
translating Coq function types into VST function specifications; if the C side is proved to
satisfy the spec, the Coq proofs may rely on the C behaviour "even though the C
implementation might be very different". It guarantees type safety and correctness, except
termination, and it does it with language-local reasoning on each side rather than a
combined multi-language semantics. Its key technique is a "hybrid deep/shallow description"
of types - part of the type is structural, part is an opaque model.
<https://dl.acm.org/doi/10.1145/3704860>, <https://www.cs.princeton.edu/~appel/papers/VeriFFI.pdf>
Melocoton does the same for OCaml and C in Iris; CompCert's own ABI is "not specified in a
single point". <https://arxiv.org/html/2201.10280v2>

**Deep vs shallow embedding.** A deep embedding gives you syntax you can reason about; a
shallow embedding reuses the host's semantics and loses the ability to talk about it
(Gibbons, "Folding Domain-Specific Languages"; Tao et al., "Verifying Programs with Logic
and Extended Proof Rules", JAR 2024). EYG's IR is a deep embedding. Builtins are a shallow
embedding inside it - they are the parts of a program whose meaning is not in the IR. That
is precisely why nothing in `formal/lean/Theorems.lean` can say anything about them: the
mirror has no model of `!int_add` to reason about, for the same reason
`docs/world/decisions/surface-ir-bridge.md` says there is no theorem connecting text to IR.

What EYG can do now, without Lean:

1. a contract in `spec/` that every implementation must satisfy - this is exactly what
   `spec/evaluation/builtins_suite.json` is, and it is already the "tests for features to
   encourage valid alternative implementations" (`spec/README.md:1-3`);
2. the hub recording, next to a published module, what was checked (the
   `release-attestation` proposal) - an attestation is the non-proof version of VeriFFI's
   "the user proves the C satisfies the spec";
3. a generated table: the contract as data, from which the interpreter's behaviour, the
   analysis's types and the compiler's shims are all derived, so the three cannot drift.

Concretely, parity is measured today:

- the interpreter runs `core_suite.json`, `builtins_suite.json` and `effects_suite.json`
  (`packages/gleam_interpreter/test/eyg/interpreter_test.gleam:173`) - 27, 70 and 10 cases;
- the compiler runs every `spec/*_suite.json` file and *evaluates* the JavaScript it emits in a
  browser to compare the result
  (`packages/gleam_compiler/test/eyg/compile/spec_test.gleam:152-175`);
- the hub records what it checked about a module - the `attestation-record` proposal in
  `docs/world/proposed/attestation-record.md` is the concrete version of "store the spec the
  implementation satisfies next to the implementation".

What a proof would eventually need: a model in Lean of the boundary values (integers as
bounded, strings as UTF-8, binary as byte sequences), a statement per FFI entry of what it
computes, and a rule that an implementation is only admitted if it satisfies the statement.
The class-dictionary mirror is the template: one Lean definition per Gleam function, then a
theorem about it.

# 6. Design options for EYG

**A. One source of truth, same IR node.** Put the builtin set in `spec/` as data: name,
EYG type, arity, totality, and the suite cases. Generate the interpreter table, the
analysis types, and the JS shims from it. No IR change, no new node, no CID change. It
fixes `never`/`fixed` and makes "the type of `!int_add`" a fact rather than a parallel
hand-written guess.

**B. Effects as the FFI.** Everything beyond the tiny pure core moves to an effect with a
harness interface. This is what `spec/README.md` already says should happen, and the
machinery exists (typed lift/lower, static row check, narrowing, policy gating). Costs:
purity (`perform` needs a handler), the one-label-per-`handle` restriction
(`guides/advanced_effects.md`), and programs that must handle more labels.

**C. A `Foreign` IR node.** A node carrying name, declared type and an implementation
reference. Maximum expressiveness, minimum stability: it is a new node in the "no optional
fields" IR, so it touches every runtime, `spec/ir_suite.json`, and the hashing rules, and
`docs/world/invariants.md` and `adding-an-ir-node` make that expensive.

**D. Class dictionaries as the boundary.** EYG already spells "choose an implementation by
type" as a record of functions (`guides/class_dictionaries.md`, `notes/classes-as-records.md`).
An FFI implemented as a dictionary is pluggable by construction - pass a different record -
but the row arithmetic needed to prove the record's functions match the call site is the
same unsolved problem as in `docs/world/proposed/record-merge.md`.

**Recommendation, restated against both axes.** A is the substrate, not the answer: it makes one
source of truth for names, types and arity, which both axes read. B answers the capability axis -
`Perform` + row + handler is already a permission system. A build-time table keyed by
`(definition CID, backend)` answers the performance axis, and nothing in A-D provides it. C is wrong
for the performance axis for the reason GHC states: a rewrite inside the document is a rewrite no
one checks. D waits for the row arithmetic.

### What a contract entry has to record

| field | why it is needed | precedent |
| --- | --- | --- |
| declared type, both directions | the checker must see it before anything runs | `Interface`'s `lift_type`/`lower_type` |
| arity / currying shape | `!int_add` applied to one argument is already a partial application (`state.gleam:199-225`) | Julia's literal-tuple signature rule |
| totality | `spec/README.md` says a program without `fix` terminates, but nothing records it | Haskell's safe/unsafe FFI split |
| effect permission | whether the implementation may call back into EYG, and with which labels | Deno's `--allow-ffi`, WASI's WIT imports |
| implementation identity and version | a swap becomes a contract match, not a name collision | C symbol versioning, Erlang NIF fallbacks, CPython Limited API |

### Which guarantee each option risks

| guarantee | A generated tables | B effects | C new IR node |
| --- | --- | --- | --- |
| CID reproducibility | untouched - the IR is unchanged | untouched | changed: a new node changes every CID that uses it |
| interpreter/compiler parity | improved - both derived from one source | unchanged | must be re-established for the node |
| effect surface unchanged | yes | yes, by construction | yes, if the node lowers to `Perform` |
| unknown names rejected statically | possible, currently absent | already true for effects | possible |
| implementation swappable | not by itself | yes - `interface.take`, nested `handle` | yes, if the node carries a reference |
| provable in the Lean mirror | later, once the contract is data | later | hardest - a new node needs a new mirror |

# 7. How an FFI interacts with the effect system

The properties that matter here are the ones EYG can lose.

- **Unknown names must fail at check time.** Today `MissingBuiltin` is metadata. If the FFI
  table is generated, the checker can reject an undeclared name outright, the way a missing
  effect row already fails (`unify.gleam:203`).
- **A foreign function must not raise effects it does not declare.** Analysis can attach an
  effect row to each entry. An entry with an empty row means the implementation cannot call
  back into EYG - Haskell's `safe`/`unsafe` distinction, restated for EYG.
- **Re-implementation must be a contract match, not a name swap.** An implementation
  reference belongs in the program: `!string_length` resolved against a named, versioned
  contract. Narrowing (`interface.take`) and policy gating are the existing mechanism for
  *withholding* a capability; a runtime substituting an implementation must be prevented
  from silently widening it.
- **Totality is per entry.** `spec/README.md` already notes that a program without `fix`
  terminates, and that tracking builtin use is possible. A generated table can carry the
  flag, and a checker can report "this program may not terminate" instead of leaving it as
  a comment in a README.
- **Concurrency.** The CEK machine evaluates effects in a determined order, and a handler
  receives a resumption. A foreign call that itself runs in parallel, or an FFI that hands
  back a continuation, breaks the order. The effect system's answer is to make every
  external operation an event in the program's effect sequence, so that ordering, and
  therefore reproducibility, is explicit. That is the same question the roadmap's
  "Concurrency research" milestone has to answer.

### Per-design, in terms of the actual nodes

| design | `Builtin` node | `Perform`/`Handle` | `system.Effect` (`packages/loam/src/loam/platform/computer.gleam:53-99`) |
| --- | --- | --- | --- |
| A - generated tables | unchanged, still `ir.Builtin(name)` | untouched | untouched: implementations stay Gleam functions behind `extrinsic` |
| B - effects as FFI | unused for foreign operations | every call is a `Perform`, so every call needs a handler in scope or a `handle` wrapper | the natural home: each entry becomes one `computer.Effect` variant with a decode |
| C - `Foreign` node | replaced | the node would lower to `Perform`, or bypass it and lose the row check | needs a new variant or a direct host call, which is exactly where the guarantee is lost |

Option C is the only one where a program can reach the host without the effect row knowing
about it. That is why it is the last resort.

# 8. Coverage of the original request

| asked for | section |
| --- | --- |
| how EYG implements FFI now, builtins | §1 |
| gradual typing at the boundary | §3 |
| validating / type-checking / verifying an FFI | §5, §7, §11 |
| flexible re-implementation when the default is insufficient | §2 (WASI attenuation, Gleam multi-target, Erlang fallback), §6 options B and D, §10 |
| breakage when an implementation changes | §4 |
| interaction with the effect system | §6, §7, §13 |
| formal verification of an FFI | §5, §11, §12 |
| EYG's safety promises | §7, §12 |

# 9. Open questions

1. Should the builtin set be data in `spec/` (generated) or a package in `eyg_packages/`?
   **Answered: data in `spec/`.** A contract a second runtime cannot read is not a contract; a
   package needs the parser, the CLI and the hub to resolve. See the decision section of
   `docs/world/proposed/ffi-layer.md`.
2. Can an effect interface carry a *pure* entry, or does purity require a new interface kind in
   `touch_grass/interface.gleam`?
   **Answered: it can, and no new kind is needed.** Purity in EYG is not a property of the
   operation, it is a property of who handles it. The host is the outermost handler: an unhandled
   `Perform` is caught at `packages/loam/src/loam/execute.gleam:75-84`, cast through the harness and
   the continuation resumed; `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263` is what
   happens when there is no handler at all. `!int_add` is an operation whose handler is installed
   before the program runs. Swapping an implementation means linking a different root handler.
3. What is the minimal record of an implementation's identity: name + version, or the CID of the
   contract plus a hub attestation? **Still open.** It is the same question as
   `docs/world/proposed/release-attestation.md`, and the answer depends on the evidence tier chosen
   per entry (§11).
4. Do the existing Gleam `@external` bindings in `loam` and `pal` need to be covered by the same
   contract, or are they below the language and out of scope? **Still open**, blocked on deciding
   whether the contract describes the language or the platform.
5. Is arity worth removing? Every builtin is a curried chain of `Arity1..Arity4`, and `!list_fold`
   re-enters the interpreter with a `Partial` value (`builtin.gleam:310`). **Still open**, and now
   entangled with question 6.
6. Which effect row may a callback resume with? See §13. **Still open**, blocked on the
   re-entrancy field in the contract entry.
7. Can a representation change (`!int_add` on a host integer) ever be admitted without a range
   precondition? **No**, under the refinement rule in §12: the precondition is part of the entry.
   Blocked on the precision work in `notes/integer-precision-on-javascript.md`.

# 10. Definition and implementation: the replacement precedents

The performance axis has a shape every language converges on: the definition stays, an
implementation is attached to it somewhere else, and the attached thing may or may not be checked.

| mechanism | what is attached | what the tool actually checks | where the attachment lives |
| --- | --- | --- | --- |
| Lean `@[implemented_by]` | a replacement function | nothing - "the provided implementation is not checked to be equivalent to the original definition" | attribute on the declaration |
| Lean `@[csimp]` | an entry `{fromDeclName, toDeclName, thmName}` | that a theorem named `thmName` exists, and it is applied at the replacement | an environment extension, `SMap Name Entry` keyed by `fromDeclName` |
| ACL2 `mbe` | an `:exec` body beside the `:logic` body | a guard obligation `(equal exec-code logic-code)`, discharged when guards are verified | inside the definition |
| GHC `{-# RULES #-}` | a pattern and a replacement expression | the two sides have the same type; confluence and termination are not checked | a pragma, implicitly exported |
| Isabelle `code_printing` | a target-language constant for a HOL constant | nothing; a mismatch shows up as a proof of `False` via `eval` | a printing table in the theory |
| Idris `%foreign_impl` | a backend-specific specifier for a declared function | nothing - "there is no way for the machine to check this!" | a per-backend table; "the one from the last module loaded is used" |
| Erlang NIF | an Erlang fallback beside the C function | the compiler warns when inlining might drop the fallback | the module |
| WASI component | the operations the host grants | the WIT surface is "statically inspectable in the component binary itself" | the component |

Three of these are worth stealing outright:

- **Lean's csimp table is a build-time manifest keyed by the definition.** It is not part of the
  term, and it does not apply retroactively: "a `@[csimp]` theorem only affects code compiled after
  it, so code compiled before it may still call the slow definition". A `noncomputable` linter
  exists precisely because the line between "already compiled with the slow body" and "not yet" is
  real and has to be made explicit.
- **Idris keys the implementation by backend.** `%foreign` takes several specifiers, "and a code
  generator is free to choose any specifier it understands - or even ignore the specifiers
  completely and use their own approach". One definition, several implementations, selected at
  build time by the backend: exactly the `(definition CID, backend)` table the plan needs.
- **ACL2 keeps both bodies and makes equality a proof obligation at admission**, not a claim. It
  also has a debug mode that runs both: "during a `safe mode`, which is used in macroexpansion and
  evaluation of `defconst` forms, the `:logic` and `:exec` code are both evaluated and their
  equality is checked."

The pattern that matters for EYG: none of the performance mechanisms is a new IR node, and every
one of them keeps the original definition reachable. A definition whose only body is foreign is not
a definition - it is a capability, and it belongs on the other axis.

# 11. The ladder of evidence

"Verified" is not one thing. What differs is who does the work and when.

| rung | what is checked, and by whom | precedent | what it costs |
| --- | --- | --- | --- |
| trust-me | nothing; the author asserts equivalence | Lean `@[implemented_by]`, GHC `RULES`, Isabelle `code_printing`, Idris `%foreign` | cheapest; unsound by design |
| type agreement | the two sides have the same type | GHC rules "are typechecked, and must have the same type" | catches a class of errors, not the meaning |
| proof obligation at definition time | admitting the definition generates a goal the author must close | ACL2 `mbe`: guard obligations include `(equal exec-code logic-code)` | the author pays once, up front |
| proof term | a stored theorem is applied where the replacement happens | Lean `@[csimp]`, whose entry names `thmName` | the proof must exist before the swap is legal |
| bounded automation | a tool searches for a counterexample inside a bound | Alive2: it "limits resource consumption by, for example, unrolling loops up to some bound, which means there are circumstances in which it misses bugs" | automatic, but the bound is part of the claim |
| certificate | the producer ships a proof; the consumer runs a small verifier | Necula, Proof-Carrying Code, POPL 1997 | the hard work moves off-line to the producer |

PCC is the rung EYG can reach without a proof assistant, because its whole point is the split:
"the untrusted code producer must supply with the code a safety proof that attests to the code's
adherence to a previously defined safety policy. The host can then easily and quickly validate the
proof without using cryptography and without consulting any external agents." The hub is the host;
the module author is the producer. `docs/world/proposed/release-attestation.md` is the record, and
until a proof is attached to it, the honest name for it is an attestation.

EYG today is at "trust-me plus parity tests". The tests detect drift between three tables; they do
not establish that a fast body computes the same thing. Any claim stronger than that is the error
this note exists to prevent.

# 12. Refinement with a precondition, not equality

Alive2 does not check equivalence. It checks refinement: "a refinement relation is satisfied when,
for every possible input state, a _target_ function displays a subset of the behaviors of a
_source_ function. Refinement allows a transformation to remove non-determinism, but not to add it.
In the absence of undefined behaviors, refinement degenerates to simple equivalence."

That is the whole design of the performance axis. A representation change is legal when the fast
body's behaviours are a subset of the slow body's *under a precondition the checker can discharge*,
and the precondition is part of the entry rather than a comment beside it.

EYG has the pieces. `!int_add` is total on unbounded integers and partial on a host double beyond
2^53 (`notes/integer-precision-on-javascript.md`). The precondition "the result stays in range" is a
fact about the call site; where the checker cannot establish it, the EYG definition runs. An entry
that cannot state its precondition is not an optimisation, it is a different language.

# 13. Re-entrancy: the constraint every boundary states badly

The failure that actually happens is a foreign implementation calling back into the language. OCaml
documented it the hard way: "effects are incompatible with the use of callbacks from C to OCaml...
It is not possible for an effect to cross a call to caml_callback, this would instead result in an
Effect.Unhandled exception." The C frames would be inside the captured continuation, so the handler
is no longer in scope.

EYG's CEK machine has the same structure and the same exposure. A `Perform` walks the stack for a
`Delimit` frame (`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:248-263`); with no
frame the run ends in `UnhandledEffect`. `!list_fold` re-enters the interpreter with a `Partial`
builtin value carrying an explicit stack
(`packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:300-314`). Whatever row is in scope
at that point is the row the callback gets, and nobody wrote that down.

WasmFX makes the boundary a typed object: control tags are declared module-wide with their payload
and return types, and are described as "a means for writing an interface for the possible kinds of
non-local transfers of control"; the `barrier` instruction is "a catch-all handler, that handles any
control tag by invoking a trap", used so that "suspensions arising in calls to B do not pass through
A". The rule both cases show: **a boundary entry must state whether it may call back, and with
which labels.** Haskell already ships this as `safe`/`unsafe FFI`; EYG's row is the same idea with a
type. OCaml's one-shot continuations ("every captured continuation must be resumed either with a
`continue` or `discontinue` exactly once") are the other half of the same discipline.

# 14. Sources: what was checked on 2026-12-04

Every quotation above was fetched. Confirmed verbatim:

- Lean `@[implemented_by]` and `@[csimp]`: the Lean API pages, each linked to the source file and
  line range (`ImplementedByAttr.lean#L15-L66`, `CSimpAttr.lean#L40-L44`). Both quotes are verbatim.
- ACL2 `mbe`: <https://www.cs.utexas.edu/~moore/acl2/v6-3/MBE.html> - verbatim, including the
  safe-mode sentence and the note that `mbe` "can lead to non-terminating computations".
- GHC rewrite rules, Users guide 6.19.1: verbatim; the same page confirms rules are typechecked, that
  GHC does not check confluence or termination, and that with several matching rules "GHC will choose
  one arbitrarily to apply".
- OCaml effect handlers, manual 5.5 §24: the `caml_callback` sentence is verbatim, and the same page
  confirms handlers are *not* statically checked ("the compiler does not statically ensure that all
  the effects performed by the program are handled") and that continuations are one-shot.
- Idris FFI guide: `%foreign_impl` and the "there is no way for the machine to check this!" line are
  verbatim.
- Alive2, PLDI 2021 (PDF): the refinement definition and the boundedness sentence are verbatim.
- WasmFX typed-continuations explainer: the control-tag, `barrier` and legacy-module quotes are
  verbatim.
- Necula, Proof-Carrying Code, POPL 1997 (PDF): the abstract and the certification/validation split
  are verbatim.

Weaker than first stated, and corrected here:

- **Isabelle `code_printing`.** The first draft said the code generator "trusts" the mapping. The
  fetched audit overview states it directly: `code_printing` "relates constants in Isabelle/HOL to
  constants in the target programming language", and "discrepancies in behavior between the printed
  code in the target language and Isabelle/HOL leads to proofs of `False` using the `eval` method".
  Isabelle's code-generation user guide (codegen.pdf) could not be extracted by the fetch tool, so
  this rests on the audit page plus the manual reference, not on the guide's own prose.
- **Idris `%transform`.** Only the Idris 2 0.2.0 release note was reachable: "%transform directive,
  for declaring transformation rules on runtime expressions. Transformation rules are automatically
  added for top level implementations of interfaces." No manual page for it was fetched, so it is
  cited as evidence that a rewrite table exists, not for any guarantee about what it checks.
- **OCaml's C interface** (`external`, the allocation and GC rules) is cited in §2 from the manual's
  table of contents and was not re-fetched in this pass. The effect-handler page that was fetched is
  the load-bearing one.

Re-fetched on 2026-12-05, because the fallback rule became load-bearing for ADR-004:

- **Erlang NIFs** (<https://www.erlang.org/doc/man/erl_nif.html>, OTP 29.1.3). Confirmed verbatim:
  "Each NIF must have an implementation in Erlang to be invoked if the function is called before the
  NIF library is successfully loaded", the stub "can also be used as a fallback implementation if the
  NIF library lacks implementation for some OS or hardware architecture for example", "A native
  function is executed as a direct extension of the native code of the VM", and a native function
  "doing lengthy work before returning degrades responsiveness of the VM". The `-nowarn_nif_inline`
  claim in §2 is from a different page and was **not** re-fetched; treat it as unverified.

# 15. Three kinds of crossing, not two

The two-axis split in `docs/world/decisions/ADR-002-ffi-two-axes.md` is the right first cut, but it
hides a third thing. There are three ways a program reaches outside the IR, and each one is
registered - or not registered - differently.

| kind | what the program gets | where it is declared today | who controls it |
| --- | --- | --- | --- |
| **effect-shaped reach** | an operation that was not possible before (`Fetch`, `ReadFile`) | the effect row: `Perform(label)` in the IR, `interface.types(computer.effects())` in the checker, a handler in the runtime | the runtime grants a row; `interface.take` narrows it; the overlay gates it |
| **pure host primitive** | a name whose meaning is a host function (`!int_add`) | nothing - `contextual.builtins()` is a hard-coded literal the checker consults | nobody: a program cannot name a narrower set, and no artifact records which set was used |
| **performance replacement** | the same definition, computed by a different body | nowhere yet; proposed as a manifest outside the document | the build, per backend |

The middle row is the gap the capability design has to close. The effect system already answers
"what may this program do", and it answers it statically. Builtins answer it by construction: every
program gets the whole set, and the set is a Gleam literal, so there is no grant to narrow, no
version to pin, and no place to record which set a program was checked against.

That is not a cosmetic difference from the effect row. It is the difference between a capability that
is *named* and a capability that is *ambient*. The first can be audited; the second can only be
assumed.

# 16. Builtins are a legacy capability mechanism

The claim is not "builtins are a hack". It is that builtins were designed as the capability
mechanism, at a time when the author intended imperative host access rather than resumable
side-effects, and the code still shows that intent.

The evidence is the block the author commented out and annotated, in
`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`:

```
608: pub fn builtins() {
612:   // debug is an effect because the format is not fully specified
613:   // #("debug", pure1(q(0), t.String)),
616:   #("fix", fix()),
620:   // Eval is effectful and so should be an effect, does that mean that Serialize also needs to be an effect
621:   // #(
623:   //   "eval",
624:   //   t.Fun(q(0), t.EffectExtend("Eval", #(t.unit, t.unit), t.Empty), q(1)),
```

Read as a design record, three things follow:

1. **The names are capability-shaped.** `debug`, `eval`, `serialize`, `capture`, `to_javascript`,
   `encode_uri`, `base64_encode` are not arithmetic. They are host reach: print, interpret, encode,
   reflect. That is what the builtin set was for.
2. **The author moved them out on purpose.** The comments at `:612`, `:620` and `:629` ("These
   should be in EYG or effects if needed") are the same decision `spec/README.md` states as policy.
   The commented-out block is the fossil of that migration.
3. **One shape was tried for capability inside builtins.** `:623-624` types `eval` as
   `Fun(input, EffectExtend("Eval", #(unit, unit), Empty), output)` - a builtin carrying an *effect
   row*. It was written and abandoned. That is the strongest signal in the file: the builtin
   mechanism was asked to express capability, it nearly did, and the answer was to use effects instead.

The remaining set is what survived the migration: arithmetic, strings, binary, lists. That residue
is exactly the set that the *performance* axis is about - operations with a host representation that
can be replaced by a faster one under a precondition.

So the builtin table is not a third mechanism competing with effects. It is the older mechanism,
whose capability half has already been moved to effects, and whose remaining half is a performance
question with no contract attached to it.

## The residue is not pure either

Three surviving builtins call back into the interpreter, which is the property every foreign
boundary has to state explicitly and none of them do:

| builtin | file | the re-entry |
| --- | --- | --- |
| `fix` | `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam:24-27` | `do_fix` calls `state.call(... v.Partial(v.Builtin("fixed"), [builder]) ...)` |
| `fixed` | `:33-42` | `do_fixed` re-enters with an explicit `state.Stack(state.CallWith(arg, env), meta, k)` |
| `list_fold` | `:293-310` | re-enters with `v.Partial(v.Builtin("list_fold"), [v.LinkedList(rest)])` |
| `binary_fold` | `:362-379` | re-enters with `v.Partial(v.Builtin("binary_fold"), [v.Binary(rest)])` |

A builtin that resumes the machine is a capability, because it can, in principle, resume into a
program that performs. Today it resumes with whatever row happens to be in scope. That is the
"ambient grant" from §15, and it is why the capability design needs a `callbacks` field even for the
pure-looking names.

## The fast path already exists, and it is already wrong

`eyg compile` emits the arithmetic builtins as bare JavaScript:

```
js.gleam:250:  "int_add" -> "let int_add = (x) => (y) => x + y"
js.gleam:276:  "int_multiply" -> "let int_multiply = (x) => (y) => x * y"
```

The interpreter guards the same operation:

```
builtin.gleam:91: fn do_multiply(left_value, right_value, _meta, env, k) {
builtin.gleam:94:   let return = left * right
builtin.gleam:95:   case integer.is_safe(return) {
builtin.gleam:97:     False -> Error(break.Unrepresentable("int_multiply", [..]))
```

and `integer.is_safe` is itself a Gleam `@external` to JavaScript
(`packages/gleam_ir/src/eyg/ir/integer.gleam:14`).

Run both, from the repository root on 2026-12-05:

```
$ eyg eval -c '!int_multiply(4503599627370496, 2)'
error: integer out of range
hint: on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)
$ eyg compile -c 'let x = !int_multiply(4503599627370496, 2) perform StandardOut(!int_to_string(x))'
let int_multiply = (x) => (y) => x * y;
let x$0 = int_multiply(4503599627370496)(2);
```

The interpreter refuses; the emitted JavaScript does not. So the performance axis is not a future
design question: a host fast path is *already* in the compiler, unattested, with no precondition
recorded and no reference body to compare it against. Everything the performance design proposes is
the minimal machinery to make the fast path that already exists honest.

# 17. What each axis therefore needs

| axis | the mechanism | what it must carry | the example that proves it |
| --- | --- | --- | --- |
| capability | `Perform` + row + handler | a *grant*: which labels, narrowed how, checked where | `eyg check -c 'perform Log("x")'` fails with `missing row 'Log'`; `perform StandardOut("x")` checks |
| capability | granted builtin set, per entry kind | `kind: pure | reentrant | effect-shaped`, `callbacks`, a pinned contract version | `!int_add` checks against the full set; it must fail against a narrowed set, and today it cannot |
| performance | a manifest keyed by `(definition, backend)`, outside the IR | precondition, evidence tier, the pinned cases it must pass | the `int_multiply` case above: guard discharged, or fall back |

The design pages for both are
`docs/world/decisions/ADR-003-capability-ffi.md` and
`docs/world/decisions/ADR-004-performance-ffi.md`; the sequencing with worked examples is
`notes/ffi-plan.md`.

# 18. Commands run for §15-17, 2026-12-05

Each line was run from the repository root; the output is the real output.

```
$ eyg check -c 'perform StandardOut("x")'
{}                                   (exit 0)
$ eyg check -c 'perform Log("x")'
error: missing row 'Log'            (exit 1)
$ eyg check -c '!int_add(1, 2)'
Integer                             (exit 0)
$ eyg check -c '!not_a_builtin(1)'
error: missing variable '!not_a_builtin'
hint: check the builtin '!not_a_builtin' exists   (exit 1)
$ eyg eval -c '!int_add(2, 3)'
5                                   (exit 0)
$ eyg eval -c '!int_multiply(4503599627370496, 2)'
error: integer out of range         (exit 1)
$ eyg eval -c '!int_add(9007199254740992, 1)'
error: integer literal `9007199254740992` is out of range at position 9   (exit 1)
$ eyg check -c '!never({})'
error: type mismatch given: Never expected: {}   (exit 1)
$ eyg eval -c '!never({})'
error: unexpected term, expected: Never got: {}  (exit 1)
```

The last two matter for the capability design, and they are not the same error. `check` rejects the
program on types (`t.Never` is required, an object is not `Never`); `eval` only fails when the machine
reaches the call. A grant is worth having only if it is enforced in the first of the two, which is
where the row check already lives: the checker refuses names it does not know and refuses wrong
argument shapes before anything runs.

Counts, from `python3` and `grep` on the same day:

- `spec/builtins.json`: 29 entries in `builtins`, 28 with `"total": true`, 1 with `false` (`fix`);
  1 entry in `internal` (`fixed`), 2 in `backend_helpers` (`bind`, `handle`).
- `packages/gleam_compiler/src/eyg/compiler/js.gleam` `render_builtin`: 31 clauses - the 29 declared
  names plus `bind` and `handle`.
