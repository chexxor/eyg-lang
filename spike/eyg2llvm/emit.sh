#!/usr/bin/env bash
# Emit LLVM IR for every fixture into ll/, and keep the per-fixture stats.
set -u
mkdir -p ll
for f in fixtures/*.json; do
  name=$(basename "$f" .json)
  cp "$f" in.json
  gleam run --module eyg2llvm/main --target javascript --runtime node >"ll/$name.stats" 2>/dev/null
  cp out.ll "ll/$name.ll"
done
echo "emitted $(ls ll/*.ll | wc -l) modules"
