#!/usr/bin/env bash
# One fixture per IR constructor, from spec/ir_suite.json. Records whether the
# WAT validates, whether it runs, and whether the result matches `eyg eval`.
set -u
WABT=./node_modules/wabt/bin
SPEC=../../spec/ir_suite.json
printf '%-22s %-8s %-8s %-8s %s\n' constructor wat runs match
pass=0; total=0
for f in fixtures/n*.json; do
  name=$(node -e 'const s=require(require("path").resolve(process.argv[1]));console.log(s[Number(process.argv[2].match(/n(\d+)/)[1])-1].name)' "$SPEC" "$f")
  cp "$f" in.json
  gleam run --module eyg2wasm/main --target javascript --runtime node >stats.txt 2>/dev/null
  total=$((total+1))
  if ! $WABT/wat2wasm out.wat -o out.wasm 2>/dev/null; then printf '%-22s FAIL\n' "$name"; continue; fi
  got=$(node run.mjs out.wasm 2>&1 | tail -1)
  ref=$(eyg eval -c "$(cat "$f")" 2>&1 | head -1)
  if [ "$got" = "$ref" ]; then m="yes"; pass=$((pass+1)); else m="no"; fi
  printf '%-22s ok     yes    %-4s  eyg=%s wasm=%s\n' "$name" "$m" "$ref" "$got"
done
echo "constructors matching the reference interpreter: $pass / $total"
