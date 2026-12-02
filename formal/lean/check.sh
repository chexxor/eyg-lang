#!/bin/sh
# Re-check every machine-checked claim in formal/lean/Theorems.lean, and the
# toolchain facts notes/formal-proof-plan.md quotes about it.
#
# This is the fresh check the note points at: it fails loudly (non-zero, with the
# line that disagreed) instead of trusting the prose. Run it from anywhere:
#
#   sh formal/lean/check.sh
#
# It installs nothing. It writes only .lake/ build output under formal/lean/.

set -u

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$here" || { echo "FAIL cannot cd to $here"; exit 1; }

# ELAN_HOME must be EXPORTED. Measured 2026-11-24: elan's proxy binaries (lean, lake)
# take their root from the environment, and when ELAN_HOME is only a shell variable they
# fall back to ~/.elan and download a second 3.1G copy of the toolchain from
# releases.lean-lang.org. Exported, they resolve the link under ~/.local/share/elan and
# never touch ~/.elan at all. See notes/formal-proof-plan.md, "elan's root".
export ELAN_HOME=${ELAN_HOME:-$HOME/.local/share/elan}
lean_bin=$ELAN_HOME/bin/lean
lake_bin=$ELAN_HOME/bin/lake
elan_bin=$ELAN_HOME/bin/elan

fail() { echo "FAIL $1"; exit 1; }

say() { printf '%-42s %s\n' "$1" "$2"; }

# --- toolchain: the version the project pins is the version the proofs are checked with.
# The pin is read from the file rather than typed here, so a future toolchain bump cannot
# leave this script asserting an old version.
pin=$(cat lean-toolchain) || fail "lean-toolchain is unreadable"
case "$pin" in
  leanprover/lean4:v*) ;;
  *) fail "lean-toolchain does not pin a leanprover/lean4 version: $pin" ;;
esac
pin_name=${pin##*:}                                     # v4.36.0
pin_version=${pin_name#v}                               # 4.36.0
elan_long_name=$(printf '%s' "$pin" | sed 's|/|--|g; s|:|---|g')   # leanprover--lean4---v4.36.0

[ -x "$lean_bin" ] || fail "$lean_bin is not an executable (Lean is not installed where the note says it is)"
[ -x "$lake_bin" ] || fail "$lake_bin is not an executable"

# The host the plan describes keeps an *extracted* toolchain under ~/.local/lib/lean4 and
# links it into ~/.local/share/elan under both names elan looks for, so elan never downloads
# one and ~/.elan stays absent (notes/formal-proof-plan.md, "elan's root"). CI installs with
# elan into its own root, where the download is expected and only the long name exists. Those
# are facts about one machine, not about the proof: they are asserted only when ELAN_HOME is
# the host root. What is asserted everywhere is the version match below.
if [ "$ELAN_HOME" = "$HOME/.local/share/elan" ]; then
  toolchain=$HOME/.local/lib/lean4/lean-$pin_version-linux
  [ -d "$toolchain" ] || fail "$toolchain does not exist"
  for name in "$pin_name" "$elan_long_name"; do
    [ -e "$ELAN_HOME/toolchains/$name" ] || fail "$ELAN_HOME/toolchains/$name is not linked to the installed toolchain (elan would download one)"
  done
  say "toolchain path" "$toolchain"
  [ -e "$HOME/.elan" ] && fail "$HOME/.elan exists: elan resolved a toolchain outside ~/.local (a download happened)"
  say "~/.elan" "absent (no elan download)"
fi

# Wherever it came from, the pinned toolchain has to be on disk under ELAN_HOME, and elan has
# to be resolving to it: otherwise `lean` would download a second, unpinned toolchain and the
# gate would be proving something about a version the repository never named.
[ -e "$ELAN_HOME/toolchains/$pin_name" ] || [ -e "$ELAN_HOME/toolchains/$elan_long_name" ] \
  || fail "$ELAN_HOME/toolchains holds neither $pin_name nor $elan_long_name: elan has no toolchain pinned by lean-toolchain"
say "ELAN_HOME toolchains" "$(ls -1 "$ELAN_HOME/toolchains" | tr '\n' ' ')"
say "lean-toolchain pin" "$pin"

version_out=$("$lean_bin" --version 2>&1) || fail "lean --version exited non-zero: $version_out"
case "$version_out" in
  *"$pin_version"*) say "lean --version" "$version_out" ;;
  *) fail "lean --version does not report the pinned $pin_version: $version_out" ;;
