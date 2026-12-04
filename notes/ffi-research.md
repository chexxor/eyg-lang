---
name: FFI research
description: How other languages cross the foreign-function boundary, and what EYG's `!builtin` mechanism should become. Research notes with sources; the decision is in `docs/world/proposed/ffi-layer.md` and the sequencing in `notes/ffi-plan.md`.
date: 2026-12-04
---

**Status:** the decision this note fed into is taken - see
`docs/world/proposed/ffi-layer.md` (accepted) and `notes/ffi-plan.md` for the milestones. The
sections below are the research, kept for its sources; where a paragraph described the old
behaviour it has been corrected in place.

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
  (`packages/gleam_cli/src/eyg/cli/check.gleam:33`), so a program that performs an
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
  the checker (`packages/gleam_cli/src/eyg/cli/check.gleam:33`), and the `decode` function is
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

**Recommendation.** A now, B for growth, C only if A is insufficient, D when the typing
work lands. A is the only option that makes every claim in this note checkable by a command.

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
| validating / type-checking / verifying an FFI | §5, §7 |
| flexible re-implementation when the default is insufficient | §2 (WASI attenuation, Gleam multi-target, Erlang fallback), §6 options B and D |
| breakage when an implementation changes | §4 |
| interaction with the effect system | §6, §7 |
| formal verification of an FFI | §5 |
| EYG's safety promises | §7 |

# 9. Open questions

1. Should the builtin set be data in `spec/` (generated) or a package in `eyg_packages/`?
2. Can an effect interface carry a *pure* entry, or does purity require a new interface kind
   in `touch_grass/interface.gleam`?
3. What is the minimal record of an implementation's identity: name + version, or CID of the
   contract plus a hub attestation?
4. Do the existing Gleam `@external` bindings in `loam` and `pal` need to be covered by the
   same contract, or are they below the language and out of scope?
5. Is arity worth removing? Every builtin is currently a curried chain of `Arity1..Arity4`,
   and `!list_fold` re-enters the interpreter with a `Partial` value (`builtin.gleam:310`).
