---
id: attestation-record
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-08
verify: "grep -q 'inserted_at TIMESTAMPTZ' packages/hub/priv/migrations/20260401191017-create_module_table.sql && grep -q 'check_all(modules, empty(), context.db)' packages/hub/src/hub/modules/controller.gleam && ! grep -q 'checked_at' packages/hub/src/hub/modules/data.gleam && grep -q 'Invalid(state.Reason(meta))' packages/gleam_hub/src/eyg/hub/cache.gleam && ! grep -q 'NotEygCode' packages/gleam_hub/src/eyg/hub/cache.gleam"
confidence: medium
sources: [packages/hub/src/hub/modules/controller.gleam, packages/hub/src/hub/modules/data.gleam, packages/hub/priv/migrations/20260401191017-create_module_table.sql, packages/gleam_hub/src/eyg/hub/cache.gleam, packages/gleam_hub/src/eyg/hub/publisher.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/untethered/src/untethered/ledger/schema.gleam, docs/world/proposed/release-attestation.md, docs/world/proposed/hole-vs-unreadable.md]
supersedes: null
superseded_by: null
---

# attestation-record

The concrete version of [release-attestation](release-attestation.md): three columns, one
type split, one endpoint. Each is independently shippable.

## Why

The hub computes the answer and throws it away. `process_bundle` calls `check_all`, gets
`Ok(#(poly_type, cache))` for every module, then inserts only `(cid, source)`
(`packages/hub/src/hub/modules/controller.gleam:65-81` and
`packages/hub/src/hub/modules/data.gleam:29-52`). The stored row is `cid`, `source`,
`inserted_at` (`packages/hub/priv/migrations/20260401191017-create_module_table.sql:3-7`).
So "this release is sound" is true at the moment of upload and unanswerable afterwards
without re-running inference.

Meanwhile the client's own status type blurs two different facts into one constructor:

```gleam
Invalid(state.Reason(meta))
```

documented as "The content identifier has associated content but it is not a valid pure
module", with a note in the same comment asking to separate unsound EYG code from content
that is not EYG at all (`packages/gleam_hub/src/eyg/hub/cache.gleam:44-45`).

## What is proposed

**1 - three columns on `modules`.**

| column | type | why |
| --- | --- | --- |
| `checked_at` | `TIMESTAMPTZ` | when the gate last ran |
| `rules` | `TEXT` | which inference this result came from |
| `pure` | `BOOLEAN` | whether it type-checked with an empty effect row |

`rules` is the awkward one and the one that decides whether the record is useful. The
hub is a Gleam binary built from this repository; the honest handle is the commit the hub
was built from, passed in as config. Without it `checked_at` is a timestamp with no
meaning.

None of this goes into the CID. The CID is `sha256(dag_json block)`
(`packages/gleam_ir/src/eyg/ir/cid.gleam:9-20`); a timestamp inside the content would
change a program's address every time the hub re-checked it. The attestation is a claim
*about* the content, stored beside it.

**2 - split `Invalid`.** `NotEygCode` for "this block does not decode", `Unsound(reasons)`
for "this is EYG and it does not type-check", `Impure(reasons)` for "this is EYG, it
type-checks, and it performs effects at the top level". Those are three different
questions and the code already knows the difference - `check_all` distinguishes them - it
just does not say which one it found.

**3 - `POST /modules/verify` with a CID body.** Runs the gate now and returns the
structured reasons. This is what turns a snapshot into a claim that can be re-checked:
"A release is sound" becomes "A release was sound under rules R at time T, and you can
ask the hub whether it is still sound." The endpoint reuses `check_single` verbatim
(`packages/hub/src/hub/modules/controller.gleam:104-118`), so there is no second
implementation to keep in sync - which is also the precondition for the CLI gate in
[publish-local-gate](publish-local-gate.md).

## Order of work

1. Split `Invalid` in `eyg_hub`. No API change, no migration, unblocks the wording for
   everything else. Milestone M3 of [hole-vs-unreadable](hole-vs-unreadable.md) is the
   same change.
2. Add the columns and fill them at insert time. Backfill: run the gate over existing rows
   on a quiet day and stamp them with today's `rules`.
3. Add the endpoint. This is the only step with a new route and a new response shape.

## Cost and risk

- A migration plus a backfill. The existing rows are all sound, because they could only
  have arrived through the gate - so the backfill can be a single statement setting
  `checked_at = inserted_at` and `pure = true`, with `rules` left null until someone
  decides what the value should be.
- Re-checking writes to a row that the ledger treats as immutable. The `modules` table has
  no append-only rule (unlike `package_entries`, which has
  `protect_package_entries_updates`), so updating `checked_at` is legal but conceptually
  different from the ledger. If that bothers the design, put the attestation in its own
  table keyed by CID with one row per check.
- Who attests is unresolved. The hub ran the check; the publisher signed the release. A
  consumer reading `pure = true` is trusting the hub, not the publisher. If the promise
  must come from the publisher, the attestation has to be a signed ledger event, not a
  column.

## Verification performed

Run on 2026-12-03 from the repository root, branch `modula`.

```sh
grep -c 'checked_at' packages/hub/src/hub/modules/data.gleam
```

prints `0`, exit 1 - nothing is recorded today.

```sh
grep -n 'inserted_at' packages/hub/priv/migrations/20260401191017-create_module_table.sql
```

returns line 5; the table has three columns.

```sh
grep -n 'Invalid' packages/gleam_hub/src/eyg/hub/cache.gleam
```

shows the single status constructor at line 51 and its comment at 44-45.

The claim that every stored module is sound is read from the code path
(`process_bundle` refuses to insert on any `check_all` error), not measured: no hub was
run. `rules` has no existing notion of a hub version anywhere in the tree; that is an
open item, not a gap in the argument.
