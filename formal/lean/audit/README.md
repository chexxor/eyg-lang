# The audit trail, in the repository

`formal/lean/Theorems.lean` carries 89 `Mirrors` citations. Every one of them was read
twice by an auditor that had no prior context, and the result of that audit is the register
`notes/mirror-seam-audit.md`: nine findings, each dispositioned. Citations 1-70 were audited
when the mirror stopped at `class_/elaborate.gleam`; citations 71-89 are the report side of
inference added later, audited with the same two prompts in packets A11-A13 and B11-B13.

Before this directory existed, the evidence for the register sat in a session's scratch
folder (`.ai-work/`, gitignored). A clone could read the register but not the run that
produced it, so "recall 2/2" and "every citation 1-89 was reached" were assertions. This
directory is what makes them checkable:

| file | what it is |
| --- | --- |
| `transcripts/A1.txt` .. `A13.txt` | stdout of role A, the divergence-hunter, one packet of citations per file |
| `transcripts/B1.txt` .. `B13.txt` | stdout of role B, the obligation-auditor |
| `prompts/prompt-A.txt` | role A's instruction, verbatim |
| `prompts/prompt-B.txt` | role B's instruction, verbatim (the obligations it is told to check are the header of `Theorems.lean`, which the clone can read directly) |
| `calibration/mutation.diff` | the two mutations planted to test whether the auditor finds a divergence at all |
| `calibration/calib-prompt-A.txt`, `calib-prompt-B.txt` | the calibration prompts, verbatim |
| `calibration/calib-A.txt`, `calib-B.txt` | each calibration run's header (date, model, session id, HEAD sha, scratch path) followed by its stdout |
| `digest.tsv` | one row per run: packet, role, citation range, transcript path, sha256, how many findings that transcript reported |

`sh formal/lean/check_audit.sh` reads this directory and the register and fails if a finding
in the register is not in a transcript, if a transcript reports a finding the register does
not list, if a transcript's sha is not the one the digest records, or if the packets do not
cover every citation of the live file. It re-derives the citation count from
`Theorems.lean` rather than trusting a typed number.

How to reproduce the audit yourself from a clone:

1. `git archive HEAD | tar -x -C /tmp/audit-scratch`
2. run role A and role B on packets of seven citations each, with the prompts above, each in
   a fresh session with no shared history (`pi --session-id <id> --session <prompt>`);
3. plant `calibration/mutation.diff` in the scratch copy and confirm both roles report both
   planted citations before trusting any finding;
4. every finding the roles report goes into `notes/mirror-seam-audit.md` with a disposition;
   `check.sh` fails while any disposition is `open`.

Two roles, not two models: only one model was available for the run recorded here, so
independence came from sessions with no shared context rather than different weights. That
limitation is stated in the register, not hidden by it.
