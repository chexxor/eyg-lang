# weave — milestone plan

Level 2 of 3. Parent: `PLAN.md` §6.3. Work items map to goal tasks
`weave-plan` (this document), `weave-m0`, `weave-m1`.

## Scope

The structural editor that lives inside text editors: `.eyg` text stays the
document; structure is an affordance layer served by one LSP server. Design
target: Deuce (widgets over text, shift-to-reveal, escape to plain text).
Host-editor-based by design, **not** browser-based (decision D1; user
constraint: "Weave stays host-editor-based (not browser)").

- **M0** (task `weave-m0`, **KILL GATE**): lossless CST for `.eyg` +
  round-trip property tests on the corpus. Learn-or-kill: *does 100%
  round-trip hold?* If not, **stop and report rather than work around**
  (PLAN.md §6.3; source: "If not, stop — everything depends on it").
- **M1** (task `weave-m1`): LSP with diagnostics + inlay hints, VS Code
  adapter, structural selection (expand/shrink). Learn-or-kill: *is IR↔CST
  mapping fast enough for per-keystroke use?*

Out of scope at prototype depth (PLAN.md §6.3, source §"weave"): Emacs/Neovim
adapters, the transformation menu, dependency analysis, structural clipboard
beyond cut/copy/paste — all M2+.

## CST prerequisite risk (named, per the `weave-plan` contract)

The source calls the lossless CST "the project's central prerequisite"
(source §weave hard problem 1): the current parser drops comments, and
block/`let` layout and blank lines have no CST home, so until `.eyg`
round-trips losslessly, transformations silently reformat code.

**Verified state of the tree (2026-12-15, code beats the source doc):**

- `packages/gleam_parser`: the **lexer already captures comments** as
  `Comment` tokens (`parser/lexer.gleam` emits `t.Comment(...)`; tokens are
  `#(Token, span)` pairs, so every token carries a byte span), but
  `parser.gleam` calls `token.drop_comments()` at all three entry points
  (`parser.gleam:17,80,95`). So comments exist in the token stream and are
  discarded before parsing. `token.gleam` can also render a comment back
  (`"//" <> content`).
- The parser produces **IR** (`ir.Node`), not a CST; nothing in the tree
  round-trips text today.
- `packages/morph` is **IR-based** (`editable.from_annotated(node)` takes an
  IR node); it is lever's/lattice's substrate, not weave's. weave's CST is
  new work over the lexer, not a morph extension.
- `packages/vscode-eyg` is a **syntax-highlighting-only** extension (TextMate
  grammar + `language-configuration.json`; no LSP, no commands). It is the
  base weave M1 extends, not a replacement.

**The risk, stated plainly:** a lossless CST must (a) stop discarding comment
tokens and keep them as trivia, (b) reconstruct layout/blank lines — feasible
from token byte spans (the gaps between tokens), and (c) provide `cst -> ir`
and `ir -> cst` (surgical, preserving trivia) mappings against `gleam_ir`.
The kill gate is the round-trip property test on the corpus; if it does not
hold at 100%, weave stops and reports (the named kill gate in the goal).

## Layout decision (L1, refined at M0 start)

- **weave core — M0 layout decision (made 2026-12-15, M0 start)**: extend
  `gleam_parser`, do NOT create a new package yet. M0 adds two things inside
  `gleam_parser`: (a) a trivia-preserving entry point (lex without the
  `drop_whitespace`/`drop_comments` drops), and (b) a `cst` module (node model
  + `cst -> text` render + `cst <-> ir` mappings). Adding modules does not
  touch the existing IR path, so consumers do not ripple, and the
  gleam-gate still runs on `gleam_parser`. Rationale: a new package means a
  new `gleam.toml`, which is a named escalation (user constraint), and M0's
  round-trip kill gate needs no separate package. **Trigger to revisit:** at
  M1, when the LSP server + selection algebra need a home, split
  `packages/weave` out then and flag the new `gleam.toml` to the operator
  first.
- **LSP server**: served from the weave core package (one server, many hosts —
  source: "Don't write three editors ... The LSP is the product"). Custom
  requests per source §weave: `eyg/selectParent`, `eyg/selectChild`,
  `eyg/expandSelection`, `eyg/moveHole{Next,Prev}`; standard
  `publishDiagnostics`, `inlayHint`.
- **VS Code adapter**: extends `packages/vscode-eyg` (which already declares
  the `eyg` language + grammar); adds the LSP client, structural selection
  commands and inlay hints. Adapters are thin (~source: "~400 lines each").
- Dependencies must stay within what the repo already uses (gleam_ir,
  gleam_parser, lustre-free core). **Any new `gleam.toml` dependency is an
  escalation** (user constraint), not a plan decision.

## M0 work items (task `weave-m0`, kill gate)

- **W0.1** trivia-preserving token stream: an entry point that keeps comment
  tokens (and their spans) instead of `drop_comments()`. Gate: unit tests that
  a comment survives the token stream with its span.
- **W0.2** CST node model: a concrete-syntax tree over the token stream —
  nodes for the surface forms with trivia (comments, layout/blank-line gaps
  from spans) attached. Pure data, no I/O (decision D4). Gate: `gleam format`,
  `gleam build --warnings-as-errors`, unit tests per node kind.
- **W0.3** `cst -> text` (render): reproduce the exact input bytes from a CST.
  Gate: property test — for every corpus program, `render(parse(text)) == text`
  byte-for-byte.
