#!/usr/bin/env bash
# Pins the corpus entries a Gleam snapshot test cannot hold.
#
# Two reasons an entry lands here instead of in test/eyg/cli/error_corpus_test.gleam:
# the defect is in the JavaScript the compiler emits (the suite does not run emitted
# programs), and a named package reference reaches the configured hub (a unit test
# must not depend on the network).
#
# `E1` and `E2` used to be here because the compile path crashed - a panicking test
# fails the suite rather than snapshotting. The compiler reports instead of panicking
# now, so they are snapshot entries (`corpus E1`, `corpus E2` in the CLI suite) and
# this script no longer mentions a Gleam panic.
#
# Bash rather than EYG because this has to start the real CLI process and, for one
# entry, `bun` on the emitted file; EYG has no effect that runs a program.
#
# The inputs are inline below, written to the scratch directory at check time -
# there is no fixture file to read (the corpus retired them: every other entry's
# input lives in its snapshot test and is echoed into its pin).
#
# Usage: spec/error_corpus/reproduce.sh [id ...]      (no ids: run all three)
# EYG=/path/to/eyg spec/error_corpus/reproduce.sh     (default: eyg on PATH)
#
# Each check is a property of today's output, not a byte-for-byte transcript, so the
# volatile parts of a stack trace do not make it flap. When a defect is fixed the
# property here has to be rewritten in the same commit - flapping is the point.
set -u

EYG="${EYG:-eyg}"
cd "$(dirname "$0")/../.." || exit 2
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
      # Was SILENT: a bare unpinned package reference "succeeded" with exit 0
      # and nothing said. The program performed no effect of its own, so the
      # rule for "the program produced nothing" reports it: a warning on the
      # one channel and a non-zero exit, so a script can notice.
      printf '@standard\n' >"$work/C7b.eyg"
      out=$("$EYG" run "$work/C7b.eyg" 2>&1); code=$?
      expect C7b 1 'warning: the program produced nothing' "$code" "$out"
      ;;
    D5)
      printf '@standard:3\n' >"$work/D5.eyg"
      out=$("$EYG" run "$work/D5.eyg" 2>&1); code=$?
      expect D5 1 'version undefined: @standard:3' "$code" "$out"
      ;;
    E3)
      # The stub is gone, so this entry pins both halves of what replaced it: the
      # emitted table says exactly what it performs and carries no placeholder
      # value (`Ask: (_) => 10` used to sit there, corpus `E3`), a program that
      # performs a label outside it is refused at compile time (what `E2` used to
      # reach as a raw `TypeError`), and `Log` - a label the table really does
      # perform - prints the value it was given when the emitted file runs.
      printf 'let boom = (x) -> { perform Log(x) } boom(1)\n' >"$work/E3.eyg"
      "$EYG" compile "$work/E3.eyg" >"$work/e3.mjs" 2>/dev/null
      if grep -qF '=> 10' "$work/e3.mjs"; then
        printf 'FAIL E3: the emitted table carries a stub value again\n'
        fails=$((fails + 1))
      fi
      if ! grep -qF 'const effects = {Alert: (x) => window.alert(x), Log: (x) => console.log(x)};' "$work/e3.mjs"; then
        printf 'FAIL E3: the emitted table no longer names what it performs\n'
        fails=$((fails + 1))
      fi
      out=$("$BUN" "$work/e3.mjs" 2>&1); code=$?
      expect E3 0 '1' "$code" "$out"
      out=$("$EYG" compile -c 'perform Ask(1)' 2>&1); code=$?
      expect E3 1 'Ask is not an effect this runtime compiles' "$code" "$out"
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
  ids="C7b D5 E3"
fi
for id in $ids; do
  run_entry "$id"
done

if [ "$fails" -gt 0 ]; then
  printf '%s of %s pinned entries drifted\n' "$fails" "$(echo $ids | wc -w)"
  exit 1
fi
printf 'all pinned entries match the recorded behaviour\n'
