---
id: ir-outbox
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-04
verify: "grep -q 'pub type Expression(m)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'Perform(label: String)' packages/gleam_ir/src/eyg/ir/tree.gleam && grep -q 'pub type Rule {' packages/overlay/src/overlay/policy.gleam && grep -q 'pub type Policy(a, meta)' packages/overlay/src/overlay/policy.gleam && grep -q 'pub fn match_rules(' packages/overlay/src/overlay/policy.gleam && grep -q 'rule_mapping: List(#(String, policy.Rule))' packages/gleam_cli/src/eyg/cli/overlay.gleam && grep -q 'label_decoder(ir.Perform, meta)' packages/gleam_ir/src/eyg/ir/dag_json.gleam && grep -q 'ir.Perform(x) -> node' packages/gleam_ir/src/eyg/ir/dag_json.gleam && ! grep -q 'Outbox' packages/gleam_ir/src/eyg/ir/tree.gleam"
confidence: high
sources: [packages/gleam_ir/src/eyg/ir/tree.gleam, packages/gleam_ir/src/eyg/ir/dag_json.gleam, packages/overlay/src/overlay/policy.gleam, packages/gleam_cli/src/eyg/cli/overlay.gleam, spec/ir_suite.json, spec/evaluation/effects_suite.json, docs/world/proposed/repository-architecture.md]
supersedes: null
superseded_by: null
---

# IR-level Outbox: a policy node on the IR, so the effect surface is declared by the program

**Claim:** the language already carries the full effect-policy machinery — `policy.Rule`
(`PolicyField(String)` | `Unchecked`), `policy.Policy` (a dict of effect label → gated interface),
`policy.match_rules`, `policy.decode_policy` and `policy.decide` — but the `rule_mapping` that
drives it is **passed into the CLI's `setup`**, not carried on the program. A program cannot
declare, in its own IR, *which effects it may perform and under which policy field*. This
proposal adds one IR node, `Outbox`, that carries the `rule_mapping` (and the policy fields it
gates on) **on the IR itself**, so a program's effect surface is part of the program's content,
not a property of the runner. It reuses the existing `policy` module wholesale; it adds one
node kind, one `dag_json` row, and one evaluation rule, and it is testable through
`spec/ir_suite.json` and `spec/evaluation/effects_suite.json` with no change to the CLI's
effect loop.

## Why

The current seam is in the CLI, not the program. `overlay.setup` takes
`rule_mapping: List(#(String, policy.Rule))` (`packages/gleam_cli/src/eyg/cli/overlay.gleam:106`)
and `policy.match_rules(harness, rule_mapping)` filters the harness down to the effects the
policy mentions — "Any interface in the harness not mentioned by a rule is filtered out and will
not appear in type inference it can never be called"
(`packages/overlay/src/overlay/policy.gleam:38-46`). The *decision* of each effect already goes
through `policy.decide`, which answers `Pass(value)` / `Mock(value)` and maps them to
`Perform` / `Resume` (`packages/overlay/src/overlay/policy.gleam:118-160`). So the policy is
real, it is pure, and it is the single seam every effect passes through.

What is missing is *where the rules come from*. They are a CLI argument, which means:

1. **The effect surface is a property of the runner, not the program.** Two runs of the same IR
   under two different `rule_mapping`s expose two different effect surfaces. The IR does not say
   "I may perform `ReadFile` under the field `read` and `WriteFile` under the field `write`".
2. **Extending the surface means touching the CLI.** To let a program gate a new effect on a new
   policy field, the runner must learn the new label and the new field. The program cannot
   introduce the pairing itself.
3. **A published module cannot carry its own policy.** A `Reference(Content(cid))` is the
   program; the `rule_mapping` is not part of it, so a consumer re-declares the surface they
   intend to run it under. The program and its allowed effects are split across two places.

An `Outbox` node closes all three by making the `rule_mapping` a value *in* the IR:

```
Outbox(rules: List(#(String, Rule)), policy: <the policy value>)
```

The node is the program's declaration of its own effect surface. The harness reads it from the
program at setup time instead of taking it as a CLI argument; `policy.decode_policy` already
reads the policy value's fields, so the node carries both the rules and the value they gate on.

## What changes, concretely

Three additions, each in a file that already carries the mechanism:

### 1. One node kind in the IR union

