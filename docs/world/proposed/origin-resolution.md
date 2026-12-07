---
id: origin-resolution
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-07
verify: "grep -q 'cache.empty()' packages/gleam_cli/src/eyg/cli/run.gleam && grep -q 'signatories_dir' packages/gleam_cli/src/eyg/cli/internal/store.gleam && grep -q 'pub fn pull(request, context)' packages/hub/src/hub/packages/controller.gleam && grep -q 'module TEXT GENERATED ALWAYS AS' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql && ! grep -qi 'release' packages/hub/src/hub/router.gleam && grep -q 'cid        TEXT        PRIMARY KEY' packages/hub/priv/migrations/20260401191017-create_module_table.sql && ! grep -qi 'url\|repository\|docs' packages/hub/priv/migrations/20260401191017-create_module_table.sql && grep -q 'PullParameters(since: Int, limit: Int, entities: List(String))' packages/untethered/src/untethered/ledger/schema.gleam && grep -q 'WHERE id > $1' packages/hub/src/hub/packages/data.gleam && grep -q 'Reference(Pinned(release))' packages/gleam_ir/src/eyg/ir/tree.gleam && ! grep -qi 'install' packages/gleam_cli/src/eyg/cli/args.gleam && grep -q 'version = sequence' packages/gleam_cli/src/eyg/cli/internal/client.gleam && grep -q 'EYG_ORIGIN' packages/gleam_cli/src/eyg/cli/internal/config.gleam && ! grep -q 'CREATE INDEX ON package_entries (module)' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_cli/src/eyg/cli/run.gleam, packages/gleam_cli/src/eyg/cli/fetch.gleam, packages/gleam_cli/src/eyg/cli/parse.gleam, packages/gleam_cli/src/eyg/cli/internal/store.gleam, packages/gleam_cli/src/eyg/cli/internal/client.gleam, packages/gleam_cli/src/eyg/cli/internal/config.gleam, packages/hub/src/hub/router.gleam, packages/hub/src/hub/packages/controller.gleam, packages/hub/src/hub/packages/data.gleam, packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql, packages/hub/priv/migrations/20260401191017-create_module_table.sql, packages/hub/priv/migrations/20260401191451-create_module_uploads_table.sql, packages/untethered/src/untethered/ledger/schema.gleam, packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/vscode-eyg/README.md, docs/world/proposed/repository-architecture.md, docs/world/proposed/attestation-record.md]
supersedes: null
superseded_by: null
---

# origin-resolution

**Claim:** the chain a consumer needs - *this CID → which package → what the docs say → where
the source is* - is half built. Two of the three hops already work and can be exercised today;
the third does not exist anywhere in the system. This is the concrete version of the ledger layer
in [`repository-architecture`](repository-architecture.md), and it is the piece an editor
extension or a language server needs before it can be more than a syntax highlighter.

## Why

