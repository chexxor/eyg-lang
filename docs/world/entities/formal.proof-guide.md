---
id: formal.proof-guide
type: entity
owner: delegate
status: current
verified_at: 2026-12-08
verify: 'T=$(grep -c "^theorem " formal/lean/Theorems.lean); L=$(wc -l < formal/lean/Theorems.lean); C=$(grep -c "Mirrors " formal/lean/Theorems.lean); R=$(grep -c "Rules notes/metatheory-class-dictionaries.md:" formal/lean/Theorems.lean); J=$(grep -cE "^inductive (WellFormed|Pin|Index|Select|Fits|Elab) :" formal/lean/Theorems.lean); A=$(grep -oE "^#print axioms [A-Za-z0-9_]+" formal/lean/Theorems.lean | sed "s/^#print axioms //" | sort); [ "$(printf "%s\n" "$A" | wc -l)" = "$T" ] && [ -z "$(printf "%s\n" "$A" | while read -r n; do grep -qE "^theorem $n " formal/lean/Theorems.lean || echo no theorem named $n; done)" ] && [ "$J" = 6 ] && [ "$R" = 6 ] && grep -q "OK formal/lean: $T theorems, $T #print axioms lines, $C citation lines" guides/understanding_the_formal_proof.md && grep -q "OK formal/lean: $T theorems, $T #print axioms lines, $C citation lines" formal/README.md && grep -q "the $T theorems" guides/understanding_the_formal_proof.md && grep -q "$T theorems" formal/README.md && grep -q "$L" guides/understanding_the_formal_proof.md && grep -q "$L lines" formal/README.md && grep -q understanding_the_formal_proof README.md && for f in guides/class_dictionaries.md notes/formal-proof-plan.md notes/metatheory-class-dictionaries.md; do grep -q understanding_the_formal_proof "$f" || exit 1; done && N=$(grep -oE "metatheory-class-dictionaries\.md:[0-9]+" guides/understanding_the_formal_proof.md | cut -d: -f2 | sort -u | tr "\n" " ") && M=$( ( grep -n "^## [1-7]\. " notes/metatheory-class-dictionaries.md | cut -d: -f1; grep -n "The base system.s own progress and preservation" notes/metatheory-class-dictionaries.md | cut -d: -f1; grep -n "the row constrains the shape" notes/metatheory-class-dictionaries.md | cut -d: -f1; grep -nE " {2,}\((WellFormed|Pin|Index|Specificity|Select|Fits|Elab)\b" notes/metatheory-class-dictionaries.md | cut -d: -f1; grep -n "NotARecordRow, UnusedParameter" notes/metatheory-class-dictionaries.md | cut -d: -f1; grep -n "is the rule .candidates. adopted" notes/metatheory-class-dictionaries.md | cut -d: -f1 ) | sort -u | tr "\n" " " ) && [ "$N" = "$M" ] && sh formal/lean/check_citations.sh'
confidence: high
sources: [guides/understanding_the_formal_proof.md, formal/README.md, formal/lean/Theorems.lean, formal/lean/check_citations.sh, README.md, guides/class_dictionaries.md, notes/formal-proof-plan.md, notes/metatheory-class-dictionaries.md]
supersedes: null
superseded_by: null
---

# formal.proof-guide

`guides/understanding_the_formal_proof.md` and `formal/README.md` are the reader's route into
`formal/lean/Theorems.lean`, and they quote the gate's numbers rather than restate them from
memory. This claim is the freshness gate on that route: the counts printed in the two docs are
the counts `formal/lean/Theorems.lean` currently holds, and the guide is reachable from the
front door.

Re-promoted from `suspect` to `current` by the page owner (the delegate) on 2026-12-07 at HEAD
`5d3b5c4`: `check_citations.sh` had gone red on the coverage census (9 files, 3018 lines in
`packages/gleam_analysis` after `precondition.gleam` landed), which set the status `suspect`; the
two docs now quote the census verbatim and the claim's `verify` exits 0, so the status is `current`
again. A failing verify writes `suspect`; promotion is the owner's action, and this sentence is
that action's record.

Promoted from `suspect` to `current` by the page owner (the delegate) on 2026-11-30 at HEAD
`051c446`: the status was set `suspect` while the guide's line citations into
`guides/class_dictionaries.md` and `formal/README.md`'s gate-pointer count were stale; those were
fixed, this claim's `verify` was re-run and reported `1 claim(s) checked, 0 failed`, and the map
now prints `suspect right now: none`. `world_verify.mjs` only writes `verified_at`; promotion is
the owner's action, and this sentence is that action's record.

