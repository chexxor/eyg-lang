---
name: Externs vs effects vs FFI
description: Internal comparison of the externs/link proposal, EYG effects, and the FFI work — semantics, IR translation, pitfalls. Candidate for future website documentation.
date: 2026-12-13
---

# Externs vs effects vs FFI — three declaration/implementation separations

Internal analysis doc; written so it can later be surfaced as website
documentation. Compares the three mechanisms in the EYG ecosystem that
separate a *declaration* from its *implementation*:

- **Externs** — the link proposal in `spike/module-as-lambda/`
  (`PROPOSAL.md`): modules declare `extern name : type`; a loader supplies
  implementations and fails the load on gaps.
- **Effects** — EYG's effect system: computations `perform` named effects;
  handlers supply behavior at runtime (`guides/syntax.md` §perform/handle,
  `guides/advanced_effects.md`).
- **FFI** — the foreign-function-interface work (`.ai-work/ffi-two-axes/`,
  `.ai-work/ffi-design/`, `.ai-work/ffi-grant/`): definitions whose behavior
  is supplied by the host toolchain along two axes (capability, performance).

Conventions: **[FACT]** verified against repo artifacts (paths/anchors given)
· **[INFERENCE]** our reasoning · **[OPEN]** unresolved.

## 1. Semantics

### Externs (link proposal)

- **What is declared:** a module's dependencies — name + type ascription —
  at the module's top level. The module never says where implementations
  come from (`spike/module-as-lambda/v5/proposed_service.eyg`).
- **Who supplies:** a *loader*, a first-class value chosen per workspace;
  the same module links to different answers in different environments
  (`v5/current_test.eyg`: same identity, different behavior).
- **When failure occurs:** **load time** — missing question is an
  undefined-symbol error; wrong-shaped answer is a type error, before any
  module code runs (`v5/current_fail_missing.eyg`,
  `v5/current_fail_shape.eyg`). **[FACT]** (runnable today in encoded form)
- **Resolution:** **name-keyed** table lookup; deliberately not
  type-directed selection (ambiguity pitfalls, `SURVEY.md` §6).

### Effects

- **What is declared:** effect *operations* raised by a computation —
  `perform EffectName(payload)`; the effect name must start uppercase
  (`guides/syntax.md`: "perform EffectName sends an effect"). Effect
  availability is per-runtime (CLI effects in
  `packages/loam/src/loam/platform/computer.gleam`).
- **Who supplies:** a *handler*, installed per computation via
  `handle EffectName`; the host runtime is the outermost handler
  (**[FACT]** `.ai-work/ffi-two-axes/STATE.md` citing
  `packages/loam/src/loam/execute.gleam:75-84`).
- **When failure occurs:** **run time** — an effect with no installed
  handler surfaces as `UnhandledEffect` (**[FACT]**
  `packages/gleam_interpreter/src/eyg/interpreter/state.gleam:263` area,
  per ffi-two-axes anchors).
- **Resolution:** dynamic, by label, at the point of `handle`. Each
  `handle` applies to a single effect label; multiple effects need nested
  handlers with care for shared state — a deliberate simplification of the
  type system (**[FACT]** `guides/advanced_effects.md`).

### FFI (two axes)

- **What is declared:** builtins/definitions whose behavior may be supplied
  by the host (`spec/builtins.json`: 29 builtins, type grammar, totality
  flags — **[FACT]** per `.ai-work/ffi-two-axes/STATE.md` verified-facts).
- **Who supplies:** the host toolchain/runtime, not a user-chosen loader.
  Axis 1 (capability): move non-core builtins to effects. Axis 2
  (performance): build-time manifest keyed by `(definition CID, backend)`
  with evidence tiers `proved`/`checked`/`attested` — **never in the IR,
  never in the CID** (**[FACT]** `.ai-work/ffi-two-axes/STATE.md`,
  ADR-002).
- **When failure occurs:** depends on axis and evidence tier; the evidence
  ladder runs trust-me → type agreement → proof obligation → proof term →
  bounded automation → certificate (**[FACT]** ffi-two-axes §11). A `Foreign`
  IR node was judged wrong for performance FFI (**[FACT]** ADR-002 via
  ffi-two-axes).