`packages/gleam_ir/src/eyg/ir/tree.gleam` — add to `pub type Expression(m)` (the union that
currently holds `Variable`, `Lambda`, `Apply`, `Let`, …, `Perform(label: String)`,
`Handle(label: String)`, `Builtin`, `Reference`):

```
Outbox(rules: List(#(String, Rule)), policy: state.Value(m))
```

where `Rule` is `overlay.policy.Rule` (`PolicyField(String)` | `Unchecked`). The node is a
marker the evaluator reads once, at the root of the program; it is not an expression that
evaluates to a value. (The exact field names are a detail left to the decision; the shape is
"rules + policy value".)

### 2. One `dag_json` row

`packages/gleam_ir/src/eyg/ir/dag_json.gleam` — the decoder switch (line 63+) gains a case for
the new kind tag (e.g. `"o"`) that decodes the rules list and the policy value, and the encoder
(line 199+, where `ir.Perform(x) -> node("p", [label(x)])` and `ir.Handle(x) -> node("h", [label(x)])` live) gains the
mirror row. The rules list encodes as the existing Cons/Tail structure (`"c"` / `"ta"`,
`packages/gleam_ir/src/eyg/ir/dag_json.gleam:185-186`), so no new list encoding is needed.

### 3. One evaluation rule

The evaluator (the loop in `packages/gleam_cli/src/eyg/cli/overlay.gleam`, `loop` at line 416 and
the `check_and_execute` path) reads the root `Outbox` node and feeds its `rules` to
`policy.match_rules` and its `policy` value to `policy.decode_policy` — the two functions
`packages/overlay/src/overlay/policy.gleam:38` and `:70` already provide. The effect loop itself
is unchanged: `policy.decide` is still the single seam, and it still answers `Pass`/`Mock`.

### Test cases

- `spec/ir_suite.json`: an `outbox` entry — `{name, source, cid}` where `source` is the new
  `{"0":"o", ...}` node with a small rules list and a policy value. This pins the encoding,
  decoding and CID for the node.
- `spec/evaluation/effects_suite.json`: a case where a program with an `Outbox` performs an
  effect the policy `Mock`s — the `effects` array records the effect with its `lift` and a
  `reply` shaped by the mock, proving the node changes the decision path, not just the encoding.

## Verification performed

