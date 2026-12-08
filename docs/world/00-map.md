# Project world model - tier 0

Read this first. It tells you where to look; the pages it points at carry the claims and
the command that re-checks each one. Task state and session narrative do not belong here.

<!-- BEGIN GENERATED: do not edit -->
## Layout - what is in this repository

| directory | purpose |
| --- | --- |
| dark/ | Go-to-market demos and per-partner EYG snippets (dnsimple, netlify, typesafe-ai) plus the API client notes; demo material, not library source. |
| docs/ | The project world model (docs/world/) that the world_model tool reads: tier-0 map, entity pages, invariants, traps and decisions, each claim carrying a verify command. |
| examples/ | Sample EYG programs that show the language in use; read them, they are not part of entry.eyg. |
| eyg_packages/ | The EYG packages published from this repository; entry.eyg runs every suite here. |
| formal/ | Machine-checked Lean 4 mirror of the class-dictionary pass: one definition per cited Gleam function, the proved theses, and the audit script that re-asserts them. |
| guides/ | Human documentation: syntax, effects, CLI, installation and embedding guides. |
| notes/ | Design notes recording trade-offs the code and guides do not make obvious. |
| packages/ | Gleam source of the language, compiler, CLI, overlay, hub and website packages. |
| spaces/ | Published Overlay spaces (spaces/oss) built on the packages here. |
| spec/ | Language specification and the machine-readable IR and evaluation suites. |
| spike/ | Throwaway measurement of what an EYG IR backend costs. Not shipped, not tested by entry.eyg. |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| analysis.reentrancy-check | Four builtins re-enter the machine, the contract declares how far a callback may go, and the checker has a rule that ... | delegate | 2026-12-08 |
| cli.effect-surface | The effects available to a program run by the CLI: filesystem, `Fetch`, `Env`, `Now`, `Random`, `Sleep`, `Exit`, the ... | human | 2026-12-08 |
| cli.ffi-declaration | A foreign function is callable because the host wrote it down. | delegate | 2026-12-08 |
| compiler.guard-discharge | A guard is a run-time check of a precondition the checker could have proved statically. | delegate | 2026-12-08 |
| formal.audit-register | Every finding from the mirror-seam audit of the 89 `Mirrors` citations lives in `notes/mirror-seam-audit.md` as one ... | delegate | 2026-12-08 |
| formal.corpus | There is a differential corpus for the class-dictionary pass and for the unifier it calls: the real Gleam `elaborate` ... | delegate | 2026-12-08 |
| formal.ir-mirror | The IR is the language EYG compiles and runs; the surface text is an adapter to it (`spec/README.md`). | delegate | 2026-12-08 |
| formal.lean-proof | `formal/lean/Theorems.lean` is a Lean 4 mirror of the class-dictionary pass ... | delegate | 2026-12-08 |
| formal.mirror-coverage | Two facts about `formal/lean/Theorems.lean` that are not about its proofs: whether its citations describe the code that ... | delegate | 2026-12-08 |
| formal.proof-guide | `guides/understanding_the_formal_proof.md` and `formal/README.md` are the reader's route into ... | delegate | 2026-12-08 |
| guide.compilation-pipeline | `guides/compilation_pipeline.md` is the end-to-end map of how an EYG program reaches a result: argv → read source → ... | delegate | 2026-12-08 |
| guide.fence-gate | Every `eyg` fence in `guides/class_dictionaries.md` is a complete program, and a test runs it. | delegate | 2026-12-08 |
| guide.ffi-overview | `guides/ffi_overview.md` is the one-page, non-expert account of how an EYG program reaches the outside world. | delegate | 2026-12-08 |
| guide.ir-interpreter | `guides/ir_interpreter.md` documents the reference runtime: an explicit CEK machine in ... | delegate | 2026-12-08 |
| spike.ffi-mechanism | `spike/ffi/` is a throwaway that runs the mechanism ADR-004 decided, on real data, without changing any shipped code. | delegate | 2026-12-08 |
| invariant.cli.test-suite | `eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`. | human | 2026-12-08 |
| invariant.cli.effect-surface | Everything an EYG program can do to the outside world is one of the constructors of ... | human | 2026-12-08 |
| invariant.world-model.project-local | The world model package is declared project-locally in `.pi/settings.json`, so a session opened in this repository ... | human | 2026-12-08 |
| invariant.manifest-outside-the-term | The performance manifest is not part of the document. | human | 2026-12-08 |
| ADR-000-world-model | ## Context Sessions start in this repository with no memory of the last one. | human | 2026-12-08 |
| ADR-001-ir-as-the-stable-interface | ## Context EYG has no surface syntax. | human | 2026-12-08 |
| ADR-002-ffi-two-axes | ## Context [ffi-layer](../proposed/ffi-layer.md) decided that the builtin set is data in `spec/builtins.json` and that ... | delegate | 2026-12-08 |
| ADR-003-capability-ffi | ## Context [ADR-002](ADR-002-ffi-two-axes.md) split the foreign boundary into two axes and sent capability to the ... | delegate | 2026-12-08 |
| ADR-004-performance-ffi | ## Context [ADR-002](ADR-002-ffi-two-axes.md) decided that a fast implementation of an existing definition is a ... | delegate | 2026-12-08 |
| ADR-005-grant-precedence | ## Context [ADR-003](ADR-003-capability-ffi.md) decided that a builtin is a capability entry and that the checker ... | delegate | 2026-12-08 |
| ADR-006-host-binding-audit | ## Context `notes/ffi-backlog.md` item 15 and `notes/ffi-plan.md` milestone 15 ask one question: an IR module can name ... | delegate | 2026-12-08 |
| attestation-record | The concrete version of [release-attestation](release-attestation.md): three columns, one type split, one endpoint. | delegate | 2026-12-08 |
| capability-records | Proposal under consideration: should an EYG program name the effects it needs as a *record value*, the way early ... | delegate | 2026-12-08 |
| doc-why-convention | Proposal: every end-user document in `guides/` must state, in its first screen, **why the document exists**, not only ... | delegate | 2026-12-08 |
| ffi-layer | **Superseded by [ADR-002-ffi-two-axes](../decisions/ADR-002-ffi-two-axes.md).** The decision below still holds - ... | delegate | 2026-12-08 |
| hole-vs-unreadable | A milestone plan, not a change. | delegate | 2026-12-08 |
| ir-outbox | **Claim:** the language already carries the effect-policy machinery - `policy.Rule`, `policy.Policy`, ... | delegate | 2026-12-08 |
| ir-source-bridge | **Proposal:** give a published IR document a way back to the source it came from, so a debugger, an editor and a tool ... | delegate | 2026-12-08 |
| ir-version-attribute | Proposal: give an EYG IR document a **format version** that a consumer can read before it interprets the document, and ... | delegate | 2026-12-08 |
| multiline-strings | ## Why Three facts, each from a command run while writing this page. | delegate | 2026-12-08 |
| origin-resolution | **Claim:** the chain a consumer needs - *this CID → which package → what the docs say → where the source is* - is half ... | delegate | 2026-12-08 |
| publish-check-gate | Proposal: run the analysis pass locally, before any network call, when publishing. | delegate | 2026-12-08 |
| publish-dialect-parity | Proposal: the publish path must run the same dialect and the same elaboration pass as `run`, `check` and `compile`, and ... | delegate | 2026-12-08 |
| publish-local-gate | The concrete version of options A and B in [publish-check-gate](publish-check-gate.md): run the hub's gate in the CLI ... | delegate | 2026-12-08 |
| record-merge | Proposal: build one record from two, the second record's fields winning. | delegate | 2026-12-08 |
| release-attestation | Proposal: record *what was checked* about a published module, next to the module, so a consumer does not have to re-run ... | delegate | 2026-12-08 |
| repository-architecture | **Prediction, stated as a proposal:** an EYG package repository needs four layers, and the line between them should be ... | delegate | 2026-12-08 |
| surface-envelope | **Claim:** the effect surface - which effects a program may perform and under which policy fields - can be declared in ... | delegate | 2026-12-08 |
| surface-ir-bridge | **Claim, not proved:** no theorem in `formal/lean/Theorems.lean` connects EYG source text to the IR, and no theorem in ... | delegate | 2026-12-08 |
| adding-a-backend | A backend reads `Node(Expression, meta)` and produces something that runs. | human | 2026-12-08 |
| adding-an-ir-node | A new node is not a syntax change. | human | 2026-12-08 |

## Where to look for a claim

- entities: 15 · invariants: 4 · decisions: 25 · runbooks: 2 · traps: 9
- suspect right now: guide.ffi-overview
- re-check everything: `npm run world` · checks: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
