---
id: ir-outbox
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-15
verify: "grep -q 'pub type Expression(m)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'Perform(label: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'pub type Rule {' packages/touch_grass/src/touch_grass/policy.gleam && grep -q 'pub type Policy(a, meta)' packages/touch_grass/src/touch_grass/policy.gleam && grep -q 'pub fn match_rules(' packages/touch_grass/src/touch_grass/policy.gleam && grep -q 'rule_mapping: List(#(String, policy.Rule))' packages/gleam_cli/src/eyg/cli/overlay.gleam && grep -q 'label_decoder(ir.Perform, meta)' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'ir.Perform(x) -> node' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'Gated(state.Value(meta))' packages/touch_grass/src/touch_grass/policy.gleam && grep -q 'Car(header: Header, blocks:' packages/gleam_ir/src/eyg/ir/car.gleam && grep -q 'The alternative the first draft rejected for the wrong reason' docs/world/proposed/ir-outbox.md && ! grep -q 'Outbox' packages/gleam_ir/src/eyg/ir/tree.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/gleam_ir/src/eyg/ir/car.gleam, packages/gleam_ir/src/eyg/ir/cid.gleam, packages/touch_grass/src/touch_grass/policy.gleam, packages/gleam_cli/src/eyg/cli/overlay.gleam, packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam, spec/ir_suite.json, spec/evaluation/effects_suite.json, spec/README.md, guides/syntax.md, formal/lean/Theorems.lean, docs/world/proposed/repository-architecture.md, docs/world/proposed/ir-version-attribute.md, docs/world/proposed/attestation-record.md, notes/ffi-research.md, notes/judging-a-language-change.md]
supersedes: null
superseded_by: null
---

# IR-level Outbox: a policy node on the IR, so the effect surface is declared by the program

**Claim:** the language already carries the effect-policy machinery - `policy.Rule`,
`policy.Policy`, `policy.match_rules`, `policy.decide` - but the `rule_mapping` that drives it is
**passed into the CLI's `setup`**, not carried on the program. A program cannot declare, in its
own IR, which effects it may perform and under which policy field. The proposal adds one IR node,
`Outbox`, carrying the mapping on the IR itself.

**This page now carries a counter-argument the first draft did not answer.** The "Decision"
section is conditional on it; the mechanism below still describes the node honestly.

## Why

`overlay.setup` takes `rule_mapping: List(#(String, policy.Rule))`
(`packages/gleam_cli/src/eyg/cli/overlay.gleam:106`) and `policy.match_rules` filters the harness
to the effects the mapping mentions: "Any interface in the harness not mentioned by a rule is
filtered out and will not appear in type inference it can never be called"
(`packages/touch_grass/src/touch_grass/policy.gleam:37-48`). Every decision already goes through
`policy.decide`, answering `Pass(value)` / `Mock(value)`
(`policy.gleam:110-143`). The policy is real, pure, and a single seam.

What is missing is where the rules come from. They are a CLI argument, which means:

1. **The surface is a property of the runner.** Two `rule_mapping`s, two surfaces.
2. **Extending the surface means touching the CLI.** The runner must be taught each new pairing.
3. **A published module cannot carry its own surface.** A `Reference(Content(cid))` is the
   program; the mapping is not part of it, so every consumer re-declares it.

## What the node would be

- **One node kind.** `packages/gleam_ir/src/eyg/ir/tree.gleam`: add to `Expression(m)` the
  constructor `Outbox(rules: List(#(String, Rule)), policy: state.Value(m))`. It is read once, at
  the root, and does not evaluate.
- **One `dag_json` row.** `packages/gleam_ir/src/eyg/ir/dag_json.gleam`: a decoder case for a new
  kind tag and the mirror encoder row; the rules list reuses the existing Cons/Tail encoding
  (`dag_json.gleam:185-186`).
- **One evaluation rule.** The overlay loop (`overlay.gleam:416`) reads the root node and feeds
  `rules` to `policy.match_rules` and `policy` to `policy.decode_policy`. `policy.decide` stays
  the seam.
