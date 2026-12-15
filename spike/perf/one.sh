#!/usr/bin/env bash
# Median of 3 runs of a single EYG command, in milliseconds.
#   ./spike/perf/one.sh eyg eval -c '1'
set -u
vals=()
for _ in 1 2 3; do
  s=$(date +%s%N)
  "$@" >/dev/null 2>&1
  e=$(date +%s%N)
  vals+=("$(($((e - s)) / 1000000))")
done
printf '%s\n' "${vals[@]}" | sort -n | sed -n 2p
