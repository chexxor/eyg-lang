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
| guides/ | Human documentation: syntax, effects, CLI, installation and embedding guides. |
| notes/ | Design notes recording trade-offs the code and guides do not make obvious. |
| packages/ | Gleam source of the language, compiler, CLI, overlay, hub and website packages. |
| spaces/ | Published Overlay spaces (spaces/oss) built on the packages here. |
| spec/ | Language specification and the machine-readable IR and evaluation suites. |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| invariant.cli.test-suite | `eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`. | human | 2026-12-10 |
| invariant.cli.effect-surface | Everything an EYG program can do to the outside world is one of the constructors of ... | human | 2026-12-10 |
| invariant.cli.diagnostic-channel | Every diagnostic a command reports reaches the reader on standard error, and only through `eyg/cli/report.write`. | human | 2026-12-10 |
| invariant.ir.position-from-a-document-the-tool-can-read | A node the tool read out of a document it holds carries the span of the bytes that node was written with. | human | 2026-12-10 |
| invariant.compile.no-host-under-compiled-code | A compiled EYG program has no host under it, so the effects it can perform are exactly the labels in ... | human | 2026-12-10 |
| invariant.check.mismatch-required-before-supplied | A type-mismatch report names the type the position needs before the type the value at the caret has: ... | human | 2026-12-10 |
| invariant.check.mismatch-carries-its-requirement-origin | Every side of a mismatch carries what set it, and the report says so. | human | 2026-12-10 |
| invariant.guides.every-reason-is-explained | The guide `guides/reading_error_messages.md` explains every message family the tools produce, and two gates keep it ... | human | 2026-12-10 |
| ADR-000-world-model | ## Context Sessions start in this repository with no memory of the last one. | human | 2026-12-10 |
| ADR-007-one-report-two-encodings | **A failing command writes one report, to standard error, in whichever encoding `--format` asks for (text or json).** ... | human | 2026-12-10 |
| ADR-008-bytes-in-characters-out | **Spans are byte offsets everywhere inside the tools; one walk converts them to the line and character column a reader ... | human | 2026-12-10 |
| hole-vs-unreadable | A milestone plan, not a change. | delegate | 2026-12-10 |

## Where to look for a claim

- entities: 0 · invariants: 8 · decisions: 4 · runbooks: 0 · traps: 8
- suspect right now: ADR-007-one-report-two-encodings
- re-check everything: `npm run world` · checks: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
