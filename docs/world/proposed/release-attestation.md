---
id: release-attestation
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-07
verify: "grep -q 'Release(package: String, version: Int, module: v1.Cid)' packages/gleam_hub/src/eyg/hub/publisher.gleam && ! grep -qi 'attest\|certif\|checked' packages/gleam_hub/src/eyg/hub/publisher.gleam && grep -q 'cid        TEXT        PRIMARY KEY' packages/hub/priv/migrations/20260401191017-create_module_table.sql && grep -q 'protect_package_entries_updates' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql"
confidence: medium
sources: [packages/gleam_hub/src/eyg/hub/publisher.gleam, packages/gleam_hub/src/eyg/hub/cache.gleam, packages/gleam_hub/src/eyg/hub/client.gleam, packages/hub/src/hub/modules/controller.gleam, packages/hub/src/hub/modules/data.gleam, packages/hub/priv/migrations/20260401191017-create_module_table.sql, packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql, docs/world/proposed/publish-check-gate.md, docs/world/decisions/ADR-001-ir-as-the-stable-interface.md]
supersedes: null
superseded_by: null
---

# release-attestation

Proposal: record *what was checked* about a published module, next to the module, so a
consumer does not have to re-run inference to know whether a release is sound. Nothing
here is decided.

## Why

The hub already refuses unsound code: `check_all` runs `infer.pure() |> infer.check`
over every module in a bundle and answers `422 unsound` on any error
(`packages/hub/src/hub/modules/controller.gleam:65-118`). But the result of that check is
thrown away. It is used to decide whether to insert, and then it disappears into a
request-scoped cache:

- the stored row is `(cid, source, inserted_at)` only
  (`packages/hub/priv/migrations/20260401191017-create_module_table.sql:3-8`);
- the release event is `Release(package, version, module: v1.Cid)`
  (`packages/gleam_hub/src/eyg/hub/publisher.gleam:46-48`);
- what a client can see is `Entry(version, module, cursor, sequence, cid)`
  (`packages/gleam_hub/src/eyg/hub/cache.gleam:178-180`).

So "sound" is a property of the *upload request*, not of the *release*. Three things
follow.

1. **Rules drift.** The gate is whatever the inference in the hub's binary does today.
   A module stored in April is addressable forever; if inference tightens, nothing says
   whether it was checked under the old rules or the new ones. The ledger is append-only
   by SQL rule (`packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql:39-42`),
   so a release cannot be retracted - only answered.
2. **The client cannot tell "unchecked" from "checked".** `client.fetch_module` already
   re-hashes the block and compares it with the requested CID
   (`packages/gleam_hub/src/eyg/hub/client.gleam:111-117`); integrity is verifiable by
   the client for free. Soundness is not - it needs the whole inference.
3. **The cache already knows it has a problem.** `FetchStatus.Invalid` is documented as
   "The content identifier has associated content but it is not a valid pure module",
   with an in-code note asking to separate valid-but-unsound code from content that is
   not EYG at all (`packages/gleam_hub/src/eyg/hub/cache.gleam:44-45`). One status is
   carrying two different facts.

## What is proposed

Attach a small attestation to the module row at insert time, and expose it in the pull
response:

- `checked_at` - when the gate ran;
- `rules` - a version or hash of the inference the hub used, so a later reader knows
  which rule set the claim refers to;
- `pure` - whether the module type-checked with an empty effect row (the hub's rule),
  which is the difference the `Invalid` status is currently blurring.

The attestation must **not** be part of the CID. The CID is the hash of the node's block
(`packages/gleam_ir/src/eyg/ir/cid.gleam:9-20`); folding a timestamp or a rule version
into it would make the address of a program change every time the hub re-checks it.
The attestation is a claim *about* the content, kept beside it.

## Options

- **A - columns on `modules`.** Smallest change: three columns plus a migration, and the
  pull response gains them. Consumers get the answer without re-running inference.
  Downside: a column is a snapshot; re-checking requires a new write to a row the ledger
  says never changes (the modules table has no append-only rule, unlike
  `package_entries`).
- **B - a second event type in the package ledger.** `Attest(package, version, module,
  rules, checked_at)` as an append-only entry, using the existing `delegated`/`substrate`
  machinery (`packages/gleam_hub/src/eyg/hub/publisher.gleam:10-44`). It is auditable and
  matches how releases are already recorded. Downside: every client that pulls must
  understand the new type, and the entry is about a package rather than a content address.
- **C - a verification endpoint.** `POST /modules/verify {cid}` runs the gate on demand
  and returns the errors. No storage, always current, and it is the only option that
  answers "is this *still* sound under today's rules". Costs: an inference run per
  request, and the answer is only as stable as the hub's binary.
- **D - nothing.** Rely on the upload gate. Fine while publishing rarely fails, and while
  nobody needs to explain a refusal.

Recommendation: **A + C.** A gives the cheap record; C keeps it honest over time. B is
worth it only if attestations have to be signed by the publisher rather than by the hub -
a different question about who is making the promise.

## Open questions

- Who is the authority: the hub (which ran the check) or the publisher (who signed the
  release)? An attestation from the hub is not the same claim as one from the publisher.
- What is the rule-set identifier? The inference is Gleam source in this repository; a
  git commit of the hub binary is the obvious handle, but the hub does not record its own
  version today.
- Does an attestation expire? If the gate tightens, old releases become "unsound under
  current rules" but are still valid addresses. That is a compatibility statement the
  ADR on the IR as the stable interface has not made yet.

## Verification performed

Run on 2026-12-03 from the repository root, branch `modula`.

```sh
grep -n 'pub type Event' -A 2 packages/gleam_hub/src/eyg/hub/publisher.gleam
grep -c 'attest\|certif\|checked' packages/gleam_hub/src/eyg/hub/publisher.gleam
```

The event is `Release(package, version, module)` and the second command prints `0`
(exit 1): there is no attestation field anywhere in the publish path.

```sh
sed -n 3,8p packages/hub/priv/migrations/20260401191017-create_module_table.sql
```

shows `cid`, `source`, `inserted_at` and nothing else.

```sh
grep -n 'infer.all_errors' packages/hub/src/hub/modules/controller.gleam
```

returns line 115 - the errors are inspected at `process_bundle` and then dropped.

The drift argument is a design inference, not a measurement: no module was re-checked
against two inference versions. The hub tests for the gate
(`packages/hub/test/hub/modules/controller_test.gleam:177,223,230`) need Postgres and
were not run here.
