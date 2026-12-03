#!/usr/bin/env bash
# Separates the fixed cost of a run from the cost of evaluation.
# The fixture lives in this directory (fixtures/), so the measurement is
# reproducible without anything outside the repository. Input is truncated
# progressively, so the growth is evaluation, not startup.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
src="$here/fixtures"
dst=/tmp/aocperf
mkdir -p "$dst"
cp "$src/sort.eyg" "$dst/sort.eyg"
cp "$src/solve.eyg" "$dst/solve.eyg"
for n in 1 5 20 50 100 250 500 1990; do
  head -n "$n" "$src/input.txt" > "$dst/input.txt"
  s=$(date +%s%N)
  (cd "$dst" && eyg run solve.eyg >/dev/null 2>&1)
  e=$(date +%s%N)
  printf '%4d input lines: %6d ms\n' "$n" $(( (e-s)/1000000 ))
done