- **Resolution:** by definition identity (CID) at build/link time, with
  re-entrancy and capped-callback concerns (WasmFX barrier precedent;
  `!list_fold` declares which labels may cross).

## 2. Translation to the IR

Grounded in `packages/loam/src/loam/ir.gleam` and
`packages/gleam_ir/src/eyg/ir/tree.gleam`.

| Mechanism | IR nodes involved | Notes |
|---|---|---|
| Externs | `Vacant` (hole), `Lambda`, `Apply`, record literals (`Empty`/`Extend`/`Select` for records, `Cons`/`Tail` for lists) | `question`/`extern` declarations desugar to typed Vacant bindings + a declaration-table record; link = IR-level substitution pass over existing nodes (`PROPOSAL.md` §3). No new IR nodes. **[FACT]** Vacant exists (`ir.gleam` `vacant()`; interpreter: `ir.Vacant -> Error(break.Vacant)` "tried to run a todo") |
| Effects | `Perform(label)`, `Handle(label)` (`tree.gleam:39` area; `ir.gleam` `perform()`/`handle()`) | `perform X(p)` → `Perform` node; `handle X` → `Handle` node returning a handler function. No new IR nodes for user effects. **[FACT]** |
| FFI | `Builtin(identifier)` (`ir.gleam` `builtin()`; `tree.gleam:42`); performance manifests stay **outside** IR and CID | Builtins are runtime-provided functions; the FFI two-axis design deliberately keeps host substitutions out of the IR (**[FACT]** ADR-002 via ffi-two-axes: "why a Foreign node is wrong for performance FFI"). **[INFERENCE]** This makes FFI substitutions CID-transparent — the same property externs give answer sets. |

Common thread: **all three keep their indirection out of the evaluated
term's core** — externs fill Vacant holes before/at link; effects are
`Perform`/`Handle` nodes interpreted by handlers; FFI substitutions live in
build-time manifests, not the IR. **[INFERENCE]**

## 3. Similarities and differences

| Dimension | Externs | Effects | FFI |
|---|---|---|---|
| Direction | Module asks; loader answers | Computation asks; handler answers | Definition is replaced by host |
| Supplier choice | Per workspace (user value) | Per computation (user code) | Fixed by toolchain |
| Failure timing | Load time | Run time (UnhandledEffect) | Build time / evidence-tier dependent |
| Typing | Name + type ascription, checked at link | Effect labels; single-label handles keep types simple | builtins.json type grammar + evidence ladder |
| Resolution | Name-keyed table lookup | Dynamic, by label | By definition CID (build time) |
| Identity impact | CID covers declarations, not answers | N/A (no artifact identity) | CID-transparent by design |
| New IR nodes | None | None | None (manifests outside IR) |

Deep similarity: all three are *declaration/implementation separation with
a named boundary*. Externs and effects are even structurally parallel —
module asks `http`, loader supplies; computation performs `StandardOut`,
handler supplies — the difference is **when** the supplier is chosen (link
vs run) and **what** is supplied (a value vs a continuation/resume).
**[INFERENCE]**

Deep difference: effects cross a *dynamic* boundary (handlers can observe
and resume, re-entrancy matters — `state.gleam` Delimit/UnhandledEffect,
`!list_fold` at `builtin.gleam:300-314`); externs cross a *static* boundary
(values are supplied whole, at load); FFI crosses a *trust* boundary (the
evidence ladder exists precisely because the host is trusted more than
typed). **[INFERENCE]**

## 4. Composition (how they interact)

- **Extern answers can perform effects.** A supplied implementation is
  ordinary EYG code: `v3/effects.eyg` demonstrates an `http` answer that
  performs `StandardOut`. The module's observable behavior then includes
  its answers' effect profile — which the type system cannot express
  per-answer today (**[FACT]** demonstrated; **[OPEN]** typing).
- **The host is the outermost effect handler** (execute.gleam:75-84), so an
  extern answer that performs an effect ultimately reaches the host's
  handler if no inner handler catches it. **[FACT]** (anchor) +
  **[INFERENCE]** (composition claim).
- **FFI and externs are complementary, not competing:** externs wire a
  module's dependencies to values; FFI swaps how *builtins themselves* are
  implemented. A linked module could sit on top of FFI-substituted builtins
  without either knowing. **[INFERENCE]**
