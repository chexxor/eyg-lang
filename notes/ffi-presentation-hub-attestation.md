---
name: ffi-presentation-hub-attestation
description: Presentation for the owner on backlog item 5 - who produces the record that says what was checked about a published module, and what that record is allowed to claim. Four options, the evidence quoted inline, a recommendation. This page does not decide anything; the owner decides.
date: 2026-12-07
---

# Presentation: what may a published module claim about itself?

**Backlog item 5. The decision in one sentence:** when someone fetches `#<cid>`, what may they
believe about it without running the analysis themselves, and who is making that claim?

**The ask.** Pick who produces the record - the hub, the publisher, or nobody - and pick what the
record is allowed to say. Everything else in the performance track claims a tier, and a tier is
empty until something states who asserted it.

Every block below is verbatim from `modula` on 2026-12-07. Each has a command next to it, so the
argument can be re-checked without opening a file.

## 1. What is true today

**The hub runs the gate.** `packages/hub/src/hub/modules/controller.gleam:65-79`:

```gleam
fn process_bundle(bundle, context: Context, ip) {
  let #(#(cid, source), deps) = bundle
  let modules = list.reverse([#(cid, source), ..deps])
  case check_all(modules, empty(), context.db) {
    Ok(Nil) -> {
      use _ <- utils.db_result(pog.execute(
        data.insert_bundle(modules, ip),
        context.db,
      ))

      wisp.ok()
      |> wisp.json_body(json.to_string(schema.share_response_encode(cid)))
    }
    Error(Unsound(_)) -> utils.api_reason(422, "unsound")
```

The answer is a status code and then it is discarded. `grep -n 'Unsound' packages/hub/src/hub/modules/controller.gleam`.

**The stored row has three columns.** `packages/hub/priv/migrations/20260401191017-create_module_table.sql:3-7`:

