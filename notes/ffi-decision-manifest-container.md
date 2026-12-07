---
name: ffi-decision-manifest-container
description: Decision brief for backlog item 8 - which container holds the performance manifest and the declared effect surface: the IR term, the CAR envelope, or a record beside it. Options, consequences, a recommendation. No decision is made here.
date: 2026-12-07
---

# Brief for the owner: envelope, hub record, or IR node?

Backlog item 8. The precedence half of this question is already answered:
`docs/world/decisions/ADR-005-grant-precedence.md` decided the host grant is the outer bound and a
declaration may only narrow inside it. What is still open is **where the declaration and the manifest
are stored**. `docs/world/proposed/ir-outbox.md` and
`docs/world/proposed/surface-envelope.md` each argue a side; neither has been closed.

## The question in one sentence

Does a fact about a program - "this body is faster for this backend", "this program needs these
effects" - live in the term, in the envelope that carries the term, or in a record beside it?

## What is already true (checked on HEAD 588591a)

- The CID is the hash of the term block only: `cid.from_tree` hashes `dag_json.to_block(source)`
  (`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`). Nothing else about a document is hashed.
- The repository models the envelope as `Car(header: Header, blocks: List(#(v1.Cid, BitArray)))` with
  `Header(version: Int, roots: List(v1.Cid))` (`packages/gleam_ir/src/eyg/ir/car.gleam:15-21`).
- **The header has no free field.** CARv1 defines exactly `version` and `roots`
  ([CARv1 spec](https://ipld.io/specs/transport/car/carv1/)); CARv2 adds a fixed-length header with a
  characteristics bitfield and an index, and its data payload must still be a *valid CARv1* with
  `version` strictly 1
  ([CARv2 spec](https://ipld.io/specs/transport/car/carv2/)). So "put it in the header" is not free:
  it is either a deviation from the format the repository claims to speak, or a move to a format the
  hub does not implement.
- There is no `Outbox`, `Rewrite`, `Manifest` or `Foreign` constructor in
  `packages/gleam_ir/src/eyg/ir/tree.gleam` (`Builtin(identifier: String)` at line 42 is the only
  builtin-shaped node).
- ADR-004 decision 2 says the manifest lives in the CAR envelope; the same page's "Deliberately still
  open" section admits the hub-metadata alternative is unanswered. In practice, today the manifest
  is not a data structure at all: the only host bodies are string literals in
  `packages/gleam_compiler/src/eyg/compiler/js.gleam`.
- The declarations that do exist are command-line facts: `--ffi <module.mjs>` and
  `--certificate <file>` (`cli.ffi-declaration`). A published module cannot carry them.

## Option A - a record beside the CID, at the hub

A row or event keyed by CID, holding the manifest, the declared surface and the tier.

- **Consequence.** Standards-clean, and it is where the attestation from item 5 would also live, so
  one mechanism answers two questions. A consumer that already talks to the hub gets it for free.
- **Cost.** A consumer that fetches a CAR from anywhere else cannot see it. It also means the
  manifest is fetched from a second place, which is exactly the objection ADR-004 raised against hub
  metadata ("a consumer that fetches a CAR must be able to read the manifest from the CAR").

## Option B - the envelope, honestly

Either CARv2's header/index, or a separate unhashed block in the archive that a reader can skip.

- **Consequence.** Self-contained: the manifest travels with the content, and the address is
  unaffected because the header is not hashed.
- **Cost.** The repository's own `car.gleam` implements CARv1 only. Adopting B means implementing a
  format change before anything else, and every consumer must tolerate an unknown field or a new
  pragma. This is the option whose cost the plan has not priced.

## Option C - the `Outbox` IR node

Put the declaration in the term.

- **Consequence.** Programs become self-describing with no CLI special case, and the surface becomes
  content - so a consumer can see it from the CID alone.
- **Cost.** Three things `ir-outbox` already names: a root marker in an expression-only language is a
  statement, not an expression; a node with no reduction rule gives the Lean mirror a constructor that
  means nothing; and the CID of every program that declares a surface changes. ADR-001 and ADR-002
  both put the term at the centre of what is addressable, so this is the expensive option.

## Option D - keep it in the CLI

The status quo: flags and certificates, decided per run.

- **Consequence.** Nothing to build. A program cannot describe itself; every consumer re-declares the
  surface, and the manifest cannot carry a tier because there is no manifest.
- **Cost.** Milestone 11 (a fast body must earn its guard, with a measured gain attached) has nowhere
  to put the gain.

## Recommendation

**A, with B held open and C closed.**

The reasoning: the hub is already the place where a claim about a module is made and enforced - it
runs the gate and refuses unsound code. A record beside the CID is the smallest container that can
hold a tier, a precondition and a gain number, and it does not require changing a wire format the
repository only half-implements. C should be closed rather than left open: the mirror cost and the
CID cost are not things a later decision can undo.

If the owner wants the manifest to travel with the content, then B is the only honest version, and
the first step is implementing CARv2 in `car.gleam` - not inventing a header field.

Either way the two questions `ir-outbox` says must be answered before a node exists are answered by
this recommendation: precedence is settled (ADR-005), and there is no evaluation rule for a node that
is not an expression.

## What the owner still has to answer

- Is the hub record keyed by CID or by package and version? (ADR-004's two key kinds apply here too.)
- Does the declared surface have to be readable by a client that does not reach the hub?
- Do we care about CAR conformance, or is the hub the only transport?
