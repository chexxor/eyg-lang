# Traps - what looks right and is wrong

Append-only. One entry per trap, three lines at most, naming the wrong path taken and the
command that proves the trap still applies. Earn an entry only after losing at least five
tool calls to a wrong assumption.

Ported from `modula` at commit `2d646cc` on 2026-12-07: only the entries whose `verify`
command still exits 0 on this branch were carried. The `spike/eyg2llvm`, `formal/lean` and
`switch_doc` entries were left behind because those paths do not exist here. The port log that
records the move (`notes/porting-modula-world-model.md`) stays local to `error-reporting-p0`.

- 2026-11-21 — a fresh `docs/world/` still fails `world_lint` with `purpose-missing` for
  every git-tracked top-level directory, so the gate is red until each one has a `PURPOSE`
  file. verify: `test -f spec/PURPOSE && test -f guides/PURPOSE && test -f packages/PURPOSE`

- 2026-11-21 — the map's generated footer names `npm run world`, `world:lint` and `world:map`,
  which come from the package template; there is no root `package.json` here, so they fail
  and the commands in AGENTS.md are the real ones. verify: `test ! -f package.json && grep -q 'npm run world:map' docs/world/00-map.md`

- 2026-12-03 — a slow `eyg run` is not the parser. Parsing an 88-line program is 99 ms and
  inference of a 400-node program is ~2 ms; the ~1 s is the first *applied* hub reference, fetched
  again every run because the cache is built per process. verify: `grep -q 'cache.empty()' packages/gleam_cli/src/eyg/cli/run.gleam && grep -q 'pub type Cache' packages/gleam_hub/src/eyg/hub/cache.gleam`

- 2026-12-04 — the release ledger is not one chain per package. An entry's `entity` is inherited
  from its `previous`, and `version` is set equal to `sequence`, so a release can join another
  package's chain and inherit that chain's version number. verify: `grep -q 'NEW.entity := parent_record.entity' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql && grep -q 'version = sequence' packages/gleam_cli/src/eyg/cli/internal/client.gleam`

- 2026-12-04 — in `spike/eyg2llvm`, a fixture the independent reader cannot decode writes no
  `out.ll`, so `emit.sh` copies the previous fixture's module into `ll/<name>.ll` and the corpus
  count looks right while one entry is a duplicate. verify: `grep -q 'rm -f out.ll' spike/eyg2llvm/emit.sh && grep -q 'fn cid() -> d.Decoder(String)' spike/eyg2llvm/src/eyg2llvm/ir.gleam`

- 2026-12-07 — `eyg script entry.eyg` is the repo gate but not a world-model `verify`: 87 EYG tests
  in ~5 s on this branch (149 in ~21 s on `modula` at `2d646cc`), hub fetches, and the gate kills any
  verify at 20 seconds. The invariant checks the wiring; CI runs the suite. verify: `grep -q 'eyg script entry.eyg' .github/workflows/test.yml && ! grep -q 'verify: .eyg script entry.eyg' docs/world/invariants.md`

- 2026-12-08 — there is no per-stage string renderer left to add a message to (supersedes the
  2026-12-07 entry): each stage builds an `eyg/parser/diagnostic.Diagnostic`; `diagnostic.render` is the only
  renderer, `diagnostic.to_json` the only encoder (`--format` picks one), both written by `report.write`, stderr only. verify: `grep -q 'pub fn render(' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && grep -q 'pub fn to_json(' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && grep -q 'diagnostic.render' packages/loam/src/loam/execute.gleam && grep -q 'diagnostic.render' packages/gleam_cli/src/eyg/cli/report.gleam && grep -q 'diagnostic.to_json' packages/gleam_cli/src/eyg/cli/report.gleam && ! grep -rn 'system.stdout' packages/gleam_cli/src/eyg/cli/report.gleam`

- 2026-12-08 — `json.parse(text, dag_json.decoder(..))` does not *fail* on a document whose node is missing
  a required child member: it recurses until the runtime throws, because `dynamic/decode.subfield` builds the
  missing field's default by running the child decoder on the parent data and the IR decoder is recursive. verify: `eyg eval -c '{"0":"f","l":"x"}' 2>&1 | grep -q 'Maximum call stack size exceeded'`

- 2026-12-14 — the tracked worktree changes underneath a session: ~70-file staged reverts of externs to pre-Change-A plus cloud edits. Not commit-less: the state is exactly 8eb3db22's tree (stale refs/remotes/chexxor/chexxor tip, pushed 2026-12-11; stash@{0}/{1} carry the same tree 5cf815b0...). Concurrent sessions move the shared main checkout (reflog 2026-12-14 15:07/15:45/15:58; at 16:03 a concurrent process rewrote five guides/ files there mid-session). Prevent: work in the dedicated worktree /home/chexxor/Git/eyg-change-c; rescue with `git stash push -m "rescue: ..."`, never pop. verify: `git rev-parse '8eb3db22^{tree}' | grep -q 5cf815b055d28ad2c106a5b29d3c606ac4dff31e && git stash list | grep -q 'rescue: mystery worktree state'`

- 2026-12-14 — `git checkout chexxor` failed "ambiguous object name": stray nested ref refs/heads/refs/heads/chexxor (doubled prefix; a caller passed a full ref name to `git branch`) pointed at 8eb3db22. Deleted 2026-12-14, then RECURRED 16:44:45 the same day at d091b0a9 — actor found in session transcripts: a pi session ran `git branch -f refs/heads/chexxor d091b0a9` (full ref name to `git branch -f` creates the doubled-prefix ref; the 2026-12-11 original is the same pattern); re-deleted after re-confirming reachability, sweep in .ai-work/externs-c4-stray-ref/. The residual short-name `chexxor` ambiguity is refs/heads/chexxor vs refs/remotes/chexxor/HEAD (the remote is named chexxor) — inherent and harmless; use refs/heads/chexxor or a SHA. verify: `! git show-ref --verify refs/heads/refs/heads/chexxor`

- 2026-12-15 — the host's prebuilt `eyg` (v0.1.0) predates the current diagnostics ("type mismatch given", no `extern` parsing); RESOLVED same day:
  rebuilt from chexxor (`cd packages/gleam_cli && ./bin/compile`), installed over ~/.local/bin/eyg, v0.1.0 kept as `~/.local/bin/eyg.v0.1.0.bak`;
  the host now prints current diagnostics. verify: `eyg check -c '!int_add(1, "2")' 2>&1 | grep -q 'Integer required, String supplied'`

- 2026-12-15 — a record missing a field reads as a missing effect: under `check`,
  `perform ReadFile({ path: "/x" })` fails "unhandled effect 'offset'" ('limit' when offset is given) -
  a suspected diagnostic bug, not a language rule; the full shape `{ path: "/x", offset: 0, limit: 10 }` works. verify: `packages/gleam_cli/dist/eyg check -c 'perform ReadFile({ path: "/x" })' 2>&1 | grep -q "unhandled effect 'offset'"`

- 2026-12-15 — `world_verify --all` in a fresh worktree marks trap-11 suspect: its verify runs the untracked
  `packages/gleam_cli/dist/eyg`, absent there. Fix first: `ln -sfn <main-checkout>/packages/gleam_cli/dist packages/gleam_cli/dist`
  (gitignored, ~0.1 s); undo a suspect write with `git checkout -- docs/world/traps.md`. verify: `test -e packages/gleam_cli/dist/eyg`
