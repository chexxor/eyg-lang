# 02 - Inventory of the EYG doc surface

date: 2026-12-14 · goal: mxnqf1k7-a8slpp · method: every file below was read (head or full) on 2026-12-14; frontmatter of all 30 guides captured in one grep pass; sizes from wc -l.

Axes used: OV = overview, SY = syntax, SEM = IR semantics, plus the support axes TL (tooling/CLI), EF (effects library), EM (embedding), IN (integrations), DV (developer).
Modes follow Diataxis: T = tutorial, H = how-to, R = reference, E = explanation.

## 1. Where docs live

1. README.md (root, 73 lines) - the only hub page. Philosophy paragraph, install one-liner, a Resources list of ~10 links, a Packages index, an EYG-packages paragraph.
2. guides/ - 30 markdown guides with frontmatter (name, description, group, order), rendered by packages/website into eyg.run. Groups in use: Start here, Language, Effects, Tooling, Integrations, Embedding. ~3,300 lines total; the three big ones are reading_error_messages.md (877), cli_effects_reference.md (437), syntax.md (538).
3. spec/ - README.md (115 lines: why-no-syntax rationale, IR JSON node encoding, builtins policy notes) + ir_suite.json (machine-readable evaluation-rule suite every implementation must pass) + PURPOSE.
4. CONTRIBUTING.md (124 lines) - developer doc: test loops per target, CLI-from-source notes.
5. packages/gleam_cli/README.md - the CLI reference; the root README links it as the full CLI reference (subcommand comparison table, diagnostics).
6. eyg_packages/ - 5 of 11 packages carry a README (standard, fs, edit, option, overlay); aok, the test framework, has none; its doc is guides/writing_tests_with_aok.md.
7. Not user docs, excluded: docs/world (agent world model), notes/, AGENTS.md, .agents/skills, packages/website internals.

## 2. Structural observations (facts, each from a file read)

O1. No hub page for the guides themselves. The website navigation groups (Start here, Language, Effects, Tooling, Integrations, Embedding) are the de facto hub, but nothing states what each group is for, and the root README links only ~10 of the 30 guides.

O2. No overview document. The closest are the README philosophy paragraph, first_program.md (a tutorial) and eyg_for_gleam_users.md (an audience-specific delta, itself a good pattern: a delta page that says what it is not).

O3. IR semantics has no prose reference. spec/README.md documents the JSON encoding of IR nodes and builtin policy; the evaluation rules exist only as ir_suite.json, machine-readable. No prose document describes evaluation order, effect handling and resume semantics, or the handler algebra. advanced_effects.md (patterns for stateful handlers) is the nearest human-facing piece and is a how-to/patterns doc, not a semantics reference.

O4. No declared reading order anywhere. Benchmarks P5 (Go, Gleam) say read-X-first explicitly; EYG guides cross-link ad hoc.

O5. syntax.md (a reference) sits in the Start here group; first_program.md (the tutorial) shares that group. Tutorial and reference coexist in one group without a stated relationship - the Racket pattern (each manual states the division of labor) is absent.

O6. Two navigation orphans: cli.md has name/description but no group; pi_codemode_agent.md has no frontmatter at all (starts with an H1). Both are invisible to group-based navigation.

O7. The effects model is documented in three places: syntax.md (perform/handle surface), cli_effects_reference.md (runtime effect surface), advanced_effects.md (handler patterns). No pointer says which is authoritative for what - drift risk (benchmark P8).

O8. Builtins are documented twice: guides/builtins_reference.md (catalogue) and the Builtins section of spec/README.md (policy notes). They are complementary but the split is not declared.

O9. Diagnostics are well covered and cross-referenced: cli.md (streams, --format), reading_error_messages.md (every message family), errors.md (generated corpus index). This is the strongest cluster in the doc set.

O10. The group frontmatter is an existing, working hub mechanism (the website consumes it). Any plan should extend it rather than invent a new navigation system.

## 3. File-by-file inventory

