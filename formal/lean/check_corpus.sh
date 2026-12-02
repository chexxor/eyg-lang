#!/bin/sh
# The differential corpus gate: run the real class pass and the Lean mirror over the same
# fixtures, and fail if the two answers differ.
#
#   sh formal/lean/check_corpus.sh
#
# Each fixture under formal/lean/corpus/ is one case: a program, a class table, a reference
# table, published instances, the first inference pass, and the report the pass produced.
# The Gleam side recomputes everything from the program (test/eyg/analysis/class_/
# corpus_harness.gleam); the Lean side reads the recorded first pass and runs the mirror's
# `elaborate` (formal/lean/Driver.lean). Both print one line per case:
#
#   CORPUS <id> fp <first pass> res <what the pass decided>
#
# Three things are checked, and each is a different kind of drift:
#
# 1. the two lines are identical character for character - the mirror's selection rules and
#    the pass's agree on this input, and the mirror's rewrite produces the same tree;
# 2. the `fp` half is recomputed by Gleam and read from the fixture by Lean, so a fixture
#    that no longer describes what `contextual` produces is caught here;
# 3. the fixture's `expect` field still matches the report kind the pass actually gives, so
#    the corpus cannot quietly keep claiming a case covers a report kind it no longer does.
#
# This is evidence about the mirror over these inputs, not a proof that the Lean definitions
# match the Gleam functions. See formal/lean/corpus/README.md.

set -u

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(CDPATH= cd -- "$here/../.." && pwd)
corpus="$here/corpus"
gleam_bin=${GLEAM_BIN:-$HOME/.local/bin/gleam}
export ELAN_HOME=${ELAN_HOME:-$HOME/.local/share/elan}

fail() { echo "FAIL $1"; exit 1; }

[ -d "$corpus" ] || fail "$corpus does not exist"
command -v "$gleam_bin" >/dev/null 2>&1 || fail "$gleam_bin is not an executable (the Gleam half needs gleam)"
[ -x "$ELAN_HOME/bin/lean" ] || fail "$ELAN_HOME/bin/lean is not an executable (the mirror half needs Lean)"

ids=$(ls "$corpus" | grep -E '^[a-z0-9-]+\.txt$' | grep -v '^ids\.txt$' | sed 's/\.txt$//' | sort)
[ -n "$ids" ] || fail "no fixtures in $corpus"
count=$(printf '%s\n' "$ids" | wc -l)

# the driver's own case list comes from corpus/ids.txt; if that manifest drifts from the
# directory then the driver silently runs a subset of the corpus
if [ ! -f "$corpus/ids.txt" ]; then
  fail "$corpus/ids.txt is missing: it is the list Driver.lean runs when given no case ids"
fi
manifest=$(grep -E '^[a-z0-9-]+$' "$corpus/ids.txt" | sort)
if [ "$manifest" != "$ids" ]; then   # @gate corpus-manifest
  echo "corpus/ids.txt lists $(printf '%s\n' "$manifest" | wc -l) cases, the directory holds $count"
  diff <(printf '%s\n' "$manifest") <(printf '%s\n' "$ids") | grep '^[<>]' | sed 's/^/  /'
  fail "the corpus manifest and the fixture directory disagree"
fi

# --- the Gleam half: the pass, over the cases in the harness
gleam_out=$(mktemp)
gleam_err=$(mktemp)
if ! (cd "$root/packages/gleam_analysis" && "$gleam_bin" run --target javascript \
      --module eyg/analysis/class_/corpus_harness) > "$gleam_out" 2> "$gleam_err"; then
  cat "$gleam_err"
  fail "the Gleam corpus harness exited non-zero"
fi
gleam_err_content=$(cat "$gleam_err")
# gleam's own "Compiled in .. / Running .. main" chatter goes to stderr; anything that
# looks like a compile error or a warning is a failure.
case "$gleam_err_content" in
  *error*|*warning*) fail "the Gleam corpus harness reported a problem: $(cat "$gleam_err")" ;;
esac

gleam_lines=$(mktemp)
grep -o 'CORPUS .*' "$gleam_out" > "$gleam_lines" || true
gleam_found=$(grep -c '^CORPUS ' "$gleam_lines")
[ "$gleam_found" = "$count" ] \
  || fail "the Gleam harness printed $gleam_found cases, the corpus has $count fixtures"

