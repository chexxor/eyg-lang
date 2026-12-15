#!/usr/bin/env bash
# Differential run: every fixture goes through the LLVM backend (clang, inside a
# container, because clang is not installed on this host) and through the shipped
# interpreter. Writes results.tsv, then classifies.
set -u
tar czf - ll | podman run -i --rm alpine:latest sh -c '
  apk add --no-cache clang llvm gcc >/dev/null 2>&1
  cat > /x.tgz
  tar xzf /x.tgz -C /
  for f in /ll/*.ll; do
    name=$(basename "$f" .ll)
    if clang "$f" -o /p 2>/tmp/c.err; then
      size=$(stat -c %s /p)
      out=$(/p 2>&1 | head -1)
      printf "%s\t%s\t%s\n" "$name" "$out" "$size"
    else
      printf "%s\tCOMPILE-FAILED\t0\n" "$name"
    fi
  done
' >results.tsv
agree=0
mismatch=0
refused=0
failed=0
while IFS=$'\t' read -r name got size; do
  ref=$(eyg eval -c "$(cat "fixtures/$name.json")" 2>&1 | head -1)
  rej=$(grep 'rejected nodes:' "ll/$name.stats" | sed 's/rejected nodes: //')
  if [ -n "$rej" ]; then
    refused=$((refused + 1))
    printf 'REFUSED %-8s %s\n' "$name" "$rej"
  elif [ "$got" = "$ref" ]; then
    agree=$((agree + 1))
  elif [ "$got" = "COMPILE-FAILED" ]; then
    failed=$((failed + 1))
    printf 'FAILED  %-8s\n' "$name"
  else
    mismatch=$((mismatch + 1))
    printf 'MISMATCH %-7s eyg=%s llvm=%s\n' "$name" "$ref" "$got"
  fi
done <results.tsv
printf '\nagree=%d mismatch=%d refused=%d compile-failed=%d total=%d\n' "$agree" "$mismatch" "$refused" "$failed" "$((agree + mismatch + refused + failed))"
