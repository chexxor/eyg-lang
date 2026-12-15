# 01 - Web research: how industry-leading language docs position themselves

date: 2026-12-14 · goal: mxnqf1k7-a8slpp · method: kagi_search + kagi_extract, accessed 2026-12-14

Question: how do leading language documentation sets position themselves for learners (pedagogy) and for working practitioners (praxis), and what structure does that imply for EYG's overview / syntax / IR-semantics documentation?

## 1. The framework: Diataxis

Sources: https://diataxis.fr/ , /foundations/ (extracted), /map/ , /compass/ - accessed 2026-12-14

Diataxis holds that documentation serves a practitioner in a domain of skill, and skill has two dimensions:

- action (practical knowledge, knowing how, what we do) vs cognition (theoretical knowledge, knowing that, what we think)
- acquisition (being at study) vs application (being at work)

Four quadrants give exactly four kinds of documentation. The framework claims completeness: there are four and only four kinds, because the two dimensions define the whole territory.

| need | kind | user | informs |
| --- | --- | --- | --- |
| learning | tutorials | acquires their craft | action |
| goals | how-to guides | applies their craft | action |
| information | reference | applies their craft | cognition |
| understanding | explanation | acquires their craft | cognition |

Mapping to the EYG question:

- pedagogy = tutorial + explanation quadrants (learning and understanding)
- praxis = how-to + reference quadrants (goals and information)
- Diataxis's central warning: mixing modes inside one document is the primary failure mode; each document should serve exactly one quadrant.

## 2. Benchmarks

### 2.1 Rust - the Bookshelf model

Sources: https://doc.rust-lang.org/stable/ (extracted), https://doc.rust-lang.org/book/ , https://doc.rust-lang.org/reference/ - accessed 2026-12-14

Structure: a hub page (Rust Documentation) groups books by reader stage:

- Learning Rust: The Book (an overview of the language from first principles; readers build projects along the way; chapters are either concept chapters or project chapters), Rust By Example (code with few words), Rustlings (interactive challenges), Playground.
- Using Rust: std API docs with runnable examples, cargo doc, Edition Guide, rustc/Cargo/rustdoc/Clippy books, extended error-code listing.
- Mastering Rust: The Reference (not a formal spec, but more detailed and comprehensive than the book), Style Guide, Rustonomicon (unsafe Rust), Unstable Book, rustc-dev-guide.
- Specialized Rust: domain books, e.g. Embedded Rust Book.

Pedagogy: stage-gated navigation (If you would like to learn Rust, this is the section for you); projects interleaved with concepts; multiple entry points for different learning styles.

Praxis: the Reference is explicitly informal-but-comprehensive - it describes each language construct, the memory/concurrency/runtime models, and carries rationale appendices. Each tool in the toolchain gets its own book.

Lesson for EYG: a hub page organized by reader stage; the semantics reference can be informal-but-comprehensive rather than a formal spec.

### 2.2 Go - tour, spec, effective

Sources: https://go.dev/doc/ , https://go.dev/doc/effective_go , https://go.dev/tour/ - accessed 2026-12-14

Structure: Tour of Go (interactive introduction in four sections, each concluding with exercises); the language specification (normative); Effective Go (tips for writing clear, idiomatic Go code); plus How to Write Go Code, blog, pkg.go.dev.

Pedagogy: the interactive tour is the single entry point; exercises practice what was taught.

Praxis: Effective Go is idiomatic guidance and states its own position explicitly: it augments the language specification, the Tour of Go, and How to Write Go Code, all of which you should read first. The spec stays separate and normative.