# The fixture records the harness generates in the same run, held aside to compare with the
# files on disk: the corpus is reproducible from a clone with nothing but gleam and lean.
recorded=$(mktemp)
sed -n '/^BEGIN FIXTURES/,$p' "$gleam_out" > "$recorded"
recorded_count=$(grep -c '^BEGIN FIXTURE ' "$recorded")
[ "$recorded_count" = "$count" ] \
  || fail "the harness generated records for $recorded_count cases, the corpus has $count fixtures"

# --- the Lean half: the mirror, over the same fixtures. The build is explicit: `lake env lean
# --run` can reuse a cached .olean, and comparing the mirror against a build of a file that has
# since changed is exactly the drift this gate is supposed to catch.
lean_out=$(mktemp)
lean_err=$(mktemp)
build_err=$(mktemp)
if ! (cd "$here" && "$ELAN_HOME/bin/lake" build) > "$build_err" 2>&1; then
  cat "$build_err"
  fail "lake build of the mirror exited non-zero"
fi   # @gate mirror-build-fresh
if ! (cd "$here" && "$ELAN_HOME/bin/lake" env lean --run Driver.lean "$corpus") > "$lean_out" 2> "$lean_err"; then
  cat "$lean_err"
  fail "Driver.lean exited non-zero"
fi
[ -s "$lean_err" ] && fail "Driver.lean printed to stderr: $(cat "$lean_err")"

lean_lines=$(mktemp)
grep -o '^CORPUS .*' "$lean_out" > "$lean_lines" || true
lean_found=$(grep -c '^CORPUS ' "$lean_lines")
[ "$lean_found" = "$count" ] \
  || fail "Driver.lean printed $lean_found cases for $count fixtures"

idem_lines=$(mktemp)
grep -o '^IDEM .*' "$gleam_out" > "$idem_lines" || true
lean_idem=$(mktemp)
grep -o '^IDEM .*' "$lean_out" > "$lean_idem" || true
lean_idem_found=$(grep -c '^IDEM ' "$lean_idem")
GLEAM_IDEM_FOUND=$(grep -c '^IDEM ' "$idem_lines")
[ "$GLEAM_IDEM_FOUND" = "$lean_idem_found" ] \
  || fail "the pass printed $GLEAM_IDEM_FOUND re-elaboration lines, the mirror printed $lean_idem_found"   # @gate corpus-idem-count

