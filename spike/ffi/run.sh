#!/usr/bin/env bash
# One entry point for the spike. Writes its whole output to out/run.log so the
# numbers in RESULTS.md can be checked against a single recorded run.
set -u
cd "$(dirname "$0")"
mkdir -p out

run() {
  printf '\n== %s ==\n' "$1"
  "${@:2}" 2>&1
}

{
  printf 'spike/ffi run %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  run "resolver" node resolve.mjs
  run "fixtures against the reference interpreter" gleam run --module ffi/reference --target javascript --runtime node
  run "differential: fixtures against the emitted JavaScript" node differential.mjs
  run "measurement: reference vs emitted JavaScript" node bench.mjs "${1:-11}"
} | tee out/run.log