Lesson: name the reading order between documents; keep the normative spec distinct from guidance. Caveat observed: Effective Go carries a staleness banner (written for Go's 2009 release, not actively updated) - praxis docs age and should carry a maintenance statement.

### 2.3 Gleam - the closest sibling

Sources: https://gleam.run/documentation/ , https://gleam.run/writing-gleam/ , https://tour.gleam.run/ - accessed 2026-12-14

Structure: a documentation hub with: Language Tour (an in-browser interactive introduction that teaches the whole language; tour.gleam.run describes itself as an interactive introduction and reference); Writing Gleam (a guide on creating and developing projects: it does not teach the Gleam language itself, so read through the language tour first); an install guide; a command-line reference; a language-server reference.

Pedagogy: tour-first; code is editable and compiled in the browser; concepts build from basics to advanced.

Praxis: the guide is goal-oriented project workflow; references cover the tools (CLI, language server).

Lesson: EYG is in the same BEAM family with a comparably small surface; the separation tour-teaches-the-language / guide-teaches-project-work / reference-covers-tools transfers directly. Note what Gleam does NOT have: a separate semantics/IR document, because its IR is not a user-facing contract. EYG's IR is a contract (spec/ir_suite.json is the suite every implementation must pass), so EYG needs a layer Gleam does not.

### 2.4 Erlang/OTP - a collection of named guides

Sources: https://www.erlang.org/doc/system/readme.html , https://www.erlang.org/doc/readme.html , https://erlang.org/documentation/doc-5.0.2/doc/getting_started/getting_started.html - accessed 2026-12-14

Structure: Installation Guide; Getting Started With Erlang (tutorial: describes the most common tasks, intended for readers running Erlang/OTP for the first time - compile and run programs, work with the shell, use the debugger); System Principles; OTP Design Principles; Programming Examples; Erlang Reference Manual (describes the Erlang programming language); Efficiency Guide; Interoperability Tutorial; Embedded Systems guide.

Pedagogy: Getting Started is task-based rather than concept-based.

Praxis: the Reference Manual is the language description; the Efficiency Guide is performance praxis; system-level docs are separated from language-level docs.

Lesson: every doc is named a Guide with a one-line purpose statement on the hub page; how the language is (reference manual) is separated from how to work with the system (principles/design docs). That maps onto EYG's IR-semantics docs vs toolchain docs.

### 2.5 TypeScript - handbook with declared non-goals

Sources: https://www.typescriptlang.org/docs/handbook/intro.html , https://www.typescriptlang.org/docs/handbook/ - accessed 2026-12-14

Structure: the Handbook (a comprehensive document that explains TypeScript to everyday programmers; readable top to bottom; not a complete language specification; intended to be comfortable to read in a few hours) plus Reference Files (a richer understanding of how a particular part of TypeScript works; each section aims at a single concept with no aim for continuity), plus per-surface references such as the TSConfig reference.

The handbook states reader outcomes: after the walkthrough a reader can read and understand commonly-used syntax and patterns, explain the effects of important compiler options, and correctly predict type system behavior in most cases.

It also states non-goals: it does not fully introduce core JavaScript basics; it is not a replacement for a language specification; it does not cover tool interactions (webpack, react, etc.).

Pedagogy: outcomes stated up front; concise by design; links out for background.

Praxis: reference pages are explicitly not for readers unfamiliar with TypeScript and may use advanced terminology.

Lesson: stating outcomes and non-goals on the overview/hub page is the cheapest industry-leading move, and an EYG overview currently lacks it.

### 2.6 Racket - two manuals with a declared division of labor

Sources: https://docs.racket-lang.org/guide/ , https://docs.racket-lang.org/reference/ - accessed 2026-12-14

Structure: the Racket Guide (intended for programmers who are new to Racket or new to some part of it; assumes programming experience; from chapter 3 on it dives into details but leaves precise details to the Reference) and the Racket Reference (defines the core Racket language and describes its most prominent libraries; the companion Guide provides a friendlier, though less precise and less complete, overview).

Lesson: both documents state the division of labor in their own introduction and cross-reference each other, so the reader always knows which document to open next. This is the pattern for EYG's syntax reference vs IR-semantics reference.

## 3. Cross-cutting patterns (what industry-leading converges on)

P1. A hub page that positions every doc by reader stage and task (Rust Bookshelf, go.dev/doc, gleam.run/documentation, erlang.org/doc).

P2. One document, one Diataxis mode; tutorial prose never mixes into reference and vice versa.

P3. Name the reader and the outcome, including explicit non-goals (TypeScript handbook; Racket Guide's assumed programming experience).

P4. A normative/semantics layer exists as its own artifact (Go spec, Erlang Reference Manual, TypeScript spec, Racket Reference), and guidance documents point at it (Effective Go augments the spec; the Rust Reference is not a formal spec but more comprehensive than the book).

P5. Declare reading order between documents (Go: tour and spec first; Gleam: tour before the project guide).

P6. Two-way cross-references between guide and reference (Racket).

P7. Interactive or executable pedagogy where feasible (Tour of Go, Gleam tour, Rustlings; the Gleam tour doubles as a reference). EYG's CLI (eyg run / eyg eval) is a natural substrate for an executable tour.

P8. Praxis docs carry a staleness/maintenance statement (the Effective Go banner).

## 4. Positioning EYG on these axes

Pedagogy (tutorial + explanation): EYG's distinctive teaching content is the effects philosophy - an EYG program can only interact with the outside world through effects, and each runtime declares its own - plus the package/workspace model. An overview must answer: what is EYG, why effects-only, what can a program do here.

Syntax: guides/syntax.md is the surface-syntax reference (Diataxis reference mode).

Semantics (the IR): spec/README.md plus spec/ir_suite.json declare the intermediate representation as the stable interface of EYG and the suite every implementation must pass. This is EYG's normative layer (P4) - unique among the benchmarks, because EYG is multi-implementation (interpreter, compiled targets, the loam/unixfs runtimes) and the IR is what keeps them honest.

Praxis (how-to): existing guides cover workflows - writing scripts, writing tests with aok, effects, exploring the filesystem, reading error messages.

Gaps to test in tasks 3 and 4: does a true overview doc exist (or is README.md carrying it)? Does the IR semantics have a human-readable reference beyond ir_suite.json? Is there a hub page positioning all of it? Is there a declared reading order?

## 5. Sources (accessed 2026-12-14 via Kagi search/extract)

- https://diataxis.fr/ and https://diataxis.fr/foundations/ (extracted), /map/, /compass/
- https://doc.rust-lang.org/stable/ (extracted), https://doc.rust-lang.org/book/, https://doc.rust-lang.org/reference/
- https://go.dev/doc/, https://go.dev/doc/effective_go, https://go.dev/tour/
- https://gleam.run/documentation/, https://gleam.run/writing-gleam/, https://tour.gleam.run/
- https://www.erlang.org/doc/system/readme.html, https://www.erlang.org/doc/readme.html
- https://www.typescriptlang.org/docs/handbook/intro.html, https://www.typescriptlang.org/docs/handbook/
- https://docs.racket-lang.org/guide/, https://docs.racket-lang.org/reference/
