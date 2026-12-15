#!/usr/bin/env bash
# Differential test: the same IR dag fed to the real EYG evaluator and to the
# WebAssembly spike. Any disagreement is a lowering bug, not a design finding.
set -u
WABT=./node_modules/wabt/bin
for f in fixtures/*.json; do
  name=$(basename "$f" .json)
  reference=$(eyg eval -c "$(cat "$f")" 2>&1)
  cp "$f" in.json
  gleam run --module eyg2wasm/main --target javascript --runtime node >/dev/null 2>&1
  if ! $WABT/wat2wasm out.wat -o out.wasm 2>/dev/null; then
    printf '%-14s wat2wasm FAILED\n' "$name"; continue
  fi
  got=$(node run.mjs out.wasm | tail -1)
  bytes=$(stat -c %s out.wasm)
  lines=$(wc -l < out.wat)
  printf '%-14s eyg=%-22s wasm=%-22s module=%5d bytes  wat=%5d lines\n' "$name" "$reference" "$got" "$bytes" "$lines"
done