- **No new mechanism, no syntax.** `policy.decide` stays the single seam; the IR stays the front
  end (`spec/README.md:6-9`); the node does not reopen the cross-module `handle` question. (The
  first draft cited a "codemode guard boundary fact 7" for that; it has no source in this
  repository, so pin it before relying on it.)
- **Two test cases.** `spec/ir_suite.json` pins the encoding and the CID of an `Outbox` document;
  `spec/evaluation/effects_suite.json` pins a decision path in which an `Outbox`-declared effect
  is `Mock`ed.

## The objection: a grant belongs to the host, not the program

EYG currently keeps two things apart, and the proposal merges them.

- A **request** is what a program needs. It is the effect row, and it is checked statically: a
  program performing a label the platform lacks fails in `check`
  (`packages/gleam_analysis/src/eyg/analysis/type_/binding/unify.gleam:203`).
- A **grant** is what the host allows. It is the `rule_mapping` plus the policy value, and it
  belongs to whoever runs the program.

`Outbox` puts the grant inside the term. Three problems follow.

**1. The policy value is the run's data, not the author's.** The gate is
`Gated(state.Value(meta))` (`packages/touch_grass/src/touch_grass/policy.gleam:23`): it reads a field of a
policy object supplied at run time. A module author cannot know the consumer's account fields, so
the node would carry someone else's entitlements.

**2. It lets the program narrow the platform.** `match_rules` drops every harness interface not
named by a rule. A program that ships its own rules therefore decides which effects the runner
exposes. The direction of control is inverted: the program should request, the host should grant.

**3. There is no rule for conflict.** The page's own example concedes that an `Outbox` can
"declare a surface the runner would not have exposed by default". When the program's declared
surface and the session's entitlements disagree, nothing here says which wins. A
security-relevant mechanism without a stated precedence is not a design, it is an ambiguity.

The earlier answer to the bypass question is correct as far as it goes - the node cannot override
`policy.decide` - but bypass is not the risk. Narrowing is, and it was not addressed.

## The alternative the first draft rejected for the wrong reason

"Alternatives rejected" lists a sidecar file. That is not the only non-IR option, and the envelope
is not a sidecar.

A CID is the hash of the **term**: `cid.from_tree` hashes `dag_json.to_block(source)`
(`packages/gleam_ir/src/eyg/ir/cid.gleam:8-22`). The CAR envelope is separate and is **not
hashed**: `Car(header: Header, blocks: List(#(Cid, BitArray)))` with
`Header(version: Int, roots: List(Cid))` (`packages/gleam_ir/src/eyg/ir/car.gleam:15-22`).

So "this program expects these effects gated on these fields" can live in the envelope, beside the
CID rather than inside it, with zero impact on the address - exactly the move
[ir-version-attribute](ir-version-attribute.md) makes for the format version. It keeps what the
`Outbox` wants (self-describing programs, reproducible surfaces, no CLI special case) and keeps the
host able to override, because the declaration is not part of the content the address identifies.

It also obeys the rule the repository already states in
[repository-architecture](repository-architecture.md): an address may only point at immutable
content; anything mutable is a locator, not an address.

## Two structural costs the proposal has not priced

**A node that does not evaluate.** `spec/README.md:6-9` makes the IR the public interface, and
`guides/syntax.md:8` gives the language's shape: "everything is an expression, there are no
statements". A root marker read once and never reduced is a statement inside an expression-only
language. Every runtime would have to agree where it may appear and what it means when nested.

**Nothing for the mirror to mirror.** `formal/lean/Theorems.lean:390` mirrors the IR constructors
as `inductive Expr`. A node with no reduction rule has no semantics to mirror, and the proof
corpus gains a constructor that means nothing. This is the failure mode GHC's rewrite rules
demonstrate: a rewrite node whose asserted equivalence nothing establishes
(`notes/ffi-research.md` §11).

