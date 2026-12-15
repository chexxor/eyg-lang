# 03 - Gap analysis: what reference docs are missing, and where

date: 2026-12-14 · goal: mxnqf1k7-a8slpp
Derived from 01-research-positioning.md (benchmarks P1-P8, Diataxis) and 02-inventory.md (O1-O10). Each gap names the axis, the benchmark practice that exposes it, and a recommendation. G-ids are referenced by 04-plan.md.

## The direct question: are any reference docs missing?

- Overview axis: YES. No positioning page (audience, outcomes, non-goals) and no hub page that positions every doc. G1, G2.
- Syntax axis: NO missing reference content. syntax.md + builtins_reference.md + the error corpus cover it. The gaps are navigational (G3, G9).
- IR-semantics axis: YES, and this is the serious one. The IR is declared the stable interface of EYG in three places, yet it has no prose semantics reference, no implementer guide, and no documented guarantees contract. G4, G5, G6.

## Gaps

### G1 - no overview/positioning page (OV)

The README carries a philosophy paragraph and links; no document states what EYG is, who it is for, what a reader can do after reading it, and what EYG deliberately is not (no official syntax, no infix operators, effects-only I/O).
Benchmark anchor: P3 - the TypeScript handbook states reader outcomes and explicit non-goals up front; the Racket Guide states its assumed audience. Diataxis explanation quadrant: understanding-oriented discussion has no home in the current set.
Recommendation: one new page (guides/overview.md or a rewritten README section) in explanation mode: what EYG is, why effects-only, who it is for, outcomes, non-goals, and where each reader goes next.

### G2 - no hub page positioning the docs (OV)

The root README links ~10 of 30 guides; the website group navigation exists but nothing explains the groups or orders them by reader stage.
Benchmark anchor: P1 - Rust Bookshelf (stages: Learning / Using / Mastering / Specialized), go.dev/doc, gleam.run/documentation each open with a positioning hub.
Recommendation: extend the existing frontmatter group mechanism (observation O10) rather than inventing navigation: a hub page listing every guide with its one-line purpose and suggested reader stage.

### G3 - no declared reading order; two navigation orphans (OV, TL)

cli.md has no group; pi_codemode_agent.md has no frontmatter at all. No page tells a new reader what to read first.
Benchmark anchor: P5 - Go says Effective Go augments the tour and spec, which should be read first; Gleam says read the tour before the project guide. P6 - Racket states the Guide/Reference division of labor in both introductions.
Recommendation: fix the two frontmatters; add a reading-order paragraph to the hub (G2); add one sentence each to syntax.md and first_program.md stating their relationship.

### G4 - no prose reference for IR semantics and the effect algebra (SEM)

The evaluation rules exist only as ir_suite.json (machine-readable). Nothing in prose describes how expressions reduce, how perform/handle/resume works, or what shallow means. advanced_effects.md teaches handler patterns but is a how-to, not a reference, and it predates the current cli_effects_reference.md vocabulary.
Benchmark anchor: P4 - every benchmark keeps a normative layer AND a human-readable companion or rationale: Go spec + Effective Go; Erlang Reference Manual in prose; the Rust Reference is explicitly informal-but-comprehensive with rationale appendices.
Recommendation: one reference-mode page, working title IR semantics reference: the IR node taxonomy in prose, evaluation rules (mirroring ir_suite.json rule by rule), the effect algebra (handle, resume, shallow, Abort), and a pointer that ir_suite.json is the normative test of this page. Keep it next to spec/ or in guides with a Semantics group.

### G5 - no implementer guide (SEM)

spec/PURPOSE and the root README say the IR is the stable interface and ir_suite.json is the suite every implementation must pass, and EYG is genuinely multi-implementation (interpreter, compiler targets, loam/unixfs runtimes), but no document walks a would-be implementer through the suite, the conformance bar, or the extension points (custom runtimes declare their own effects).
Benchmark anchor: the rustc-dev-guide role in the Rust Bookshelf (how the compiler works, for people building or modifying it); Erlang separates system docs from language docs for the same reason.
Recommendation: a short implementer guide: run ir_suite.json against an implementation, what passing means, how runtimes declare effects (touch_grass, loam computer.gleam), and links to embedding_in_gleam/erlang.

### G6 - the guarantees contract is undocumented (SEM)

The codebase splits what every implementation must share (builtins - spec/README: builtins must behave the same way for all implementations) from what runtimes may vary (effects - each runtime declares its own; Debug-effect inconsistency is tracked by design). This split is the core of EYG's multi-implementation story and appears only as scattered notes.
Benchmark anchor: Erlang's Reference-Manual-vs-system-docs separation; P4's normative layer.
Recommendation: a guarantees section inside the G4 page: identical-across-implementations list, runtime-variable list, and how the suite enforces the former.

### G7 - effects documented in three places with no authority statement (EF)

syntax.md (perform/handle surface), cli_effects_reference.md (CLI runtime surface), advanced_effects.md (patterns). No document says which is authoritative for what; drift risk when one changes.
Benchmark anchor: P8 (Effective Go's staleness banner; P6 Racket's declared division); Diataxis mode separation.
Recommendation: a short cross-reference map (in the hub or cli_effects_reference.md intro): surface syntax in syntax.md, what the CLI implements in cli_effects_reference.md, patterns in advanced_effects.md, semantics in the G4 page.

### G8 - aok has no package README (TL)

aok is the test framework at the centre of EYG praxis (writing_tests_with_aok.md is its only doc); 5 of 11 eyg_packages have READMEs, aok is not one.
Benchmark anchor: Gleam gives every tool surface a reference page (CLI, language server).
Recommendation: minimal README matching the fs/edit/option pattern, pointing at the guide.

### G9 - syntax navigation only (SY)

No missing reference content. The syntax reference sits in the Start here group with no stated relationship to the tutorial (O5). Fixed by G3's reading-order work; no new document.

### G10 - the why-effects-only story has no owner page (OV)

The distinctive EYG teaching content - programs reach the world only through effects, and each runtime declares its own - is spread across the README, spec/README, eyg_for_gleam_users.md and cli_effects_reference.md intro.
Benchmark anchor: Diataxis explanation quadrant; the Gleam tour doubles as introduction and reference.
Recommendation: fold into G1's overview page as its centrepiece section; do not create a separate page yet.

## Not gaps (checked, to avoid over-claiming)

- Diagnostics cluster (cli.md, reading_error_messages.md, errors.md, gleam_cli README): the strongest cross-referenced set in the repo; leave it.
- Integrations (6 skill-style guides): consistent shape, classified by frontmatter; out of scope for the overview/syntax/semantics axes.
- Embedding guides: cover their axis.
