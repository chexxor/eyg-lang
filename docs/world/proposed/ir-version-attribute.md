---
id: ir-version-attribute
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-04
verify: "grep -q 'Header(version: Int, roots: List(v1.Cid))' packages/gleam_ir/src/eyg/ir/car.gleam && grep -q 'car.Header(version: 1, roots: \\[cid\\])' packages/gleam_hub/src/eyg/hub/client.gleam && ! grep -q '\"version\"' spec/ir_suite.json && ! grep -q 'ir_version\\|dialect' packages/hub/src/hub/modules/data.gleam && grep -q 'cid.from_tree(source) == root' packages/hub/src/hub/modules/bundle.gleam && grep -q 'There are no optional fields' spec/README.md"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/car.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/gleam_hub/src/eyg/hub/client.gleam, packages/hub/src/hub/modules/bundle.gleam, packages/hub/src/hub/modules/data.gleam, packages/hub/priv/migrations/20260401191017-create_module_table.sql, spec/README.md, spec/ir_suite.json, guides/ir_backends.md, guides/ir.md]
supersedes: null
superseded_by: null
---

# ir-version-attribute

Proposal: give an EYG IR document a **format version** that a consumer can read before it
interprets the document, and a rule for what to do with a version it does not understand.

## Why

The IR is the compatibility surface. `spec/README.md:8-9` says the representation "is the
stable interface for the language", and `guides/ir_backends.md:186-196` lists what may not
change: the node codes, the meaning of a constructor, the CID of a given IR document, the rule
that `Vacant` is addressable. Adding a constructor is a compatibility event for every consumer
that pattern-matches on `Expression(m)`.

Yet nothing in a published document says **which revision of that surface it was written
against**. Four facts, all measured or read on `modula` at `98f8a49`:

- the IR JSON has no version key, and `spec/ir_suite.json` (22 conformance cases) has none
  either;
- the CAR envelope carries `version: 1` (`packages/gleam_ir/src/eyg/ir/car.gleam:21`) - that is
  the CARv1 format version, not the EYG dialect version, and the hub reads it only to reject a
  non-1 CAR (`packages/hub/src/hub/modules/bundle.gleam:11,40`);
- the `modules` table is `cid, source, inserted_at`
  (`packages/hub/priv/migrations/20260401191017-create_module_table.sql`), so a stored module
  knows nothing about the toolchain that produced it;
- unknown *keys* are silently dropped: `dag_json.to_data_model` keeps only the term
  (`packages/gleam_ir/src/eyg/ir/dag_json.gleam:169-170`), so a key a consumer adds is erased on
  the first re-encode. Unknown *node codes* fail hard.

The consequence is asymmetric and dangerous: a document from a future dialect that uses a new
constructor is rejected (good), but a document that carries extra fields is accepted and then
silently stripped (bad). A consumer has no way to tell "this is an old program I fully
understand" from "this is a newer program whose extra meaning I just discarded".

What the CID *does* already say: decoding `baguqeera22cbouedtv3bzhajvp66ib6ichytfrid6osjpskyzthoivta6yyq` from `spec/ir_suite.json` gives CID version 1, multicodec `0x0129` (dag-json), sha2-256. The codec and the hash are part of the address; which revision of the EYG node set the document was written against is not.

## What is proposed

**Version the envelope, not the term.**

A version written inside the IR document changes the bytes, and the bytes are the address:
every published CID in the hub would change. That is a breaking change to the entire ecosystem
for information that is not semantic. So the version belongs in the container, exactly as
other formats do - ELF has `EI_VERSION`, a Java class file has major/minor, a WebAssembly
binary has a version after the `\0asm` magic, LLVM bitcode carries a container magic distinct
from `LangRef` version.

The CAR header is already that container and it is **not hashed**: the root CID identifies the
root block, and the hub verifies the root CID against the block content
(`packages/hub/src/hub/modules/bundle.gleam:19`), not the CAR bytes. Adding a field to the
header therefore does not move a single address.

Three changes, in order of importance:

1. **Stamp it.** `car.Header` gains a dialect stamp. Concretely, in
   `packages/gleam_hub/src/eyg/hub/client.gleam:180`, where the bundle is built today as
   `car.Header(version: 1, roots: [cid])`, add a second field recording the IR revision and the
   toolchain that produced the document.
2. **Read it and refuse on misunderstanding.** Adopt the JVM rule for versions and *not* the
   WebAssembly rule for contents: unknown custom data is ignored, but an unknown *version* is
   refused. A consumer that does not know the dialect must say so rather than partially
   interpret the program. `spec/ir_suite.json` becomes the version manifest: each entry already
   fixes a constructor and its CID; a version is the name of that set.
3. **Mirror it into the hub row** so `GET /modules/:cid` can report it without fetching and
   parsing the envelope. Same shape as `docs/world/proposed/attestation-record.md`: what was
   checked, and by what, beside the module.

## Options considered

