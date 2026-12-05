---
id: surface-envelope
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-05
verify: "grep -q 'Header(version: Int, roots: List(v1.Cid))' packages/gleam_ir/src/eyg/ir/car.gleam && grep -q 'Car(header: Header, blocks:' packages/gleam_ir/src/eyg/ir/car.gleam && grep -q 'cid.from_tree' packages/gleam_ir/src/eyg/ir/cid.gleam && grep -q 'rule_mapping: List(#(String, policy.Rule))' packages/gleam_cli/src/eyg/cli/overlay.gleam && grep -q 'pub fn match_rules(' packages/overlay/src/overlay/policy.gleam && grep -q 'pub fn decide(' packages/overlay/src/overlay/policy.gleam && ! grep -q 'Outbox' packages/gleam_ir/src/eyg/ir/tree.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/car.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_cli/src/eyg/cli/overlay.gleam, packages/overlay/src/overlay/policy.gleam, packages/hub/src/hub/modules/bundle.gleam, spec/README.md, spec/ir_suite.json, spec/evaluation/effects_suite.json, guides/ir_backends.md, docs/world/proposed/ir-version-attribute.md, docs/world/proposed/attestation-record.md, docs/world/proposed/repository-architecture.md]
supersedes: null
superseded_by: null
---

# Surface declaration in the CAR envelope: the effect surface is declared beside the program, not inside it

**Claim:** the effect surface - which effects a program may perform and under which policy
fields - can be declared in the CAR envelope (the header that is not part of the CID hash)
rather than in a new IR node. This keeps the program's address stable, keeps the host
normative (the runner can override the declaration), and reuses the existing `policy` module
wholesale. The declaration is a **request** from the program, not a **grant** from the host:
the host reads it, decides whether to honour it, and the decision goes through the existing
`policy.decide` seam.

## Why

The current state: `overlay.setup` takes `rule_mapping: List(#(String, policy.Rule))`
(`packages/gleam_cli/src/eyg/cli/overlay.gleam:106`) and `policy.match_rules` filters the
harness to the effects the mapping mentions. The surface is a property of the runner: two
`rule_mapping`s, two surfaces. Extending the surface means touching the CLI.

The IR-level Outbox proposal (now superseded) tried to solve this by adding a new IR node
that carries the mapping on the program itself. The objection, recorded in the supersedes
proposal: a grant belongs to the host, not the program. A node in the IR that declares which
effects the program may perform inverts the direction of control - the program should
request, the host should grant.

The CAR envelope solves the same problem without inverting the control:

- **The envelope is not hashed.** `cid.from_tree` hashes the term block only
  (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`); the CAR header is separate
  (`packages/gleam_ir/src/eyg/ir/car.gleam:14-19`). Adding a field to the header changes no
  CID, breaks no address, and requires no migration of published modules.
- **The host stays normative.** The declaration in the envelope is a request, not a grant.
  The runner reads it, compares it against the session's entitlements, and the decision goes
  through `policy.decide` (`packages/overlay/src/overlay/policy.gleam:118-160`). A program
  cannot narrow the platform by shipping its own rules, because the runner is free to ignore
  the declaration or override it.
- **The `policy` module is reused wholesale.** `policy.Rule`, `policy.Policy`,
  `policy.match_rules`, `policy.decode_policy`, `policy.decide` - all of it. No second
  gating path, no new mechanism.

## What the declaration would be

A JSON object in the CAR header, namespaced to avoid collision with the CARv1 `version`
field (the lesson from `ir-version-attribute`):

```json
{
  "eyg_surface": {
    "rules": [
      {"label": "ReadFile", "field": "read_file"},
      {"label": "WriteFile", "field": "write_file"},
      {"label": "Search", "field": "read_file"}
    ],
    "unchecked": ["DecodeJSON", "EYGParse", "Hash", "Sign"]
  }
}
```

The `rules` list is the same shape as `rule_mapping` (`List(#(String, policy.Rule))`), and the
`unchecked` list names the effects no policy field decides. The runner reads the declaration,
converts it to `rule_mapping`, and feeds it to `overlay.setup`. If the declaration is absent,
the runner uses its default mapping. If the declaration names an effect the harness does not
have, the runner ignores that rule (the existing `match_rules` behaviour: "Any interface in
the harness not mentioned by a rule is filtered out").

## Where the declaration lives

The CAR header is written by `car.encode` with a comment about writing fields in the order
real archives use so a read-write round trip is byte identical
(`packages/gleam_ir/src/eyg/ir/car.gleam:118-119`). Adding a field changes that round trip;
the change must be made in both `encode` and `decode` in the same commit or archives will
stop reproducing themselves.

The hub currently reads the CAR only to extract the root CID and the modules reachable
through `Reference(Content(cid))` nodes (`packages/hub/src/hub/modules/bundle.gleam:84-92`).
A block the term does not reference is dropped before insertion. The envelope declaration is
not a block; it is a field in the header. The hub would need to keep and surface the header
field, mirroring the approach `ir-version-attribute` proposes for the dialect version.

## Precedent

The `ir-version-attribute` proposal already makes the same move for the format version:
stamp the envelope, not the term. "The CAR header is already that container and it is **not
hashed**: the root CID identifies the root block, and the hub verifies the root CID against
the block content, not the CAR bytes. Adding a field to the header therefore does not move a
single address." The surface declaration is the same kind of metadata: it describes the
program's expectations, not its content.

WebAssembly custom sections are the closest analogy: "ignored by the WebAssembly semantics"
while errors in them "must not invalidate the module." The surface declaration is a custom
section for the effect surface: the runner reads it, decides whether to honour it, and the
program's CID is unchanged.

## Cost

- **One field in the CAR header.** The `Header` type gains a `Map(String, BitArray)` or a
  dedicated `EygSurface` record; `encode` and `decode` are updated in the same commit.
- **One conversion in the CLI.** The runner reads the header field, converts it to
  `rule_mapping`, and feeds it to `overlay.setup`. If the field is absent, the default
  mapping is used.
- **One hub column.** The hub stores the surface declaration beside the module, so
  `GET /modules/:cid` can report it without fetching and parsing the envelope. Same shape as
  `ir-version-attribute` and `attestation-record`: what was declared, and by what, beside the
  module.
- **No IR change.** No new constructor, no new evaluation rule, no new `dag_json` row, no
  CID change. The IR stays the front end (`spec/README.md:6-9`); the envelope carries the
  metadata.

## What is deliberately left out

- **A new IR node.** The IR stays unchanged. The declaration is not part of the program's
  term; it is metadata beside the term.
- **A new policy mechanism.** The existing `policy` module is reused wholesale. No second
  gating path.
- **A new syntax.** The declaration is JSON in the envelope, not EYG source. A program does
  not write the declaration; the toolchain writes it when it builds the CAR.
- **A grant.** The declaration is a request, not a grant. The host decides whether to honour
  it. A program cannot narrow the platform by shipping its own rules.

## Alternatives rejected

1. **IR-level Outbox (superseded).** A new IR node that carries the mapping on the program
   itself. Rejected because it inverts the direction of control: the program should request,
   the host should grant. A node in the IR that declares which effects the program may
   perform lets the program narrow the platform.
2. **CLI argument only (status quo).** The surface stays a property of the runner and every
   new pairing needs a CLI change.
3. **A sidecar file next to the CID.** The rules still live outside the program, so a
   published module still cannot describe itself. The envelope is not a sidecar: it is part
   of the artifact, not a separate file.
4. **A separate policy mechanism for the IR.** Forks `policy.decide`, the single seam.

## Consequences

If the envelope declaration is built: the surface becomes self-describing (a published
module carries its own surface declaration), the runner stays normative (it can override the
declaration), the CID is unchanged (no migration of published modules), and the `policy`
module is reused wholesale. The codemode's Phase-2 capability arrives without a CLI change
to the `rule_mapping` argument: the runner reads the declaration from the envelope and uses
it as the mapping.

The attestation question is answered by the shape of the declaration: it is a request, not a
guarantee. A published CID with a surface declaration in the envelope attests that the
program expects these effects gated on these fields; the runner decides whether to honour
the request. This is the same evidence tier as `attestation-record`: what was declared, and
by what, beside the module.

## Verification performed

Run 2026-12-05 from the repository root; every command below exits 0:

```sh
grep -n 'Header(version: Int, roots: List(v1.Cid))' packages/gleam_ir/src/eyg/ir/car.gleam
grep -n 'Car(header: Header, blocks:' packages/gleam_ir/src/eyg/ir/car.gleam
grep -n 'cid.from_tree' packages/gleam_ir/src/eyg/ir/cid.gleam
grep -n 'rule_mapping: List(#(String, policy.Rule))' packages/gleam_cli/src/eyg/cli/overlay.gleam
grep -n 'pub fn match_rules(' packages/overlay/src/overlay/policy.gleam
grep -n 'pub fn decide(' packages/overlay/src/overlay/policy.gleam
```

`! grep -q 'Outbox' packages/gleam_ir/src/eyg/ir/tree.gleam` confirms the IR node does not
exist (and is not proposed here). The criteria applied in this review are
`notes/judging-a-language-change.md` and the envelope precedent from
`docs/world/proposed/ir-version-attribute.md`.