A published EYG program is an address. Everything a reader wants to do next - read the docs,
check whether it was verified, send a fix - lives somewhere other than the address. If nothing
connects the address to those places, then the guarantee EYG is built on ("the program is its
content address") is true but useless at the moment a human needs help.

The natural mechanism already exists: the release ledger. Every release is a signed,
content-addressed entry in an append-only chain, and the hub already stores the module CID inside
it. Once the same chain can carry a documentation entry and a repository locator, the answer to
"where do the docs for this module live" becomes a query against data that is already verified,
rather than a convention nobody enforces.

## What exists today, measured on the live hub

| hop | status | evidence |
| --- | --- | --- |
| install a package locally | **does not exist** | `args.gleam` has no `install` command; `run`, `eval`, `check`, `compile`, `script`, `shell` and `overlay` each start from `cache.empty()` (`run.gleam:20`, `eval.gleam:22`, `check.gleam:36`, `script.gleam:26`, `shell.gleam:22`, `overlay.gleam:77`), so resolution happens per process and nothing is written to disk. The only CLI state on disk is the signatory store: `config_dir <> "/eyg/signatories/"` (`internal/store.gleam:148-150`). `eyg fetch <cid>` prints the IR to stdout and discards it (`fetch.gleam:10-14`). |
| CID → package, version | **data exists, endpoint missing** | the ledger table has a generated `module` column pointing at the module CID, plus `releases` and `latest_releases` views (`20260404073658-create_package_entries_table.sql`). The router exposes only `modules/share`, `modules/<cid>`, `packages/submit`, `packages/pull`, `packages/<name>/owner`, `signatories/*`, `proxy/*` (`router.gleam:13-42`). There is no route that asks "which releases point at this CID". |
| pull the whole ledger | **works** | `GET /packages/pull` with `since` and `limit` (default 1000) returns every entry (`packages/controller.gleam:106-115`, `untethered/ledger/schema.gleam:77-103`). |
| package → repository URL | **does not exist** | `modules(cid, source, inserted_at)`, `module_uploads(id, ip, cid, uploaded_at)`, `signatory_entries(payload, cid, entity, seq)`. No origin, no docs, no licence anywhere. |
| a module names its own dependencies | **works** | `ir.pin` rewrites `Package` and `Version` references into `Pinned(Release(package, version, module))` before upload (`tree.gleam:575-600`, called in `share.gleam:165-189`). |

Three details that shape the design:

1. **A CID can belong to more than one package.** `package_entries` has no uniqueness on
   `module`; uniqueness is on `(package, version_)`. So "which package is this CID?" is a set,
   not a value, and any API must return a list.
2. **The `entities` filter is parsed and ignored.** `PullParameters(since, limit, entities)` is
   built from the query string (`schema.gleam:87-103`) and round-tripped into the request, but
   `data.list_events` uses only `since` and `limit` (`data.gleam:135-147`). Likewise
   `list_releases(entity)` is declared with `entity` but queries `WHERE package = $1`
   (`data.gleam:115-121`) - a forward lookup with a reverse-looking name.
3. **A local tool cannot compute a CID without publishing.** `cid.from_tree` hashes the
   DAG-CBOR encoding of the IR (`cid.gleam:8-22`), while `eyg parse` prints the JSON data model
   (`parse.gleam:16`). The printed JSON is not the bytes that were hashed. An editor that wants
   "the CID of the buffer I have open" currently has no way to get one.

Live check against `eyg.run` on 2026-12-04: the entire ledger is 9 entries, all of type
`release` (`standard@1`, `clara_hello@2`, `http@1..3`, `json@1`, `overlay@1`, `aok@1`,
`dnsimple@1`). Fetching each of those module CIDs returns a document containing **zero**
reference nodes - each published module is a closed DAG.

### The shape of the ledger, and where it misleads

Five things anyone building on it has to know:

- **A package already has a content-addressed identity.** Each chain carries an `entity`: the CID
  of its root entry (`sequence: 1`, `previous: null`), assigned by the insert trigger
  (`set_package_entry_entity_and_seq`, `20260404073658-create_package_entries_table.sql`). The
  nine live entries sit on seven distinct entities.
- **`entity` is inherited from `previous`, not derived from the package name.** One live entry
  chains across packages: `clara_hello` version 2, sequence 2, `previous` = the entry CID of
  `standard` version 1. The entity therefore identifies *a chain*, not a package; the `package`
  field in the payload is the only per-package key. The cause is not determined - the CLI picks
  `previous` from `cache.package(index, package)`, keyed by name (`internal/client.gleam:160-181`) -
  so this entry did not arrive through that path.
- **A release's version is its position in the chain it joined.** `submit_release` sets
  `version = sequence` (`internal/client.gleam:167-171`), which is why that cross-chain entry has
  version 2 while `clara_hello` has no version 1.
- **Pagination is by ledger id and the response carries no cursor.** `list_events` filters
  `WHERE id > $1` (`data.gleam:135-147`); each entry carries its own `cursor`, so the next page is
  `since=<last cursor>`. `limit` defaults to 1000 (`schema.gleam:77-103`). Today the ledger fits in
  one page.
- **`list_packages()` is unreachable.** It queries `latest_releases` (`data.gleam:89-97`) and is
  used only in a test; no route calls it.

## The design

One rule, from [`repository-architecture`](repository-architecture.md): **an address may only
point at immutable content; anything mutable is a locator.** Everything below follows that line.

### 1. An install that is a store, not a copy

```sh
eyg install <package>            # latest release
eyg install <package>:3          # a specific release
eyg install <cid>                # a module by address
```

It writes the CAR blocks under `config_dir/eyg/modules/<cid>/` and a resolved index under
`config_dir/eyg/ledger/<package>.json`. Idempotent; the address is the filename. The same store
then serves `run`, `check` and `compile` instead of `cache.empty()`, which also removes the
per-process refetch recorded in `traps.md` (trap-04).

Why an install at all, if resolution already works: an editor, an offline machine and an audit
need the mapping to be *local and durable*. "Installed" is just a ledger plus a content store
that outlives one process.

### 2. Reverse lookup on the hub

```
GET /modules/<cid>/releases       -> [{package, version, sequence, entity, signatory, released_at}]
GET /packages/<name>/releases     -> same shape, one package
GET /entries/<cid>                -> one ledger entry, by its own CID
```

All three are queries over a table that already has the columns. `list_events` should honour the
`entities` parameter it already accepts. Add `CREATE INDEX ON package_entries (module)`: the
migration indexes `previous`, `(entity, seq)` and `(package, version_)`, but not `module`, which is
the column a reverse lookup filters on.

The hub's base URL is not fixed - it is `https://eyg.run` unless `EYG_ORIGIN` overrides it
(`internal/config.gleam:31-36`). An extension reads that value rather than hardcoding a host.

### 3. Events that say where a module came from

Same chain, same signing, new `type` values in `content`:

```json
{"type": "locator",     "content": {"package": "http", "kind": "repository", "url": "https://github.com/CrowdHailer/eyg-lang"}}
{"type": "docs",        "content": {"subject": {"/": "<module cid>"}, "format": "markdown", "body_cid": {"/": "<cid>"}}}
{"type": "attestation", "content": {"subject": {"/": "<module cid>"}, "rules": ["infer.pure", "infer.all_errors"], "checked_at": "...", "by": {"/": "<signatory cid>"}}}
```

- `docs` and `attestation` point at CIDs. They are verifiable: the consumer can re-run the check
  or render the body offline.
- `locator` points at a URL. It is a hint, signed by whoever released the package, and never a
  guarantee. SLSA draws exactly this line: an artifact is an immutable blob identified by a
  content hash, and a provenance attestation "MAY also include a mutable locator, such as a
  package name or URI" ([SLSA attestation model](https://slsa.dev/spec/v1.2/attestation-model)).

### 4. The contract an editor or LSP can implement

Resolution order, each step failing to the next:

1. From the buffer or the reference, get the CID. (Needs the local CID command in §1, or the CID
   already written in the source as `#baguq...` / `@package:3`.)
2. Ask the local store: is this CID installed, and under which package and version? Fall back to
   the ledger pull.
3. If a `docs` event exists for that CID, fetch the body CID and render it. This is the hover
   content for a module reference.
4. Else, if a `locator` event exists, show the URL, labelled "declared by the releaser, not
   verified".
5. "Report a problem" opens the locator with `?module=<cid>&version=<n>` prefilled, so the
   report is anchored to the exact artifact the reader is running.

The VS Code extension today is a TextMate grammar only (`packages/vscode-eyg/README.md`: "Syntax
highlighting for the EYG language"). It has no hub access. Steps 2-5 are what turn it into
something that answers a question.

## Cost and risk

- **Two sources of truth for documentation** - a docs CID and a README. The ledger is the answer
  an address resolves to; the README is a mirror. Mirrors drift. Mitigation: generate the
  README *from* the docs entry, not the other way around.
- **The chain is not the package.** An entry's `entity` is inherited from its `previous`, and one
  live entry already chains a release of one package onto another package's chain. Any lookup that
  treats the entity as the package identity is wrong before it starts. The reverse index in §2
  must key on `package` and `module`, and the schema should reject a `previous` whose entry belongs
  to a different package.
- **Locator abuse.** A signed locator for the wrong repository is worse than no locator. It must
  be labelled as a claim, and the UI copy is part of the design, not a detail.
- **An install store needs invalidation and locking.** Today's per-process cache is simple
  precisely because it is thrown away. A store buys durability and offline use at the price of
  correctness work: what happens when `@standard` moves to version 2 while the store holds 1.
- **Ordering.** Reverse lookup first: it is a read-only query over an existing column and it is
  what every later feature is phrased in terms of. Docs and locators next; the install store
  can come last, since a store is only useful once you can ask the hub what a CID belongs to.

## Verification performed

Run 2026-12-04 from the repository root, branch `modula`, HEAD `615a80f`, installed CLI
`eyg v0.1.0`. No publish, no write to the hub, no schema change.

```sh
grep -ic install packages/gleam_cli/src/eyg/cli/args.gleam                       # 0, exit 1
grep -c 'cache.empty()' packages/gleam_cli/src/eyg/cli/*.gleam                   # 8 across 8 files, exit 0
grep -qi release packages/hub/src/hub/router.gleam                                # exit 1
curl -s 'https://eyg.run/packages/pull?limit=200&since=0'                        # HTTP 200, 9 entries, 7 distinct entities, one cross-package chain
curl -s 'https://eyg.run/modules/baguqeerapnc2kcnwhalkspdm6ahgmlvwqbm65ghe3eegodsnxuzsedgpihja'  # HTTP 200, no reference nodes
```

No hub route was added and no code path was changed; the endpoints in the design are proposed,
not implemented.
