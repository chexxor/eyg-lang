---
id: formal.audit-register
type: entity
owner: delegate
status: current
verified_at: 2026-11-30
verify: 'A=notes/mirror-seam-audit.md; [ "$(grep -cE "^[^#]*#[0-9]+ \| [a-z-]+ \| [a-z]+ \| (not-an-issue|new obligation|fixed|open) \|" "$A")" = 9 ] && grep -qE "^Open findings: 0 of 9" "$A" && grep -q @gate findings-open formal/lean/check.sh && grep -q "audit findings (open / dispositioned)" guides/understanding_the_formal_proof.md && grep -q "audit findings (open / dispositioned)" formal/README.md'
confidence: high
sources: [notes/mirror-seam-audit.md, formal/lean/check.sh, formal/lean/Theorems.lean, guides/understanding_the_formal_proof.md, formal/README.md]
supersedes: null
superseded_by: null
---

# formal.audit-register

Every finding from the mirror-seam audit of the 70 `Mirrors` citations lives in
`notes/mirror-seam-audit.md` as one register line:

```text
- `#<citation> | <kind> | <severity> | <disposition> | <note>`
```

Measured 2026-11-29: 9 finding lines, and the register's own summary line reads
`Open findings: 0 of 9 — each is dispositioned above.` The dispositions used are
`new obligation`, `not-an-issue` and `fixed`; a finding stays `open` until someone writes
the answer.

`formal/lean/check.sh` counts the finding lines and the `open` ones itself (the line is
marked `# @gate findings-open`), and fails if either the register is missing, its declared
count disagrees with the lines, or any disposition is still `open`. So the register cannot
silently accumulate unanswered divergences.

Before the register was trusted, the audit itself was calibrated: two mutations were planted
in a scratch copy produced by `git archive` of HEAD, and the audit session had to report both
with citation id and line pair. Recall was 2/2 before the clean runs were accepted.

## Not this

A disposition is not a proof that the mirror matches the Gleam source. It records what a
reader found and how it was answered; `not-an-issue` means the finding does not break the
mirror's stated scope, not that the two implementations are identical. The correspondence
between the mirror and the source stays a cited faithfulness obligation — see
[formal.lean-proof](formal.lean-proof.md) and the boundary in
[formal.mirror-coverage](formal.mirror-coverage.md).

Reproduced 2026-11-28, drift-tested and restored: setting one disposition to `open` made the
gate print `FAIL 1 of 9 audit findings have no disposition: grep 'open' in
notes/mirror-seam-audit.md` and exit 1. Restoring it returns the gate to green, with the
register line `audit findings (open / dispositioned) 0 / 9`.
