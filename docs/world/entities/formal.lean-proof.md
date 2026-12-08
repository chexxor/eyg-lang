---
id: formal.lean-proof
type: entity
owner: delegate
status: current
verified_at: 2026-12-08
verify: 'T=$(grep -c "^theorem " formal/lean/Theorems.lean); C=$(grep -c "Mirrors " formal/lean/Theorems.lean); sh formal/lean/check.sh | tail -1 | grep -qx "OK formal/lean: $T theorems, $T #print axioms lines, $C citation lines, 0 sorry/axiom/variable/native_decide/trust, 0 sorryAx" && [ "$C" -ge 89 ] && grep -q "levels_j/contextual.gleam" formal/lean/Theorems.lean && grep -q "theorem elab_preservation_report" formal/lean/Theorems.lean && grep -q "theorem elab_recheck_fails_with_witness" formal/lean/Theorems.lean'
confidence: high
sources: [formal/lean/Theorems.lean, formal/lean/check.sh, formal/lean/check_audit.sh, formal/lean/census.sh, formal/lean/lean-toolchain, notes/formal-proof-plan.md]
supersedes: null
superseded_by: null
---

# formal.lean-proof

`formal/lean/Theorems.lean` is a Lean 4 mirror of the class-dictionary pass
(`packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam`) with machine-checked
proofs of the theses listed in [notes/formal-proof-plan.md](../../../notes/formal-proof-plan.md).
Measured 2026-12-01 on `modula` with the toolchain pinned in `formal/lean/lean-toolchain`
(Lean 4.36.0, installed under `~/.local`, host glibc 2.44): `lake build` exits 0, the file
holds 123 `theorem`s, each followed by one `#print axioms`, and `formal/lean/check.sh`
exits 0. Measured 2026-12-02 at HEAD `b20798f` plus the uncommitted inference-slice section: 123
theorems, 123 axiom prints, 89 `Mirrors` citation lines. The gate also greps the `Rules notes/metatheory-class-dictionaries.md:NNN
(RuleName)` citations, requires all seven rule names — `WellFormed`, `Pin`, `Index`,
`Specificity`, `Select`, `Fits`, `Elab` — to be named by one, and re-derives each cited line
number against the live note.

That note is normative, not a scratch note: the Lean file states rules by citing lines in it. The
gate fails outright when it is absent — with the note moved aside, `sh formal/lean/check.sh`
printed `FAIL notes/metatheory-class-dictionaries.md is missing` and exited 1 (reproduced
2026-11-26; the note was restored and the gate is green again). Re-flowing a cited rule line fails
it the same way, which is why `notes/metatheory-class-dictionaries.md` carries a "Status of this
note" section and `AGENTS.md` marks it load-bearing.

The audit output that claim pins: 3 of the 123 axiom prints say the theorem does not depend
on any axioms, the other 120 list only Lean's own `propext`, `Classical.choice` and
`Quot.sound`, none names Lean's unproved-goal marker, and 0 lines match the
forbidden-tactic pattern. The marker's name appears in no prose of this page or of the
Lean file, so the check cannot be satisfied by copying the note.

Since 2026-11-26 the gate also calls `formal/lean/census.sh`, which checks the *citations* rather
than the proofs: each `### path (blob <sha>)` header must name a tracked Gleam file whose
current `git hash-object` equals the cited sha (seven files, seven distinct shas, all current at this
revision), and the script prints how much of the repository the mirror does not model. That territory
belongs to the companion claim [formal.mirror-coverage](formal.mirror-coverage.md); this claim stays
the one about the proofs.

Since 2026-12-02 the file mirrors the *report side* of the base inference pass
(`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`, 889 lines as
`census.sh` counts it): the
context record, the analysis record, reason resolution, the report builder, the expected-type check
and the reference loop. `do_infer` and everything it calls - the code that writes the node
annotations - is still not mirrored, so the annotations remain data the theorems are given. Over that
slice, `elab_preservation_report` proves a derivation carries an empty report, and
`elab_recheck_fails_with_witness` proves a non-empty report makes the `(Elab)` rule undecidable and
names an annotated node that carries a reason. Neither says anything about *why* inference produced
the report; obligation 9 in the file's header is the label on that remaining half.

## How it is re-checked

`sh formal/lean/check.sh` asserts every number here rather than listing it: the theorem
count the file's own header states against `grep -c '^theorem '`, that count against
`grep -c '^#print axioms'`, `lake build` and a bare `lean` run exiting 0 with empty stderr,
and each printed axiom set compared by name against those three. It calls
`formal/lean/census.sh` first, and a non-zero exit from that stops the gate; since 2026-12-01 it
also calls `formal/lean/check_audit.sh`, which re-checks the audit trail in `formal/lean/audit/`
(see [formal.audit-register](formal.audit-register.md)). A disagreement
exits non-zero and names the line that disagreed. Adding or removing a theorem changes these
numbers, so the `verify` command above and the file's header change in the same commit as
the proofs.

## Not this

- Not a checked mirror of the Gleam pass. The doc comments and blob shas in
  `formal/lean/Theorems.lean` make the correspondence auditable by a human reading both
  files; that is a cited obligation, listed as "Faithfulness obligations" in
  [notes/formal-proof-plan.md](../../../notes/formal-proof-plan.md), and nothing here machine-checks it.
  The gate does check that each cited sha names the file's current content — see
  [formal.mirror-coverage](formal.mirror-coverage.md) — which rules out a citation drifting away from
  the code, not a reading that was wrong to begin with.
- Not a proof about the base inference pass. `FirstPass` and `Check` are arguments the
  theorems are given, and the base system's own progress and preservation stay unproved
  here, exactly as [notes/metatheory-class-dictionaries.md](../../../notes/metatheory-class-dictionaries.md)
  states.
- Not a proof that the judgement relations cover every well-typed input. The relations and
  their `↔` bridges are proved; that every well-typed hole has a derivation needs the base
  inference pass, which is not mirrored.
- Not evidence about the EYG suites. A green `entry.eyg` or a green Gleam test run says
  nothing about any thesis in this file; the two gates are independent.
