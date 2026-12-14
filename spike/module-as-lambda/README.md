# Spike: modules as lambdas — the module names its questions, the loader answers them

Date: 2026-12-13 · Status: runnable spike (no toolchain changes).
Run the v3 demo: `eyg run spike/module-as-lambda/v3/demo.eyg`
Run the v3 tests: `eyg run spike/module-as-lambda/v3/test.eyg` and
`eyg run spike/module-as-lambda/v3/stress.eyg` (both print `ok`).
Stress demos: `v3/cycle.eyg` (linked module cycle), `v3/effects.eyg`
(effect-performing answer).
Failing-load cases: `v2/fail.eyg`, `v3/fail.eyg`, `v4/current_fail.eyg`,
`v5/current_fail_missing.eyg`, `v5/current_fail_shape.eyg` (exit non-zero).
Run the v5 tests: `eyg run spike/module-as-lambda/v5/current_test.eyg`
(print `ok`).
v6 type-system diligence: `eyg check spike/module-as-lambda/v6/checks_good.eyg`
(exit 0); the `checks_bad_*.eyg` files are rejected by `eyg check` (exit 1);
assessment in `v6/ASSESSMENT.md`.
**Language-feature proposal:** [`PROPOSAL.md`](./PROPOSAL.md) — `extern`
declarations + link semantics with type ascriptions, IR-preserving;
demonstrated by `v5/` (proposal encoding) and `v6/` (real type-system
checking via use-site inference).
**Comparison:** externs vs effects vs FFI — semantics, IR translation,
pitfalls: `.ai-work/externs-effects-ffi.md` (internal doc).
**Terminology:** the proposal formerly said "question"; per
[`SURVEY.md`](./SURVEY.md) it is renamed **`extern`** (C precedent: declare
without define, linker supplies). The v1–v4 spikes are kept for contrast.

Conventions: **[FACT]** verified against code/behavior · **[INFERENCE]** our
reasoning · **[OPEN]** unresolved.

## 1. The corrected model (v2)

A module **names** its dependencies at the top level — it does **not specify
where implementations come from**. The naming is the module's business; the
supplying is the *loader's* business. This is the object-file/linker framing:

| C toolchain concept | This spike |
|---|---|
| Object file with undefined symbols | `v2/service.eyg` — its body uses `http` and `clock` but provides neither |
| Declared symbol table | The top-level `questions: ["http", "clock"]` list — machine-readable, the module's public statement of what it needs |
| Linker | `v2/loader.eyg` — obtains the question list, supplies an implementation for each question, and *decides where they come from* |
| Undefined-symbol error at link time | `link()` verifies the answers cover every question before constructing; a missing question aborts at load time (`fail.eyg` → `link error: undefined symbol: clock`) |
| Linked executable | The module instance returned by `link(module, answers, provided)` |

The key property, demonstrated in `v2/demo.eyg`: **the same module loaded
twice with two different answer sets produces different behavior**
(`[t=9000] Welcome, ada` vs `[t=0] MOCK ada`). Implementation injection is
the loader's decision; the module never knows.

## 2. How v2 encodes this on the current CLI

`v2/service.eyg` is the module ("object file"):

- **Top level:** `questions: ["http", "clock"]` — the named dependencies,
  a data value the loader can read. Nothing else in the file says where
  implementations come from.
- **Body:** at least two functions use the dependency names across the
  module — `fetch_greeting` uses `http`, `stamp` uses `clock`, and
  `announce` composes both. `make(answers)` binds the answers record
  (field names match the questions) so the functions close over them.

`v2/loader.eyg` is the loader ("linker"):

- `undefined(questions, provided)` — a pure check: which questions have no
  answer. Testable without effects.
- `link(module, answers, provided)` — runs the check first; on any missing
  question it `perform Abort`s with a linker-style message (a load-time
  failure, before any module code runs); otherwise it calls
  `module.make(answers)` and returns the working instance.

**[FACT]** What is still simulated: current EYG cannot inject bindings at a
module's top level, so the functions access the dependencies through the
`answers` record bound inside `make`, and the question list is a data field
rather than real declarations. The *shape* of the model — module names
questions, loader supplies and verifies answers, load-time failure on
missing ones — is faithful; the binding mechanism is not. See §5.

## 3. v3: honest symbol table, effects, and cycles

Two follow-ups after v2.

