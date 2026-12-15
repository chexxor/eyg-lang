# weave — milestone plan

Level 2 of 3. Parent: `PLAN.md` §6.3. Work items map to goal tasks
`weave-plan` (this document), `weave-m0`, `weave-m1`, `weave-m2`.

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
  mapping fast enough for per-keystroke use?* VS Code/VSCodium is not
  installed on this host, so the W1.5 adapter demonstration uses the
  headless-adapter-test path W1.5's gate already permits.
- **M2** (task `weave-m2`, added at plan-revision, PLAN.md D5): selection
  property tests across hosts + transformation surface. Learn-or-kill: *does
  expand-shrink satisfy "up then down = identity" as a property test?*

Out of scope (PLAN.md D5, source §"weave"): Emacs/Neovim adapters, dependency
analysis, structural clipboard beyond cut/copy/paste — M4. The transformation
menu moves from out-of-scope into M2 (W2.2) at the scope expansion.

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
  **Resolved at plan-revision (2026-12-15): the server lives in `gleam_cli`**
  (JS-only, bun — the runtime a VS Code adapter spawns; it already depends on
  `eyg_parser` with the CST, `eyg_analysis`, `eyg_interpreter`; no new
  package, no new dependency, no escalation). The M0 trigger to split
  `packages/weave` stays deferred: a separate package is a new `gleam.toml`
  and needs an explicit operator flag (PLAN.md §8.1).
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
  round-trips a diagnostics request on a corpus file. **Done 2026-12-15**
  (Review entry below): `eyg lsp` command, pure protocol core in
  `gleam_cli`, headless gate passed both in-process and over real stdio.
