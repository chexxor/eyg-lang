#!/usr/bin/env bash
# Where the time goes when you run an EYG program.
#
#   ./spike/perf/split.sh [file]
#
# Three commands over the same source give the split:
#   eyg parse   lexing + parsing only
#   eyg check   parsing + type inference, nothing is evaluated
#   eyg run     parsing + inference + evaluation + effects
#
# Median of 5 runs, milliseconds. Run it from the directory that contains the
# program's input file; the default fixture is fixtures/solve.eyg in this
# directory.

set -u

median() {
  n=5
  vals=()
  for _ in $(seq "$n"); do
    s=$(date +%s%N)
    "$@" >/dev/null 2>&1
    e=$(date +%s%N)
    vals+=( $(( (e - s) / 1000000 )) )
  done
  printf '%s\n' "${vals[@]}" | sort -n | sed -n '3p'
}

here="$(cd "$(dirname "$0")" && pwd)"
file=${1:-$here/fixtures/solve.eyg}
cdir="$(dirname "$file")"

echo "file: $file"
echo "source lines: $(wc -l < "$file")"

parse=$(median eyg parse "$file")
check=$(median eyg check "$file")
run=$(cd "$cdir" && median eyg run "$file")

printf '%-14s %6s ms\n' "parse" "$parse"
printf '%-14s %6s ms  (inference = check - parse = %s ms)\n' "parse+infer" "$check" "$((check - parse))"
printf '%-14s %6s ms  (eval+effects = run - check = %s ms)\n' "run" "$run" "$((run - check))"

# Cost of a reference that is actually applied, measured against one that is not.
noop=$(median eyg eval -c '1')
unapplied=$(median eyg eval -c 'let a = @standard.integer in 1')
applied=$(median eyg eval -c '@standard.integer.add(1, 2)')
printf '%-14s %6s ms  (no reference)\n' "eval baseline" "$noop"
printf '%-14s %6s ms  (reference bound, never used)\n' "unapplied ref" "$unapplied"
printf '%-14s %6s ms  (reference applied)\n' "applied ref" "$applied"

# How many references the program contains.
refs=$(grep -oE '@[a-z.]+|import "[^"]+"' "$file" | sort -u | wc -l)
printf '%-14s %6s\n' "distinct refs" "$refs"
