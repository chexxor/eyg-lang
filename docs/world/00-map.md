# Project world model - tier 0

Read this first. It tells you where to look; the pages it points at carry the claims and
the command that re-checks each one. Task state and session narrative do not belong here.

<!-- BEGIN GENERATED: do not edit -->
## Layout - what is in this repository

| directory | purpose |
| --- | --- |
| bin/ | bin/agent: the executable gates agents run before they claim a change is done: gate.sh (target-aware, fails closed), gate-all.sh, audit.sh (anti-rot linter for AGENTS.md and .agents/skills), new-skill.sh. |
| dark/ | Go-to-market demos and per-partner EYG snippets (dnsimple, netlify, typesafe-ai) plus the API client notes; demo material, not library source. |
| docs/ | The project world model (docs/world/) that the world_model tool reads: tier-0 map, entity pages, invariants, traps and decisions, each claim carrying a verify command. |
| examples/ | Standalone demos outside the package library, e.g. an Erlang counter agent; read them, they are not part of entry.eyg. |
| eyg_packages/ | The EYG standard library: each package has entry.eyg (or index.eyg.json) and exposes its tests as the `tests` field. |
| formal/ | Machine-checked Lean 4 mirror of the class-dictionary pass: one definition per cited Gleam function, the proved theses, and the audit script that re-asserts them. |
| guides/ | Human documentation: syntax, effects, CLI, installation and embedding guides. |
| notes/ | Design notes recording trade-offs the code and guides do not make obvious. |
| packages/ | Gleam packages: the toolchain (ir, parser, analysis, interpreter, cli), runtimes (loam, unixfs), the hub and the website. |
| pi-eyg-codemode/ | pi-eyg-codemode/: a pi package that gives a pi agent EYG instead of JavaScript as its coding tool, so its only channel to the outside world is the EYG effects the host policy gate allows. |
| pi-simple-world-model/ | The pi package that implements the world model: bin CLIs, lib parser, one extension, one skill, one prompt, templates. |
| scripts/ | scripts/: executable proofs that run the suites against deliberate mutations, so a committed rule is shown to be necessary rather than claimed. |
| spaces/ | Overlay agent contexts (a context layer per person), each with its own .overlay.eyg and secrets file. |
| spec/ | Language specification and the machine-readable IR and evaluation suites. |
| spike/ | Exploratory spikes: prototypes, surveys and proposals not yet part of the toolchain or the package library. |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| agent.tooling | Two layers, both written for this repository rather than imported. | delegate | 2026-12-15 |
| analysis.reentrancy-check | Four builtins re-enter the machine, the contract declares how far a callback may go, and the checker has a rule that ... | delegate | 2026-12-15 |
| ci.workflows | `.github/workflows/test.yml` has four jobs: `test-beam` (gleam build/test/format per package, Erlang target), ... | delegate | 2026-12-15 |
| cli.effect-surface | The effects available to a program run by the CLI: filesystem (including `Search`), `Fetch`, `Env`, `Now`, `Random`, ... | human | 2026-12-15 |
| cli.ffi-declaration | A foreign function is callable because the host wrote it down. | delegate | 2026-12-15 |
| cli.prebuilt-binary | The CLI ships as one self-contained executable per platform, not as an npm package. | delegate | 2026-12-15 |
| cli.run-effect-path | `eyg run`, `eyg eval` and `eyg script` evaluate a program and hand unhandled effects straight to the host: ... | delegate | 2026-12-15 |
| codemode.effect-surface | A running program reaches the host only through effects, and the set it may perform is an intersection of three files. | delegate | 2026-12-15 |
| compiler.guard-discharge | A guard is a run-time check of a precondition the checker could have proved statically. | delegate | 2026-12-15 |
| eyg-packages.layout | Every directory in `eyg_packages/` is one EYG package, and each one has either a source entry module `entry.eyg` or a ... | delegate | 2026-12-15 |
| formal.audit-register | Every finding from the mirror-seam audit of the 89 `Mirrors` citations lives in `notes/mirror-seam-audit.md` as one ... | delegate | 2026-12-15 |
| formal.corpus | There is a differential corpus for the class-dictionary pass and for the unifier it calls: the real Gleam `elaborate` ... | delegate | 2026-12-15 |
| formal.ir-mirror | The IR is the language EYG compiles and runs; the surface text is an adapter to it (`spec/README.md`). | delegate | 2026-12-15 |
| formal.lean-proof | `formal/lean/Theorems.lean` is a Lean 4 mirror of the class-dictionary pass ... | delegate | 2026-12-15 |
| formal.mirror-coverage | Two facts about `formal/lean/Theorems.lean` that are not about its proofs: whether its citations describe the code that ... | delegate | 2026-12-15 |
| formal.proof-guide | `guides/understanding_the_formal_proof.md` and `formal/README.md` are the reader's route into ... | delegate | 2026-12-15 |
| guide.compilation-pipeline | `guides/compilation_pipeline.md` is the end-to-end map of how an EYG program reaches a result: argv → read source → ... | delegate | 2026-12-15 |
| guide.fence-gate | Every `eyg` fence in `guides/class_dictionaries.md` is a complete program, and a test runs it. | delegate | 2026-12-15 |
| guide.ffi-overview | `guides/ffi_overview.md` is the one-page, non-expert account of how an EYG program reaches the outside world. | delegate | 2026-12-15 |
| guide.ir-interpreter | `guides/ir_interpreter.md` documents the reference runtime: an explicit CEK machine in ... | delegate | 2026-12-15 |
| guides.index | `guides/` holds the prose an agent should read before writing EYG: `syntax.md` is the surface syntax, ... | delegate | 2026-12-15 |
| notes.format | `notes/` is where trade-offs go when they are not clear from the code: one file per subject, `name:`, `description:` ... | delegate | 2026-12-15 |
| overlay.policy-gate | A running EYG program is stopped at every effect before the host performs it, and a user-supplied function decides. | delegate | 2026-12-15 |
| packages.loam-effects | An EYG program reaches the outside world only through effects, and each runtime declares its own. | delegate | 2026-12-15 |
| pi.codemode-gate | `pi-eyg-codemode/` is a local pi package (`pi list` resolves the declaration in `.pi/settings.json` to ... | delegate | 2026-12-15 |
| repo.entry-eyg | `entry.eyg` is the whole EYG suite. | delegate | 2026-12-15 |
| spec.ir-suite | `spec/README.md` states that the intermediate representation is the stable interface of EYG, and `spec/ir_suite.json` ... | delegate | 2026-12-15 |
| spike.ffi-mechanism | `spike/ffi/` is a throwaway that runs the mechanism ADR-004 decided, on real data, without changing any shipped code. | delegate | 2026-12-15 |
| world-model.package | `pi-simple-world-model/` is a pi package copied in from `~/Git/social-event-publisher` and declared in ... | delegate | 2026-12-15 |
| invariant.cli.test-suite | `eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`. | human | 2026-12-15 |
| invariant.cli.effect-surface | Everything an EYG program can do to the outside world is one of the constructors of ... | human | 2026-12-15 |
| invariant.cli.diagnostic-channel | Every diagnostic a command reports reaches the reader on standard error, and only through `eyg/cli/report.write`. | human | 2026-12-15 |
| invariant.ir.position-from-a-document-the-tool-can-read | A node the tool read out of a document it holds carries the span of the bytes that node was written with. | human | 2026-12-15 |
| invariant.compile.no-host-under-compiled-code | A compiled EYG program has no host under it, so the effects it can perform are exactly the labels in ... | human | 2026-12-15 |
| invariant.check.mismatch-required-before-supplied | A type-mismatch report names the type the position needs before the type the value at the caret has: ... | human | 2026-12-15 |
| invariant.check.mismatch-carries-its-requirement-origin | Every side of a mismatch carries what set it, and the report says so. | human | 2026-12-15 |
| invariant.guides.every-reason-is-explained | The guide `guides/reading_error_messages.md` explains every message family the tools produce. | human | 2026-12-15 |
| invariant.world-model.project-local | The world model package is declared project-locally in `.pi/settings.json`, so a session opened in this repository ... | human | 2026-12-15 |
| invariant.manifest-outside-the-term | The performance manifest is not part of the document. | human | 2026-12-15 |
| ADR-000-world-model | ## Context Sessions start in this repository with no memory of the last one. | human | 2026-12-15 |
| ADR-001-ir-as-the-stable-interface | ## Context EYG has no surface syntax. | human | 2026-12-15 |
| ADR-001-world-model-import | ## Context The world model tool (`pi-simple-world-model`) is authored in `~/Git/social-event-publisher`. | delegate | 2026-12-15 |
| ADR-002-ffi-two-axes | ## Context [ffi-layer](../proposed/ffi-layer.md) decided that the builtin set is data in `spec/builtins.json` and that ... | delegate | 2026-12-15 |
| ADR-003-capability-ffi | ## Context [ADR-002](ADR-002-ffi-two-axes.md) split the foreign boundary into two axes and sent capability to the ... | delegate | 2026-12-15 |
| ADR-004-performance-ffi | ## Context [ADR-002](ADR-002-ffi-two-axes.md) decided that a fast implementation of an existing definition is a ... | delegate | 2026-12-15 |
| ADR-005-grant-precedence | ## Context [ADR-003](ADR-003-capability-ffi.md) decided that a builtin is a capability entry and that the checker ... | delegate | 2026-12-15 |
| ADR-006-host-binding-audit | ## Context `notes/ffi-backlog.md` item 15 and `notes/ffi-plan.md` milestone 15 ask one question: an IR module can name ... | delegate | 2026-12-15 |
| ADR-007-one-report-two-encodings | **A failing command writes one report, to standard error, in whichever encoding `--format` asks for (text or json).** ... | human | 2026-12-15 |
| ADR-008-bytes-in-characters-out | **Spans are byte offsets everywhere inside the tools; one walk converts them to the line and character column a reader ... | human | 2026-12-15 |
| attestation-record | The concrete version of [release-attestation](release-attestation.md): three columns, one type split, one endpoint. | delegate | 2026-12-15 |
| capability-records | Proposal under consideration: should an EYG program name the effects it needs as a *record value*, the way early ... | delegate | 2026-12-15 |
| doc-why-convention | Proposal: every end-user document in `guides/` must state, in its first screen, **why the document exists**, not only ... | delegate | 2026-12-15 |
| ffi-layer | **Superseded by [ADR-002-ffi-two-axes](../decisions/ADR-002-ffi-two-axes.md).** The decision below still holds - ... | delegate | 2026-12-15 |
| hole-vs-unreadable | A milestone plan, not a change. | delegate | 2026-12-15 |
| ir-outbox | **Claim:** the language already carries the effect-policy machinery - `policy.Rule`, `policy.Policy`, ... | delegate | 2026-12-15 |
| ir-source-bridge | **Proposal:** give a published IR document a way back to the source it came from, so a debugger, an editor and a tool ... | delegate | 2026-12-15 |
| ir-version-attribute | Proposal: give an EYG IR document a **format version** that a consumer can read before it interprets the document, and ... | delegate | 2026-12-15 |
| multiline-strings | ## Why Three facts, each from a command run while writing this page. | delegate | 2026-12-15 |
| origin-resolution | **Claim:** the chain a consumer needs - *this CID → which package → what the docs say → where the source is* - is half ... | delegate | 2026-12-15 |
| publish-check-gate | Proposal: run the analysis pass locally, before any network call, when publishing. | delegate | 2026-12-15 |
| publish-dialect-parity | Proposal: the publish path must run the same dialect and the same elaboration pass as `run`, `check` and `compile`, and ... | delegate | 2026-12-15 |
| publish-local-gate | The concrete version of options A and B in [publish-check-gate](publish-check-gate.md): run the hub's gate in the CLI ... | delegate | 2026-12-15 |
| record-merge | Proposal: build one record from two, the second record's fields winning. | delegate | 2026-12-15 |
| release-attestation | Proposal: record *what was checked* about a published module, next to the module, so a consumer does not have to re-run ... | delegate | 2026-12-15 |
| repository-architecture | **Prediction, stated as a proposal:** an EYG package repository needs four layers, and the line between them should be ... | delegate | 2026-12-15 |
| surface-envelope | **Claim:** the effect surface - which effects a program may perform and under which policy fields - can be declared in ... | delegate | 2026-12-15 |
| surface-ir-bridge | **Claim, not proved:** no theorem in `formal/lean/Theorems.lean` connects EYG source text to the IR, and no theorem in ... | delegate | 2026-12-15 |
| codemode-effect-surface | ## Why A session that asks "which effects can I perform here?" currently derives the answer from three places: the ... | delegate | 2026-12-15 |
| adding-a-backend | A backend reads `Node(Expression, meta)` and produces something that runs. | human | 2026-12-15 |
| adding-an-ir-node | A new node is not a syntax change. | human | 2026-12-15 |
| runbook.check-a-change | From the repository root, in this order: Both are offline and under 0.1 s. | delegate | 2026-12-15 |

## Where to look for a claim

- entities: 29 · invariants: 10 · decisions: 28 · runbooks: 4 · traps: 13
- suspect right now: ADR-007-one-report-two-encodings, agent.tooling, cli.effect-surface, formal.lean-proof, formal.mirror-coverage, formal.proof-guide, guide.ffi-overview, overlay.policy-gate
- re-check everything: `npm run world` · gate: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