```sql
CREATE TABLE modules (
  -- TEXT is as performant as VARCHAR without an arbitrary length constraint
  cid        TEXT        PRIMARY KEY,
  source     JSONB       NOT NULL,
  inserted_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

There is nowhere to put a check. `grep -q 'checked_at' packages/hub/priv/migrations/20260401191017-create_module_table.sql` fails.

**That is exactly what the consumer receives.** `packages/hub/src/hub/modules/controller.gleam:237-244`:

```gleam
pub fn get(cid: String, context: Context) -> Response(wisp.Body) {
  use _cid <- decode_cid(cid)
  case pog.execute(data.get(cid), context.db) {
    Ok(pog.Returned(rows: [module], ..)) ->
      wisp.ok()
      |> wisp.json_body(module.source)
    Ok(pog.Returned(rows: [], ..)) -> wisp.no_content()
```

The body of a module fetch is the IR and nothing else.

**The release event carries no check either.** `packages/gleam_hub/src/eyg/hub/publisher.gleam:47-49`:

```gleam
pub type Event {
  Release(package: String, version: Int, module: v1.Cid)
}
```

**The publish path uploads without checking locally.** `packages/gleam_cli/src/eyg/cli/share.gleam:30-39` -
`upload` parses the source and sends it; `grep -n 'check' packages/gleam_cli/src/eyg/cli/publish.gleam`
finds nothing.

**Integrity is already free; soundness is not.** `packages/gleam_hub/src/eyg/hub/client.gleam:98-112`:

```gleam
pub fn fetch_module(cid, origin, fetch, hash) -> K(t, Result(ir.Node(Nil), String)) {
  ...
        Ok(Some(source)) -> {
          use actual <- continuation.then(
            cid.from_tree(source, hash(effect.Sha256, _)),
```

The client re-hashes what it got and compares it to the requested CID. A consumer can trust *which*
bytes it received. It cannot trust whether those bytes type-checked, and it cannot trust against
which rules they were checked.

**The ledger cannot be revised.** `packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql:44-45`:

```sql
CREATE RULE protect_package_entries_updates AS ON UPDATE TO package_entries DO INSTEAD NOTHING;
CREATE RULE protect_package_entries_deletes AS ON DELETE TO package_entries DO INSTEAD NOTHING;
```

A release is appended forever. An attestation attached to it can only be answered by another append.

**The tier vocabulary already exists and is currently empty.** `docs/world/decisions/ADR-004-performance-ffi.md:80-82`:

> **4. Every entry carries an evidence tier.** `proved`, `checked`, or `attested`. A bounded
> differential test is `checked`, not `proved`. Today, every entry in the repository - including the
> `int_multiply` line above - is `attested`.

**Where the discharge now sits.** `packages/gleam_analysis/src/eyg/analysis/precondition.gleam` decides,
per call site, whether a guard is dead code, and `spec/evaluation/builtins_suite.json` pins four cases
that assert the emitted text. That is a *fact about a term*, and today there is no record that says
which rule produced it or when.

So the state is: **"sound" is a property of the upload request, not of the release.** A module stored
in April is addressable forever, and nothing says which rules it was checked against.

## 2. The four options

### A. Three columns on `modules`

`checked_at`, `rules`, `tier` beside the row; the pull response gains them.

- **What it buys.** A consumer gets the answer in the same request it already makes. One migration,
  one response field.
- **What it costs.** A column is a snapshot of a moment. Re-checking means writing to a row the ledger
  treats as immutable - `modules` is not append-only, but nothing says a stale row is stale. If
  inference tightens, the row silently lies.
- **Who is the authority.** The hub, by construction: the hub wrote the column.

### B. An `Attest` event in the package ledger

`Attest(package, version, module, rules, checked_at)` as an append-only entry, using the existing
delegated/substrate machinery in `publisher.gleam`.

- **What it buys.** Auditable, append-only, consistent with how releases are recorded. It can be
  *signed*, which is the only way an attestation is a promise from the publisher rather than a fact
  about a binary.
- **What it costs.** Every client that pulls must understand a new event type. The entry is about a
  package and version, not a content address, so the same CID published under two packages carries two
  records.
- **Who is the authority.** The publisher, if the entry is signed by the signatory the ledger already
  tracks (`signatory_entries`).

### C. An on-demand verification endpoint

`POST /modules/verify {cid}` runs the gate and returns the errors.

- **What it buys.** Always current. The only option that answers "is this still sound under today's
  rules".
- **What it costs.** An inference run per request. The answer is only as stable as the hub binary, so
  two calls months apart can disagree - which is information, and must be reported as such.
- **Who is the authority.** The hub, at the time of the request.

### D. Nothing

Rely on the upload gate.

- **What it buys.** Zero work. This is today.
- **What it costs.** "Attested" stays a word. Milestone 7 in `notes/ffi-plan.md` (the tier on a
  manifest entry) cannot be built on it, and "not checked" is indistinguishable from "checked and
  fine" to a consumer.

## 3. Recommendation

**A and C together; B only if the owner wants the publisher, not the hub, to be the authority.**

Two things have to be written into the record itself, or the mechanism is meaningless:

1. **Who is the authority.** The hub attests what the hub ran. That is a different claim from what the
   publisher promises. Conflating them is exactly the failure `docs/world/decisions/ADR-000-world-model.md`
   exists to prevent. If the owner wants the publisher to be the authority, that is option B, and it
   changes what the word means.
2. **What the record may say.** It may say: "type-checked against contract CID X, under rules Y, at
   time T, by hub version Z". It may not say the module is correct, terminating, or equivalent to a
   fast body. ADR-004 decision 4 already draws this line; the record just has to carry it.

The rules identifier should be the contract's own CID plus the analysis version. `spec/builtins.json`
is already a document with an address, so "which rules" names something a consumer can fetch rather
than a version number nobody can check.

**Why not B by default.** Signing buys authority, but authority is not needed yet. Nothing in the
repository currently claims more than "attested", and a hub that already refuses unsound uploads at
422 can honestly report what it refused. B is the right answer the day someone wants to publish a
fast body and have the publisher vouch for it.

## 4. What this decision unblocks

- The per-entry tier on a manifest entry (milestone 7) - it has nowhere to live without a record.
- The differential CI lane (backlog item 11) - its output has to be *attributed* to someone.
- Any promise that a published module needs no re-check.

## 5. What the owner still has to answer

- Is the record about the content or the release? A and C say content; B says release.
- Does an attestation expire when the rules tighten, and what does a consumer see when it does?
- Does the CLI run the gate locally before publishing (`docs/world/proposed/publish-local-gate.md`), so
  a refusal is a local fact rather than a network round trip?