- **W0.4** `cst -> ir` and `ir -> cst` mappings against `gleam_ir`, surgical
  (preserve trivia). Gate: round-trip property tests on the corpus
  (`text -> cst -> ir -> cst -> text` is the identity on text; `cst -> ir`
  agrees with `gleam_parser`'s IR on the pure subset).
- **W0.5** corpus round-trip demonstration + evidence: run the round-trip
  property test over all 30 corpus programs; record the pass rate. **Kill
  gate: if it is not 100%, stop and report — do not work around.**
- M0 gates: `bin/agent/gate.sh <pkg>` PASS for every touched package;
  `bin/agent/audit.sh` exit 0; `eyg script entry.eyg` only if `eyg_packages/`
  changes (it should not).

## M1 work items (task `weave-m1`)

- **W1.1** LSP server skeleton: `initialize`, `textDocument/didOpen/didChange`,
  `publishDiagnostics` over the weave core. Gate: a headless LSP client
  round-trips a diagnostics request on a corpus file.
- **W1.2** diagnostics: parse/type errors surfaced as LSP diagnostics (reuse
  `gleam_analysis`/the CLI's diagnostics if available). Gate: a corpus program
  with an error reports it.
- **W1.3** inlay hints: expected types at expression positions (source: "inline
  expected types"). Learn-or-kill signal lives here: *is IR↔CST mapping fast
  enough for per-keystroke use?* — measured on the corpus (wall time, per
  AGENTS.md "measure before you quote a cost"). Gate: a measured per-keystroke
  budget on the large corpus programs, recorded.
- **W1.4** structural selection: `eyg/selectParent`, `eyg/selectChild`,
  `eyg/expandSelection` (expand/shrink a selection up/down the CST). Gate:
  property tests on the corpus — select-to-root then shrink back is the
  identity; no dead ends (reuses the trunk navigation invariants).
- **W1.5** VS Code adapter: extend `packages/vscode-eyg` with the LSP client,
  the structural-selection commands and inlay hints. Gate: demonstrated in VS
  Code/VSCodium on a corpus file (recorded evidence: commands run plus observed
  output, or a headless adapter test).
- M1 gates: `bin/agent/gate.sh <pkg>` PASS (including pure-core property tests
  for the CST mappings and selection algebra); `bin/agent/audit.sh` exit 0.

## Pitfalls checklist (source §weave) — honoured, checked at close

1. **Lossless syntax** — comments/layout/blank lines have a CST home; nothing
   reformats silently. W0.1-W0.5; the kill gate enforces it.
2. **Neovim's ceiling** — Neovim can decorate but not mutate a tree; any
   structural edit there is a text edit computed by the server. Out of scope at
   prototype depth (VS Code first), noted so the LSP shape does not assume a
   Neovim tree API.
3. **Don't write three editors** — one core + one LSP; adapters are thin. The
   VS Code adapter (W1.5) consumes the LSP, it does not reimplement selection.

Principle from source §weave: ".eyg files stay text ... git, review and grep
keep working." The CST is an affordance layer; the file format never changes.

## Order

W0.1 → W0.2 → W0.3 → W0.4 → W0.5 → **M0 kill gate** → W1.1 → W1.2 → W1.3 →
W1.4 → W1.5 → M1 review. weave closes (M0+M1 demonstrated, findings written,
Review updated) before lattice starts (PLAN.md §5).

## Review

- 2026-12-15, delegate (self-review per PLAN.md §4): no scope change beyond
  the confirmed goal, so no operator review needed. Decisions: weave core as a
  new package over the existing lexer (preferred over editing `gleam_parser`'s
  IR output, to avoid rippling its many consumers — exact boundary deferred to
  M0 start); LSP served from the core (one server, many hosts); VS Code adapter
  extends the existing highlighting-only `packages/vscode-eyg`; the CST
  prerequisite risk is named and bounded by the M0 round-trip kill gate. The
  M0/M1 split follows PLAN.md §6.3 and the source's own milestone table
  (M0 lossless CST + round-trip; M1 LSP + inlay hints + VS Code adapter).
  New-dependency escalations are flagged, not assumed.
- 2026-12-15, delegate (M0 close-out): **kill gate PASSED — 30/30.** The lossless
  CST (`packages/gleam_parser/src/eyg/parser/cst.gleam`, layout decision above)
  round-trips every benchmark corpus program byte-for-byte
  (`render(parse(text)) == text`, recorded as `weave M0 corpus round-trip:
  30/30`, BEAM + JavaScript, 204 tests, `gate.sh gleam_parser` PASS). W0.1 pinned
  the lexer invariants first (contiguity; the escape-decode and invalid-escape
  holes that force span-slicing). W0.4: `cst.to_ir` recovers `parser.block`'s IR
  (dag_json agreement). Findings/trade-offs: (1) IR spans can overlap (synthesized
  nodes reuse spans) and a trailing `let` gets a synthesized empty span, so the
  CST partitions the stream top-down and orphans hoist to the nearest ancestor —
  losslessness is independent of span quality, but nesting for trailing-let chains
  is degraded (an M1 selection concern, not a kill-gate one); (2) the `ir -> cst`
  direction is the surgical-edit path (it must preserve trivia bare IR cannot), so
  it is deferred to M1; (3) the corpus round-trip runs over an embedded snapshot
  (`corpus_snapshot.gleam`, generated from `editors/corpus`) so the gate is
  hermetic on both targets — regenerate after any corpus change. M1 (LSP +
  diagnostics + inlay hints + VS Code adapter + structural selection) is next.