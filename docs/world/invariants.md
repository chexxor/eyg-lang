# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

Ported from `modula` at commit `2d646cc` on 2026-12-07 for the error-reporting research
branch. Three of the four records were carried; `invariant.manifest-outside-the-term` was
not, because its body asserts the CLI host-binding grant exists, and this branch had no
`packages/gleam_cli/src/eyg/cli/internal/contract.gleam`. The merge of `modula` on
2026-12-15 carries that record back: `contract.gleam` now exists on this branch, and its
verify passes here. The port log that records the move
(`notes/porting-modula-world-model.md`) stays local to `error-reporting-p0`; it is not published.

---
id: invariant.cli.test-suite
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "for p in aok standard eyg overlay json fs edit option http; do grep -q eyg_packages/$p/ entry.eyg || exit 1; done && grep -q 'eyg script entry.eyg' .github/workflows/test.yml"
confidence: high
sources: [entry.eyg, .github/workflows/test.yml]
supersedes: null
superseded_by: null
---

`eyg script entry.eyg` from the repository root runs every suite in `eyg_packages/`.
A failure is a broken package in this repository, so fix the package rather than
publishing around it. Measured on this branch on 2026-12-08 the run reports `87 passed, 0 failed` in
about 5 seconds; on `modula` at `2d646cc` the same command reported `149 passed, 0 failed` in about
21 seconds, because `modula` has more packages here has not - it is not a regression. Either way it is
too slow and too networked for a `verify` command, which the gate kills at 20 seconds. So this claim
verifies the wiring (entry.eyg imports all nine package suites, and CI runs the suite at
`.github/workflows/test.yml:204` on this branch, `:180` on `modula`); the counts come from a run, not
from the command.

---
id: invariant.cli.effect-surface
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'pub type Effect' packages/touch_grass/src/touch_grass/harness/computer.gleam"
confidence: high
sources: [packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/loam/src/loam/platform/computer.gleam]
supersedes: null
superseded_by: null
---

Everything an EYG program can do to the outside world is one of the constructors of
`touch_grass/harness/computer.Effect`. A new capability means a new constructor here,
which is a language change reviewed like one - not a helper hidden in a package.

---
id: invariant.cli.diagnostic-channel
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'pub fn write(' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'system.write_stderr' packages/gleam_cli/src/eyg/cli/report.gleam && ! grep -q 'system.stdout' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'report.write' packages/gleam_cli/src/eyg/cli/check.gleam && grep -q 'report.write' packages/gleam_cli/src/eyg_cli.gleam && grep -q 'report.halt_on' packages/gleam_cli/src/eyg/cli/compile.gleam && grep -q 'diagnostic.to_json' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'format text|json' packages/gleam_cli/src/eyg/cli/args.gleam"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/report.gleam, packages/gleam_cli/src/eyg/cli/check.gleam, packages/gleam_cli/src/eyg/cli/eval.gleam, packages/gleam_cli/src/eyg/cli/run.gleam, packages/gleam_cli/src/eyg/cli/compile.gleam, packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_parser/src/eyg/parser/diagnostic.gleam, packages/gleam_cli/test/eyg/cli/machine_form_test.gleam, packages/gleam_cli/src/eyg_cli.gleam]
supersedes: null
superseded_by: null
---

Every diagnostic a command reports reaches the reader on standard error, and only through
`eyg/cli/report.write`. Standard output keeps what the command produced: the type `check` infers,
the value `eval` evaluates to, IR JSON from `parse`, generated JavaScript from `compile`, a CID from
`share`. A command that reports a failure exits non-zero instead of handing its report to the CLI
entry to print, so `2>/dev/null` silences every command the same way and a script can rely on it.
The encoding is chosen by `--format text|json`, never the stream: `report.write` renders the list with
`diagnostic.render` or encodes it with `diagnostic.to_json`, so a tool reads the same list a reader
sees. Adding a command means calling `report.write`, not picking a stream. The closed half of `bn13`
in the bottlenecks note records the measurement.

A command that produces an artefact stops producing it when it reports: `report.halt_on` is the half for
findings a stage produced before the command made anything (the `compile` path's construct check), and
it writes the report and exits 1 without a byte on standard output. Capturing stdout from a failing
`compile` gives an empty file and a report on stderr, never half a program.

---
id: invariant.ir.position-from-a-document-the-tool-can-read
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'dag_json.decode_spanned' packages/touch_grass/src/touch_grass/source.gleam && grep -q 'pub fn decode_spanned' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'pub fn read' packages/gleam_ir/src/eyg/ir/json_layout.gleam && grep -q 'D1.bad_effect.eyg.json:1' packages/gleam_cli/test/birdie_snapshots/corpus_d1_run.accepted && ! grep -rn 'span' spec/ir_suite.json && ! grep -q 'json_layout' packages/gleam_ir/src/eyg/ir/cid.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/json_layout.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/touch_grass/src/touch_grass/source.gleam, packages/gleam_cli/test/birdie_snapshots/corpus_d1_run.accepted, packages/gleam_cli/test/eyg/cli/machine_form_test.gleam, packages/gleam_ir/test/eyg/ir/json_layout_test.gleam, spec/ir_suite.json]
supersedes: null
superseded_by: null
---

