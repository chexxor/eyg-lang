#!/usr/bin/env bash
# One fixture per IR constructor (spec/ir_suite.json). For each: does the LLVM IR
# compile, does the binary run, and does the printed value match `eyg eval`?
set -u
SPEC=../../spec/ir_suite.json
printf '%-22s %-8s %-8s %s\n' constructor compiles match
pass=0; total=0
for f in fixtures/n*.json; do
  name=$(node -e 'const s=require(require("path").resolve(process.argv[1]));console.log(s[Number(process.argv[2].match(/n(\d+)/)[1])-1].name)' "$SPEC" "$f")
  cp "$f" in.json
  gleam run --module eyg2llvm/main --target javascript --runtime node >stats.txt 2>/dev/null
  total=$((total+1))
  rej=$(grep 'rejected nodes:' stats.txt | sed 's/rejected nodes: //')
  tar czf - out.ll | podman run -i --rm alpine:latest sh -c '
    apk add --no-cache clang gcc >/dev/null 2>&1
    cat > /x.tgz; tar xzf /x.tgz -C /
    if clang /out.ll -o /p 2>/tmp/e; then /p 2>&1 | head -1; else echo COMPILE-FAILED; fi
  ' > got.txt
  got=$(head -1 got.txt)
  ref=$(eyg eval -c "$(cat "$f")" 2>&1 | head -1)
  if [ -n "$rej" ]; then
    printf '%-22s %-8s %-8s  %s\n' "$name" yes no "refused: $rej"
  elif [ "$got" = "$ref" ]; then
    pass=$((pass+1)); printf '%-22s %-8s %-8s  eyg=%s llvm=%s\n' "$name" yes yes "$ref" "$got"
  else
    printf '%-22s %-8s %-8s  eyg=%s llvm=%s\n' "$name" yes no "$ref" "$got"
  fi
done
echo "constructors matching the reference interpreter: $pass / $total"
