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

# --- the Lean half: the mirror, over the same fixtures
lean_out=$(mktemp)
lean_err=$(mktemp)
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

# --- one comparison per case, plus the expectation check
differ=0
agree=0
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
done

kinds=$(for id in $ids; do grep -m1 '^expect ' "$corpus/$id.txt" | sed 's/^expect //'; done | sort -u)
echo "report kinds covered by the corpus: $(echo $kinds | tr ' ' ',')"
[ "$differ" = "0" ] || { echo "FAIL $differ of $count cases disagree"; exit 1; }
echo "OK corpus: $count cases, $agree agree, $differ differ"

rm -f "$gleam_out" "$gleam_err" "$gleam_lines" "$lean_out" "$lean_lines"