esac
lake_out=$("$lake_bin" --version 2>&1) || fail "lake --version exited non-zero: $lake_out"
say "lake --version" "$lake_out"
say "glibc (ldd --version)" "$(ldd --version | head -1)"
say "ELAN_HOME (exported)" "$ELAN_HOME"
say "elan toolchain list" "$("$elan_bin" toolchain list | tr '\n' ' ')"

# --- counts the file's own header states, and the discipline patterns
theorems=$(grep -c '^theorem ' Theorems.lean)
print_axioms=$(grep -c '^#print axioms' Theorems.lean)
lines=$(wc -l < Theorems.lean)
citations=$(grep -c 'Mirrors ' Theorems.lean)   # @gate citations-count
say "grep -c '^theorem ' Theorems.lean" "$theorems"
say "grep -c '^#print axioms' Theorems.lean" "$print_axioms"
say "wc -l < Theorems.lean" "$lines"
say "grep -c 'Mirrors ' Theorems.lean" "$citations"

header=$(grep -oE 'The file states [0-9]+ theorems' Theorems.lean | grep -oE '[0-9]+')
[ -n "$header" ] || fail "the header no longer states a theorem count"
[ "$header" = "$theorems" ] || fail "header says $header theorems, grep counts $theorems"
[ "$theorems" = "$print_axioms" ] || fail "$theorems theorems but $print_axioms #print axioms lines"

# the audit block says "one line per theorem, in the order the file states them". Equal
# counts alone would still pass if a line were moved or attached to the wrong theorem, so the
# two sequences are compared position by position.
tn=$(mktemp); pn=$(mktemp)
grep -oE '^theorem [A-Za-z0-9_]+' Theorems.lean | sed 's/^theorem //' > "$tn"
grep -oE '^#print axioms [A-Za-z0-9_]+' Theorems.lean | sed 's/^#print axioms //' > "$pn"
misaligned=$(paste "$tn" "$pn" | awk '$1 != $2 { n++ } END { print n + 0 }')   # @gate print-order
rm -f "$tn" "$pn"
[ "$misaligned" = "0" ] || fail "$misaligned #print axioms lines are not in the order the theorems are stated"
say "audit block aligned with theorem order (misaligned lines)" 0

# --- the mirror seam and the coverage boundary live in their own script, so a reader and
# the docs gate can re-derive the same numbers without the Lean toolchain. Its own FAIL
# lines are the report; a non-zero exit stops the gate.
if ! sh "$here/census.sh"; then exit 1; fi

# --- the header obligations: every one of them carries a `[discharged: kind name]` tag and has
# a check of its own in check_obligations.sh. That script prints one line per obligation and a
# summary line the reader documents quote; its FAIL lines are the report, and a non-zero exit
# stops this gate too.
oblig_out=$(sh "$here/check_obligations.sh") || exit 1
printf '%s\n' "$oblig_out"
obligations=$(printf '%s\n' "$oblig_out" | grep -m1 '^OK obligations:' | cut -d' ' -f3)
say "faithfulness obligations in the header, all discharged" "$obligations"   # @gate obligation-count

# --- the judgement floor: every relation constructor must cite a rule that still exists
rules=$(grep -c 'Rules notes/metatheory-class-dictionaries.md:' Theorems.lean)
say "grep -c 'Rules notes/metatheory-class-dictionaries.md:' Theorems.lean" "$rules"
[ "$rules" = 6 ] || fail "$rules rule-citation lines, expected 6 (one per relation)"

note=$(CDPATH= cd -- "$here/../.." && pwd)/notes/metatheory-class-dictionaries.md
[ -f "$note" ] || fail "notes/metatheory-class-dictionaries.md is missing"
cited=$(
  { grep -oE 'metatheory-class-dictionaries\.md:[0-9]+' Theorems.lean | sed 's/.*://'
    # a second rule cited on the same line, as in `…md:120 (Index) and :124 (Specificity)`
    grep -oE 'and :[0-9]+ \((WellFormed|Pin|Index|Specificity|Select|Fits|Elab)\)' Theorems.lean \
      | sed 's/[^0-9]*//; s/ .*//'
  } | sort -n | uniq)
