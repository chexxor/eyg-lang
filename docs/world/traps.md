# Traps - what looks right and is wrong

Append-only. One entry per trap, three lines at most, naming the wrong path taken and the
command that proves the trap still applies. Earn an entry only after losing at least five
tool calls to a wrong assumption.

- 2026-11-21 — a fresh `docs/world/` still fails `world_lint` with `purpose-missing` for
  every git-tracked top-level directory, so the gate is red until each one has a `PURPOSE`
  file. verify: `test -f spec/PURPOSE && test -f guides/PURPOSE && test -f packages/PURPOSE`

- 2026-11-21 — the map's generated footer names `npm run world`, `world:lint` and `world:map`,
  which come from the package template; there is no root `package.json` here, so they fail
  and the commands in AGENTS.md are the real ones. verify: `test ! -f package.json && grep -q 'npm run world:map' docs/world/00-map.md`

- 2026-11-21 — the BEAM half of the CONTRIBUTING gate cannot run on this host: no `erl`, `erlc`
  or `escript`, so use the container invocation given there. Never `,z`/`,Z` on a bind mount (it
  relabels the tree to `container_file_t`), never `-u 1000:1000` (rootless maps a subuid). verify: `test -z "$(command -v escript)" && podman images --format '{{.Repository}}:{{.Tag}}' | grep -qx 'docker.io/library/erlang:27-slim'`

- 2026-12-03 — a slow `eyg run` is not the parser. Parsing an 88-line program is 99 ms and
  inference of a 400-node program is ~2 ms; the ~1 s is the first *applied* hub reference, fetched
  again every run because the cache is built per process. verify: `grep -q 'cache.empty()' packages/gleam_cli/src/eyg/cli/run.gleam && grep -q 'pub type Cache' packages/gleam_hub/src/eyg/hub/cache.gleam`

- 2026-12-04 — in `spike/eyg2llvm`, a fixture the independent reader cannot decode writes no
  `out.ll`, so `emit.sh` copies the previous fixture's module into `ll/<name>.ll` and the corpus
  count looks right while one entry is a duplicate. verify: `grep -q 'rm -f out.ll' spike/eyg2llvm/emit.sh && grep -q 'fn cid() -> d.Decoder(String)' spike/eyg2llvm/src/eyg2llvm/ir.gleam`

- 2026-12-04 — the release ledger is not one chain per package. An entry's `entity` is inherited
  from its `previous`, and `version` is set equal to `sequence`, so a release can join another
  package's chain and inherit that chain's version number. verify: `grep -q 'NEW.entity := parent_record.entity' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql && grep -q 'version = sequence' packages/gleam_cli/src/eyg/cli/internal/client.gleam`

- 2026-12-07 — a run that grows to tens of gigabytes is not the evaluator looping, it is the
  error printer: `partial_doc` inspected the head of a partial, so `v.Resume(#(frames, env))`
  dumped the continuation stack. It is named in closed form now. verify: `grep -q 'fn switch_doc' packages/gleam_interpreter/src/eyg/interpreter/simple_debug.gleam && grep -q 'resume_head_is_named_not_dumped_test' packages/gleam_interpreter/test/eyg/interpreter/simple_debug_test.gleam`

- 2026-12-07 — `eyg script entry.eyg` is the repo gate but not a world-model `verify`: 149 EYG
  tests, ~21 seconds, hub fetches, and the gate kills any verify at 20 seconds. The invariant
  checks the wiring; CI runs the suite. verify: `grep -q 'eyg script entry.eyg' .github/workflows/test.yml && ! grep -q 'verify: .eyg script entry.eyg' docs/world/invariants.md`

- 2026-12-07 — the same 20 second kill makes `formal.corpus`'s verify flaky, not false: `sh formal/lean/check_corpus.sh` needs ~16 s warm and longer cold, so the claim was marked `suspect` on a machine that had nothing wrong with the corpus. It now verifies the wiring (harness present, CI runs it, 17 fixtures, 23 probes) and the counts come from the CI step. verify: `sh formal/lean/check_corpus.sh >/dev/null 2>&1 && [ "$(wc -l < formal/lean/corpus/ids.txt)" = 17 ] && grep -q 'check_corpus.sh' .github/workflows/test.yml`
