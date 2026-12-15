# editor usage guide — milestone plan

Level 2 of 3 (PLAN.md §4). This plan owns the work items of goal task
`editor-guide`: a usage guide for the three delivered editors (lever, weave,
lattice), built around one small, realistic example program whose instructions
are verified to build and behave as described.

## Why this exists

D5 (PLAN.md §8) put an editor usage guide in scope on 2026-12-15. The three
editors are delivered, each with a findings page in this directory, but none
has a user-facing "how do I run this" document. The guide is the artifact an
operator or a future contributor reads to drive each editor on a real program.

The deliverable is `USING.md` in this directory (the effort keeps its own
docs - PLAN.md §2); the milestone plan is this file, named like the other
work packages (`trunk.md`, `lever.md`, `weave.md`, `lattice.md`).

## The example program (G0.1)

`editors/corpus/small/04_record.eyg`:

```eyg
// small 04: record literal and field access.
let person = {name: "Alice", age: 30}
let name = person.name
{name}
```

Why this one:

- small and realistic: a person record, a field access, a record literal out;
- it is already lever's edit-demo program (`packages/lever/demo/edit.cjs`
  defaults to `04_record`, Alice -> Bob), so the lever walkthrough is the
  existing harness, not a new one;
- it exercises exactly the surfaces where the three editors differ: a `let`
  binding, a record literal, a field access - each editor treats them as a
  value widget (lever), a text span with structure (weave), or a cell tree
  (lattice);
- `eyg check` passes with the in-repo dev CLI (verified in G0.3, recorded
  below).

Signal: not a kill gate - documentation work. The contract signal is the
task's: the guide's instructions were executed and the example builds and
behaves as described.

## Work items

- **G0.2 - write the guide** (`USING.md`). Structure: the three editors and
  where the edit happens (PLAN.md §1 table); per editor: what it is, how to
  run it, the walkthrough on `04_record`, what you should see, and the
  verification command with its recorded output. Honest boundaries, stated in
  the guide: lattice's demo evidence is headless (no headless-browser harness
  exists for it - lattice.md records this); weave's real VS Code path needs VS
  Code, which this host does not have, so the guide documents both the
  VS Code path and the headless path and marks which was executed here.
- **G0.3 - execute every instruction.** Every command in the guide is run
  exactly as written; the observed output is recorded in the guide (command +
  output, per PLAN.md §7 evidence rule). A step that does not reproduce is a
  guide bug: fix the guide in the same commit. If the weave walkthrough needs
  a driver over `04_record`, add `packages/gleam_cli/demo/lsp_guide_demo.cjs`
  following the existing demo pattern (demo harness, host's own modules, no
  `gleam.toml` change, exits non-zero on any FAIL).
- **G0.4 - close.** Review entry filled in; PLAN.md status board row added;
  commit.

## The walkthrough surfaces

| editor | how a user runs it | verification executed on this host |
|---|---|---|
| lever | build JS, serve `index.html`, open in a browser | `demo/edit.cjs` on `04_record` (headless Chromium, playwright from the host) |
| weave | VS Code adapter (`packages/vscode-eyg/extension.js`) or `eyg lsp` directly | headless adapter demo over `04_record` (`demo/lsp_guide_demo.cjs`, new in G0.3); VS Code path documented, not executed (no VS Code on this host) |
| lattice | serve `index.html`, open in a browser; headless evidence via the app tests | `gleam test` for `m1_demo_test` + `m2_signal_test` (both drive the app over the corpus, `04_record` included); browser path documented as manual |

## Gates

- The guide's own verification is the contract: commands + observed output
  committed in `USING.md`.
- `lsp_guide_demo.cjs` is a demo harness outside `src/` and `test/`: it gains
  no dependency and moves no gate. If any package `src/` moves, run
  `bin/agent/gate.sh <pkg>` per the definition of done.
- The example's `eyg check` uses the in-repo dev CLI
  (`packages/gleam_cli`), not a published CLI - the guide documents the dev
  CLI path because that is the code this effort delivered.

## Pitfalls to honour (source §1, applied to documentation)

- No unverified claim: every "what you should see" is either an executed
  observation or explicitly marked as the documented path that was not
  executed here (VS Code, manual browser session).
- Every command is copy-pasteable from a named directory.
- Tools and versions are quoted with the date they were observed.

## Review

- 2026-12-15, delegate (self-review, plan written before work per PLAN.md
  §4): documentation work, no scope change - D5 already put the guide in
  scope. Decisions recorded: deliverable named `USING.md` in this directory
  (the effort keeps its own docs, §2; `editors/` is shared-asset-only per its
  PURPOSE, so the guide does not go there); example is `04_record` (already
  lever's demo program, `eyg check` passes, exercises the three editors'
  differing surfaces); weave walkthrough gets a new demo harness over
  `04_record` rather than reusing demos pinned to `01_arith`/`14_numeric_record`,
  because the guide must be built around ONE example; honest-boundary rule
  adopted (executed vs documented-not-executed paths are marked). Kill
  signal: if any editor cannot be demonstrated on `04_record` at its
  delivered depth, that is recorded as a guide finding, not papered over.
- 2026-12-15, delegate (close, G0.2-G0.4): guide delivered as `USING.md`,
  built around `04_record`. Every instruction executed on this host: the
  example's build check (exit 0, `{name: String}`); lever `demo/edit.cjs`
  (EDIT DISCIPLINE: PASS, exit 0); weave `demo/lsp_guide_demo.cjs` (8 PASS,
  exit 0 - the new demo harness, committed with this entry); lattice
  `gleam test` (86 passed, no failures; `M1 DEMO small/04_record
  positions=9 lenses=3 errors=0`). Two findings recorded in the guide rather
  than papered over: (1) weave `selectNode` selects the innermost node at
  the cursor (the field key, characters 14-18), not the whole record
  literal - the walkthrough asserts the delivered behaviour (outward growth,
  no dead ends); (2) the lattice browser app ships a curated 4-program set
  that excludes 04_record - its demonstration evidence is headless. Browser
  and VS Code sessions are documented and marked NOT executed (no browser /
  no VS Code on this host). PLAN.md status board: the lattice row was stale
  at "M1 next" and is refreshed to complete (M1+M2 closed 2026-12-15); the
  guide row is added.