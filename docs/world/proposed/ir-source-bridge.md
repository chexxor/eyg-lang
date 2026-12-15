---
id: ir-source-bridge
type: adr
owner: delegate
status: current
verified_at: 2026-12-15
verify: "grep -q 'Node(m) = #(Expression(m), m)' guides/ir.md && grep -q 'pub fn to_block' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'Location(origin: Origin, source: Source)' packages/touch_grass/src/touch_grass/source.gleam && grep -q 'let bytes = djson.to_block(source)' packages/gleam_ir/src/eyg/ir/cid.gleam && ! grep -q 'span' spec/ir_suite.json && grep -qi 'milestone 13' notes/ffi-plan.md && grep -qi 'milestone 13' notes/ffi-backlog.md && grep -qi 'ir-source-bridge' notes/ffi-plan.md"
confidence: medium
sources: [guides/ir.md, packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/touch_grass/src/touch_grass/source.gleam, packages/gleam_interpreter/src/eyg/interpreter/state.gleam, docs/world/invariants.md, docs/world/proposed/origin-resolution.md, notes/judging-a-language-change.md, notes/ffi-plan.md]
supersedes: null
superseded_by: null
---

# ir-source-bridge

**Proposal:** give a published IR document a way back to the source it came from, so a debugger,
an editor and a tool that compares two modules built from the same origin have something to read.
Nothing here is built. This page records the options, their cost, and a recommendation for the
owner to accept or reject.

## Why

A published EYG module is an address and nothing else. When something goes wrong, or when two modules
are meant to be the same program built twice, there is no way to get from the address back to the text
that produced it. A debugger cannot say which line a node came from; an editor cannot highlight the
node the cursor is on; a tool that compares two releases of one program has to compare opaque
hashes. That is the gap this page is about, and it is a tooling gap, not a semantic one: the positions
exist at parse time and are discarded before the document is written.

### What already exists

Positions are known - briefly. `guides/ir.md` states the node shape `Node(m) = #(Expression(m), m)`;
the parser stamps every node with `Location(origin: Origin, source: Source)`
(`packages/touch_grass/src/touch_grass/source.gleam:38-40`, the stamping at `:130`), and the reference machine
carries that meta through the whole CEK stack (`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:78-129`).
That is why `eyg check` can print the offending line with carets.

The positions are then thrown away. `cid.from_tree` hashes `djson.to_block(source)`
(`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`), and `to_block` encodes the expression only - its
parameter is `ir.Node(meta)` and the meta is never read
(`packages/gleam_ir/src/eyg/ir/dag_json.gleam:222-224`). Check it: every fixture in
`spec/ir_suite.json` contains the word `span` exactly zero times, and reading a published document
stamps one uniform meta on every node (`dag_json.decoder(meta)`).

So the two things milestone 13 is for - a debugger, and two modules that share an origin - are
blocked at the same line: **the address is the term, and the term carries no provenance.** That is
`invariant.manifest-outside-the-term` applied to debugging rather than to optimisation.

## The addressing problem every option has to solve

Nodes have no ids. A source map is a function from *something* to a span, and nothing in the
document names a node. Two ways to name one, both cheap:

- **traversal index** - the position of the node in a fixed walk of the tree. Simple, but the index
  is only stable while the walk is, and `ir/tree.gleam`'s walk is the same machinery roadmap item 12
  is about (term depth), so a rewrite of it renumbers everything;
- **subtree CID** - hash the node's own subterm (`cid.from_block` already does this). Stable,
  self-describing, computable without storing anything; costs a hash per node.

Recommendation for the naming: subtree CID. It costs computation, not document bytes, and it needs
no new field anywhere.

## The four options

### A. Positions in the node meta, inside the document

Put the span into the bytes that get hashed.

- **Cost:** one encoder change.
- **Consequence:** every published CID changes, and any future edit to the source text changes an
  address. A comment in the source would be part of the identity of the module. Test 1 in
  `notes/judging-a-language-change.md` fails outright, and every pin, release and cached block in
  the ledger is invalidated.
