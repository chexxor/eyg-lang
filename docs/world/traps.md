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