- **W1.2** diagnostics: parse/type errors surfaced as LSP diagnostics (reuse
  `gleam_analysis`/the CLI's diagnostics if available). Gate: a corpus program
  with an error reports it. **Done 2026-12-15** (Review entry below): the
  checker's reports ride the same publishDiagnostics channel; the Lookup
  boundary is recorded, not hidden.
- **W1.3** inlay hints: expected types at expression positions (source: "inline
  expected types"). Learn-or-kill signal lives here: *is IR↔CST mapping fast
  enough for per-keystroke use?* — measured on the corpus (wall time, per
  AGENTS.md "measure before you quote a cost"). Gate: a measured per-keystroke
  budget on the large corpus programs, recorded.

  **Measured 2026-12-15, post-optimization** (warm, slowest of 10, wall time,
  `test/eyg/parser/edit_perf_test.gleam`; large tier = the 5 corpus programs
  >= 4000 bytes; "full" = lex + drops + block + CST build + render):

  | program | BEAM full | JS full | pre-opt BEAM | pre-opt JS |
  |---|---|---|---|---|
  | large/01_chain | 56.0 ms | 134.6 ms | 98.4 | 376 |
  | large/02_record | 22.8 | 43.2 | 34.7 | 113 |
  | large/03_tower | 72.1 | 122.5 | 97.3 | 308 |
  | large/04_big_list | 28.1 | 47.7 | 46.8 | 135 |
  | large/05_function_zoo | 55.6 | 119.3 | 87.6 | 347 |

  The optimization: single-pass `claim` in `cst.gleam` replaces the per-child
  double `list.filter`, with an early stop once token starts pass the span end
  (starts are non-decreasing). ~1.4-1.75x on BEAM, ~2.5-2.9x on JS. The 30/30
  round-trip kill gate still passes on both targets: losslessness is
  independent of nesting, and any exact tiling passes.

  **W1.3 verdict against the 100 ms/iter budget (a construct, recorded here):
  LEARN, not kill.** BEAM passes every large program (max 72.1 ms). JS passes
  the two shallow programs (02_record 43.2, 04_big_list 47.7) and fails the
  three deep ones (01_chain 134.6, 03_tower 122.5, 05_function_zoo 119.3).
  Per-keystroke use is viable with a debounce >= 150 ms on the large tier;
  typical corpus programs (< 3 KB) sit far inside the budget. Recorded as
  unmeasured: the full LSP tick adds inference (`gleam_analysis`) on top, which
  may dominate — W1.2 measures the end-to-end tick before the editor claims
  per-keystroke latency. A regression ceiling (`full_pipeline_ceiling_us =
  250_000`, ~2x the measured JS worst case) is asserted in the perf test, so a
  build regression fails a test instead of slowing the editor.
- **W1.4** structural selection: `eyg/selectParent`, `eyg/selectChild`,
  `eyg/expandSelection` (expand/shrink a selection up/down the CST). Gate:
  property tests on the corpus — select-to-root then shrink back is the
  identity; no dead ends (reuses the trunk navigation invariants).
  **Done 2026-12-15** (Review entry below): path algebra + four LSP custom
  requests; corpus property tests 30/30; the anchored round trip is the
  identity that holds - per-node identity is impossible on this tree and the
  loss is quantified as a finding.
- **W1.5** VS Code adapter: extend `packages/vscode-eyg` with the LSP client,
  the structural-selection commands and inlay hints. Gate: demonstrated in VS
  Code/VSCodium on a corpus file (recorded evidence: commands run plus observed
  output, or a headless adapter test).
  **Done 2026-12-15** (Review entry below): zero-dependency JS adapter +
  server-side inlay hints; demonstrated headlessly (VS Code/VSCodium not on
  this host) AND end-to-end over real stdio through the adapter's own modules.
- M1 gates: `bin/agent/gate.sh <pkg>` PASS (including pure-core property tests
  for the CST mappings and selection algebra); `bin/agent/audit.sh` exit 0.

## M2 work items (task `weave-m2`)

- **W2.1** selection property tests over the corpus: expand/shrink
  (`eyg/expandSelection`, `eyg/selectParent`, `eyg/selectChild`) satisfy
  up-then-down = identity and have no dead ends (reuses the trunk navigation
  invariants; M1 W1.4 builds the algebra, W2.1 proves it on all 32 programs
  — the corpus grew 2026-12-15, D7; the W1.4 suite re-ran 32/32, recorded in
  the Review below). **Design refinement, recorded at W2.1 start:** the
  algebra-level corpus property (anchored round trip + no dead ends, P1-P4
  of `corpus_selection_test.gleam`) is the corpus-wide proof; W2.1 adds the
  command-level proof — the full up-then-down cycle through the four `eyg/`
  requests (selectNode → iterated selectParent to the root, no dead end →
  iterated selectChild back at the anchor → the same landing) over hermetic
  programs mirroring the corpus constructs, including the shared-anchor
  shape of `13_shared_list`. Hermetic mirrors follow the trunk convention
  (navigation-spec.md §4: "hermetic string constants mirroring the benchmark
  corpus"); the corpus-wide proof stays at the algebra layer, where the
  snapshot lives.
- **W2.2** transformation surface: a subset of the trunk command vocabulary
  (`wrap`, `split`, `abstract` from `commands.md`) served as LSP custom
  requests over the CST; every transformation renders back to text losslessly
  (the M0 round-trip property applies to each). **Design refinement, recorded
  at W2.2 start:** the subset is `wrap` (lambda/list/record kinds) and
  `abstract` (extract let); `split` is recorded as a gap per `commands.md`
  ("no morph equivalent — nearest are extend+delete") and is not served;
  an editor that needs it composes the two or morph gains a real
  implementation. Transformations are pure text-over-CST-span operations in
  a new `eyg/parser/transform.gleam`; a transformation that would produce
  malformed text is refused (principle 5: say exactly why), and each result
  must satisfy `render(parse(result)) == result` — a test, not an assertion.
- **W2.3** demonstration: selection + at least two transformations on a corpus
  file through the VS Code adapter and the headless host; evidence = commands
  plus observed output (PLAN.md D6).
- M2 gates: `bin/agent/gate.sh <pkg>` PASS; `bin/agent/audit.sh` exit 0;
  Review entry + findings updated.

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
W1.4 → W1.5 → M1 review → W2.1 → W2.2 → W2.3 → M2 review. weave closes
(M0+M1+M2 demonstrated, findings written, Review updated) before lattice
starts (PLAN.md §5).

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
- 2026-12-15, delegate (plan-revision, task `plan-revision`): M2 section
  added (PLAN.md D5). Layout resolution recorded: the LSP server lives in
  `gleam_cli` (no new package/dependency, no escalation; `packages/weave`
  split stays deferred behind an operator flag). W1.5 note: VS Code/VSCodium
  is not installed on this host, so the adapter demonstration uses the
  headless-adapter-test path. M2 = selection property tests (W2.1) +
  transformation surface (W2.2) + demonstration (W2.3).
- 2026-12-15, delegate (weave-m1, W1.3 measurement): CST build optimization
  + per-keystroke budget measured; verdict **LEARN** (numbers and the
  debounce verdict in W1.3 above). Single-pass `claim` in `cst.gleam`
  (replaces the per-child double filter); perf probes committed
  (`perf_clock.gleam`, `perf_ffi.mjs`, `edit_perf_test.gleam`, regression
  ceiling asserted). 30/30 kill gate still passes both targets; 205 tests;
  `bin/agent/gate.sh gleam_parser` PASS (beam + javascript) and the EYG
  suite green (158 passed) in the same run. Toolchain traps hit and fixed:
  this Gleam version has no parenthesized grouping (`let x = (a + b)` is a
  syntax error - group with `{ }` or split into steps), and a line starting
  with `(` is read as a continuation of the line above.
- 2026-12-15, delegate (weave-m1, W1.1): **LSP server skeleton done, headless
  gate PASSED.** `eyg lsp` is a new CLI command: the pure protocol core
  (`packages/gleam_cli/src/eyg/cli/lsp.gleam`) does framing (Content-Length
  over a UTF-8 buffer, byte-exact bodies), JSON-RPC dispatch
  (`initialize`/`initialized`/`shutdown`/`exit`/`didOpen`/`didChange`/
  `didClose`), and diagnostics conversion; the stdio shell
  (`lsp_stdio.gleam`) owns only the event loop (tui's promise-executor +
  mutable-reference + guarded-callback pattern) and the exact-byte writes
  (`io.print` adds no newline, which the framing requires). Diagnostics at
  this depth are parse diagnostics: the document text goes through
  `touch_grass/source.parse_diagnostic` - the same entry point `eyg check`
  uses - so an editor sees what the CLI would say, positioned by the byte
  spans the parser blames and converted with `location.position_at`.

  **Gate evidence.** In-process: 13 protocol tests in
  `test/eyg/cli/lsp_test.gleam` (framing single/two/partial/missing-header,
  initialize capabilities, didOpen clean -> empty diagnostics, didOpen broken
  -> one positioned severity-1 diagnostic, didChange replaces, didClose
  clears, unknown method -> -32601, shutdown -> null, exit -> stop); full
  suite 244 passed. Over real stdio: `demo/lsp_client.cjs` (headless client
  spawning the built CLI) against `editors/corpus/small/01_arith.eyg`:
  6/6 PASS - initialize capabilities, clean program empty diagnostics,
  broken program one positioned error, repair clears, shutdown null, exit
  code 0 (`weave W1.1 headless LSP gate: PASS`). `bin/agent/gate.sh
  gleam_cli` PASS (javascript target) + EYG suite green in the same run.

  **Recorded boundaries:** positions are declared utf-16 but columns come
  from grapheme counting - identical on the ASCII corpus, an emoji-heavy
  source can shift a column by the surrogate width (fix = a utf16-code-unit
  walk, not needed at prototype depth); the server refuses an interactive
  terminal (piped stdio only). Rejected: a framing layer in JS FFI - the
  pure-Gleam framer keeps the whole protocol testable without a host.

  Toolchain notes added to the pitfalls: this Gleam has no parenthesized
  grouping, no recursive local closures (again - `feed` had to become a
  top-level function), `list.find` returns Result, `bit_array.slice` with a
  negative take means "last N bytes" (the framing rest bug), and pattern
  assertions need `let assert`.
- 2026-12-15, delegate (weave-m1, W1.2): **type diagnostics done, gate
  PASSED.** When a document parses, its type failures come from the same
  checker the `eyg check` command runs: `infer.check` over the parsed IR with
  the CLI's own context (`infer.pure() |> with_effects(interface.types(
  computer.effects())) |> with_declarations(check.extern_declarations(text))`
  - `extern_declarations` made public in `check.gleam`, one table, two
  consumers), reports through `diagnostics.from_analysis`, each site's span
  converted exactly like a parse site. The checker's words reach the editor
  verbatim (`type mismatch: Integer required, String supplied` in the demo).

  **The Lookup boundary, recorded not hidden.** `infer.check` is a pure state
  machine; a document whose imports the pure context cannot resolve stops at
  `Lookup` (hub and file resolution are effects, and the core is pure). Such
  a document keeps parse diagnostics and gets no invented type errors - tested
  (`imported_program_keeps_parse_diagnostics_test`). The realistic corpus
  programs import via relative paths, so at W1.2 depth they are parse-only;
  resolving imports from the shell (file reads for relative imports) is the
  named next step if an editor needs type errors on them.

  **Gate evidence.** 2 new in-process tests (type error -> one positioned
  severity-1 diagnostic containing the checker's message; import boundary ->
  empty diagnostics); suite 246 passed. Demo extended: a didChange to
  `let x = 5 / let y = !int_add(x, "2") / y` publishes the type mismatch over
  real stdio - 7/7 PASS (`weave M1 headless LSP gate: PASS`).
  `bin/agent/gate.sh gleam_cli` PASS.

  **Trap hit:** `gleam test` repoints the generated `gleam@@private_main_*.mjs`
  at the test module, so a demo that spawned it ran the test suite instead of
  the server. The demo now imports the stable app module through its own
  `demo/lsp_server_entry.mjs` wrapper (fallback: `gleam run`). Recorded for
  `docs/world/traps.md` at clock-out.
- 2026-12-15, delegate (weave-m1, W1.4): **structural selection done, gate
  PASSED.** `eyg/parser/selection.gleam` (gleam_parser): a selection is a
  path - child indices from the root, root-first - because the CST carries no
  parent pointers. The algebra is total: `expand` is the strict prefix drop
  with the root as its fixed point, `shrink` is the fixed point at the leaf
  it lands on, `select_at`/`enclosing` are the position-driven entry points,
  `all_paths` enumerates for the property tests. Four LSP custom requests on
  the same core (`eyg/selectNode`, `eyg/selectParent`, `eyg/selectChild`,
  `eyg/expandSelection`), each returning `{path, span}`; spans are UTF-8 byte
  offsets - identical to UTF-16 offsets on the ASCII corpus, recorded with
  the utf-16 boundary. Errors: -32602 for params the request cannot use, -32603
  when the document does not parse (selection needs a CST; a broken document
  gets no invented selection).

  **Gate evidence.** `corpus_selection_test.gleam` over the 30-program
  snapshot: `weave W1.4 selection: 30/30 programs hold every property, 50058
  nodes, 0 empty-span (unselectable), 34230 of 50058 nodes own-start-
  reachable, 34236 reachable from some byte, 38644 chain checks over the
  depth cap`. Parser suite 215 passed; CLI suite 251 passed (5 new wire tests
  cross-check each request against the pure algebra); `bin/agent/gate.sh
  gleam_parser` PASS (beam + javascript) and `gate.sh gleam_cli` PASS, EYG
  suite 158/0 in both runs.

  **Finding - the M0 span degradation, quantified.** The plan's gate wording
  ("select-to-root then shrink back is the identity") cannot hold per node on
  this tree: synthesized IR spans let a node's first child start at the
  parent's own first byte, and sibling spans overlap, so the position is
  genuinely ambiguous - selecting at a node's own first byte lands on the
  innermost (or first-overlapping) covering node, not the node itself. Only
  68% of nodes are own-start-reachable (68.5% from some byte - the loss is
  shadowing, not anchoring). What holds everywhere, in the trunk's terms:
  the **anchored round trip** (I2's path round trip, position-defined: every
  in-document offset lands on a node covering it, and expanding to the root
  and shrinking back at the same anchor returns the same landing - 30/30
  programs), and the total commands with fixed points at the ends (I6 shape).
  The anchor rule is first-sibling-wins, mirroring the CST build's own token
  claim, so selection never disagrees with the tree. Empty-span nodes: 0 in
  this snapshot - the M0 trailing-let empty-span synthesis does not manifest
  here; the degradation shows as same-start and overlap instead. W2.1 refines
  the reachability measurement; the editor contract is anchored, not per-node.

  **Toolchain traps (new):** a partial labelled constructor pattern
  (`Branch(children: x)`) fails on this Gleam (1.19.2) with "Incorrect arity"
  and mis-bound fields - use full field patterns (`Branch(node: _, children: x)`);
  `assert` is not an expression (a case branch after `_ ->` rejects it) -
  filter-and-compare or `let assert`; `int.range`'s `to` is exclusive; `list.first`
  and `dict.get` return Result; `string.join`'s separator and `int.range`'s
  args are labelled; `json.array` needs `from:` + `of:` - `json.preprocessed_array`
  is the one-arg form.
- 2026-12-15, delegate (weave-m1, W1.5): **VS Code adapter + inlay hints
  done, gate PASSED.** Two halves, one contract.

  **Server: `textDocument/inlayHint`** in `lsp.gleam` (capability
  `inlayHintProvider`, resolveProvider false). The hints are the expected
  types at the positions that carry them - every `let` definition and every
  `Apply` argument - from one `infer.check` run over the same context the
  type diagnostics build; the label is `": " <> type_debug.mono(type_)` at
  the node's end position (`let x = 5: Integer`, `!int_add(x: Integer, 3:
  Integer)`). Rules, recorded: a node whose checker status is an error gets
  no hint (the diagnostic already blames it, and a best-effort type there
  would contradict it); a synthesized `#(0, 0)` span gets no hint (the M0
  finding again); the request's `range` is ignored at prototype depth (the
  whole document is hinted, the host filters what it shows); an unparseable
  document answers with no hints, not an error (the diagnostics channel
  carries the failure); a `Lookup` import keeps the W1.2 boundary - no types,
  no invented hints. +4 tests; suite 255 passed.

  **Adapter: `packages/vscode-eyg` from grammar-only to working extension.**
  `extension.js` spawns the server from config (`eyg.serverPath`/`serverArgs`,
  default `eyg lsp`), collects diagnostics, registers the inlay-hints
  provider, and wires four commands (`eyg.selectNode/selectParent/
  selectChild/expandSelection`, keybindings ctrl+alt+s/up/down/right).
  `src/framing.js` (Content-Length encode/parse, byte-exact),
  `src/client.js` (hand-rolled thin client: request correlation by id,
  notifications, initialize/shutdown), `src/offsets.js` (VS Code UTF-16 code
  units <-> the server's UTF-8 byte offsets; surrogate-aware; a byte offset
  inside a multi-byte character snaps to the character's start, never cuts),
  `src/selection.js` (SelectionController: the current path per document uri,
  so parent/child grow and shrink what the last request returned; the
  expandSelection end is sent inclusive - VS Code's range end is exclusive,
  so end - 1). Pitfall 3 honoured: the controller consumes the server's
  requests, it does not reimplement selection.

  **Decision - zero npm runtime dependencies.** `vscode-languageclient` was
  rejected: its dependency tree buys capability negotiation and document-sync
  machinery the server does not need (full sync, four custom requests), and
  the protocol is already proven server-side. The hand-rolled client is the
  place to replace if the protocol grows beyond this subset; framing is
  already proven headlessly. The logic modules are pure over injected streams,
  so the whole adapter is testable without vscode - which this host needs,
  since VS Code/VSCodium is not installed (the headless-adapter-test path the
  plan-revision entry recorded).

  **Gate evidence.** Headless: `node --test "test/*.test.js"` - 14/14
  (framing: round trip, partial chunk, two bodies one chunk, multi-byte
  byte-exactness; offsets: ascii both ways incl. line-end clamping, surrogate
  pair `a\u{1F331}b` at byte 24, snap-inside-emoji; client: id correlation +
  notification dispatch, error rejection; selection: all four commands with
  fake client/editor, no-selection reports, server error reported not thrown).
  In-process: gleam_cli suite 255 passed, `bin/agent/gate.sh gleam_cli`
  PASS. End-to-end: `demo/lsp_structured_demo.cjs` - the adapter's OWN modules
  (client, offsets, selection controller) against the real server over stdio
  on `01_arith.eyg`: 13/13 PASS - initialize advertises the inlay hint
  provider, clean document empty diagnostics, **7 inlay hints** (3 lets +
  4 apply arguments) every one labelled `": <type>"` at a position, selectNode
  sends the cursor's byte offset and applies the returned span, the span
  covers the cursor byte, selectParent/selectChild carry the remembered path,
  expandSelection sends the inclusive byte range and the enclosing node holds
  it whole, server exits 0 (`weave W1.5 structured demo: PASS`). The W1.1
  diagnostics demo re-run after the change: 7/7 PASS, no regression.

  **Trap (new):** `node --test test/` fails on Node 24 with MODULE_NOT_FOUND
  (the directory argument is resolved as a module); the package script uses
  `node --test "test/*.test.js"`. **Recorded boundary:** the selection
  params are UTF-8 byte offsets - identical to UTF-16 on the ASCII corpus,
  the W1.4 boundary again; the adapter's offsets module is where the
  encodings meet, so a non-ASCII corpus pays the conversion there, not in the
  server.
- 2026-12-15, delegate (weave-m1 M1 close-out): **M1 complete.** Source
  §weave principles and pitfalls re-read at close, each checked against what
  M1 delivered:

  **Pitfalls (source §weave).** (1) *Don't write three editors* - honoured:
  one server (`gleam_cli`'s `lsp.gleam`), one adapter; the SelectionController
  consumes the server's requests, it does not reimplement selection (the
  adapter's pure logic is ~4 modules, the commands are 4 thin wires). (2)
  *Don't require structural mode* - honoured: selection is opt-in
  (commands/keybindings), the document stays a plain text buffer, nothing is
  modal. (3) *Don't publish to one marketplace only* - N/A at this depth:
  nothing is published (local commits only; publishing is the operator's
  act); the extension is vsce-ready but unlisted. (4) *Don't invent a second
  grammar* - honoured: the CST lives in `gleam_parser` (the M0 layout
  decision), the parser was extended, never forked. (5) *Don't leak
  host-specific keybindings into the core* - honoured: the core speaks
  `eyg/selectNode`-style semantic requests; ctrl+alt+* lives only in the
  adapter's package.json. (6) *Don't skip the target-positions idea* -
  deferred: mouse polygons for whitespace insertion are not built at
  prototype depth; selection is keyboard/command-driven (the source's own
  M2+ surface). Recorded, not forgotten.

  **Principles (source §weave).** (1) *Text is the document; structure is a
  lens* - honoured: M1 rewrites no text; `.eyg` files, git, review and grep
  are untouched. (2) *Every structural command available as a text edit,
  undoable in one step* - vacuously true for M1 (selection edits nothing);
  it binds W2.2, where every transformation must render back to text
  losslessly (the M0 property applies per transformation). (3) *Diagnostics
  and types always-on, never modal* - honoured: diagnostics publish on every
  open/change; inlay hints ride the standard channel, host-toggled. (4)
  *Identical semantics across hosts* - one server, one host at this depth;
  Emacs/Neovim adapters are M4 in the source and out of scope here (the LSP
  shape carries no host assumptions: byte offsets + paths, no tree API). (5)
  *Never reformat code a user didn't touch* - honoured: no M1 component
  writes to the document. (6) *Structural operations compose with native
  editing* - honoured at selection depth: the returned span is applied as a
  native editor selection; the structural clipboard (source's
  `eyg/structuralCopy|Cut|Paste`) is deferred with M3/M4.

  **Deuce's modality discipline, recorded as a deviation.** The source notes
  Deuce's shift-to-reveal widgets; M1 ships no widgets and no Shift-held
  mode - commands and keybindings instead. No widget means no modality to
  police; if widgets arrive (M2+), shift-to-reveal is the idiom to copy.

  **The M1 learn-or-kill signal (source milestone table): "is IR<->CST
  mapping fast enough for per-keystroke use?" - LEARN, not kill.** W1.3's
  measured verdict: BEAM under the 100 ms/iter budget on every large corpus
  program (max 72.1 ms), JS on two of five (worst 134.6 ms) - per-keystroke
  viable with debounce >= 150 ms on the large tier, typical (< 3 KB) programs
  inside budget everywhere. The regression ceiling (250_000 us) is asserted
  in the perf test, so a build regression fails a test. Unmeasured and
  recorded as such: the full LSP tick adds inference on top (inlay hints and
  diagnostics each run `infer.check`); the W1.5 demo exercises one tick
  per request, not a keystroke stream.

  **M1 gate evidence, aggregated.** Parser suite 215 passed; CLI suite 255
  passed; `bin/agent/gate.sh gleam_parser` PASS (beam + javascript) and
  `gate.sh gleam_cli` PASS; corpus round-trip 30/30 and corpus selection
  properties 30/30 (both targets where run); headless adapter 14/14; stdio
  demos: W1.1/W1.2 7/7, W1.5 structured 13/13; `bin/agent/audit.sh` exit 0
  (this session). Findings carried into M2: the span-degradation finding
  (W1.4) sets W2.1's measurement target - the anchored round trip is the
  editor contract, per-node own-start reachability stays quantified, not
  required.
- 2026-12-15, delegate (corpus-extension re-run, lever-m2 L2.1 / O4 ruled B):
  the benchmark corpus grew 30 -> 32 programs (small/13_shared_list, 25 IR
  objects; small/14_numeric_record, 11 objects; the 20-30 deviation is D7).
  The weave corpus snapshot was regenerated
  (`packages/gleam_parser/test/eyg/parser/corpus_snapshot.gleam`, 32 entries)
  and the parser suite re-run over it: **round-trip 32/32**; selection
  properties 32/32 (`weave W1.4 selection: 32/32 programs hold every
  property, 50154 nodes, 0 empty-span (unselectable), 34290 of 50154 nodes
  own-start-reachable, 34296 reachable from some byte, 38644 chain checks over
  the depth cap`); 215 tests passed, no failures. Node count moved 50058 ->
  50154 (+96 over the two programs); chain checks unchanged at 38644 (the new
  programs are shallow). The two `total |> should.equal(30)` assertions
  (corpus_roundtrip_test, corpus_selection_test) were updated to 32: the
  invariant "the snapshot is the whole corpus" still holds; the M0 kill-gate
  record (30/30) above stays historical. M2 (W2.1 selection refinement) now
  measures over 32 programs.
- 2026-12-15, delegate (weave-m2 W2.1): **command-level selection property
  done, gate PASSED.** The source's M2 signal - "does expand-shrink satisfy
  'up then down = identity' as a property test?" - is answered **YES at both
  layers** (design refinement recorded above at W2.1 start). `lsp_test.gleam`'s
  `up_then_down_identity_through_requests_test`: three hermetic mirror
  programs (the clean shape, the `13_shared_list` shared-anchor shape, a
  record+select shape) x every anchor (77 total): `selectNode` lands and is
  cross-checked against `selection.select_at`; iterated `selectParent` reaches
  the root in exactly depth steps, no dead end, the root is its own parent;
  iterated `selectChild` back at the anchor returns the same landing. Every
  step cross-checked against the pure algebra; a vacuity guard (>= 3 anchors
  per mirror) keeps it honest. The corpus-wide proof stays the W1.4 suite,
  re-run 32/32 after the corpus extension (entry above). Gate: `gate.sh
  gleam_cli` PASS (javascript, 256 tests at that commit).
- 2026-12-15, delegate (weave-m2 W2.2): **transformation surface done, gate
  PASSED.** `eyg/parser/transform.gleam`: `wrap` (lambda/list/record) and
  `abstract` (extract let) - the commands.md subset; `split` stays the
  recorded gap, not served. Transformations are text surgery driven by CST
  spans (the node's span is replaced; abstract replaces first, then inserts
  the `let` at the line start, so the insert offset is unaffected); every
  result must pass the M0 contract - parse, render losslessly, convert to IR -
  before it leaves the module, else it is refused with the reason (principle
  5). Reserved names (`handle`/`perform`/`extern`, navigation-spec F4) are
  refused explicitly. LSP requests `eyg/wrap` + `eyg/abstract` (response
  `{"text": ...}`, the whole transformed document; -32602 refusal names why,
  -32603 unparseable). Tests: gleam_parser 11 + the corpus property over all
  32 programs - **wrap-lambda succeeded 214 times, abstract 479; every result
  either refused or holds the M0 contract** (tier caps recorded: small full
  coverage, medium/realistic 8 paths, large 2 - each transformation re-parses,
  and a large parse is 50-70 ms, W1.3); gleam_cli 3 wire tests cross-checking
  each request against the pure module. Gates: `gate.sh gleam_parser` PASS
  (beam + javascript, 226 each); `gate.sh gleam_cli` PASS (javascript, 259);
  EYG suite 158/0 in both runs.
- 2026-12-15, delegate (weave-m2 W2.3 + M2 close-out): **M2 complete.**
  **Adapter gap found and closed:** `extension.js` had no document sync - it
  never sent didOpen/didChange/didClose, so the server held no document and
  every request would answer "document is not open" in real use (the M1 demos
  sent didOpen by hand, which hid the gap). The extension now syncs all three
  notifications (full sync - the server advertises `textDocumentSync: 1`),
  announces documents already open at activation, and `vscode_editor()` gains
  `replaceDocumentText` (replace the full range via `editor.edit`).
  `SelectionController` gains `wrap(kind, label)` + `abstract(name)`: the
  remembered path goes to the request, the returned text becomes the document,
  and the stale path is cleared - the next grow says "select first" rather
  than growing a path into text that is no longer there. Four commands
  (`eyg.wrapLambda/wrapList/wrapRecord/abstract`, label via `showInputBox`,
  cancelled = no request) contributed in package.json.

  **Gate evidence.** Headless adapter: `node --test "test/*.test.js"` 18/18
  (was 14: +4 - wrap/abstract carry path+label/name, replace the document,
  clear the path; without a selection both say so; a refusal is reported, not
  applied, and leaves the selection usable). End-to-end: `demo/
  lsp_transform_demo.cjs` - the adapter's own modules against the real server
  over stdio on `editors/corpus/small/14_numeric_record.eyg`, **15/15 PASS**:
  select the `3` (position computed from the text, never hardcoded) -> wrap
  lambda `n` -> `{x: (n) -> { 3 }, y: 4}` exactly -> didChange republishes
  empty diagnostics (it parses) -> re-select inside the lambda body ->
  abstract `z` -> `let z = 3` / `let point = {x: (n) -> { z }, y: 4}` exactly
  -> empty diagnostics again -> the reserved-name refusal (`handle`) says why
  and changes nothing -> server exits 0 (`weave W2.3 transform demo: PASS`).
  The W1.5 structured demo re-run after the selection.js change: 13/13 PASS,
  no regression. Gates at close: `gate.sh gleam_parser` PASS (beam +
  javascript) and `gate.sh gleam_cli` PASS (EYG suite 158/0 in both runs);
  `eyg_packages/` untouched, so `entry.eyg` is not the changed-surface gate
  (it ran green inside both gate runs).

  **Probe finding worth keeping:** during the W2.3 design probe, a select at
  the wrong character (the comma instead of the `3`) produced a wrap whose
  result did not parse - and the server refused it with the parser's own
  words rather than returning malformed text. That is principle 5 working on
  an unintended input: the refusal channel is exercised by accidents, not
  just tests.

  **The M2 learn-or-kill signal (source milestone table): "does expand-shrink
  satisfy 'up then down = identity' as a property test?" - YES, recorded.**
  Algebra layer: anchored round trip + no dead ends over all 32 programs
  (W1.4 suite, 50154 nodes). Command layer: the full cycle through the four
  `eyg/` requests over the hermetic mirrors, 77 anchors, every step
  cross-checked against the algebra (W2.1). The W1.4 span-degradation finding
  stands: identity holds anchored, not per-node own-start.

  **Source §weave principles and pitfalls re-read at M2 close, each checked
  against what M2 delivered.**

  Pitfalls: (1) *Don't write three editors* - honoured again: W2.3 added no
  new core; the adapter grew wires (four commands, three sync listeners) and
  the controller grew two methods over the same requests. (2) *Don't require
  structural mode* - honoured: transformations run only from an explicit
  selection; the document is always a plain buffer, text editing never
  blocked. (3) *Don't publish to one marketplace only* - N/A, nothing
  published (operator's act; local commits only). (4) *Don't invent a second
  grammar* - honoured: the transformation surgery lives in `gleam_parser`
  (`transform.gleam`) over the M0 CST; no new parse path. (5) *Don't leak
  host-specific keybindings into the core* - honoured: the new surface is
  semantic requests (`eyg/wrap`, `eyg/abstract`) + command ids; no keybindings
  were even added for them (a label prompt is the gesture). (6) *Don't skip
  the target-positions idea* - still deferred with M1 (mouse polygons are
  M2+ source surface; not built, recorded).

  Principles: (1) *Text is the document; structure is a lens* - honoured:
  every transformation output is text; the file format never changes. (2)
  *Every structural command available as a text edit and undoable in one
  step* - M2 binds this and honours it: each transformation returns the whole
  document text, applied as ONE editor edit (one undo step); losslessness is
  enforced per result by the M0 contract, so an undo never has to repair
  reformatted bytes. (3) *Diagnostics and types always-on, never modal* -
  honoured: every didChange (including the transformation's own) republishes
  diagnostics; the demo proves the transformed documents stay clean. (4)
  *Identical semantics across hosts* - one server, one host at this depth; the
  transformation requests carry no host assumptions (paths + whole text).
  (5) *Never reformat code a user didn't touch* - honoured at the byte level:
  the surgery replaces the selected span and inserts the `let`; every other
  byte is the document's own, and the lossless-render check proves it per
  result. (6) *Structural operations compose with native editing* - honoured:
  the transformation answer flows through the native document model, and the
  didChange listener keeps the server in sync with whatever native editing
  follows; the structural clipboard remains deferred with M3/M4.

  **M2 gate evidence, aggregated.** Parser suite 226 passed (both targets);
  CLI suite 259 passed; headless adapter 18/18; stdio demos: W1.1/W1.2 7/7,
  W1.5 structured 13/13 (re-run post-change), W2.3 transform 15/15; corpus
  round-trip 32/32 and selection properties 32/32 (re-run after the corpus
  extension); `gate.sh gleam_parser` + `gate.sh gleam_cli` PASS at close;
  `bin/agent/audit.sh` exit 0 (this session).

  **Findings carried out of M2.** (1) `split` stays the commands.md gap - an
  editor needing it composes extend+delete or morph gains a real
  implementation; (2) document sync is a prerequisite the server cannot
  self-supply - any future host adapter must wire didOpen/didChange/didClose
  (the M1 demo masked this; recorded so the Emacs/Neovim adapters do not
  rediscover it); (3) the transformation refusal channel is the honest
  degradation at prototype depth - M3's secondary-edit dependency analysis
  (alpha-rename, relocation) is what turns refusals into edits; (4) the tier
  caps in the corpus transform property (medium+realistic 8 paths, large 2)
  are a re-parse cost bound, not a coverage doubt - every result that IS
  produced holds the M0 contract.