- **Effects as the capability axis of FFI:** moving non-core builtins to
  effects (ffi-two-axes M5) would make some "extern-like" dependencies
  *effect labels* instead of passed values — the boundary between the two
  designs is "value passed at load" vs "operation raised at run".
  **[INFERENCE]**

## 5. Pitfalls and risks

From `spike/module-as-lambda/SURVEY.md` §6, extended with effect/FFI-specific
risks found while writing this doc:

1. **Hidden resolution (DI service-locator trap).** Externs must never grow
   a global locator; the loader stays a passed value. If type-directed
   *selection* is added later, it must not become implicit ambient
   resolution. **[INFERENCE]**
2. **Ambiguity and non-termination** (modular-implicits precedent):
   type-directed selection reintroduces ambiguity/diamond problems;
   name-keyed externs avoid them. Keep selection name-keyed. **[INFERENCE]**
3. **Unsolved holes must be hard errors.** Today `Vacant` evaluation errors
   ("tried to run a todo"); with externs the message must name the
   declaration and ascription. **[FACT]** (error exists) / **[INFERENCE]**
   (message shape).
4. **Effect-handler state complexity.** Single-label handles force nesting
   and manual state sharing (`guides/advanced_effects.md`); an extern
   answer performing several effects multiplies this cost per answer.
   **Risk: effectful answers are ergonomically heavier than pure ones.**
   **[FACT]** (guide) / **[INFERENCE]** (risk).
5. **UnhandledEffect at the wrong layer.** An answer that performs an
   effect nobody handles traps at run time, not load time — extern
   verification cannot catch it (the type system doesn't track per-answer
   effects). **Open gap; ties to PROPOSAL §4.** **[OPEN]**
6. **FFI trust boundary.** Host substitutions are only as good as their
   evidence tier (`attested` is weak); manifests are CID-transparent, so a
   substituted builtin is invisible to content inspection. Documented in
   the FFI work; relevant to any website page because users will conflate
   "same CID" with "same behavior" across the FFI boundary. **[FACT]**
   (tiers) / **[INFERENCE]** (user-conflation risk).
7. **Re-entrancy.** Effect handlers and FFI callbacks can re-enter
   computation (OCaml `caml_callback` precedent; EYG Delimit/UnhandledEffect;
   WasmFX barrier for capped callbacks). Cyclic extern bundles (v3
   `!fix` cycle) are the static analogue and rebuild instances per re-entry
   — wasteful but terminating. **[FACT]** (v3 observation) / **[INFERENCE]**
   (analogy).

## 6. For future website surfacing

- This doc's §1–§3 map cleanly onto a docs page trio or one comparison
  page; §5 is the "when to use which" + risks section.
- Before surfacing: re-verify code anchors (they move), decide the public
  terminology (externs vs the survey's naming), and align with the FFI
  docs' status (ADR-002 two-axes is the current statement).
- Keep the [FACT]/[INFERENCE]/[OPEN] discipline when adapting: website copy
  should state verified behavior only, with open items in a clearly marked
  section. **[INFERENCE]**

## Sources

- `spike/module-as-lambda/PROPOSAL.md`, `SURVEY.md`, `v3/effects.eyg`,
  `v5/*` (externs mechanism, runnable evidence).
- `guides/syntax.md` (perform/handle §), `guides/advanced_effects.md` +
  `guides/advanced_effects/` (single-label handles, stateful handlers).
- `packages/loam/src/loam/ir.gleam` (Vacant, Perform, Handle, Builtin,
  record/list desugarings), `packages/gleam_ir/src/eyg/ir/tree.gleam`
  (node list), `packages/gleam_interpreter/src/eyg/interpreter/state.gleam`
  (Vacant error, UnhandledEffect), `packages/loam/src/loam/execute.gleam`
  (host as outermost handler).
- `.ai-work/ffi-two-axes/STATE.md` (ADR-002 two axes, evidence ladder,
  Foreign-node rejection, re-entrancy), `.ai-work/ffi-design/STATE.md`
  (ADR-005 grant precedence), `.ai-work/ffi-grant/` (grant probes),
  `spec/builtins.json` (29 builtins, type grammar).