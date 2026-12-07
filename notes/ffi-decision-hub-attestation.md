---
name: ffi-decision-hub-attestation
description: Decision brief for backlog item 5 - what the hub is allowed to claim about a published module. Options, consequence of each, a recommendation. No decision is made here; the owner decides.
date: 2026-12-07
---

# Brief for the owner: what may a published module claim?

Backlog item 5. `docs/world/proposed/release-attestation.md` and
`docs/world/proposed/capability-records.md` are proposals. This brief is the decision reduced to
its parts, so the owner can answer it in one sitting. It does not decide anything.

## The question in one sentence

When someone fetches `#<cid>`, what may they believe about it without running the analysis
themselves - and who is making that claim?

## What is already true (each line checked on HEAD 588591a)

- The hub runs the gate: `check_all` in `packages/hub/src/hub/modules/controller.gleam:88` answers
  `422 unsound` (`:78`) when inference fails.
- The result is thrown away. The stored row is `cid`, `source`, `inserted_at` and nothing else
  (`packages/hub/priv/migrations/20260401191017-create_module_table.sql:5-7`).
- The release event is `Release(package: String, version: Int, module: v1.Cid)`
  (`packages/gleam_hub/src/eyg/hub/publisher.gleam:47`). There is no field for a check, a rule set
  or a date.
- The client already proves integrity for free: `client.fetch_module` re-hashes the block and
  compares it with the requested CID. Soundness is the part it cannot check.
- The CLI's publish path uploads the IR as parsed; it runs no local analysis
  (`docs/world/proposed/publish-check-gate.md`).
- ADR-004 decision 4 says every manifest entry carries a tier - `proved`, `checked`, `attested` -
  and states that today every entry is `attested`.
- The grant now exists (`cli.ffi-declaration`), so an attestation has something to be about: a
  module checked against a named contract, not against "whatever the hub binary does today".

The consequence of all of this: **"sound" is a property of the upload request, not of the release.**
A module stored in April is addressable forever, and nothing says which rules it was checked
against. The ledger is append-only (`create_package_entries_table.sql:39-42`), so a release cannot
be retracted, only answered.

## Option A - three columns on `modules`

`checked_at`, `rules`, `pure` beside the row; the pull response gains them.

- **Consequence.** A consumer gets the answer without re-running inference. Cheap: one migration,
  one response field.
- **Cost.** A column is a snapshot. Re-checking means writing to a row the ledger treats as
  immutable. If inference tightens, the row silently lies unless something says it is stale.

## Option B - an `Attest` event in the package ledger

`Attest(package, version, module, rules, checked_at)` as an append-only entry, using the existing
delegated/substrate machinery in `publisher.gleam`.

- **Consequence.** Auditable, and it matches how releases are already recorded. It can be signed,
  which is the only way an attestation can be a promise from the publisher rather than a fact about
  the hub.
- **Cost.** Every client that pulls must understand a new event type. The entry is about a package
  and version, not about a content address, so the same CID published twice carries two records.

## Option C - an on-demand verification endpoint

`POST /modules/verify {cid}` runs the gate and returns the errors.

- **Consequence.** Always current, and the only option that answers "is this *still* sound under
  today's rules".
- **Cost.** An inference run per request. The answer is only as stable as the hub's binary, so two
  calls months apart can disagree - which is information, but it must be reported as such.

## Option D - nothing

Rely on the upload gate.

- **Consequence.** Zero work, and the current state.
- **Cost.** "Attested" stays a word. Milestone 7 of the plan (the per-entry evidence tier) cannot
  be built on it, and the difference between "not checked" and "checked and fine" is invisible to a
  consumer.

## Recommendation

**A + C**, with two things stated in the record itself:

1. **Who is the authority.** The hub attests what the hub ran. That is a different claim from what
   the publisher promises, and conflating them is the failure mode ADR-000 exists to prevent. If the
   owner wants the publisher to be the authority, that is option B, and it changes what the word
   means.
2. **What the record may say.** It may say "type-checked against contract CID X, by rules Y, at
   time T". It may not say the module is correct, terminating, or equivalent to a fast body. The
   tier is `attested` for the fact that the gate ran, `checked` only for the specific assertions the
   gate actually evaluated.

The rule-set identifier should be the contract's own CID plus the analysis version, because
`spec/builtins.json` is already a document with an address. "Which rules" then names a thing a
consumer can fetch.

## What this gates

Everything above milestone 7 in `notes/ffi-plan.md` that claims more than "attested": the tier on a
manifest entry, the differential report, and any promise that a published module needs no re-check.

## What the owner still has to answer

- Is the attestation about the content or about the release? (A and C say content; B says release.)
- Does an attestation expire when the rules tighten, and if so what does a consumer see?
- Does the CLI run the gate locally before publishing (`publish-local-gate`), so a refusal is a
  local fact rather than a network round trip?
