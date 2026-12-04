---
name: Publishing and maintaining modules
description: How an EYG module is made, published, and maintained - the publish path, what the hub stores, and what it does not store yet.
---

# Publishing and maintaining modules

## Why this guide exists

Publishing an EYG module is not uploading a file. It is publishing a **content address**, and
the address is the program. The rules that follow all come from that one fact, and none of
them are visible from the CLI help.

## The short version

1. A module is an IR document. Its CID is its identity.
2. `eyg publish` pins every dependency, builds a CAR bundle, uploads it, and the hub refuses
   anything unsound (`422 "unsound"`).
3. What the hub stores is the CID and the IR text. It does **not** store documentation, a
   licence, the IR dialect version, or the type it inferred.

## Before you publish

**Test it.** The repository's own gate is `eyg script entry.eyg` from the root, which runs every
suite in `eyg_packages/`. Tests are written with
[aok](./writing_tests_with_aok.md).

**Mind the dialect.** `run`, `check`, `eval`, `compile` and `parse` apply the opt-in dialect:
`"""` string blocks and the class-dictionary elaboration pass
(`packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam:31-42`). `share` and `publish` do not -
they call `source.parse_input`, which is the default dialect
(`packages/loam/src/loam/source.gleam:64-68`). A module that uses classes or triple-quoted
blocks must be published as elaborated IR - the output of the elaboration pass, not the text you
wrote. On this branch the pass is `eyg elaborate` with a class table
(`packages/gleam_cli/src/eyg/cli/elaborate.gleam`); the prebuilt `eyg v0.1.0` binary has no
class pass, so build the CLI from the branch if you need it.

This is the gap recorded in
[`docs/world/proposed/publish-dialect-parity.md`](../docs/world/proposed/publish-dialect-parity.md).

## What `eyg publish` actually does

```sh
eyg signatory initial personal          # once; see guides/managing_signatories.md
eyg publish mypackage ./index.eyg
```

Step by step, in the code:

| step | where | what happens |
| --- | --- | --- |
| signatory check | `packages/gleam_cli/src/eyg/cli/publish.gleam:18-32` | exactly one local signatory, and the hub must have granted it ownership of the package name |
| parse | `packages/gleam_cli/src/eyg/cli/share.gleam:30-40` | default dialect; local `import` paths are read and parsed |
| pin | `share.gleam:165-189` | every `@package` and `@package:version` is resolved against the local cache and rewritten to a fully pinned release |
| bundle | `share.gleam:50-56`; `packages/gleam_hub/src/eyg/hub/client.gleam:177-186` | the module and its dependency modules are encoded as CAR v1 blocks, the root being the module's CID |
| gate | `packages/hub/src/hub/modules/controller.gleam:65-118` | each module in the bundle is run through `infer.pure()`; any error means `422 "unsound"` and nothing is stored |
| ledger entry | `packages/gleam_hub/src/eyg/hub/publisher.gleam:9-27` | a signed entry is appended: `sequence`, `previous`, `signatory`, `content: Release(package, version, module)` |

The published module is therefore a **closed DAG of CIDs**: nothing in it can refer to a
mutable name.

## What is stored, and what is not

Stored: `cid`, `source` (the canonical IR JSON), `inserted_at` in `modules`; the uploader's IP
and time in `module_uploads`; the release chain in `package_entries`.

Not stored, today: the documentation, the licence, the toolchain that produced the module, the
IR dialect version, and the type the hub inferred during the gate. Those gaps are the subject
of [`ir-version-attribute`](../docs/world/proposed/ir-version-attribute.md),
[`attestation-record`](../docs/world/proposed/attestation-record.md) and
[`repository-architecture`](../docs/world/proposed/repository-architecture.md).

## Maintaining a module

- A release is a chain entry. Version numbers come from the chain's `sequence`, not from a
  field you set - and a release joins whatever chain its `previous` entry belongs to. The hub does
  not check that `previous` is from the same package, so a mis-linked release inherits another
  package's version number.
- A published module's CID cannot change. If the code changes, the CID changes, and the next
  release points at the new one.
- `@name` resolves to the latest pulled release; `@name:3` and `@name:3:<cid>` are stable.
  Prefer pinned references in anything you share.
- Keep the source text in a repository. The hub holds the IR, not the source you wrote, and
  there is no hub-side documentation yet.

## Known gaps

- There is no search endpoint on the hub; you need a CID or a package name.
- You cannot ask the hub which releases a CID belongs to. `GET /packages/pull` returns the whole
  release chain (`packages/hub/src/hub/packages/controller.gleam:106-115`) and you search it
  yourself; there is no per-CID route (`packages/hub/src/hub/router.gleam:13-42`), and the
  `entities` parameter the pull API parses is never applied to the query
  (`packages/untethered/src/untethered/ledger/schema.gleam:87-103`,
  `packages/hub/src/hub/packages/data.gleam:135-147`). The SQL already has the column for it -
  `package_entries.module` - it is just not exposed.
- One CID can be released under several package names: uniqueness is on `(package, version_)`,
  not on `module`, so the reverse lookup is a set rather than a single answer.
- Nothing is installed. There is no `install` command, and `run`, `check` and `compile` each start
  from an empty cache, so every invocation refetches what it needs.
- The CID of a local file cannot be computed locally: the CID is the sha256 of the DAG-CBOR
  encoding (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`), while `eyg parse` prints the JSON data
  model (`packages/gleam_cli/src/eyg/cli/parse.gleam:16`). The only command that prints a CID for
  a file is `share`, which has already uploaded it (`share.gleam:25`).
- The gate's refusal gives no reason in the response body (`422 "unsound"` only).
- Relative references are not preserved. `eyg publish` resolves every `Relative` reference and
  rewrites it to a `Content` reference (`packages/gleam_cli/src/eyg/cli/share.gleam:103-146`),
  so the published artifact carries no path back to the workspace it came from. `Relative` is
  workspace-local by design (`packages/gleam_ir/src/eyg/ir/tree.gleam:46-51`).
