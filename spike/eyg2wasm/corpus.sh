#!/usr/bin/env bash
# Differential run: every IR in the spec's evaluation suites goes through both
# the real interpreter and the WebAssembly spike.
set -u
WABT=./node_modules/wabt/bin
pass=0; fail=0; wat_fail=0; rejected=0
for f in fixtures/*.json; do
  name=$(basename "$f" .json)
  ref=$(eyg eval -c "$(cat "$f")" 2>&1 | head -1)
  cp "$f" in.json
  gleam run --module eyg2wasm/main --target javascript --runtime node > stats.txt 2>/dev/null
  rej=$(grep 'rejected nodes:' stats.txt | sed 's/rejected nodes: //')
  if [ -n "$rej" ]; then rejected=$((rejected+1)); fi
  if ! $WABT/wat2wasm out.wat -o out.wasm 2>/dev/null; then
    wat_fail=$((wat_fail+1)); continue
  fi
  got=$(node run.mjs out.wasm 2>&1 | tail -1)
  if [ "$got" = "$ref" ]; then pass=$((pass+1));
  else fail=$((fail+1)); printf 'DIFF %-6s eyg=%s | wasm=%s\n' "$name" "$ref" "$got"; fi
done
printf '\npass=%d diff=%d wat2wasm_fail=%d fixtures_with_rejected_nodes=%d total=%d\n' "$pass" "$fail" "$wat_fail" "$rejected" $((pass+fail+wat_fail))