- **What a debugger gets:** positions travel with the term; no sidecar to fetch, nothing missing.
- **Verdict:** rejected on cost. The address is the thing EYG promises to be stable.

### B. A wrapper: the term CID plus a provenance record beside it

`{term: <cid>, provenance: <cid of a source-map document>}`, hashed separately.

- **Cost:** a container format, and a place to put it. CARv1 as implemented here has a header of
  exactly `version` and `roots` (`notes/ffi-presentation-manifest-container.md`), and the hub
  rejects a bundle with more than one root - so the record must be a separate object the consumer
  fetches, not an extra root.
- **Consequence:** the CID stays the address. The provenance is optional, so a run must degrade to
  "no positions" when it is absent. It is also outside the Lean mirror, like the performance
  manifest.
- **What a debugger gets:** a resolved map that can be verified (the map is itself content
  addressed) and cached locally.
- **Verdict:** the workable shape; it is the same decision already made for the manifest, so it
  should not be designed twice.

### C. A sidecar source map keyed by the CID, held by the hub

`GET /modules/<cid>/sourcemap` returning spans, or a ledger event of type `sourcemap`.

- **Cost:** hub endpoints that do not exist yet (see `origin-resolution`: `modules(cid, source,
  inserted_at)` and no origin column), plus the reverse-lookup route that page proposes.
- **Consequence:** provenance can be added after publication, by whoever has the source. It is a
  claim by the releaser, like a locator, and must be labelled as one - SLSA draws the same line
  between an immutable artifact and a mutable locator.
- **What a debugger gets:** shared origin in particular. Two modules whose source maps point at the
  same source document can be diffed at the node level, which is the "shared origins" requirement.
- **Verdict:** right for provenance that is not needed to run; wrong as the only mechanism, because
  a run has to work offline.

### D. Compute the mapping, store nothing

Positions are regenerated by re-parsing the source that produced the CID and walking both trees in
lockstep, addressing nodes by subtree CID.

- **Cost:** a tool, no format change, no storage.
- **Consequence:** only possible when the source is available and the source is still the source -
  it cannot prove anything about a module whose text was never published.
- **What a debugger gets:** enough for the local case: `eyg run file.eyg` with a breakpoint, where
  the CLI already has the text.
- **Verdict:** the cheapest first step, and the one that proves the node-addressing scheme before
  anyone pays for storage.

## Recommendation

D first, then B, then C. D costs a tool and validates subtree-CID node naming; B gives the mapping
a home that does not touch the address; C makes origins queryable across modules, and it is the
option that delivers the shared-origin use case. A is the only option that changes an existing CID,
and it is the only one that fails the first test every proposal here must pass.

## Verification performed

Run 2026-12-07 from the repository root, branch `modula`, HEAD `864e68d`. No code was changed, no
module was published, no CID was computed or compared against a live one.

```sh
grep -c 'Node(m) = #(Expression(m), m)' guides/ir.md                  # 1, exit 0
grep -n 'pub fn to_block' packages/gleam_ir/src/eyg/ir/dag_json.gleam # line 222, exit 0
grep -c span spec/ir_suite.json                                        # 0, exit 1
bun packages/gleam_cli/bin/eyg-dev.mjs check -c 'todo'                # prints `1 | todo` with carets; exit 1
```

The encoder really does ignore the meta: `to_block(data: ir.Node(meta))` calls `to_data_model(data)`
(`packages/gleam_ir/src/eyg/ir/dag_json.gleam:222-224`), and the first line of `to_data_model`
destructures the node as `let #(exp, _meta) = tree` (`:169-170`). Nothing here was built; options A-D
are proposals, and only the greps above are facts about HEAD.

## Open questions for the owner

1. Does the debugger need the source *text* or only spans? Text in the record means content the
   consumer can render offline; spans only means the consumer must already have the file.
2. Where does the map live: the hub (C), the envelope (B), or the CLI's local store (D)?
3. Is a source map a claim about a module, and does it belong in the attestation ledger being
   decided in `release-attestation`? If so, milestone 13 inherits that decision rather than making
   a new one.
