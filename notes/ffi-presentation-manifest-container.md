---
name: ffi-presentation-manifest-container
description: Presentation for the owner on backlog item 8 - which container holds the performance manifest and the declared effect surface: the IR term, the CAR envelope, a record beside the CID, or a CLI flag. Evidence quoted inline, four options, a recommendation. This page does not decide anything; the owner decides.
date: 2026-12-07
---

# Presentation: envelope, hub record, IR node, or flag?

**Backlog item 8. The decision in one sentence:** does a fact about a program - "this body is faster
for this backend", "this program needs these effects" - live in the term, in the envelope that carries
the term, in a record beside it, or in the command line?

**What is already settled.** Precedence: `docs/world/decisions/ADR-005-grant-precedence.md` decided the
host grant is the outer bound and a declaration may only narrow inside it. What is open is *storage*.

## 1. The constraints, quoted

**The address is the term, and nothing else.** `packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`:

```gleam
pub fn from_tree(source: ir.Node(a), hash_sha256: fn(BitArray) -> K(t, BitArray)) -> K(t, v1.Cid) {
  let bytes = djson.to_block(source)
  from_block(bytes, hash_sha256)
}
```

Only the term block is hashed. That is the reason the manifest must not be in the term.

**There is no manifest node, and adding one is expensive.**
`packages/gleam_ir/src/eyg/ir/tree.gleam:42` is the only builtin-shaped constructor:

```gleam
  Builtin(identifier: String)
```

`grep -E 'Rewrite|Substitution|Manifest|Foreign|Guard' packages/gleam_ir/src/eyg/ir/tree.gleam` finds
nothing, and `docs/world/invariants.md` makes that a registered invariant
(`invariant.manifest-outside-the-term`). `ir-outbox` states the cost of an `Outbox` node plainly:

> **Two test cases.** `spec/ir_suite.json` pins the encoding and the CID of an `Outbox` document;
> `spec/evaluation/effects_suite.json` pins a decision path in which an `Outbox`-declared effect ...

and then the objection:

> `Outbox` puts the grant inside the term. Three problems follow.

One of them is decisive for this decision: a node with no evaluation rule gives the Lean mirror a
constructor that means nothing, and a root marker in an expression-only language is a statement, not
an expression.

**The envelope the repository actually speaks is CARv1, and its header has two fields.**
`packages/gleam_ir/src/eyg/ir/car.gleam:14-21`:

```gleam
pub type Car {
  Car(header: Header, blocks: List(#(v1.Cid, BitArray)))
}

/// A car file does not need to contain a single DAG, so multiple roots can be present
pub type Header {
  Header(version: Int, roots: List(v1.Cid))
}
```