| file | group | mode | axis | verdict |
| --- | --- | --- | --- | --- |
| README.md | - | E | OV | partial: philosophy + links, no outcomes, no reading order, links ~10/30 guides |
| guides/first_program.md | Start here | T | OV,SY | covered: 5-minute install-and-eval path |
| guides/writing_scripts.md | Start here | H | TL | covered: script shape, entryfiles, shebang |
| guides/eyg_for_gleam_users.md | Start here | E | OV | covered: explicit delta page; the no-official-syntax point lives here |
| guides/install_prebuilt.md | Start here | H | TL | covered |
| guides/install_from_source.md | Start here | H | TL | covered |
| guides/syntax.md | Start here | R | SY | covered: 538-line surface-syntax reference; group placement odd (O5) |
| guides/builtins_reference.md | Language | R | SY | covered: every builtin, signatures, common idioms |
| guides/file_resolution.md | Language | E | SY,TL | covered: source-dir vs CWD, module purity |
| guides/workspace_modules.md | Language | H | TL | covered |
| guides/json.md | Language | H | EF | covered: encode/decode/parse walkthrough |
| guides/cli_effects_reference.md | Effects | R | EF | covered: 437 lines, at-a-glance table with gate classes |
| guides/advanced_effects.md | Effects | E | EF,SEM-adjacent | covered as patterns; NOT a semantics reference (O3) |
| guides/explore_the_file_system.md | Effects | H | EF | covered: fs module |
| guides/modifying_text_files.md | Effects | H | EF | covered: edit module |
| guides/http_fetch.md | Effects | H | EF | covered |
| guides/locate_me.md | Effects | H | EF | covered: skill-style guide, ipinfo.io |
| guides/writing_tests_with_aok.md | Tooling | H | TL | covered: aok assertions + ordered effect expectations |
| guides/errors.md | Tooling | R | TL | covered: generated corpus index (do-not-edit marker present) |
| guides/reading_error_messages.md | Tooling | E+R | TL | covered: 877 lines, every message family; mode-mixed (acceptable, declared) |
| guides/cli.md | (none) | R/E | TL | covered but orphaned from groups (O6); streams + --format rules |
| guides/managing_signatories.md | Tooling | H | TL | covered |
| guides/pi_codemode_agent.md | (none) | E | TL | covered content-wise; no frontmatter, orphaned (O6) |
| guides/github.md | Integrations | H | IN | covered |
| guides/vimeo.md | Integrations | H | IN | covered |
| guides/tavily.md | Integrations | H | IN | covered |
| guides/netlify.md | Integrations | H | IN | covered |
| guides/dnsimple.md | Integrations | H | IN | covered |
| guides/ollama.md | Integrations | H | IN | covered |
| guides/embedding_in_gleam.md | Embedding | H | EM | covered: EYG as embedded scripting in Gleam |
| guides/embedding_in_erlang.md | Embedding | H | EM | covered: types, effects, packages from Erlang |
| spec/README.md | - | R | SEM | partial: IR JSON encoding + builtin policy; no evaluation-rule prose (O3) |
| spec/ir_suite.json | - | machine | SEM | covered as suite: the evaluation rules as tests, not prose |
| spec/PURPOSE, guides/PURPOSE, eyg_packages/PURPOSE | - | - | - | one-line purpose strings for agents, not user docs |
| CONTRIBUTING.md | - | H | DV | covered: test loops, CLI-from-source notes |
| packages/gleam_cli/README.md | - | R | TL | covered: subcommand table, diagnostics; hub for CLI detail |
| eyg_packages/standard/README.md | - | R | EF | covered: module list; notes source is IR JSON elsewhere |
| eyg_packages/fs/README.md | - | R | EF | covered: public API table |
| eyg_packages/edit/README.md | - | R | EF | covered: public API table |
| eyg_packages/option/README.md | - | R | EF | covered: Option vs Result guidance |
| eyg_packages/overlay/README.md | - | R | EF,TL | covered: policy helpers |
| eyg_packages/aok | - | - | TL | MISSING README; doc is writing_tests_with_aok.md |

## 4. Coverage by axis (preliminary; task-4 turns these into gaps)

### OV - overview

Exists: README philosophy paragraph; first_program.md intro; eyg_for_gleam_users.md delta; the no-official-syntax rationale inside spec/README.md.
Missing against benchmarks: a positioning page that states what EYG is, who it is for, the reader outcomes, and explicit non-goals (P3, TypeScript pattern); a hub that positions every doc by reader stage (P1, Rust/Go/Gleam pattern); a declared reading order (P5).

### SY - syntax

Exists: syntax.md (surface reference), builtins_reference.md (runtime catalogue), first_program.md (tutorial entry), errors.md + reading_error_messages.md (syntactic failure surface), vscode-eyg TextMate grammar (editor support, referenced in root README).
Missing against benchmarks: little on the reference side. The gap is navigational (O5, O6) rather than content: a reference sitting in Start here with no stated relationship to the tutorial, and no page saying syntax-guide-vs-tutorial division the way Racket states Guide-vs-Reference.

### SEM - IR semantics

Exists: spec/README.md (JSON encoding, why-no-syntax, builtin policy notes); ir_suite.json (the evaluation-rule suite); embedding_in_gleam.md and embedding_in_erlang.md (runtime integration); advanced_effects.md (handler patterns); the IR is named as the stable interface in three places (README, spec/README, eyg_for_gleam_users).
Missing against benchmarks - this is the weakest axis:
- no prose reference for the evaluation rules themselves (how expressions reduce, how perform/handle/resume works, what the suite's rules mean); ir_suite.json is machine-readable only (P4 says the normative layer needs a human-readable companion or a clearly labelled normative doc);
- no implementer guide: EYG is multi-implementation (interpreter, compiler, loam/unixfs runtimes) and spec/PURPOSE says every implementation must pass the suite, but nothing walks an implementer through the suite or the conformance bar (the rustc-dev-guide / Erlang Reference-Manual role);
- no statement of what the IR guarantees across implementations vs what runtimes may vary (effects are runtime-declared; builtins must be identical - the split exists in code and spec notes but is not documented as a contract);
- the effect algebra (handle, resume, shallow) is the heart of EYG semantics and has no reference page - only a patterns guide.

### Support axes

TL (tooling/CLI): strongest cluster (cli.md, gleam_cli README, errors.md, reading_error_messages.md, managing_signatories, aok guide). EF (effects library): covered per-module; aok README missing. EM (embedding): two guides, both covered. IN (integrations): six guides, covered, skill-style. DV (developer): CONTRIBUTING.md.

## 5. Method note

Every verdict above comes from reading the file (head or full) on 2026-12-14. Files not opened beyond frontmatter: the six Integrations guides (classified by frontmatter and root README linkage only) - flagged here so task-4 does not over-claim about them.
