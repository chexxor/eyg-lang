#!/usr/bin/env bash
# Split the corpus result into: the spike refuses the node (by design) versus
# the lowering produced a different value (a bug or a semantic gap).
set -u
WABT=./node_modules/wabt/bin
refused=0; mismatch=0; agree=0
for f in fixtures/*.json; do
  cp "$f" in.json
  gleam run --module eyg2wasm/main --target javascript --runtime node > stats.txt 2>/dev/null
  $WABT/wat2wasm out.wat -o out.wasm 2>/dev/null
  rej=$(grep 'rejected nodes:' stats.txt | sed 's/rejected nodes: //' | tr -d '\r')
  got=$(node run.mjs out.wasm 2>&1 | tail -1)
  ref=$(eyg eval -c "$(cat "$f")" 2>&1 | head -1)
  if [ -n "$rej" ]; then
    refused=$((refused+1)); printf 'REFUSED %-6s %s\n' "$(basename $f .json)" "$rej"
  elif [ "$got" = "$ref" ]; then
    agree=$((agree+1))
  else
    mismatch=$((mismatch+1)); printf 'MISMATCH %-6s eyg=%s wasm=%s\n' "$(basename $f .json)" "$ref" "$got"
  fi
done
printf '\nagree=%d mismatch=%d refused=%d\n' $agree $mismatch $refused
