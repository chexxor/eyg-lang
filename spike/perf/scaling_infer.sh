#!/usr/bin/env bash
# How inference and evaluation scale with program size, with no references
# involved, so the hub fetch is not part of the number.
#
#   ./spike/perf/scaling_infer.sh
#
# Each case is a chain of `let` bindings of the form:
#   let x0 = 1
#   let x1 = x0 + 1
#   ...
#   xN
set -u

med() {
  vals=()
  for _ in 1 2 3; do
    s=$(date +%s%N); "$@" >/dev/null 2>&1; e=$(date +%s%N)
    vals+=( $(( (e - s) / 1000000 )) )
  done
  printf '%s\n' "${vals[@]}" | sort -n | sed -n 2p
}

tmp=$(mktemp -d)
for n in 10 50 100 200 400; do
  {
    echo 'let x0 = 1'
    for i in $(seq 1 $((n - 1))); do echo "let x$i = x$((i - 1)) + 1"; done
    echo "x$((n - 1))"
  } > "$tmp/lets_$n.eyg"
done

printf '%-8s %-10s %-10s %-10s %-10s %s\n' nodes parse check run 'infer' 'eval'
for n in 10 50 100 200 400; do
  f="$tmp/lets_$n.eyg"
  p=$(med eyg parse "$f")
  c=$(med eyg check "$f")
  r=$(med eyg run "$f")
  printf '%-8s %-10s %-10s %-10s %-10s %s\n' "$n" "$p" "$c" "$r" "$((c - p))" "$((r - c))"
done
rm -rf "$tmp"