for n in $cited; do
  line=$(sed -n "${n}p" "$note")
  case "$line" in
    *"(WellFormed)"*|*"(Pin;"*|*"(Index)"*|*"(Specificity)"*|*"(Select)"*|*"(Fits)"*|*"(Elab)"*|*"Progress"*|*"Preservation"*) ;;
    *) fail "citation line $n of the metatheory note carries no rule: $line" ;;
  esac
done
say "rule citation line numbers re-derived against the live note" "$(echo $cited | tr ' ' ',')"
# every rule of the note must be named by some citation, not just the six relations:
# (Specificity) is a rule with no relation of its own - it is the second constructor of
# Index - and it used to slip through this check.
for name in WellFormed Pin Index Specificity Select Fits Elab; do
  grep -qE ":[0-9]+ \((${name})\)" Theorems.lean \
    || fail "no Rules citation names the rule (${name})"
done
say "rules named by a citation (WellFormed Pin Index Specificity Select Fits Elab)" 7
say "relations with a rule citation (one citation line each; Index's two constructors share one)" 6

forbidden=$(grep -cE '(^|[^[:alnum:]_])(sorry|axiom|variable|native_decide|trust)[^[:alnum:]_]' Theorems.lean || true)   # @gate forbidden-patterns
[ "${forbidden:-0}" = "0" ] || fail "$forbidden lines match sorry/axiom/variable/native_decide/trust"
say "forbidden patterns (sorry axiom variable native_decide trust)" 0