**(a) Symbol-table honesty.** v2's weakness: `provided` was a caller-written
list next to the answers record, and nothing forced the two to match. v3
encodes answers as **tagged pairs** (`v3/pairs.eyg`: `{name, answer}`), so
the loader derives the provided names *from the answers themselves*
(`provided_names` folds over the pairs, order-preserving via `!fix`). No
separate list exists anywhere. The trade-off: modules look answers up by
name (`require`) instead of destructuring a record — more boilerplate, but
the symbol table cannot drift from the answers.

**[FACT]** What still cannot be derived without toolchain support: the
question list itself (still written by the module author — free-variable
discovery does not exist, §5) and type checking of answers (pair names are
unchecked strings).

**(b) Effects and cycles.**

- `v3/effects.eyg`: an `http` answer that performs `StandardOut` before
  returning. The module works and the effect is visible in the output — the
  module's observable behavior now includes its answers' effect profile.
  EYG cannot express per-answer effect signatures here; the spike documents
  it instead (§6.3).
- `v3/cycle.eyg`: `evens.eyg` asks `odd`; `odds.eyg` asks `even`. The
  loader cannot link this in one pass — each answer only exists once the
  other module is linked. A `!fix` fixed point over the answers bundle
  resolves it: each answer is a lazy closure that re-enters the bundle via
  `self`. Verified: `is_even(4)`=yes, `is_odd(3)`=yes, `is_even(7)`=no.
  Note: each `self({})` re-entry rebuilds both instances — wasteful but
  terminating; a real linker would resolve symbols once. **[INFERENCE]**

## 4. Relation to v1 (kept for contrast)

v1 (`greeter.eyg`, `shouter.eyg`): the module declared *nothing*; the
questions existed only as free names in the body, and the destructuring
pattern at the single application site was the derived question list. The
**caller** named the dependencies.

v2: the **module itself** names its dependencies at the top level (the
`questions` list), the names are used across multiple functions rather than
one destructuring site, and verification moves to a separate **loader** that
fails the load on missing answers. v1 asked "what would a derived parameter
list look like?"; v2 asks "what does an object-file/linker module system
look like?" — the user's clarified model.

The v1 observations still hold and are not repeated here: call-site
composition, capability-bundle ergonomics (§3.2 of the file-resolution
analysis), and the CID question — a module's identity covers its questions,
not its answers **[INFERENCE]**.

## 5. Language gaps — what a real top-level version needs

The spike's `questions` list + `make(answers)` step is the closest faithful
encoding available on the current CLI, because these language features do
not exist yet:

- **[FACT] No textual `declare` / Vacant syntax.** The IR contains `Vacant`
  nodes (`packages/loam/src/loam/ir.gleam`) with **no textual syntax**
  (`guides/syntax.md` "Vacant" — produced only when a `let` is a block's
  last line). A true version would let the module write its dependencies as
  top-level `vacant` declarations — questions the loader fills — instead of
  a data field plus a `make` function. This is the core missing feature.
- **[FACT] No type-safe eval / dynamic module composition.** The loader
  cannot take a module value and inject bindings into it at runtime; there
  is no eval that constructs a module with supplied top-level bindings.
  Without it, the `make(answers)` linking step must be written by the module
  author rather than performed by the loader.
- **[FACT] No free-variable discovery.** A genuinely undeclared variable is
  a compile error, so the question list cannot be *derived* from the body
  by a tool yet; it must be written explicitly (which matches the corrected
  model anyway — the module names its dependencies).
- Minor syntax constraints hit while building (they shaped the code, not the
  idea): no zero-argument lambdas (unit-record parameters: `clock({})`); no
  list patterns in `match` (use `!list_pop`); a block is a `let` sequence
  ending in one expression.

**[OPEN]** A true top-level version needs one of: (a) textual Vacant
syntax for top-level declarations plus a loader that fills them, or (b) an
eval-level "link" operation that constructs a module with injected bindings
(the type-safe-eval discussion in roadmap item 17 is the closest roadmap
touchpoint). Both are toolchain changes, out of scope for this spike.
**Update:** these gaps are now formalized as a concrete proposal —
[`PROPOSAL.md`](./PROPOSAL.md) specifies two minimal, composable, IR-preserving
changes (`extern <name> : <type>` declaration syntax; link = verify coverage
and shapes, then fill) with desugarings onto existing IR nodes. `v5/`
demonstrates the proposed syntax (design artifacts, including type
ascriptions and identity/CID) and its runnable current-encoding equivalents.
Naming and prior art: [`SURVEY.md`](./SURVEY.md) — "question" renamed to
`extern`; design pitfalls catalogued there too.