| option | CID effect | self-describing | cost |
| --- | --- | --- | --- |
| key inside the IR document | every published CID changes | yes | rejects every existing address; `spec/README.md:33-34` explicitly says there are no optional fields |
| field in the CAR header | none | yes, for anyone holding the bundle | hub must keep and surface the header it currently discards |
| column in the hub row | none | no - a bare CID off-hub is unversioned | one migration, no format change |
| nothing | none | no | the status quo |

The recommendation is the header **plus** the hub column: the header makes an artifact speak for
itself when it leaves the hub, the column makes the version queryable while it is in the hub.
They are the same fact recorded twice, which is the same redundancy `attestation-record`
accepts for the same reason.

## What counts as a version bump

Only the events `guides/ir_backends.md:186-196` already treats as incompatible: a constructor
added, a constructor's meaning changed, a node code renumbered, the `Vacant` rule changed. A
new backend, a new builtin set, a different error message - no bump. Major only; a minor for
additive changes that every existing consumer can still ignore safely.

## Precedents

Every format that solved this put the version in the container, not in the program.

- **WebAssembly** - the binary opens with the magic `\0asm` and a four-byte version, and custom
  sections are "ignored by the WebAssembly semantics" while errors in them "must not invalidate
  the module"
  ([binary modules](https://webassembly.github.io/spec/core/binary/modules.html),
  [custom sections](https://webassembly.github.io/spec/core/appendix/custom.html)). The
  component model carries its interface in custom sections named `component-type...`, each with
  a `CURRENT_VERSION` byte, and a `producers` section recording `processed-by "wit-component"
  "0.218.0"` ([wit-component metadata](https://docs.rs/wit-component/latest/wit_component/metadata/index.html)).
- **Java class files** - major/minor version in the header; "a Java virtual machine
  implementation is required to silently ignore any or all attributes in the attributes table of
  a ClassFile structure that it does not [recognise]"
  ([JVMS §4](https://docs.oracle.com/javase/specs/jvms/se8/html/jvms-4.html)). Custom attributes
  were tried and failed: AspectJ wrote them, ASM rejected unknown attributes by default, and the
  ecosystem moved to reserved annotation attributes.
- **LLVM** - the textual IR has no version; the bitcode container has its own magic. Metadata is
  "optional information about an instruction (or module) that can be discarded without affecting
  correctness", and LLVM makes "no guarantees about preserving IR metadata ... through IR
  transformations" ([PCSections metadata](https://llvm.org/docs/PCSectionsMetadata.html)).
- **CARv1** - the header already reserves this role: `version` is "always a value of 1. Future
  iterations of this specification may make use of `version` to introduce variations of the
  format" ([CARv1 spec](https://ipld.io/specs/transport/car/carv1/)).
- **Cargo** - `rust-version` declares the toolchain a package supports, beside the artifact
  ([manifest format](https://doc.rust-lang.org/cargo/reference/rust-version.html)).

The lesson from the failures: a version number is only useful when a consumer is required to
act on it. Wasm's rule is "ignore unknown data, never fail on it"; Java's rule for versions is
"reject what you cannot read". EYG needs the second rule for the version and the first for
everything else.

## Cost and risk

- The CAR header is written by `car.encode` with a comment at
  `packages/gleam_ir/src/eyg/ir/car.gleam:118-119` about writing fields in the order real
  archives use so a read-write round trip is byte identical. Adding a field changes that
  byte-for-byte round trip; the change must be made in both `encode` and `decode` in the same
  commit or archives will stop reproducing themselves (`encode` at `:115`, `decode` at `:59`).
- Nothing else carries the header onward: `bundle.from_car` returns only the root CID and the
  modules reachable through `Reference(Content(cid))` nodes
  (`packages/hub/src/hub/modules/bundle.gleam:84-92`), so a block the term does not reference is
  dropped before insertion.
- A version nobody checks is worse than no version: it invites the false confidence that a
  document is compatible when it merely has a number. The value comes entirely from step 2, the
  refusal rule.
- Naming: the field must be namespaced (the WebAssembly custom-section lesson - a section is
  identified by a name so two tools cannot collide on the same bytes). A bare `version` key in
  the header would collide with the CARv1 `version`, which means the CAR format version, not
  the EYG dialect.

## Verification performed

Run on 2026-12-04 from the repository root, branch `modula`, HEAD `98f8a49`, installed CLI
`eyg v0.1.0`. All exit codes as stated.

```sh
grep -c '"version"' spec/ir_suite.json   # 0, exit 1
grep -n 'Header(version' packages/gleam_ir/src/eyg/ir/car.gleam   # line 21, exit 0
eyg parse -c '{"0":"i","v":1,"doc":"hello"}'   # prints {"0":"i","v":1}, exit 0
eyg eval -c '{"0":"q"}'                        # error: unexpected "0", exit 1
```

The last two are the asymmetry in one pair of commands: extra keys survive parsing and vanish
on encoding; unknown node codes are refused outright. No hub write and no IR change was made.