# --- the audit register: notes/mirror-seam-audit.md. Every finding the mirror-seam audit
# produced has to carry a disposition. A finding whose disposition field is `open` is a
# divergence nobody has answered yet, so the gate fails while any is open. The register's
# own summary line is re-derived from the finding lines, so it cannot claim a number the
# lines do not have.
audit=$(CDPATH= cd -- "$here/../.." && pwd)/notes/mirror-seam-audit.md
[ -f "$audit" ] || fail "notes/mirror-seam-audit.md is missing (the audit findings register)"
counts=$(awk -F'|' '
  /^- `#[0-9]+ \|/ {
    n++
    d = $4; gsub(/^[[:space:]]+|[[:space:]]+$/, "", d)
    if (d == "open") o++
  }
  END { print n " " o + 0 }
' "$audit")
findings=${counts% *}; open=${counts#* }
[ "$findings" -gt 0 ] || fail "$audit has no finding lines: each must start with a dash, a hash and the citation number"
declared=$(grep -oE 'Open findings: [0-9]+ of [0-9]+' "$audit" | head -1 | sed 's/^Open findings: //')
[ "$declared" = "$open of $findings" ] || fail "the register declares \"$declared\" open findings, its finding lines count $open open of $findings"
[ "$open" = "0" ] || fail "$open of $findings audit findings have no disposition: grep 'open' in notes/mirror-seam-audit.md"
say "audit findings (open / dispositioned)" "$open / $((findings - open))"   # @gate findings-open

# --- the audit calibration: the audit was only trusted because a seeded mutation was
# caught first. Two mutations were planted in a scratch copy made by `git archive`, and
# both audit roles had to report both of them. The evidence is in the repository, not in a
# session's scratch directory: the planted diff, the two prompts and the transcript of each
# run. If any of them is missing, or a transcript names only one of the two mutations, the
# "recall 2/2" the register claims is unevidenced and the gate fails.
calib=$here/audit/calibration
for f in mutation.diff calib-prompt-A.txt calib-prompt-B.txt calib-A.txt calib-B.txt; do
  [ -f "$calib/$f" ] || fail "audit calibration evidence missing: $calib/$f"
done
for f in calib-A.txt calib-B.txt; do
  for n in 35 37; do
    grep -q "FINDING #${n} " "$calib/$f" \
      || fail "$calib/$f does not report planted mutation #$n: the seeded-mutation run must name both"
  done
  grep -q '^recall: *2 of 2' "$calib/$f" || fail "$calib/$f has no recall line of the form 'recall: 2 of 2'"
done
planted=$(grep -c '^[-+]  | ' "$calib/mutation.diff" || true)
[ "${planted:-0}" = "4" ] || fail "$calib/mutation.diff has $planted changed arm lines, expected 4 (two mutations, one removal and one addition each)"
say "calibration transcripts / planted mutations / recall" "2 / 2 / 2 of 2"   # @gate calibration-evidence

# --- the corpus driver: a checker, not a proof. Theorems live in exactly one file, so
# Driver.lean must carry none, and it is held to the same discipline as Theorems.lean.
[ -f Driver.lean ] || fail "Driver.lean is missing (the corpus gate needs it)"
driver_lines=$(wc -l < Driver.lean)
driver_theorems=$(grep -c '^theorem ' Driver.lean || true)
[ "${driver_theorems:-0}" = "0" ] || fail "Driver.lean declares $driver_theorems theorems; theorems live only in Theorems.lean"
driver_prints=$(grep -c '^#print axioms' Driver.lean || true)
[ "${driver_prints:-0}" = "0" ] || fail "Driver.lean has $driver_prints #print axioms lines; it proves nothing"
driver_forbidden=$(grep -cE '(^|[^[:alnum:]_])(sorry|axiom|variable|native_decide|trust)[^[:alnum:]_]' Driver.lean || true)   # @gate driver-forbidden
[ "${driver_forbidden:-0}" = "0" ] || fail "Driver.lean has $driver_forbidden lines matching sorry/axiom/variable/native_decide/trust"
driver_sorry=$(grep -c 'sorryAx' Driver.lean || true)
[ "${driver_sorry:-0}" = "0" ] || fail "Driver.lean mentions sorryAx"
say "Driver.lean: lines / theorems / #print axioms / forbidden" "$driver_lines / 0 / 0 / 0"
say "wc -l < Driver.lean" "$driver_lines"
todos=$(grep -cE '^[[:space:]]*--[^-].*TODO' Theorems.lean || true)
[ "${todos:-0}" = "0" ] || fail "$todos TODO comment lines"
say "TODO comment lines" 0

# --- the audit trail: the register is only as good as the runs behind it, so the transcripts,
# the digest that indexes them and the coverage they claim are checked by their own script.
# Its FAIL lines are the report; a non-zero exit stops the gate.
if ! sh "$here/check_audit.sh"; then exit 1; fi

# --- build: lake must accept it, warnings-as-errors style (no output but the audit)
build_log=$(mktemp); build_err=$(mktemp)
if "$lake_bin" build > "$build_log" 2> "$build_err"; then
  say "lake build exit" 0
else
  cat "$build_log" "$build_err"
  fail "lake build exited non-zero"
fi

# --- elaborate directly: one #print axioms line per theorem, and no unproved-goal marker
axioms=$(mktemp)
if "$lean_bin" Theorems.lean > "$axioms" 2> "$build_err"; then
  say "lean Theorems.lean exit" 0
else
  cat "$axioms" "$build_err"
  fail "lean Theorems.lean exited non-zero"
fi
[ -s "$build_err" ] && fail "lean printed output on stderr: $(cat "$build_err")"
say "lean stderr bytes" 0

printed=$(grep -c 'axioms' "$axioms")
[ "$printed" = "$theorems" ] || fail "$printed axiom lines printed for $theorems theorems"
say "#print axioms lines printed" "$printed"
none=$(grep -c 'does not depend on any axioms' "$axioms" || true)
listed=$(grep -c 'depends on axioms' "$axioms" || true)
say "  printing no axioms at all" "${none:-0}"
say "  listing Lean's built-in axioms only" "${listed:-0}"
sorryax=$(grep -c 'sorryAx' "$axioms" || true)
[ "${sorryax:-0}" = "0" ] || fail "$sorryax theorem(s) depend on sorryAx"
say "  naming the unproved-goal marker sorryAx" 0
unexpected=$(grep 'axioms' "$axioms" | grep -vE 'does not depend on any axioms|depends on axioms: \[(propext|Classical\.choice|Quot\.sound)(, ?(propext|Classical\.choice|Quot\.sound))*\]$' | grep -c . || true)
[ "${unexpected:-0}" = "0" ] || fail "an axiom set names something other than propext/Classical.choice/Quot.sound"
say "  naming any other axiom" 0

# The corpus gate is deliberately NOT run here: it needs a Gleam toolchain as well as Lean, and
# the world-model claim that checks this file has a 20 s budget. Run it as its own gate:
#   sh formal/lean/check_corpus.sh
# which formal/lean/check_citations.sh also runs, to confirm the numbers the reader documents quote.

rm -f "$build_log" "$build_err" "$axioms"
echo "OK formal/lean: $theorems theorems, $print_axioms #print axioms lines, $citations citation lines, 0 sorry/axiom/variable/native_decide/trust, 0 sorryAx"
