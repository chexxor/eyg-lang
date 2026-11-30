---
id: formal.audit-register
type: entity
owner: delegate
status: current
verified_at: 2026-11-30
verify: 'A=notes/mirror-seam-audit.md; C=formal/lean/audit/calibration; [ "$(grep -cE "^[^#]*#[0-9]+ \| [a-z-]+ \| [a-z]+ \| (not-an-issue|new obligation|fixed|open) \|" "$A")" = 9 ] && grep -qE "^Open findings: 0 of 9" "$A" && grep -q @gate findings-open formal/lean/check.sh && grep -q "audit findings (open / dispositioned)" guides/understanding_the_formal_proof.md && grep -q "audit findings (open / dispositioned)" formal/README.md && for f in mutation.diff calib-prompt-A.txt calib-prompt-B.txt calib-A.txt calib-B.txt; do test -f "$C/$f" || exit 1; done && for f in calib-A.txt calib-B.txt; do for n in 35 37; do grep -q "FINDING #${n} " "$C/$f" || exit 1; done; grep -q "^recall: *2 of 2" "$C/$f" || exit 1; done && [ "$(grep -cE "^[-+]  \| " "$C/mutation.diff")" = 4 ]'
confidence: high
sources: [notes/mirror-seam-audit.md, formal/lean/check.sh, formal/lean/Theorems.lean, guides/understanding_the_formal_proof.md, formal/README.md, formal/lean/audit/calibration/calib-A.txt, formal/lean/audit/calibration/calib-B.txt, formal/lean/audit/calibration/mutation.diff]
supersedes: null
superseded_by: null
---

# formal.audit-register

Every finding from the mirror-seam audit of the 70 `Mirrors` citations lives in
`notes/mirror-seam-audit.md` as one register line:

```text
- `#<citation> | <kind> | <severity> | <disposition> | <note>`
```

Promoted back to `current` by the page owner (the delegate) on 2026-11-30 at HEAD `051c446`:
the `verify` command was widened to read the calibration transcripts, one run of the old
command failed on that widening (which is what set the status to `suspect` — a failing
`verify` demotes, and `world_verify.mjs` never promotes back), the command was corrected, and
the re-run reported `1 claim(s) checked, 0 failed`.

Measured 2026-11-29: 9 finding lines, and the register's own summary line reads
`Open findings: 0 of 9 — each is dispositioned above.` The dispositions used are
`new obligation`, `not-an-issue` and `fixed`; a finding stays `open` until someone writes
the answer.

`formal/lean/check.sh` counts the finding lines and the `open` ones itself (the line is
marked `# @gate findings-open`), and fails if either the register is missing, its declared
count disagrees with the lines, or any disposition is still `open`. So the register cannot
silently accumulate unanswered divergences.

Before the register was trusted, the audit itself was calibrated: two mutations were planted
in a scratch copy produced by `git archive` of HEAD `051c446` (`well_formed`'s catch-all arm
moved before the `Record` arm, citation #37; `occurs_in`'s default branch flipped from
`false` to `true`, citation #35), and each audit role had to report both. Recall was 2/2 -
measured 2026-11-30, and this claim's `verify` re-reads the transcripts to confirm it:
`formal/lean/audit/calibration/calib-A.txt` and `calib-B.txt` each name `FINDING #35` and
`FINDING #37` and carry a `recall: 2 of 2` line, with the model (`strata/qwen3.8-flash-next-q2_0`),
the prompt file, the pi session id, the date, the scratch path and the HEAD sha in their headers.
`formal/lean/check.sh` (the line marked `# @gate calibration-evidence`) fails if any of those
five files is missing or a transcript names only one mutation - delete a transcript and the
gate goes red.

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
