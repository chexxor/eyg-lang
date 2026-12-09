#!/usr/bin/env bash
# Pins the corpus entries a Gleam snapshot test cannot hold.
#
# Three reasons an entry lands here instead of in test/eyg/cli/error_corpus_test.gleam:
# the compile path panics (a panicking test fails the suite rather than snapshotting),
# the defect is in the JavaScript the compiler emits (the suite does not run emitted
# programs), and a named package reference reaches the configured hub (a unit test
# must not depend on the network).
#
# Bash rather than EYG because this has to start the real CLI process and, for two
# entries, `bun` on the emitted file; EYG has no effect that runs a program.
#
# Usage: spec/error_corpus/reproduce.sh [id ...]      (no ids: run all five)
# EYG=/path/to/eyg spec/error_corpus/reproduce.sh     (default: eyg on PATH)
#
# Each check is a property of today's output, not a byte-for-byte transcript, so the
# volatile parts of a stack trace do not make it flap. When a defect is fixed the
# property here has to be rewritten in the same commit - flapping is the point.
set -u

EYG="${EYG:-eyg}"
cd "$(dirname "$0")/../.." || exit 2
F="spec/error_corpus/fixtures"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fails=0

expect() { # id, want_exit, want_substring, actual_exit, actual_output
  local id="$1" want_exit="$2" want="$3" got_exit="$4" got="$5"
  if [ "$want_exit" != "$got_exit" ]; then
    printf 'FAIL %s: exit %s, expected %s\n' "$id" "$got_exit" "$want_exit"
    printf '%s\n' "$got"
    fails=$((fails + 1))
    return
  fi
  if ! printf '%s' "$got" | grep -qF -- "$want"; then
    printf 'FAIL %s: output does not contain %s\n' "$id" "$want"
    printf '%s\n' "$got"
    fails=$((fails + 1))
    return
  fi
  printf 'ok   %s\n' "$id"
}

run_entry() {
  local id="$1"
  case "$id" in
    C7b)
      # SILENT: a bare unpinned package reference "succeeds" with nothing said.
      out=$("$EYG" run "$F/C7b.eyg" 2>&1); code=$?
      if [ "$code" != 0 ] || [ -n "$out" ]; then
        printf 'FAIL C7b: expected exit 0 with no output, got exit %s\n' "$code"
        printf '%s\n' "$out"
        fails=$((fails + 1))
      else
        printf 'ok   C7b\n'
      fi
      ;;
    D5)
      out=$("$EYG" run "$F/D5.eyg" 2>&1); code=$?
      expect D5 1 'version undefined: @standard:3' "$code" "$out"
      ;;
    E1)
      # CRASH: the compiler panics; nothing in the output names the user's `match`.
      out=$("$EYG" compile "$F/E1.eyg" 2>&1); code=$?
      expect E1 1 'error: unsupported compilation expression' "$code" "$out"
      printf '%s' "$out" | grep -q 'gleam_error' \
        && printf 'ok   E1 panic frame present (the defect)\n' \
        || { printf 'FAIL E1: no Gleam panic frame\n'; fails=$((fails + 1)); }
      ;;
    E2)
      # The emitted program carries a fixed three-effect table; an effect outside it
      # fails as a raw JS TypeError that prints the table.
      "$EYG" compile "$F/E2.eyg" >"$work/e2.mjs" 2>&1
      out=$("$BUN" "$work/e2.mjs" 2>&1); code=$?
      expect E2 1 'is not a function' "$code" "$out"
      ;;
    E3)
      # SILENT: the emitted table contains Ask as a stub returning 10, so a compiled
      # program that performs Ask gets a value it never asked for.
      "$EYG" compile "$F/E3.eyg" >"$work/e3.mjs" 2>&1
      if ! grep -qF 'Ask: (_) => 10' "$work/e3.mjs"; then
        printf 'FAIL E3: the emitted table no longer carries the Ask stub\n'
        fails=$((fails + 1))
      fi
      out=$("$BUN" "$work/e3.mjs" 2>&1); code=$?
      expect E3 0 '1' "$code" "$out"
      ;;
    *)
      printf 'unknown corpus id: %s\n' "$id"
      fails=$((fails + 1))
      ;;
  esac
}

BUN="${BUN:-bun}"
ids="$*"
if [ -z "$ids" ]; then
  ids="C7b D5 E1 E2 E3"
fi
for id in $ids; do
  run_entry "$id"
done

if [ "$fails" -gt 0 ]; then
  printf '%s of %s pinned entries drifted\n' "$fails" "$(echo $ids | wc -w)"
  exit 1
fi
printf 'all pinned entries match the recorded behaviour\n'