A node the tool read out of a document it holds carries the span of the bytes that node was written
with. The wire cannot carry this and must not: a CID is the hash of the expression alone, so a span
inside a node would give two authors of the same term two CIDs. `dag_json.decode_spanned` recovers the
span from the document's layout and stamps it into the node's meta, pairing members **by key name**
because the codec sorts members. A document whose shape is not the shape of the term it decodes to
claims no positions (`Error(Nil)`), and a body fetched from the hub is stamped `Source.Json` because no
reader holds its text - both are reported unmapped rather than blamed at bytes that are not theirs.
`to_data_model`, `to_block`, `to_string` and `decoder` stay untouched: this invariant is about what the
tools keep, not about what is published, and the CID and publish pins in `share_test` and
`packages/gleam_ir/test` are what prove that.

---
id: invariant.compile.no-host-under-compiled-code
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "test \"$(grep -c '^  #(\"' packages/gleam_compiler/src/eyg/compiler/js.gleam)\" = 2 && grep -q 'Object.hasOwn(effects, label)' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'UnsupportedEffect: label' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'js.supported_effects' packages/gleam_compiler/src/eyg/compiler/capability.gleam && grep -q 'capability.unsupported' packages/gleam_cli/src/eyg/cli/compile.gleam && grep -q 'report.halt_on' packages/gleam_cli/src/eyg/cli/compile.gleam && grep -q '\[\"Alert\", \"Log\"\]' packages/gleam_compiler/test/eyg/compile/capability_test.gleam"
confidence: high
sources: [packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/gleam_compiler/src/eyg/compiler/capability.gleam, packages/gleam_compiler/test/eyg/compile/capability_test.gleam, packages/gleam_cli/src/eyg/cli/compile.gleam, packages/gleam_cli/test/eyg/cli/error_corpus_test.gleam, spec/error_corpus/reproduce.mjs]
supersedes: null
superseded_by: null
---

A compiled EYG program has no host under it, so the effects it can perform are exactly the labels in
`eyg/compiler/js.effects` - today `Alert` and `Log`, and nothing else. `capability.unsupported` names
every other label a program performs or handles, at the `perform` the reader typed, before a byte is
emitted; the emitted lookup guard breaks with `{eygBreak: {UnsupportedEffect: label}}` for a tree that
skipped the check. The list a hint promises is `js.supported_effects`, built from the same table, so it
cannot drift from what is emitted. This is not the CLI effect surface
(`invariant.cli.effect-surface`), which is far larger: it is the boundary of what *compiled* code can
do, and `eyg run` is how a program uses the effects a runtime actually has. A placeholder handler in
that table - the `Ask` stub that used to answer 10 for a question nobody implemented - is the failure
this invariant exists to keep out, so widening the table is a reviewed change to it.


---
id: invariant.check.mismatch-required-before-supplied
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'TypeMismatch(supplied: binding.Mono, required: binding.Mono)' packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam && grep -q '\" required, \"' packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam && grep -q 'error.swap(reason)' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam && grep -q 'Integer required, String supplied' packages/gleam_cli/test/eyg/cli/check_test.gleam"
confidence: high
sources: [packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_cli/test/eyg/cli/check_test.gleam, guides/reading_error_messages.md, commit:7c50a899]
supersedes: null
superseded_by: null
---

A type-mismatch report names the type the position needs before the type the value at the caret has:
`error.Reason.TypeMismatch` carries the pair as `(supplied:, required:)` and the renderer prints
`<required> required, <supplied> supplied`. The order is decided where the pair is made, not where it
is printed: `contextual` builds it from the argument first and the callee second, which is the truth
about the argument; when the callee is the thing to fix, `blame` stores `error.swap(reason)` so
`supplied` still names what the reader wrote. A report never re-orders the pair itself, and the pin
`check_test.gleam` asserts the printed order. This is the polarity rule of goal mxf3taaz-515gob
(t1); before it the pair printed backwards half the time (`given:`/`expected:`, corpus entry `B3`).