Measured 2026-11-25 on `modula`: `formal/README.md` quotes `check.sh`'s output verbatim, the
guide's five name families partition the theorem set exactly, the six judgement relations and
their six `Rules …:NNN (RuleName)` citations are present, and `README.md`,
`guides/class_dictionaries.md`, `notes/formal-proof-plan.md` and
`notes/metatheory-class-dictionaries.md` each link the guide.

## What the check pins

`verify` re-derives five numbers from the Lean file, and then runs
`formal/lean/check_citations.sh`, which re-derives every `name` :NNNN citation quoted in the
guide, in `formal/README.md` and in `notes/formal-proof-plan.md` (266 of them at this revision)
against the line where that name is actually declared, or at a section header that names it. It
folds a citation wrapped across two lines before scanning, so a wrapped citation cannot hide. It
also re-reads the Lean counts the two notes quote in their prose and frontmatter — 3059 lines and
88 theorems today — and fails if a note's number no longer matches the file, which is how the
`2366 lines, 58 theorems` description of `notes/formal-proof-plan.md` was caught. It also re-derives five numbers from the Lean file: the theorem count
(`grep -c "^theorem "`), the line count (`wc -l`), the `Mirrors` citation-line count, the count
of `Rules notes/metatheory-class-dictionaries.md:` citation lines, and the count of
`inductive (WellFormed|Pin|Index|Select|Fits|Elab) :` declarations — and then requires:

1. the gate summary line, built from those live numbers, to appear verbatim in both the guide
   (inside the output block it quotes) and `formal/README.md`;
2. the same theorem and line counts to appear in the guide's prose and in `formal/README.md`;
3. `README.md` to link `guides/understanding_the_formal_proof.md`, and the guide to link
   `formal/README.md`;
4. the guide's name-family table to be true: the five `grep -cE` families (thesis-prefixed,
   list lemmas, rewrite/hygiene/fuel facts, anchor-named, judgement floor) cover every theorem
   exactly once, so their union has `T` lines and no duplicates;
5. exactly six judgement relations and exactly six `Rules …:NNN` citations to exist — the two
   numbers the gate itself prints;
6. every `notes/metatheory-class-dictionaries.md:NNN` citation in the guide to point at a line
   that still holds what is cited: the set of line numbers the guide cites in that note must
   equal the set re-derived live from the note — the seven `## 1.`–`## 7.` section headings, the
   seven rule label lines (found by grepping the note for two spaces followed by
   `(WellFormed)`, `(Pin)`, `(Index)`, `(Specificity)`, `(Select)`, `(Fits)` or `(Elab)`: today
   88, 104, 120, 124, 129, 153, 160, the same lines the Lean `Rules …` citations carry), the line
   containing "The base system's own progress and preservation", the line containing "the row
   constrains the shape", and the two paragraphs the guide quotes for `(WellFormed)` (92) and
   `(Specificity)` (133). Move a heading, re-flow a rule, or edit one of those sentences and this
   claim goes red until the guide's line numbers are updated in the same commit. The guide
   reproduces the seven rules verbatim from those lines, so a reader can check a `Rules …:NNN`
   citation without opening the note — and the equality above is what stops the copy drifting.

The guide also carries its own dated provenance line and a "Re-checking every number on this
page" section listing the commands; this claim's verify automates the three that a doc edit is
most likely to break.

Any one of those failing exits non-zero. A proof round that adds a theorem and forgets the
docs fails here; so does deleting a link. The gate that runs the proofs themselves is the
companion claim [formal.lean-proof](formal.lean-proof.md) — this claim never runs Lean, it
only compares the docs against the file the gate audits.

## What a reader gets from the route

- the layer map: parser → `spec/` IR → `class_/elaborate.gleam` → `contextual.gleam` → run;
- which properties a language like EYG must satisfy, and which of them are proved here, checked
  elsewhere, or open;
- how the Lean file is organised for a reader who does not write tactics, and what a
  `Mirrors <file>#<fn>` citation commits to;
- the seven metatheory rules themselves, in sequent form, copied from the note and labelled with
  the note line each one sits on;
- sugar versus core, and IR versus surface language, each naming the layer proved;
- what the proof does not check, in the Lean file's own words.

## Not this

- Not a claim about the proofs being valid. That is
  [formal.lean-proof](formal.lean-proof.md), whose verify runs `formal/lean/check.sh`.
- Not a claim that the Lean file mirrors the Gleam pass. The correspondence is a cited
  faithfulness obligation, never machine-checked; see the header of
  `formal/lean/Theorems.lean:10-52`.
- Not a claim about the EYG suites. `entry.eyg` and the Gleam package loops are independent
  gates: a green run says nothing about any theorem here, and a green Lean run says nothing
  about them.
- Not a claim that the guide is complete pedagogy. Whether a reader who has never seen a
  type-system proof can answer the six questions from these three files is a reader-test
  question, answered by running the test, not by this page.