## 6. Open problems

1. **Symbol-table honesty** — v2's caller-written `provided` list could
   drift from the answers; v3 resolves this by deriving names from tagged
   pairs (§3a). Remaining gaps: pair names are unchecked strings (no type
   checking of answers), and the questions list is still hand-written.
   **[OPEN]** (refined)
2. **Type checking of answers** — the answers' shape must be known to check
   callers; question *discovery* needs toolchain support that does not exist
   (§5). **[OPEN]**
3. **Effect typing of questions** — the stress test (§3b) confirms an
   effect-performing answer works behaviorally, but the module's effect
   profile depending on its answers cannot be expressed in EYG's effect
   types here; per-answer effect signatures remain unrepresentable.
   **[OPEN]** (refined)
4. **Recursion and cycles between modules** — `v3/cycle.eyg` demonstrates a
   cycle linked through a `!fix` fixed point over the answers bundle (§3b).
   What remains open is identity: Unison's cycle-hashing problem reappears
   when linked bundles are content-addressed. **[OPEN]** (refined)
5. **Identity** — is "module X" the questions-module, or the pair
   (questions-module, answers)? Versioning when a question is added needs a
   rule. **[OPEN]**

## Files

- `.ai-work/externs-effects-ffi.md` (repo root) — internal comparison of
  externs vs effects vs FFI (semantics, IR translation, pitfalls).
- `v6/proposed_service.eyg` — design artifact: extern syntax with
  use-site ascription-checking annotations (not runnable).
- `v6/checks_good.eyg`, `v6/checks_bad_result.eyg`, `v6/checks_bad_arity.eyg`
  — runnable real-type-system checks; `v6/ASSESSMENT.md` — gap assessment.
- `SURVEY.md` — naming recommendation (`extern`), prior art, subsequent
  research, invention-claim assessment, design pitfalls.
- `PROPOSAL.md` — the language-feature proposal (extern naming, type
  ascriptions §4, identity/CID §5, pitfalls §7, follow-up §8).
- `v5/proposed_service.eyg`, `v5/proposed_link.eyg` — proposed-syntax design
  artifacts (NOT runnable; desugaring annotations inline): `extern name :
  type` declarations, typed link, identity/CID.
- `v5/typed_loader.eyg`, `v5/identity.eyg` — runnable loaders: shape probes
  at link time; identity key over the extern table.
- `v5/current_test.eyg`, `v5/current_fail_missing.eyg`,
  `v5/current_fail_shape.eyg` — runnable equivalents; pass/fail as designed.
- `v4/proposed_service.eyg`, `v4/proposed_demo.eyg`, `v4/current_demo.eyg`,
  `v4/current_test.eyg`, `v4/current_fail.eyg` — pre-rename proposal demo.
- `v3/pairs.eyg` — tagged-pair answers encoding (`pair`, `find_answer`,
  `require`).
- `v3/service.eyg` — the module, answers as tagged pairs.
- `v3/loader.eyg` — the linker with a derived symbol table
  (`provided_names`, `undefined`, `link`).
- `v3/demo.eyg`, `v3/fail.eyg`, `v3/test.eyg` — two answer sets, missing
  question, coverage/derivation checks.
- `v3/evens.eyg`, `v3/odds.eyg`, `v3/cycle.eyg` — mutually-dependent
  modules linked via a `!fix` fixed point.
- `v3/effects.eyg`, `v3/stress.eyg` — effect-performing answer; combined
  stress tests.
- `v2/service.eyg` — the module: top-level `questions`, body functions using
  the dependency names across the module. No mention of sources.
- `v2/loader.eyg` — the linker: `undefined` (pure coverage check) and
  `link` (verify, then construct; abort on missing question).
- `v2/demo.eyg` — the same module loaded twice with two answer sets;
  different behavior proves injection is the loader's decision.
- `v2/fail.eyg` — missing question → load-time `link error: undefined
  symbol: clock`, non-zero exit.
- `v2/test.eyg` — checks: question list, multi-function usage, two answer
  sets, coverage detection. Run: `eyg run spike/module-as-lambda/v2/test.eyg`.
- `greeter.eyg`, `shouter.eyg`, `demo.eyg`, `test.eyg` (this level) — the v1
  spike, kept for contrast (§4).