---
id: invariant.check.mismatch-carries-its-requirement-origin
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'fn origins(' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam && grep -q 'by: Body' packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam && grep -q 'diagnostic.Frame' packages/gleam_cli/src/eyg/cli/diagnostics.gleam && grep -q 'Frame -> \"frame\"' packages/gleam_parser/src/eyg/parser/diagnostic.gleam"
confidence: high
sources: [packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, packages/gleam_cli/src/eyg/cli/diagnostics.gleam, packages/gleam_parser/src/eyg/parser/diagnostic.gleam, packages/gleam_cli/test/eyg/cli/check_test.gleam, guides/reading_error_messages.md, commit:98518ebd]
supersedes: null
superseded_by: null
---

Every side of a mismatch carries what set it, and the report says so. The unifier carries no
provenance and stays without it: `contextual.origins/3` walks the original tree in pre-order and
gives each node the origin its structural role earns - the callee of an application is `Applied`, an
argument gets what its callee chain earns (`Parameter` for a builtin, `Element` for a list item,
`Body` for a use that fixed a lambda's parameter, else `Definition`). A `TypeMismatch` report emits
a second site, `role: "frame"`, whose detail names the type the position needs, so the reader sees
where the requirement came from (`f("s")` points at the `!int_add` use in `f`'s body). Reasons that
are not about one node keep a single primary site. Goal mxf3taaz-515gob (t3).

---
id: invariant.guides.every-reason-is-explained
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'reading_guide_examples_test' packages/gleam_cli/test/eyg/cli/reading_guide_test.gleam"
confidence: high
sources: [guides/reading_error_messages.md, packages/gleam_parser/src/eyg/parser/parser.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam, packages/gleam_compiler/src/eyg/compiler/capability.gleam, packages/gleam_interpreter/src/eyg/interpreter/break.gleam, packages/gleam_cli/test/eyg/cli/reading_guide_test.gleam, commit:060d389f, commit:252ac10a]
supersedes: null
superseded_by: null
---

The guide `guides/reading_error_messages.md` explains every message family the tools produce.
The drift test `reading_guide_test.gleam` runs every example the guide records and asserts its
exit code and first message line, so a re-worded message turns the suite red. The coverage check
that read the reason vocabularies out of the source - parser `Reason` (20), check `Reason` (9),
compile `Reason` (3), run `Reason` (10) - was pulled out of the public guides on 2026-12-10
(commit 252ac10a) and is preserved as a note on the `notes/coverage-guide` branch; until it is
re-armed the drift test is the in-tree gate. A new reason that reaches the user must
land in the guide in the same change; the gates are the pin, not the prose. Goal
mxf3taaz-515gob (t4-t6). Counts re-measured for the compact tree (goal mxgpnasc-t2cj4o, t5).

---
id: invariant.world-model.project-local
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'pi-simple-world-model' .pi/settings.json && test -f docs/world/00-map.md"
confidence: high
sources: [.pi/settings.json, docs/world/00-map.md]
supersedes: null
superseded_by: null
---

The world model package is declared project-locally in `.pi/settings.json`, so a session
opened in this repository loads the `world_model` tool and injects `docs/world/00-map.md`
into its system prompt. The gate is `pi --world-model-check`, which lints, checks the
index and verifies every claim.

---
id: invariant.manifest-outside-the-term
type: invariant
owner: human
status: current
verified_at: 2026-12-15
verify: "grep -q 'Builtin(identifier: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && ! grep -qE '(Rewrite|Substitution|Manifest|Foreign|Guard)\(' packages/gleam_ir/src/eyg/ir/tree.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/gleam_ir/src/eyg/ir/car.gleam, docs/world/decisions/ADR-004-performance-ffi.md, notes/ffi-backlog.md]
supersedes: null
superseded_by: null
---

The performance manifest is not part of the document. A fast body may replace a definition only
through a record held beside the module's CID; no rewrite, substitution or foreign call may appear
in the IR term, because the term is the address.

The verify command checks two things at once: `Expression(m)` still has a builtin node carrying only
a label (`packages/gleam_ir/src/eyg/ir/tree.gleam:42`), and no rewrite-shaped constructor - `Rewrite`,
`Substitution`, `Manifest`, `Foreign`, `Guard` - has been added to it. `cid.from_tree` hashes the term
block and nothing else (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`), so a rewrite inside the term
would change the address of every program that uses it.

What the claim does **not** say: that a manifest exists as data. Today the only host bodies are string
literals in `packages/gleam_compiler/src/eyg/compiler/js.gleam`, and the CAR header has no field for
one - it is `Header(version: Int, roots: List(v1.Cid))` (`packages/gleam_ir/src/eyg/ir/car.gleam:15-21`),
which is the whole CARv1 header. The invariant is a fence on the IR, and it is checkable now because
the grant it would attach to (`cli.ffi-declaration`) exists. Where the manifest itself lives is still
open: `notes/ffi-presentation-manifest-container.md`.
