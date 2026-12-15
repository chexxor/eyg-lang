---
name: reference resolution
description: File imports, releases and content references are found during checking rather than execution.
date: 2026-12-04
---

All references should be found during checking.
Execution support should consume the dependencies prepared by that process,
rather than introduce a second file-loading path when evaluation encounters an unresolved reference.

Checking prepares both types and runtime values for file imports.

## There is no install, so the mapping is rebuilt every run

`run`, `eval`, `check`, `compile`, `script`, `shell` and `overlay` each start from `cache.empty()`
(`run.gleam:20`, `eval.gleam:22`, `check.gleam:36`, `script.gleam:26`, `shell.gleam:22`,
`overlay.gleam:77`). Nothing is written to disk: the only CLI state stored on the machine is the
signatory directory, `config_dir <> "/eyg/signatories/"` (`internal/store.gleam:148-150`), and
`eyg fetch <cid>` prints the IR to stdout and discards it (`fetch.gleam:10-14`).

Measured on `eyg.run` on 2026-12-04: `GET /packages/pull?limit=200&since=0` returns HTTP 200 with
9 entries, all of type `release`. That pull is the only place a CID-to-package mapping exists.

Two consequences for whoever builds the resolution path:

- the hub has no route from a CID to the releases that point at it. `package_entries` has a
  generated `module` column and `releases`/`latest_releases` views, but `router.gleam:13-42` only
  serves share, get-by-CID, submit, pull, owner, signatories and the proxy. `list_releases(entity)`
  is a forward lookup - it queries `WHERE package = $1` (`data.gleam:115-121`) - and the parsed
  `entities` parameter is never used by `list_events` (`schema.gleam:87-103`, `data.gleam:135-147`).
- the answer is a set, not a value. Uniqueness is on `(package, version_)`, not on `module`, so one
  CID can sit in several packages' chains.

The design for closing this is `docs/world/proposed/origin-resolution.md`.

Also measured, and easy to get wrong: an entry's `entity` is the CID of the chain root and is
inherited from `previous` (`20260404073658-create_package_entries_table.sql`), and the CLI sets
`version = sequence` (`internal/client.gleam:167-171`). So the chain is not the package - on the
live hub one entry, `clara_hello@2`, chains onto `standard@1`. Paging is `since=<last entry's
cursor>`; the pull response itself carries no cursor. `data.list_packages()` exists but no route
calls it.