**The evidence tier is unstated.** A published CID containing an `Outbox` attests nothing about the
surface a consumer will get, since the runner still holds `rule_mapping`. Whatever the node claims
should be named an attestation, not a guarantee, in the shape [attestation-record](attestation-record.md) proposes.

## Decision (conditional)

Do not add the node yet. Ship the declaration in the envelope first:

1. Record the requested surface and its gating fields in the CAR header or the hub metadata. No
   CID change, no new constructor, the runner stays normative.
2. Add `Outbox` only when two questions are answered in writing: which is normative when the
   program's declared surface and the host's grant disagree, and what the evaluation rule is for a
   node that is not an expression.
3. Either way, reuse the existing `policy` module. A second gating path is not allowed.

## Alternatives rejected

1. **CLI argument only** - the status quo: the surface stays a property of the runner and every
   new pairing needs a CLI change.
2. **A sidecar file next to the CID** - the rules still live outside the program, so a published
   module still cannot describe itself. (The envelope is *not* this option: see above.)
3. **A separate policy mechanism for the IR** - forks `policy.decide`, the single seam.

## Consequences

If the node is built: the surface becomes content and part of the CID, both suites gain cases a
second runtime must honour, and codemode's Phase-2 capability arrives without a CLI change. The
envelope route delivers the same capability with none of the risks above.

## Examples: the gap, in expressions

Today the surface depends on the runner's argument:

```
perform ReadFile({path: "/a", offset: 0, limit: 100})
perform WriteFile({path: "/b", contents: bytes})
```

Under `[#("ReadFile", PolicyField("read"))]` the second line is filtered out and can never be
called; under a mapping that mentions it, it is callable. The IR is identical, the surface is not.

The `Outbox` version says the same thing inside the program:

```
Outbox(rules: [#{"ReadFile", PolicyField("read")},
               #{"WriteFile", PolicyField("write")}],
       policy: <the run's policy value>)
perform ReadFile({path: "/a", offset: 0, limit: 100})
```

That is the mechanism. The objection is that the third line is not the author's to write.

## Questions answered

**Does `Outbox` define new effects?** No. The harness defines effects; the node gates a subset of
them on named fields. Adding a genuinely new effect is still a harness change: a new interface, a
new `dag_json` row, a new handler.

**Is it different from the effect row?** Yes, and that is the problem. The row already states what
a program *needs*, and the checker enforces it statically. The `Outbox` states what a program is
*allowed* to do, which is the host's call.

**Can it bypass a restriction by shadowing?** No - `policy.decide` remains the seam. The risk is
narrowing, not bypass: `match_rules` drops every interface no rule mentions.

**Why "Outbox"?** It is the program's outgoing declaration of its own surface, unlike `Perform`
(an effect performed) or `Handle` (a handler installed).

**Policy versus handler?** The handler performs the effect; the policy decides whether it may. The
node would carry the policy and the rules, never a handler.

## Verification performed

Run 2026-12-05 from the repository root; every command below exits 0:

```sh
grep -n 'Gated(state.Value(meta))' packages/touch_grass/src/touch_grass/policy.gleam
grep -n 'Car(header: Header, blocks:' packages/gleam_ir/src/eyg/ir/car.gleam
grep -n 'rule_mapping: List(#(String, policy.Rule))' packages/gleam_cli/src/eyg/cli/overlay.gleam
```

`! grep -q 'Outbox' packages/gleam_ir/src/eyg/ir/tree.gleam` confirms the node does not exist yet;
`cid.gleam:8-22` shows the CID hashes the term block only; `grep -n 'inductive Expr'
formal/lean/Theorems.lean` returns line 390. The criteria applied in this review are
`notes/judging-a-language-change.md` and `docs/world/decisions/ADR-002-ffi-two-axes.md`.

One axis has already been decided: [ADR-004](../decisions/ADR-004-performance-ffi.md) puts the
performance manifest in the CAR envelope. That argument is not answered here for the effect-policy
case, and it does not settle it.