- `packages/overlay/src/overlay/policy.gleam` read in full: `Rule` (PolicyField/Unchecked),
  `Policy` (dict of label → Interface with Gated/Unrestricted condition), `match_rules` (filters
  the harness; unmapped interfaces are dropped and "can never be called"), `decode_policy` (reads
  the policy value's fields), `decide` (the seam; Pass→Perform, Mock→Resume), `Decision`
  (Pass/Mock). The proposal reuses all of it; nothing here is invented.
- `packages/gleam_cli/src/eyg/cli/overlay.gleam`: `setup` takes `rule_mapping`
  (`:106`), `match_rules` is applied at `:119`, the policy is threaded through the eval loop at
  `:416`, and the `ReadFile` gate is decided by `policy.Perform`/`Resume`/`Failed`/`Unavailable`
  at `:478`. This is the seam the `Outbox` moves onto the IR.
- `packages/gleam_ir/src/eyg/ir/tree.gleam`: the `Expression(m)` union (23 kinds) including
  `Perform`/`Handle` — the place the `Outbox` constructor lands.
- `packages/gleam_ir/src/eyg/ir/dag_json.gleam`: the kind-tag table — `"p"`→Perform,
  `"h"`→Handle on decode (line 111-112), `ir.Perform`/`ir.Handle`→node on encode (line 199-200),
  Cons/Tail encoding (line 185-186) — the rows an `Outbox` joins.
- `spec/ir_suite.json` and `spec/evaluation/effects_suite.json`: the test shapes
  (`{name, source, cid}` and `{name, source, effects:[{label, lift, reply}], value}`) the new
  cases take.

## Decision

Add the `Outbox` node as a **proposed** IR extension, in three parts (node kind, `dag_json` row,
evaluation rule), reusing the existing `policy` module. It is additive: a program with no
`Outbox` node behaves exactly as today (the CLI's `rule_mapping` argument remains the fallback),
so existing programs and the existing `effects_suite.json` cases are untouched.

## What is deliberately left out, and why

- **No new policy *mechanism*.** The `policy` module already provides `Rule`, `Policy`,
  `match_rules`, `decode_policy` and `decide`. The `Outbox` *reuses* them; it does not add a
  second gating path. A second mechanism would fork the single seam `policy.decide` already is.
- **No syntax.** The spec is explicit that "EYG does not have an official syntax, instead the IR
  is the front end" (`spec/README.md`). The `Outbox` is an IR node; a surface syntax for it is a
  separate, later concern and is not part of this change.
- **No change to the CLI's effect loop.** `policy.decide` stays the seam. The change is where the
  `rule_mapping` comes from (IR, not CLI argument), not how a decision is made.
- **No transitivity of `handle` across module boundaries.** That is a separate boundary (the
  codemode guard's boundary fact 7 refuses a program whose parse names a `handle` clause); the
  `Outbox` does not reopen it.

## Cost

- One node kind, one `dag_json` row (decoder + encoder), one evaluation rule, two test cases.
  All in files that already carry the mechanism. The `policy` module is unchanged.
- The CID of a program with an `Outbox` node changes (the node is part of the content), which is
  correct: the program's effect surface is now part of its content, and `spec/ir_suite.json`
  pins the new CID.
- Back-compat: a program with no `Outbox` node is unchanged; the CLI's `rule_mapping` argument
  remains the fallback, so nothing existing breaks.

## Alternatives rejected

1. **Keep the `rule_mapping` as a CLI argument only.** Rejected: it leaves the effect surface a
   property of the runner, not the program, and every new effect/field pairing requires a CLI
   change. This is the status quo the proposal exists to close.
2. **Encode the rules in a `Reference` or a sidecar file.** Rejected: the rules would again live
   outside the program's content, so a published module still could not carry its own surface.
   The whole point is that the surface is *in* the IR.
3. **A new, separate policy mechanism for the IR.** Rejected: it forks `policy.decide`, the
   single seam. The existing module already does exactly what is needed; the `Outbox` carries its
   data, it does not replace its logic.

## Consequences

- A program's effect surface becomes content: visible in the IR, part of the CID, and
  self-declared by the program rather than imposed by the runner.
- The codemode package (a consumer of this CLI) can then gate its effects on a per-domain policy
  *the program names*, which is the Phase-2 capability its research identified as missing.
- `spec/ir_suite.json` and `spec/evaluation/effects_suite.json` gain the cases that pin the
  encoding and the decision path, so a second runtime or compiler must honor the `Outbox` to
  stay valid.

## Examples: the gap, in expressions

The shortest illustration of what the current IR cannot say. Today, a program's effects are
decided by the *one* `rule_mapping` the CLI's `setup` received as an argument. The program
itself cannot declare which effects it may perform or under which policy field.

**Today — the surface is a property of the runner, not the program:**

```
// The program just names the effect. Which policy field decides it? The one the CLI
// was told about, via rule_mapping. The IR does not say.
perform ReadFile({path: "/some/path", offset: 0, limit: 100})
perform WriteFile({path: "/other/path", contents: bytes})
```

Run that same IR under `rule_mapping = [#("ReadFile", PolicyField("read"))]` and `WriteFile`
is filtered out of the harness — it "can never be called" (`policy.match_rules`,
`packages/overlay/src/overlay/policy.gleam:38-46`). Run it under a `rule_mapping` that also
mentions `WriteFile` and it is callable. **The IR is identical; the surface differs by the
runner's argument.** That is the gap.

**With the `Outbox` node — the surface is content:**

```
// The program declares its own effect surface in its own IR.
// The Outbox node carries the rules (label -> field) and the policy value they gate on.
Outbox(
  rules: [#{"ReadFile", PolicyField("read")}, #{"WriteFile", PolicyField("write")}],
  policy: <the policy value, e.g. decoded from a record with .read and .write fields>
)
perform ReadFile({path: "/some/path", offset: 0, limit: 100})   // gated on field "read"
perform WriteFile({path: "/other/path", contents: bytes})       // gated on field "write"
```

The same IR now *says* "I may perform `ReadFile` under the field `read` and `WriteFile` under
the field `write`", and a second runtime reading the IR sees the same surface without the CLI
having to be told it. The `Outbox` node is read once, at the root, by the evaluator, which feeds
its `rules` to `policy.match_rules` and its `policy` value to `policy.decode_policy` — the two
functions that already exist (`packages/overlay/src/overlay/policy.gleam:38` and `:70`).

**The per-domain case the codemode Phase 2 needs:** a program that reads under one field and
writes under another, in the same body, each gated by the field the `Outbox` declared —

```
Outbox(
  rules: [#{"ReadFile", PolicyField("read")}, #{"WriteFile", PolicyField("write")},
          #{"Search", PolicyField("search")}],
  policy: <policy value>
)
let readme = perform ReadFile({path: "/proj/README.md", offset: 0, limit: 2000})  // "read"
let written = perform WriteFile({path: "/tmp/out.txt", contents: bytes})          // "write"
let found = perform Search({path: "/proj", pattern: "**/*.eyg", limit: 20})       // "search"
```

No CLI change is needed to add the `Search` pairing: the program introduces the label→field
pairing itself, in its own IR. That is the Phase-2 capability — extending the surface without
touching the CLI's `rule_mapping` argument.

## Questions answered

**How is this different from defining new effects?**
It is not. The `Outbox` does not define a new effect; it declares which *existing* effects a
program may perform and under which policy field. The effect set (`ReadFile`, `WriteFile`,
`Search`, …) is the harness's; the `Outbox` gates a subset of it onto named fields. Defining a
new effect is a separate, harness-level change (a new interface in the harness, a new `dag_json`
row, a new handler). The `Outbox` is about *declaring the surface of existing effects*, not
*adding effects*.

**How does one define a new effect now, without the `Outbox`?**
By changing the harness: add the effect's interface to the harness the CLI builds, add its
decoder/encoder row to `dag_json`, and add its handler to the effect loop. Then the CLI's
`rule_mapping` argument must mention the new label or the effect is filtered out. All of that is
a runner-side change; the program cannot introduce a new effect in its own IR today. The `Outbox`
changes only the *declaration* step (which existing effects, under which fields) — it does not
change the *definition* step (adding a genuinely new effect is still a harness change).

**Why "Outbox"?**
Because the node is the program's outgoing declaration of what it is allowed to do — a box of
rules the program ships with itself, the way an outbox holds outgoing mail. It is not a value a
computation produces; it is a marker the evaluator reads once, at the root, to learn the
program's effect surface. The name signals "this is the program's statement of its own
capabilities, carried on the IR", in contrast to `Perform` (an effect being performed) and
`Handle` (a handler being installed).

**Does this let a codemode user bypass restrictions on other effects by shadowing existing
effects and their policies?**
No. The `Outbox` cannot shadow or override an existing effect's policy. It *declares* which
existing effects are gated on which fields; the *decision* of each gated effect still goes
through `policy.decide`, the single seam, with the policy value the `Outbox` carries. A program
cannot use an `Outbox` to make a `ReadFile` that the session's policy would refuse into a
`ReadFile` that is allowed — the `Outbox` names the field, the policy value on that field makes
the decision, and `policy.decide` is still the seam. What the `Outbox` *can* do is let a program
declare a surface the runner would not have exposed by default (e.g. gate `Search` on a field
the CLI's `rule_mapping` did not mention), but only within the effects the harness already
defines and the policy value it carries. It is a *declaration* of the surface, not a *bypass* of
the decision.

**If the `Outbox` declares new effects, where is the handler defined?**
It does not declare new effects, so there is no new handler. The handlers for the effects it
gates are the harness's existing handlers, unchanged. The `Outbox` is read by the evaluator to
learn the surface; it is not a handler and it does not install one. (The codemode guard's
boundary fact 7 — a program whose parse names a `handle` clause is refused — is a separate
boundary the `Outbox` does not reopen.)

**In the examples, how is the policy different from a handler?**
The *handler* is what performs the effect once it is allowed: the harness's code for
`ReadFile` actually reads the file. The *policy* is what decides whether the effect is allowed
at all: `policy.decide` answers `Pass(value)` (the handler runs with what you hand back) or
`Mock(reason)` (the policy answers the program itself, in the shape the effect's reply type
allows). The `Outbox` carries the *policy* (the value `policy.decide` consults) and the *rules*
(which effects are gated on which fields); it does not carry a handler. In the example above,
the `Outbox`'s `policy` value is what `policy.decide` reads to answer each `perform`; the
`ReadFile` handler that actually reads the file is the harness's, and it runs only if
`policy.decide` answers `Pass`. The policy is the gate; the handler is the action behind the
gate.
