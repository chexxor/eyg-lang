#!/usr/bin/env bash
# Where the time of `eyg run` goes. Run from the repository root.
# Each line is the median of N runs of one command, so the differences isolate
# a stage: process start + parse, reference resolution, evaluation.
set -u
N=${1:-5}
t() {
  desc="$1"; shift
  a=()
  for i in $(seq 1 "$N"); do
    s=$(date +%s%N); "$@" >/dev/null 2>&1; e=$(date +%s%N); a+=( $(( (e-s)/1000000 )) )
  done
  printf '%-46s %6d ms\n' "$desc" "$(printf '%s\n' "${a[@]}" | sort -n | head -n $((N/2+1)) | tail -1)"
}
t "eval -c '1'                        (startup+parse)" eyg eval -c '1'
t "parse -c '1'"                      eyg parse -c '1'
t "eval -c 'let x = 1 in x'"          eyg eval -c 'let x = 1 in x'
t "eval -c '@standard.integer.add(1,2)'" eyg eval -c '@standard.integer.add(1, 2)'
t "eval -c 'let a=@standard.integer in let b=@standard.list in 1'" eyg eval -c 'let a = @standard.integer in let b = @standard.list in 1'