# --- one comparison per case, plus the expectation check
differ=0
agree=0
again_runs=0
fixed=0
for id in $ids; do
  gleam_line=$(grep -m1 "^CORPUS $id " "$gleam_lines")
  lean_line=$(grep -m1 "^CORPUS $id " "$lean_lines")
  [ -n "$gleam_line" ] || fail "no Gleam line for case $id"
  [ -n "$lean_line" ] || fail "no mirror line for case $id"
  if [ "$gleam_line" = "$lean_line" ]; then   # @gate corpus-line-compare
    agree=$((agree + 1))
  else
    differ=$((differ + 1))
    echo "FAIL case $id: the pass and the mirror disagree"
    echo "  pass   ${gleam_line#* res }"
    echo "  mirror ${lean_line#* res }"
  fi

  # the fixture's own expectation, read from its `expect` field
  expected=$(grep -m1 '^expect ' "$corpus/$id.txt" | sed 's/^expect //')
  res=${gleam_line#* res }
  # Every report renders as "(kind ...)", so the kind is the word after the opening
  # paren; `rewritten ...` and `(instance ...) both mean the pass succeeded.
  case "$res" in
    "(missing "*        ) kind=missing ;;
    "(ambiguous "*      ) kind=ambiguous ;;
    "(undetermined "*   ) kind=undetermined ;;
    "(class_mismatch "* ) kind=class_mismatch ;;
    "(not_a_member "*   ) kind=not_a_member ;;
    "(class_ill_formed "* ) kind=class_ill_formed ;;
    "(unresolved "*     ) kind=unresolved ;;
    *) kind=ok ;;
  esac
  # @gate corpus-expect
  [ "$expected" = "$kind" ] \
    || fail "case $id expects $expected but the pass reported $kind"

  # the fixture file on disk has to be the record the harness just generated for this case
  generated=$(awk -v id="$id" '
    $0 == "BEGIN FIXTURE " id { on = 1; next }
    $0 == "END FIXTURE " id { exit }
    on { print }
  ' "$recorded")
  on_disk=$(cat "$corpus/$id.txt")   # @gate corpus-record
  if [ "$generated" != "$on_disk" ]; then
    echo "FAIL case $id: the fixture file is not what the harness generates"
    diff <(printf '%s\n' "$generated") "$corpus/$id.txt" | grep '^[<>]' | head -6 | sed 's/^/  /'
    fail "regenerate it with: gleam run --target javascript --module eyg/analysis/class_/corpus_harness"
  fi

  # idempotence: the pass run again on the program the first run returned. A case the pass
  # reported has no rewritten program, so it has no second line and is skipped here.
  gleam_again=$(grep -m1 "^IDEM $id " "$idem_lines")
  lean_again=$(grep -m1 "^IDEM $id " "$lean_idem")
  [ -n "$gleam_again" ] || continue   # @gate corpus-idem-line
  [ -n "$lean_again" ] || fail "case $id was rewritten by the pass but the mirror printed no re-elaboration line"
  if [ "$gleam_again" != "$lean_again" ]; then
    differ=$((differ + 1))
    echo "FAIL case $id: the pass and the mirror disagree on the re-elaboration"
    echo "  pass   ${gleam_again#* res }"
    echo "  mirror ${lean_again#* res }"
    continue
  fi
  again_runs=$((again_runs + 1))
  first_tree=${gleam_line#* rewritten }
  again_tree=${gleam_again#* rewritten }
  again_res=${gleam_again#* res }
  case "$again_res" in
    "(instance "*)
      echo "FAIL case $id: re-elaborating found a hole the first run did not"
    ;;
    "(unresolved "*|"(missing "*|"(ambiguous "*)
      echo "FAIL case $id: re-elaborating reported a failure the first run did not"
    ;;
    *)
      if [ "$first_tree" != "$again_tree" ]; then
        echo "FAIL case $id: re-elaborating changed the tree"
        echo "  first  ${first_tree:0:80}"
        echo "  again  ${again_tree:0:80}"
      else
        fixed=$((fixed + 1))
      fi
  esac
done

kinds=$(for id in $ids; do grep -m1 '^expect ' "$corpus/$id.txt" | sed 's/^expect //'; done | sort -u)
echo "report kinds covered by the corpus: $(echo $kinds | tr ' ' ',')"
[ "$fixed" = "$again_runs" ] || { echo "FAIL $again_runs re-elaborations, only $fixed are fixed points"; exit 1; }
echo "idempotence: $again_runs cases re-elaborated, $fixed fixed points, 0 differing"
[ "$differ" = "0" ] || { echo "FAIL $differ of $count cases disagree"; exit 1; }
echo "OK corpus: $count cases, $agree agree, $differ differ"

# --- the unifier probes. The class corpus reaches `type_/binding/unify.gleam` only through
# the whole pass; these probes call `unify_with_bindings` directly with a type pair and a
# store, so each one pins which arm of the worklist loop ran and what the store looked like
# afterwards. The Gleam harness computes its line from its own probe table; Driver.lean reads
# the same inputs from formal/lean/corpus/unify/<id>.txt and runs the mirror's
# `unifyWithBindingsF`, `occursF`, `rewriteRowF` and `rewriteEffectF` on them.
ucorpus="$corpus/unify"
[ -d "$ucorpus" ] || fail "$ucorpus does not exist (the unifier probe fixtures)"
pids=$(ls "$ucorpus" | grep -E '^[a-z0-9-]+\.txt$' | grep -v '^ids\.txt$' | sed 's/\.txt$//' | sort)
[ -n "$pids" ] || fail "no probe fixtures in $ucorpus"
pcount=$(printf '%s\n' "$pids" | wc -l)
if [ ! -f "$ucorpus/ids.txt" ]; then
  fail "$ucorpus/ids.txt is missing: it is the list Driver.lean runs for the unifier probes"
fi
pmanifest=$(grep -E '^[a-z0-9-]+$' "$ucorpus/ids.txt" | sort)
if [ "$pmanifest" != "$pids" ]; then   # @gate unify-manifest
  echo "corpus/unify/ids.txt lists $(printf '%s\n' "$pmanifest" | wc -l) probes, the directory holds $pcount"
  diff <(printf '%s\n' "$pmanifest") <(printf '%s\n' "$pids") | grep '^[<>]' | sed 's/^/  /'
  fail "the probe manifest and the probe directory disagree"
fi

gleam_uni=$(mktemp); lean_uni=$(mktemp); recorded_uni=$(mktemp)
grep -o '^UNI .*' "$gleam_out" > "$gleam_uni" || true
grep -o '^UNI .*' "$lean_out" > "$lean_uni" || true
sed -n '/^BEGIN UNIFY FIXTURES/,$p' "$gleam_out" > "$recorded_uni"
GLEAM_UNI_FOUND=$(grep -c '^UNI ' "$gleam_uni")
LEAN_UNI_FOUND=$(grep -c '^UNI ' "$lean_uni")
[ "$GLEAM_UNI_FOUND" = "$pcount" ] \
  || fail "the Gleam harness printed $GLEAM_UNI_FOUND probe lines, the corpus has $pcount probes"
[ "$LEAN_UNI_FOUND" = "$pcount" ] \
  || fail "Driver.lean printed $LEAN_UNI_FOUND probe lines for $pcount probes"   # @gate unify-count

pagree=0; pdiffer=0
for id in $pids; do
  gline=$(grep -m1 "^UNI $id " "$gleam_uni")
  lline=$(grep -m1 "^UNI $id " "$lean_uni")
  [ -n "$gline" ] || fail "no Gleam probe line for $id"
  [ -n "$lline" ] || fail "no mirror probe line for $id"
  if [ "$gline" = "$lline" ]; then   # @gate unify-line-compare
    pagree=$((pagree + 1))
  else
    pdiffer=$((pdiffer + 1))
    echo "FAIL probe $id: the unifier and the mirror disagree"
    echo "  unifier ${gline#* res }"
    echo "  mirror  ${lline#* res }"
  fi

  # the fixture's own expectation, re-derived from what the unifier actually reported
  expected=$(grep -m1 '^expect ' "$ucorpus/$id.txt" | sed 's/^expect //')
  res=${gline#* res }
  case "$res" in
    "(ok "*                 ) kind=ok ;;
    "(error recursive "*    ) kind=recursive ;;
    "(error (missing_row "* ) kind=missing_row ;;
    "(error (same_tail "*   ) kind=same_tail ;;
    "(error (mismatch "*    ) kind=mismatch ;;
    *) kind=out-of-fuel ;;
  esac
  # @gate unify-expect
  [ "$expected" = "$kind" ] \
    || fail "probe $id expects $expected but the unifier reported $kind"

  generated=$(awk -v id="$id" '
    $0 == "BEGIN UNIFY FIXTURE " id { on = 1; next }
    $0 == "END UNIFY FIXTURE " id { exit }
    on { print }
  ' "$recorded_uni")
  on_disk=$(cat "$ucorpus/$id.txt")   # @gate unify-record
  if [ "$generated" != "$on_disk" ]; then
    echo "FAIL probe $id: the fixture file is not what the harness generates"
    diff <(printf '%s\n' "$generated") "$ucorpus/$id.txt" | grep '^[<>]' | head -6 | sed 's/^/  /'
    fail "regenerate it with: gleam run --target javascript --module eyg/analysis/class_/corpus_harness"
  fi
done

pins=$(for id in $pids; do grep -m1 '^pins ' "$ucorpus/$id.txt" | sed 's/^pins //'; done | sort -u)
arms=$(for id in $pids; do grep -m1 '^arm ' "$ucorpus/$id.txt" | sed 's/^arm //'; done | sort -u)
# every mirrored unifier function must be pinned by at least one probe, otherwise the corpus
# claims a coverage it cannot back up
missing_pin=0
for pin in unify.gleam#do_unify unify.gleam#do_occurs_and_levels unify.gleam#rewrite_row unify.gleam#rewrite_effect unify.gleam#unify_with_bindings; do
  printf '%s\n' "$pins" | grep -qx "$pin" || { echo "no probe pins $pin"; missing_pin=1; }
done
[ "$missing_pin" = "0" ] || fail "the probes do not cover every mirrored unifier function"   # @gate unify-pin-coverage

arm_count=$(printf '%s\n' "$arms" | grep -c . || true)
[ "$arm_count" -ge 15 ] || fail "only $arm_count distinct arms are pinned, the corpus claims at least 15"   # @gate unify-arm-count

echo "unifier functions pinned by the probes: $(echo $pins | tr ' ' ',')"
echo "unifier arms exercised by the probes: $(echo $arms | tr ' ' ',')"
[ "$pdiffer" = "0" ] || { echo "FAIL $pdiffer of $pcount probes disagree"; exit 1; }
echo "OK unifier: $pcount probes, $pagree agree, $pdiffer differ"

rm -f "$gleam_out" "$gleam_err" "$gleam_lines" "$lean_out" "$lean_lines" "$idem_lines" "$lean_idem" "$recorded" "$gleam_uni" "$lean_uni" "$recorded_uni" "$build_err"