The CARv1 specification, verbatim ([ipld.io](https://ipld.io/specs/transport/car/carv1/)):

```ipldsch
type CarHeader struct {
  version Int
  roots [&Any]
}
```

> **Constraints.** The `version` is always a value of `1`. ... The `roots` array must contain **one or
> more** CIDs, each of which should be present somewhere in the remainder of the CAR.

So there is no free field - but there *is* a free slot: `roots` is a list, and a CAR may carry blocks
that are not part of the root DAG. The spec says so directly:

> there is no requirement that all blocks in a CAR must be part of DAGs described by the root CIDs in
> the Header.

and it also names the catch:

> The CAR format contains no internal means, beyond the IPLD block formats and their CIDs, to verify
> or differentiate contents. Where such a requirement exists, this must be performed externally.

**A second root is legal in CARv1 and illegal in this hub.** `packages/hub/src/hub/modules/bundle.gleam:13-34`:

```gleam
      case header.roots {
        [root] -> ...
        _ -> Error("bundle must contain single root")
      }
```

and the client builds exactly one: `packages/gleam_hub/src/eyg/hub/client.gleam:180`
`car.Car(header: car.Header(version: 1, roots: [cid]), blocks: [...])`. Putting the manifest in the
envelope is not a format change - it is a hub change plus a convention for naming which root is the
manifest.

**ADR-004 already picked the envelope, and named the reason.** `docs/world/decisions/ADR-004-performance-ffi.md:55-61`:

> **2. The table lives in the CAR envelope, not the term.** ... The envelope is therefore the place
> where a fact about a document can sit without changing the document's identity. The counter-argument
> - that hub metadata is the natural home - is recorded in [ir-outbox](../proposed/ir-outbox.md); the
> decision here is the envelope because a consumer that fetches a CAR must be able to read the manifest
> from the CAR, not from a second endpoint.

The same page's "Deliberately still open" section admits the alternative is unanswered. This
presentation is that answer.

**Today the manifest is not data at all.** The only host bodies in the repository are string literals
inside `packages/gleam_compiler/src/eyg/compiler/js.gleam` - the emitted `int_multiply` definition, for
example. The declarations that do exist are command-line facts: `--ffi <module.mjs>` and
`--certificate <file>` (`cli.ffi-declaration`). A published module cannot carry them.

## 2. The four containers

### A. A record beside the CID, at the hub

A row or ledger event keyed by CID holding the manifest, the declared surface and the tier.

- **Consequence.** Standards-clean. It is the same container the attestation from item 5 needs, so one
  mechanism answers two questions. A consumer that already talks to the hub gets it for free.
- **Cost.** A consumer that fetches a CAR from anywhere else cannot see it. That is exactly the
  objection ADR-004 raised against hub metadata.
- **Effort.** One migration and one response field. `package_entries` already exists and is
  append-only; the ledger machinery (`publisher.gleam`) already signs entries.

### B. The envelope, honestly - in two variants

**B1: a second root in CARv1.** The manifest is its own block, referenced by a second root. No format
change; CARv1 allows multiple roots.
- **Cost.** The hub must stop rejecting multi-root bundles (`bundle.gleam:34`), and both sides need a
  convention for telling the manifest root from the program root - the spec explicitly provides no way
  to differentiate contents.
- **Effort.** A guard change in `bundle.gleam`, a codec convention, and the two suite fixtures that pin
  a bundle shape.

**B2: CARv2.** A fixed-length header with a characteristics bitfield and an index, whose data payload
must still be a valid CARv1.
- **Consequence.** Self-contained *and* seekable - the index solves B1's discovery problem properly.
- **Cost.** `car.gleam` implements CARv1 only. This is a format implementation, not a field, and every
  consumer must tolerate it. This is the option the plan has never priced.

### C. The `Outbox` IR node

Put the declaration in the term.

- **Consequence.** Programs become self-describing with no CLI special case; the surface is content, so
  it is visible from the CID alone.
- **Cost.** A root marker in an expression-only language is a statement. A node with no reduction rule
  gives the Lean mirror a constructor with no theorem. The CID of every program that declares a surface
  changes - ADR-001 and ADR-002 both put the term at the centre of what is addressable.
- **Effort.** A new IR node, its dag_json encoder and decoder, `ir_suite.json` fixtures, `spec/README.md`,
  and a Lean mirror definition. This is the most expensive option, and its costs are not undoable.

### D. Keep it in the CLI

Flags and certificates, decided per run. Today.

- **Consequence.** Nothing to build.
- **Cost.** A program cannot describe itself; every consumer re-declares the surface; the manifest
  cannot carry a tier because there is no manifest. Milestone 11 (a guard must earn its cost, with a
  measured gain attached) has nowhere to put the gain.

## 3. Recommendation

**A. Hold B1 open as the concrete next step. Close C.**

The hub is already where a claim about a module is made and enforced: it runs the gate and refuses
unsound uploads with 422. A record beside the CID is the smallest container that can hold a tier, a
precondition and a measured gain, and it does not require changing a wire format the repository only
half-implements.

**Why B1 and not B2.** If the owner wants the manifest to travel with the content, CARv1 already
allows it: add a second root. The work is a hub rule and a naming convention, not a new format. Do not
adopt CARv2 for this - adopt it only if indexed seeking becomes a requirement in its own right.

**Why close C rather than leave it open.** The mirror cost and the CID cost are not things a later
decision can undo: once a node exists in `Expression`, every program that declares a surface has a new
address, and the Lean mirror owes a definition for a constructor that has no evaluation rule. Writing
that down as "closed" saves someone from re-litigating it.

**What A must state to be worth having.** Not just "this is the manifest" but the tier, in ADR-004's
own vocabulary (`proved` / `checked` / `attested`), the rules it was checked against (the contract CID),
and who asserted it - which is item 5's question, and the reason the two decisions should be answered
together.

## 4. What the owner still has to answer

- Is the hub record keyed by CID, or by package and version? ADR-004's two key kinds apply here too.
- Must the declared surface be readable by a client that does not reach the hub? If yes, B1 is the
  answer and the hub's single-root rule is the first thing to change.
- Do we care about CAR conformance, or is the hub the only transport?
