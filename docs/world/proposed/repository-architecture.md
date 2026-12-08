---
id: repository-architecture
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-08
verify: "grep -q 'pub fn route' packages/hub/src/hub/router.gleam && grep -q 'ir.pin(source' packages/gleam_cli/src/eyg/cli/share.gleam && grep -q 'Release(package: String, version: Int, module: v1.Cid)' packages/gleam_hub/src/eyg/hub/publisher.gleam && grep -q 'previous: Option(v1.Cid)' packages/untethered/src/untethered/substrate.gleam && grep -q 'CREATE TABLE package_entries' packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql && ! grep -qi 'search' packages/hub/src/hub/router.gleam"
confidence: medium
sources: [packages/hub/src/hub/router.gleam, packages/hub/src/hub/modules/bundle.gleam, packages/hub/src/hub/modules/data.gleam, packages/hub/priv/migrations/20260401191017-create_module_table.sql, packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql, packages/untethered/src/untethered/substrate.gleam, packages/gleam_hub/src/eyg/hub/publisher.gleam, packages/gleam_cli/src/eyg/cli/share.gleam, packages/gleam_cli/src/eyg/cli/publish.gleam, guides/workspace_modules.md, docs/world/proposed/ir-version-attribute.md, docs/world/proposed/attestation-record.md, docs/world/proposed/publish-local-gate.md, docs/world/proposed/origin-resolution.md]
supersedes: null
superseded_by: null
---

# repository-architecture

**Prediction, stated as a proposal:** an EYG package repository needs four layers, and the
line between them should be drawn by one rule - **an address may only point at immutable
content; anything mutable is a locator, not an address.**

The shape: **version in the envelope, docs in the ledger, code in the CID, collaboration on a
repository.**

## Why

EYG's central property is that a program is its content address. Every other property the
language has - sharing, reproducibility, the proof, the gate - follows from that. A repository
that mixes mutable and immutable things in one place destroys it: if "the docs for `baguq...`"
means "whatever the README says this week", then the address no longer means the program.

That is not a hypothetical problem. npm has it today: the packument's `readme` field is a copy
the client uploaded beside the tarball, not a copy of the bytes you install, and the registry's
`repository` field is a URL to a mutable GitHub branch. npm's answer is to bolt a transparency
log on top (Sigstore attestations, SLSA provenance) so you can at least trace the artifact back
to a build. EYG already has the log; it just does not yet carry anything but releases.

## The four layers

| layer | what lives there | mutable? | who reads it |
| --- | --- | --- | --- |
| **the artifact** | the IR document; its CID | no | every backend, the analyser, the proof |
| **the envelope** | the CAR header: dialect version, producing toolchain | no, once written | resolvers, before interpreting the term |
| **the ledger** | signed, content-addressed entries: releases, attestations, docs | append-only | hub, CLI, auditors, humans |
| **the repository** | source text, README, issues, discussions, history | yes | humans, editors, contributors |

The first three are all verifiable from the CID alone. The fourth is not, and should not
pretend to be.

## What already exists, line by line

- **The envelope exists and is unused for this.** `car.Car(header: Header(version: Int, roots:
  ...))` (`packages/gleam_ir/src/eyg/ir/car.gleam:20-22`); the CLI builds it as
  `car.Header(version: 1, roots: [cid])` (`packages/gleam_hub/src/eyg/hub/client.gleam:180`).
  The header is not hashed into the root CID - the hub checks the root CID against the block
  content (`packages/hub/src/hub/modules/bundle.gleam:19`). See
  [`ir-version-attribute`](ir-version-attribute.md).
- **The ledger exists and is generic.** `untethered.substrate.Entry(sequence, previous,
  signatory, key, content)` with an append-only chain and a decoder keyed by event type
  (`packages/untethered/src/untethered/decoder_set.gleam`). Today only one event exists:
  `Release(package, version, module)` (`packages/gleam_hub/src/eyg/hub/publisher.gleam:32`).
  The SQL mirrors it: generated columns for `type_`, `previous`, `signatory`, `seq`, and rules
  that refuse UPDATE and DELETE
  (`packages/hub/priv/migrations/20260404073658-create_package_entries_table.sql`).
- **Publishing already freezes the graph.** `share.upload` pins every `Package`/`Version`
  reference against the local cache before upload (`ir.pin` in
  `packages/gleam_cli/src/eyg/cli/share.gleam:165-189`), so a published module is a closed DAG
  of CIDs. Nothing else travels with it.
- **What is stored beside a module:** `cid, source, inserted_at` in `modules`, plus the
  uploader's IP and timestamp in `module_uploads`. Not the IR version, not the inferred type,
  not the docs, not a licence.
- **Discovery does not exist.** `packages/hub/src/hub/router.gleam` exposes share, get-by-CID,
  submit, pull, owner, signatories, and a proxy. There is no search route.

## What is proposed

1. **Stamp the envelope.** Add a namespaced dialect and producer field to the CAR header. Cost:
   one decode/encode pair. No CID changes.
