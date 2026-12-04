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
| cli.effect-surface | The effects available to a program run by the CLI: filesystem, `Fetch`, `Env`, `Now`, `Random`, `Sleep`, `Exit`, the ... | human | 2026-12-04 |
| formal.audit-register | Every finding from the mirror-seam audit of the 89 `Mirrors` citations lives in `notes/mirror-seam-audit.md` as one ... | delegate | 2026-12-04 |
| formal.corpus | There is a differential corpus for the class-dictionary pass and for the unifier it calls: the real Gleam `elaborate` ... | delegate | 2026-12-04 |
| formal.ir-mirror | The IR is the language EYG compiles and runs; the surface text is an adapter to it (`spec/README.md`). | delegate | 2026-12-04 |
| formal.lean-proof | `formal/lean/Theorems.lean` is a Lean 4 mirror of the class-dictionary pass ... | delegate | 2026-12-04 |
| formal.mirror-coverage | Two facts about `formal/lean/Theorems.lean` that are not about its proofs: whether its citations describe the code that ... | delegate | 2026-12-04 |
| formal.proof-guide | `guides/understanding_the_formal_proof.md` and `formal/README.md` are the reader's route into ... | delegate | 2026-12-04 |
| guide.compilation-pipeline | `guides/compilation_pipeline.md` is the end-to-end map of how an EYG program reaches a result: argv → read source → ... | delegate | 2026-12-04 |
| guide.fence-gate | Every `eyg` fence in `guides/class_dictionaries.md` is a complete program, and a test runs it. | delegate | 2026-12-04 |
| guide.ir-interpreter | `guides/ir_interpreter.md` documents the reference runtime: an explicit CEK machine in ... | delegate | 2026-12-04 |
| invariant.cli.test-suite | `eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`. | human | 2026-12-04 |
| invariant.cli.effect-surface | Everything an EYG program can do to the outside world is one of the constructors of ... | human | 2026-12-04 |
| invariant.world-model.project-local | The world model package is declared project-locally in `.pi/settings.json`, so a session opened in this repository ... | human | 2026-12-04 |
| ADR-000-world-model | ## Context Sessions start in this repository with no memory of the last one. | human | 2026-12-04 |
| ADR-001-ir-as-the-stable-interface | ## Context EYG has no surface syntax. | human | 2026-12-04 |
| attestation-record | The concrete version of [release-attestation](release-attestation.md): three columns, one type split, one endpoint. | delegate | 2026-12-04 |
| capability-records | Proposal under consideration: should an EYG program name the effects it needs as a *record value*, the way early ... | delegate | 2026-12-04 |
| doc-why-convention | Proposal: every end-user document in `guides/` must state, in its first screen, **why the document exists**, not only ... | delegate | 2026-12-04 |
| hole-vs-unreadable | A milestone plan, not a change. | delegate | 2026-12-04 |
| ir-outbox | **Claim:** the language already carries the full effect-policy machinery — `policy.Rule`, `policy.Policy`, `policy.match_rules`, `policy.decode_policy` and `policy.decide` — but the `rule_mapping` that drives it is **passed into the CLI's `setup`**, not carried on the program. | delegate | 2026-12-04 |
| ir-version-attribute | Proposal: give an EYG IR document a **format version** that a consumer can read before it interprets the document, and ... | delegate | 2026-12-04 |
| multiline-strings | ## Why Three facts, each from a command run while writing this page. | delegate | 2026-12-04 |
| origin-resolution | **Claim:** the chain a consumer needs - *this CID → which package → what the docs say → where the source is* - is half ... | delegate | 2026-12-04 |
| publish-check-gate | Proposal: run the analysis pass locally, before any network call, when publishing. | delegate | 2026-12-04 |
| publish-dialect-parity | Proposal: the publish path must run the same dialect and the same elaboration pass as `run`, `check` and `compile`, and ... | delegate | 2026-12-04 |
| publish-local-gate | The concrete version of options A and B in [publish-check-gate](publish-check-gate.md): run the hub's gate in the CLI ... | delegate | 2026-12-04 |
| record-merge | Proposal: build one record from two, the second record's fields winning. | delegate | 2026-12-04 |
| release-attestation | Proposal: record *what was checked* about a published module, next to the module, so a consumer does not have to re-run ... | delegate | 2026-12-04 |
| repository-architecture | **Prediction, stated as a proposal:** an EYG package repository needs four layers, and the line between them should be ... | delegate | 2026-12-04 |
| surface-ir-bridge | **Claim, not proved:** no theorem in `formal/lean/Theorems.lean` connects EYG source text to the IR, and no theorem in ... | delegate | 2026-12-04 |
| adding-a-backend | A backend reads `Node(Expression, meta)` and produces something that runs. | human | 2026-12-04 |
| adding-an-ir-node | A new node is not a syntax change. | human | 2026-12-04 |

## Where to look for a claim

- entities: 10 · invariants: 3 · decisions: 16 · runbooks: 2 · traps: 6
- suspect right now: none
- re-check everything: `npm run world` · checks: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
