#!/usr/bin/env bash
# Separates the fixed cost of a run from the cost of evaluation.
# It copies ~/Git/AOC_2026_EYG/day01 into /tmp/aocperf and runs solve.eyg with
# progressively truncated input, so the growth is evaluation, not startup.
set -u
src=~/Git/AOC_2026_EYG/day01
dst=/tmp/aocperf
mkdir -p "$dst/day01"
sed "s|$src/sort.eyg|$dst/day01/sort.eyg|" "$src/solve.eyg" > "$dst/day01/solve.eyg"
cp "$src/sort.eyg" "$dst/day01/sort.eyg"
for n in 1 5 20 50 100 250 500; do
  head -n "$n" "$src/input.txt" > "$dst/day01/input.txt"
  s=$(date +%s%N)
  (cd "$dst" && eyg run day01/solve.eyg >/dev/null 2>&1)
  e=$(date +%s%N)
  printf '%4d input lines: %6d ms\n' "$n" $(( (e-s)/1000000 ))
done