2. **Make the ledger multi-event.** Add `docs` and `attestation` event types next to `release`.
   Each is a signed, content-addressed entry in the same chain, so a consumer can ask "what was
   checked about this module, and who said so" with the same verification path they already use
   for releases. `docs` content is `{ subject: cid, format: "markdown", body_cid }` - the
   documentation itself is a CID.
3. **Let a module name its origin without depending on it.** A `repository` locator belongs in
   the ledger entry, not in the IR, and it is explicitly a locator: a hint for humans, never a
   verification claim. SLSA already draws this line: an artifact is an "immutable blob ...
   usually identified by cryptographic content hash", and "MAY also include a mutable locator,
   such as a package name or URI" ([SLSA attestation model](https://slsa.dev/spec/v1.2/attestation-model)).
4. **Build discovery as a projection of the ledger, not a second store.** A search endpoint is
   a query over entries and attestation predicates. That keeps one source of truth and avoids
   the npm problem of a mutable index disagreeing with the artifact.
5. **Keep the repository where it belongs.** Issues, pull requests, discussion, history, and the
   editor UX that humans need are not the artifact and should not be addressed by it. The
   repository is where a fix is *made*; the ledger is where a fix is *published*.

The endpoints, the event schema and the contract an editor or language server would implement are
worked out in [`origin-resolution`](origin-resolution.md).

## Precedents, in one table

| system | how it separates code from the things that describe code | what EYG should take from it |
| --- | --- | --- |
| WebAssembly | custom sections: "ignored by the WebAssembly semantics"; errors in them "must not invalidate the module". `name` section for symbols, `.debug_*` for DWARF, `component-type` for the component model's interface, `producers` for the toolchain version ([spec](https://webassembly.github.io/spec/core/appendix/custom.html), [wit-component metadata](https://docs.rs/wit-component/latest/wit_component/metadata/index.html)) | named, optional, ignorable blocks beside the code; a version byte inside each block |
| Java class files | version in the header; "required to silently ignore any or all attributes ... that it does not [recognise]" ([JVMS §4](https://docs.oracle.com/javase/specs/jvms/se8/html/jvms-4.html)). Custom attributes failed in practice (AspectJ's were rejected by ASM by default); annotations succeeded because they were *reserved names* | a namespace and a reserved schema, not a free-form field |
| LLVM | no version in textual IR; bitcode container has its own magic. Metadata is "optional information ... that can be discarded without affecting correctness" and is explicitly **not** preserved across transformations ([PCSections](https://llvm.org/docs/PCSectionsMetadata.html)) | keep the artifact's identity free of best-effort metadata |
| MLIR | attributes are in the core: every op has an open key-value dictionary, namespaced by dialect ([LangRef](https://mlir.llvm.org/docs/LangRef/)) | if the mechanism is core, people use it; bolted on, they do not |
| npm | artifact = tarball with `dist.integrity`; metadata (readme, repository, license) in the packument beside it; provenance as Sigstore attestations in a transparency log ([npm provenance](https://docs.npmjs.com/generating-provenance-statements/)) | the two-layer split is correct; the mutable readme is the part to avoid |
| Cargo / crates.io | `readme` field is transferred to the registry with the crate and rendered from it ([manifest format](https://doc.rust-lang.org/cargo/reference/manifest.html)); `docs.rs` builds docs from the published crate | docs published *with* the artifact, not pointed at |
| SLSA / in-toto | attestation = envelope + statement(subject, predicate); links form a hypergraph; attestations SHOULD accompany the artifact at publish time and be indexed in a transparency log ([distributing provenance](https://slsa.dev/spec/v1.1/distributing-provenance)) | the exact event schema for the ledger's `attestation` entries |

## Cost and risk

- **Two sources of truth for docs.** A `docs` CID and a README in the repo will drift. The
  mitigation is not to ban the README, it is to make the ledger the only thing an address
  resolves to, and to treat the README as a mirror.
- **Ledger growth.** Every docs revision is a new signed entry. That is the point - it is the
  same cost as a release - but it means docs have versions whether someone wants them to or not.
- **No search yet.** Discovery is the missing piece of the ecosystem today; the architecture
  proposal does not create it, it only says where its data should come from.
- **Ordering matters.** Stamp first (cheap, no re-addressing), then attestations, then docs,
  then search. Doing docs before the envelope version means the docs describe a module whose
  dialect nobody can identify.

## Verification performed

Run 2026-12-04 from the repository root, branch `modula`, HEAD `24e2d60`, installed CLI
`eyg v0.1.0`.

```sh
grep -c 'search' packages/hub/src/hub/router.gleam   # 0, exit 1
grep -n 'ir.pin(source' packages/gleam_cli/src/eyg/cli/share.gleam   # line 170, exit 0
grep -n 'Event {' packages/gleam_hub/src/eyg/hub/publisher.gleam     # line 32, exit 0
```

No hub write, no publish attempt, no schema change. The event-type extensibility is read from
`decoder_set.DecoderSet` in `packages/untethered/src/untethered/decoder_set.gleam`; it was not
exercised.
