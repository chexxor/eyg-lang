# Survey: naming and prior art for modules that declare dependencies

Date: 2026-12-13 · Purpose: choose the spike's terminology (replacing
"question"), establish prior art, and record the state of the art that the
proposal should incorporate. Sources are cited with URLs/venues;
conventions: **[FACT]** verified against sources/code · **[INFERENCE]** our
reasoning · **[OPEN]** unresolved.

## 1. Naming candidates

The feature: a module **declares named dependencies at the top level**
without specifying where implementations come from; a **loader** supplies
the implementations and fails the load on any missing one.

| Candidate | Precedent | Assessment |
|---|---|---|
| `question http` (current spike term) | none found | Our own coinage; evocative but unmotivated by any literature — replace. |
| `import undefined http` (user) | C linker jargon: "undefined symbol" / "unresolved external symbol" (**[FACT]** C2x §6.9.5; MSVC LNK2019) | The *condition* is standard linker vocabulary; but EYG's `import` already means "resolve a location" — reusing it for the non-resolving case is misleading. |
| `import stub http` (user) | "stub" in testing | Connotes a test double, not a declaration; wrong emphasis. |
| `import hole http` / `hole http` (user) | **holes** are established: Idris `?hole` (Brady; edit-time tactics, 2018), Agda `_`, Hazel typed holes (de Muijnck-Hughes, 2020), Vélo well-typed holes (EVCS 2023) | "Hole" is the best-established term for a placeholder filled in later — and it matches EYG's existing `Vacant` IR node exactly. But holes are conventionally filled by the *programmer* interactively, not by a loader. |
| `extern http : (Unit) -> String` (user's "something better") | **C `extern`**: declare a symbol without defining it; the *linker* supplies the definition; missing definition → undefined-symbol error. C declarations carry types — the ascription is native to the precedent. | Strongest fit: it is literally "declare now, supply later by the linker", matches the spike's object-file framing, and carries the type ascription naturally. |
| `require http : ...` | ENVCAP (PLDI 2025): a pure fragment "must **declare** it as a **requirement** rather than an import" (**[FACT]** Khan et al., PLDI'25) | Closest *modern module-system* analogue; "requirement" is the term there, but it's tied to capability/authority framing. |
| "implicit parameter" | Lewis, Shields, Meijer, Launchbury, POPL 2000 | Type-directed supply, but dynamically scoped and resolved at call sites, not by a loader. |

**Recommendation: `extern <name> : <type>`** as the surface keyword, with
the internal mechanism staying a **(typed) Vacant/hole** binding — the IR
node EYG already has (**[FACT]** `packages/loam/src/loam/ir.gleam`;
interpreter error "tried to run a todo" = the undefined-symbol condition).
Rationale: `extern` is the only candidate whose precedent *includes both*
the declaration semantics (declare without define) *and* the type ascription
(C `extern` declarations are typed), and it keeps the existing
object-file/linker framing of the proposal intact. "Hole" remains the name
of the desugaring target and of the general technique class in the
literature. **[INFERENCE]**

## 2. Prior art — has this been invented?

Yes, in pieces; the *combination* is what's less trodden. **[INFERENCE]**

- **C / POSIX toolchain (1970s–)**: `extern` declarations, symbol tables,
  undefined-symbol errors at link time. The exact load-time failure model
  the spike uses. **[FACT]**
- **Standard ML functors and signatures (Milner; Harper; Tofte)**: modules
  as functors whose *parameters* are the dependencies; "all links to other
  modules must be made using the parameters of the functor" makes
  dependencies explicit (Madison, "Lessons from the design of a Standard ML
  library", JFP 1993). Dependencies are *named parameters with signatures* —
  structurally the same as `extern name : type`. **[FACT]**
- **Type classes / dictionary passing (Wadler & Blott 1989; Jones 1993)**:
  the elaboration our answers-record is a runtime version of. **[FACT]**
- **Implicit parameters (Lewis et al., POPL 2000)**: statically-typed
  dynamically-scoped parameters, translated by dictionary passing. **[FACT]**
- **Modular implicits (White, Bour, Yallop, ML Family/OCaml Workshops 2015)**:
  the closest prior art — *type-directed implicit module parameters* that
  "elaborate straightforwardly into OCaml's first-class functors".
  Dependencies are chosen **by type, not by name or location**; the compiler
  resolves them. **[FACT]** (arXiv:1512.01895)
- **Holes (Idris/Agda/Hazel/Vélo)**: `?hole` placeholders exempt from
  checking until filled; Idris 2 uses them pervasively (arXiv:2104.00480);
  Vélo gives well-typed holes a full compiler pipeline (EVCS 2023). **[FACT]**
- **ENVCAP (Khan et al., PLDI 2025)**: capabilities as first-class modules;
  fragments **declare requirements rather than imports**, checked during
  elaboration, with interface files for separate compilation. The closest
  modern module-system statement of "declare what you need, don't say where
  it comes from". **[FACT]**
- **Capability-based module systems (Strom/Yedidia lineage; ECOOP 2017
  capability module system)**: authority passed at module boundaries.
  **[FACT]**

## 3. Subsequent research worth incorporating

- **Typed holes → tooling**: hole-driven development matured into live
  editing (Idris hole tooling; "Filling typed holes with live GUIs", Omar et
  al.; Vélo's inspect/refine/instantiate operations, arXiv:2301.12852).
  Implication for EYG: the Vacant node could later gain *interactive*
  filling; the loader is the non-interactive specialisation. **[INFERENCE]**
- **Modular implicits successors**: formalization work (Inria, "Towards a
  formalization of Modular Implicits") and Vivien's "modular explicits"
  (2024). Implication: **type-directed dependency resolution is a live
  research direction**; EYG's structural inference could one day select
  answers by type. This is the natural follow-up beyond name-keyed externs.
  **[INFERENCE]**
- **Requirements-with-interfaces (ENVCAP)**: separate compilation against
  declared interfaces. Implication: EYG's `extern name : type` ascriptions
  should be usable for *checking callers* without the implementation —
  exactly what v5's type-ascription spike encodes. **[INFERENCE]**
- **Unison / content-addressing** (local: `.ai-work/` analysis docs): hashes
  bake in dependency closures; the externs model inverts this — identity
  covers declarations, not answers. Relevant to §4 below. **[FACT]** (local)

## 4. The invention claim, assessed

User's hypothesis: *"the primary invention here is surfacing part of the
compiler functionality to the end-user."*

Assessment: **partially right — the mechanism is not new, the surfacing is
the contribution, and even that has near-precedents.** **[INFERENCE]**

- The *mechanism* (declarations + symbol table + link-time resolution) is
  C's, from the 1970s; typed declarations with external supply are SML's
  and ENVCAP's. **[FACT]**
- What is genuinely distinctive in this spike: (a) the dependency table is
  **first-class user data the loader reads**, rather than a build artifact
  or elaboration-time structure; (b) implementations are supplied as
  **plain values in a value-only module model** (no location, no evaluator
  magic); (c) the failure mode is a **load-time** linker-style error in a
  language whose evaluator already represents the hole (`Vacant`). None of
  the cited systems does exactly this combination, though modular implicits
  and ENVCAP are the nearest neighbours. **[INFERENCE]**
- Honest framing for the proposal: *not a new mechanism; a new surfacing of
  linker-style dependency declaration into EYG's value-only module model,
  IR-preserving.* Whether maintainers consider that an invention is an
  upstream question. **[OPEN]**

## 5. Consequences for the proposal and v5

1. Rename `question` → **`extern`** throughout PROPOSAL.md/README (rename
   noted; `Vacant`/hole remains the IR mechanism name).
2. **Type ascriptions** become first-class: `extern http : (Unit) -> String`
   checked at link time — wrong-shaped answer is a load-time error (v5).
3. **Identity/CID**: a module's identity covers its extern declarations and
   their types, not its answers (v5 section; ties to §3's Unison note).

## 6. Design pitfalls (searched)

Known failure modes of this design family, and how the proposal answers or
must answer them:

- **DI framework pitfalls** (N. Pryce, "Dependency 'Injection' Considered
  Harmful"; Fowler; Laigner et al., JSS 2022, anti-pattern catalog):
  reflection/setter injection hides dependencies and bypasses constructors;
  the **service-locator** pattern hides *where* implementations come from;
  over-injection and captive dependencies follow from massive dependency
  chains. **Answer in our design:** dependencies live in the module's
  top-level declaration (visible, checked at load), and the loader is a
  plain value — there is no global locator and no hidden resolution path.
  The pitfall to avoid in the follow-up work is letting a type-directed
  resolver *become* a locator. **[INFERENCE]**
- **Ambiguity and non-termination in resolution** (modular implicits paper
  §5.1; OCaml discussions): type-directed resolution can be ambiguous
  (diamond problem with overlapping signatures), resolution depends on type
  inference (ordering matters — the `double_sqrt` example), and uniqueness
  checking is incomplete and can fail to terminate. **Answer:** the
  proposed `extern` model is **name-keyed**, so resolution is a table
  lookup — no ambiguity, no diamond problem. This is a concrete argument
  for keeping name-keyed externs even after a type-directed follow-up:
  type-directed *checking* yes, type-directed *selection* reintroduces
  these pitfalls. **[INFERENCE]**
- **Unsolved-hole and error-message pitfalls** (Agda unsolved metas; Lean
  FPiTL §7.5; Hazelnut typed holes): holes that stay unsolved must become
  hard errors, and diagnostics phrased in terms of internals confuse users.
  **Answer:** EYG already errors on evaluation of `Vacant` ("tried to run
  a todo"); with externs the error must name the declaration and its
  ascription ("undefined symbol: http : (Unit) -> String"), which the
  linker-style failure already does for names. **[FACT]** (error exists)
  **[INFERENCE]** (message shape).
- **Spike-local pitfalls already hit and resolved** (README §6): caller-
  written symbol lists drifting from answers (fixed by tagged pairs, v3);
  cycle re-entry rebuilding instances (v3, wasteful but terminating);
  identity under content-addressing still open (§3, v5 identity encoding).

## Sources

- C2x §6.9.5 (extern/external definitions); MSVC LNK2019 "unresolved external symbol".
- Lewis, Shields, Meijer, Launchbury. "Implicit parameters: dynamic scoping with static types." POPL 2000.
- White, Bour, Yallop. "Modular implicits." ML Family/OCaml Workshops 2015. arXiv:1512.01895.
- Inria. "Towards a formalization of Modular Implicits."
- Brady. "Edit-time tactics in Idris." IFLP 2018; "Idris 2: Quantitative Type Theory in Practice." arXiv:2104.00480.
- de Muijnck-Hughes. "Programming with Holes" (Hazel), 2020; "Type Theory as a Language Workbench" (Vélo). EVCS 2023. arXiv:2301.12852.
- Omar, Moon, Blinn, Voysey, Collins, Chugh. "Filling typed holes with live GUIs."
- Khan et al. "Capabilities as First-Class Modules with Separate Compilation" (ENVCAP). PLDI 2025.
- "A Capability-Based Module System for Authority." ECOOP 2017.
- L. Madisons. "Lessons from the design of a Standard ML library." JFP 1993.
- Wadler & Blott. "How to make ad-hoc polymorphism less ad hoc." POPL 1989; Jones. "Type classes." TOPLAS 1993.
- N. Pryce. "Mistaeks I Hav Made: Dependency 'Injection' Considered Harmful."
- Laigner et al. "Cataloging dependency injection anti-patterns in software systems." JSS 2022.
- Lean. "Functional Programming in Lean" §7.5 "Pitfalls of Programming with Dependent Types".
- Local: `.ai-work/content-addressing-vs-unison-and-relative-imports.md`, `.ai-work/file-resolution-design-analysis.md`.