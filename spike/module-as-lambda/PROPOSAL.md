# Proposal: `extern` declarations + link — top-level named dependencies for EYG modules

Date: 2026-12-13 · Status: proposal (design artifact; no toolchain changes made).
**Terminology update:** this proposal formerly used the term "question";
the literature survey ([`SURVEY.md`](./SURVEY.md)) recommends **`extern`**
(C precedent: declare without define, the linker supplies the definition),
adopted here. `Vacant`/hole remains the name of the IR mechanism.
Demonstration: `v5/proposed_service.eyg`, `v5/proposed_link.eyg`
(proposed syntax, not runnable) and the runnable current-encoding
equivalents `v5/current_test.eyg`, `v5/current_fail_missing.eyg`,
`v5/current_fail_shape.eyg` (plus v4's equivalents). Background:
`README.md` §1–§6, prior art and pitfalls: `SURVEY.md`.

Conventions: **[FACT]** verified against code/behavior/sources ·
**[INFERENCE]** our reasoning · **[OPEN]** unresolved.

## 1. Summary

EYG modules should be able to **declare** their dependencies at the top level
— `extern http : (Unit) -> String` — without saying where implementations
come from, and a **loader** should supply the implementations, checking
coverage **and answer shapes**, and failing the load on any missing or
wrong-shaped answer. This proposal specifies two minimal language changes
that compose cleanly. Neither requires IR changes; the behavior is
demonstrated today by the v3/v5 encodings' runnable equivalents.

## 2. Change A — `extern <name> : <type>` declaration syntax (parser only)

### Syntax

```eyg
extern http : (Unit) -> String
extern clock : (Unit) -> Int

let fetch_greeting = (name) -> { !string_append(http({}), name) }
let stamp = (message) -> { ... }        // uses clock
let announce = (name) -> { stamp(fetch_greeting(name)) }  // uses both

{fetch_greeting, stamp, announce}
```

A top-level `extern <name> : <type>` declares a named, ascribed dependency.
The name is in scope for the whole module. The module never states where the
implementation comes from — that is the loader's decision (README §1).

### Desugaring (existing IR nodes only)

`extern <name> : <type>` desugars to a top-level **typed Vacant binding**:

| Proposed construct | Existing IR node(s) | Evidence |
|---|---|---|
| `extern <name> : <type>` | `Vacant` binding + declaration-table record | `Vacant` exists in `packages/loam/src/loam/ir.gleam`; the parser already produces it (`guides/syntax.md` "Vacant") — only textual syntax is missing |
| module body functions | `Lambda`, `Apply`, record literal | unchanged from today's EYG |
| module export | record literal | unchanged |

**[FACT]** The interpreter evaluates a `Vacant` to `Error(break.Vacant)` —
"tried to run a todo" (`packages/gleam_interpreter/src/eyg/interpreter/state.gleam`).
That is exactly the undefined-symbol condition a linker reports: a module
with unfilled externs cannot run, and the error names the condition. No
new evaluator semantics are needed for the error case.

The module-level encoding equivalent (no Vacant at all) is the v5 form —
`{externs: [{name, type}, ...], make: (answers) -> {...}}` — shown as the
whole-file desugaring in `v5/proposed_service.eyg`. Both desugarings use
existing nodes only; the Vacant form matches the object-file analogy most
directly.

### Why `extern` (naming)

Per `SURVEY.md` §1: `extern` is the only candidate whose precedent includes
both the declaration semantics (C `extern`: declare without define, linker
supplies) **and** the type ascription (C declarations are typed), and it
keeps the object-file/linker framing. "Hole" remains the name of the
desugaring target and of the technique class in the literature (Idris
`?hole`, Vélo well-typed holes).

## 3. Change B — link semantics: verify coverage, verify shapes, then fill

`link` needs **no new syntax** — it is an ordinary function application:

```eyg
let production = link(service, {
  http: (unit) -> { "Welcome, " },
  clock: (unit) -> { 9000 },
})
```

Semantics:

1. **Coverage:** read the module's extern table; every extern must have an
   answer. Missing → load-time failure: `link error: undefined symbol:
   clock`, before any module code runs (`v5/current_fail_missing.eyg`).
2. **Shapes:** each answer is checked against its extern's ascription.
   Wrong shape → load-time type error, before any module code runs
   (`v5/current_fail_shape.eyg` demonstrates the load-time failure with
   shape probes; the real implementation checks the ascribed type).
3. **Fill:** bind each answer to its extern and evaluate the module body.

**Desugaring:** today steps 1–3 are `v5/typed_loader.eyg`'s `link_typed`
(coverage via v3's `undefined`, shapes via per-extern probes). With Vacant
bindings, the fill step becomes an **IR-level substitution pass**: replace
each named `Vacant` node with the answer value's IR before evaluation — a
transform over existing nodes, not a new IR construct.

## 4. Type ascriptions (v5 addition, upgraded by v6 diligence)

Ascriptions turn the loader from a name-matcher into a checker:

- `extern http : (Unit) -> String` — the answer must be a function taking
  a unit and returning a string.
- A wrong-shaped answer (`clock: "noon"` where `(Unit) -> Int` is ascribed)
  fails **at link time**, not at first call (`v5/current_fail_shape.eyg`).
- **[FACT] v6 upgrade — the real type system checks answers, via use-site
  inference.** A dependency's type is fixed by how the module body uses it
  (`!string_append(g({}), ...)` forces `g : (Unit) -> String`); `eyg check`
  rejects wrong-shaped (`v6/checks_bad_result.eyg`) and wrong-arity
  (`v6/checks_bad_arity.eyg`) answers with exit 1, and accepts well-shaped
  ones (`v6/checks_good.eyg`). v5's probes were the stand-in; with real
  extern syntax the module body's use sites exist automatically, so
  link-time checking comes free from existing inference — no new IR nodes.
  Full capability/gap analysis: `v6/ASSESSMENT.md`.
- Remaining gaps (stated explicitly): no standalone ascription syntax in
  EYG surface syntax, so the extern *table* (runtime data) is invisible to
  the checker — checking happens where answers are passed; error messages
  for arity mismatches leak internal representation; per-answer effect
  profiles are unchecked. **[FACT]**
- Ascriptions also make the declaration table useful for **separate
  compilation** (SURVEY.md §3, ENVCAP): callers can be checked against the
  table without the implementation.

## 5. Identity and CID (v5 addition)

A module's identity covers its **extern declarations** — names and
ascriptions — **not its answers**:

- The same module linked with production vs. mock answers has one identity;
  the behavior differs, the identity does not (`v5/current_test.eyg` checks
  identity stability across answer sets).
- Adding an extern, or changing an ascription, changes the identity
  (`v5/current_test.eyg` checks both).
- **CID implication:** the module's content id covers the declaration
  table; answer sets are workspace-local decisions layered on top. This
  inverts Unison's closure-baked hashing (SURVEY.md §3; local
  `.ai-work/content-addressing-vs-unison-and-relative-imports.md`): share
  the declarations, resolve answers separately.
- Current encoding: `v5/identity.eyg` (`identity_key` over the extern
  table) — a canonical string stand-in for a CID.
- **[OPEN]** Cyclically linked module bundles (v3/cycle.eyg's `!fix`
  re-entry) and content-addressing: Unison's cycle-hashing problem
  reappears; unresolved (SURVEY.md §4).

## 6. Why no IR changes are required

Every construct maps to an existing IR node: `Vacant` (holes),
`Lambda`/`Apply` (bodies), record literals (exports, declaration tables,
answer bundles). The changes are:

- **A**: a parser rule producing existing `Vacant` nodes plus a declaration
  table (the parser already produces `Vacant` in one case).
- **B**: a library/evaluator-side fill step — a substitution pass over the
  IR plus coverage/shape checks, expressible with existing operations.

**Stated explicitly** — what this proposal does *not* claim:

- **[FACT]** Free-variable discovery does not exist: `extern` declarations
  must still be written by the module author (which matches the corrected
  model — the module names its dependencies).
- **[FACT]** Ascription checking is demonstrated with the real type system
  (v6, use-site inference), but only where a use site fixes the type —
  there is no standalone ascription syntax, and the declaration table
  itself is runtime data the checker cannot read (`v6/ASSESSMENT.md`
  gap 1). An ascription-syntax feature (parser/type-checker change,
  still IR-preserving) would close that gap.
- **[OPEN]** Whether the fill pass lives in the evaluator or in a loader
  library over parse trees is a toolchain-design question this proposal
  does not settle; either way it is IR-preserving.

## 7. Two composed minimal changes vs one large change

**Option 1 (recommended): compose A + B.**
A is parser-only; B is semantic and syntax-free. Each can land, be tested,
and be reverted independently. A alone improves the model (modules can
*declare*; unfilled declarations fail loudly). B alone is already shipped in
encoded form (v3/v5). Together they give the full object-file/linker
behavior with the smallest possible surface.

**Option 2 (rejected as a first step): one large change** — a first-class
module system where module sources are loaded with answers as a language
construct (eval-level injection baked into `import` semantics). More
convenient at the call site, but it touches the evaluator and the module
system simultaneously; it reintroduces location-based loading that the
file-resolution analysis deliberately quarantines
(`.ai-work/file-resolution-design-analysis.md` §3); and it forecloses the
composed design without evidence that the composed design is insufficient.
**[INFERENCE]**

**Recommendation: Option 1.** The two changes compose cleanly, each is
independently verifiable against the v3/v4/v5 runnable equivalents, and the
total language surface is two rules instead of a module-system redesign.

**Pitfalls considered** (SURVEY.md §6): DI's hidden-resolution pitfalls
(service locator) — avoided: externs are top-level declarations and the
loader is a plain value; modular-implicits' ambiguity/non-termination —
avoided by keeping resolution **name-keyed** (type-directed *checking* yes,
type-directed *selection* reintroduces the pitfalls); unsolved-hole error
quality — the load-time failure must name the declaration and its
ascription.

## 8. Follow-up spike: a more convenient change to consider later

Once A + B land, the most convenient next change is **type-directed answer
selection** — the modular-implicits move — but only *after* name-keyed
externs are proven, given the ambiguity pitfalls (SURVEY.md §6). Other
candidates, in rough order of convenience:

1. **Interactive hole filling** — extend the Vacant story toward Idris/Vélo
   style inspection and refinement; the loader is the non-interactive
   specialisation.
2. **Textual Vacant expression holes** — `?` inside expressions for partial
   modules (Vacant is currently only produced from trailing-`let` blocks).
3. **Free-variable discovery** — deriving the extern table from body usage
   (README §5); removes the last hand-written artifact.

## 9. Files

- `SURVEY.md` — naming recommendation, prior art, subsequent research,
  invention-claim assessment, design pitfalls.
- `.ai-work/externs-effects-ffi.md` (repo root) — internal comparison of
  externs vs effects vs FFI: semantics, IR translation, pitfalls.
- `v6/proposed_service.eyg` — design artifact: extern syntax with
  use-site ascription-checking annotations (not runnable).
- `v6/checks_good.eyg`, `v6/checks_bad_result.eyg`, `v6/checks_bad_arity.eyg`
  — runnable type-system checks; `v6/ASSESSMENT.md` — capability/gap
  assessment.
- `v5/proposed_service.eyg`, `v5/proposed_link.eyg` — proposed-syntax
  design artifacts (not runnable; desugaring annotations inline), extern
  naming, type ascriptions, identity/CID.
- `v5/typed_loader.eyg`, `v5/identity.eyg`, `v5/current_test.eyg`,
  `v5/current_fail_missing.eyg`, `v5/current_fail_shape.eyg` — runnable
  current-encoding equivalents; all pass/fail as designed on the local CLI.
- `v4/proposed_service.eyg`, `v4/proposed_demo.eyg`, `v4/current_demo.eyg`,
  `v4/current_test.eyg`, `v4/current_fail.eyg` — the pre-rename proposal
  demonstration (kept for contrast).