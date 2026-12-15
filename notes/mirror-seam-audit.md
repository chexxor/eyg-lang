---
name: mirror-seam-audit
description: the audit of every `Mirrors` citation in formal/lean/Theorems.lean, one line per finding, each with a disposition; formal/lean/check.sh fails while any finding is still `open`
date: 2026-11-27
---

This file is a register, not prose. Each finding is one line in the form

```
`#<citation> | <kind> | <severity> | <disposition> | <note>`
```

The disposition is one of `fixed`, `new obligation`, `covered by a corpus case`,
`not-an-issue`. A finding is **open** while its disposition field is `open`.
`formal/lean/check.sh` counts the finding lines and the `open` ones, and fails while
any is open; it also re-checks the summary line at the bottom against those counts, so
the register cannot claim a number it does not have. The runs that produced these findings are
in the repository: `formal/lean/audit/` holds the 20 packet transcripts, the two prompts and the
`digest.tsv` that indexes them, and `formal/lean/check_audit.sh` - run by `check.sh` - fails if a
finding in this register is not in a transcript with the same kind and severity, if a transcript
reports a finding the register never listed, if a transcript's sha is not the one the digest
records, or if the packets do not reach every `Mirrors` citation of the live mirror.

A disposition is not a claim that the mirror is right. `not-an-issue` means the
divergence is outside what the mirror is mirroring and is stated where it does not
cost trust; `new obligation` means the divergence is real and now written in the
header of `formal/lean/Theorems.lean`.

## Calibration: does the auditor find a planted divergence?

The calibration is stored, not remembered. Under
`formal/lean/audit/calibration/` (tracked, so a clone can read it; a working copy of the
same files also sits in `.ai-work/understanding-the-formal-proof/audit/calibration/`):

- `mutation.diff` - the exact two mutations planted in the mirror;
- `calib-prompt-A.txt`, `calib-prompt-B.txt` - the prompts, verbatim;
- `calib-A.txt`, `calib-B.txt` - each run's header (model id, prompt path, pi session id,
  date, scratch path, HEAD sha, the command line) followed by the run's stdout.

`formal/lean/check.sh` re-checks that those four files exist and that each transcript
reports both planted citations (`#35` and `#37`); delete one transcript and the gate goes
red. That is what makes "recall 2/2" inspectable rather than asserted.

Run: HEAD `051c446`, scratch copy made with `git archive HEAD | tar -x -C
/tmp/audit-scratch-20261130`. Two mutations planted: `well_formed`'s catch-all arm moved
before the `Record` arm (citation #37, arm-order), and `occurs_in`'s default branch flipped
from `false` to `true` (citation #35, default-branch). Both were reported by both roles,
each with its citation id and a line pair: recall 2/2. One model was available
(`strata/qwen3.8-flash-next-q2_0`), so independence came from two roles with no shared
history, not from two models - each ran as its own `pi --session-id` session with no prior
context:

- role A, divergence-hunter: compares the arm order of each mirrored function, packets `A1..A13`.
- role B, obligation-auditor: asks whether a divergence is stated by an obligation or by the
  citation comment, packets `B1..B13`.

Every citation 1-89 was reached by both roles; packet coverage is complete. Packets 11-13
(citations 71-89) audit the report side of inference added to the mirror after the first pass
over citations 1-70; they reported no finding.

## Findings

- `#49 | argument-order | low | not-an-issue | the mirror's parameter list orders fuel, candidate, row, level, scope, store, refs where Gleam orders candidate, row, scope, level, bindings, references; each argument is still applied to the same place, so the functions agree. Order is not behaviour here.`
- `#24 | representation | medium | new obligation | `Ref.pinned : Nat` stands for Gleam's `Pinned(release: Release)`. Obligation 2 licensed `Nat` only for a `Cid`; obligation 7 now says plainly which Gleam values the mirror turns into a `Nat` and why that is safe - a pinned release is opaque to the pass and only ever keyed by its rendering.`
- `#25 | representation | low | new obligation | `Expr` erases the `Expression(m)` metadata parameter. Obligation 8 licensed the `other` catch-all but not the erased metadata; it now names both.`
- `#29 | other | low | not-an-issue | Gleam's same-tail branch carries `io.println("same tails")` (unify.gleam:180); the mirror is silent. Printing is not part of the pure function the mirror mirrors, and the citation comment says so.`
- `#30 | other | low | not-an-issue | same as `#29` for `io.println("same effect tails")` (unify.gleam:224).`
- `#38 | default-branch | low | new obligation | `instantiateClass`'s catch-all `| t, _, _, _, s => (t, s)` covers exactly the five primitive `Ty` constructors (binary, integer, string, empty, never), which Gleam returns unchanged. Obligation 8 spoke only of `Expr`'s `other`; the arm is now named in the citation comment and in obligation 6.`
- `#44 | representation | low | new obligation | `Ref.versionRef`'s version is a `Nat` where Gleam has an `Int`; obligation 7 covered indices and levels only. It now covers the version, and says the pass never orders it - it only renders it in `candidateId`.`
- `#58 | representation | medium | new obligation | the node's outcome is `Option Reason`, where `some r` is Gleam's `Error(r)`. Obligation 5 fixed `Ok = inl` for `Sum` and reserved `Option` for `Result(x, Nil)` without naming the polarity, which is the opposite of `Sum`. Obligation 5 now states it, and the comment at the definition repeats it.`
- `#66 | representation | medium | new obligation | `unique` dedups whole `Candidate` records (elaborate.gleam:591-598), so a reference's `Nat` is compared by the pass. Obligation 2 said a `Cid` is only ever a dictionary key or inside `candidate_id`; that was too narrow, and the list is now explicit.`

Open findings: 0 of 9 — each is dispositioned above.
