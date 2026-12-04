#!/usr/bin/env bash
# Emit LLVM IR for every fixture into ll/, and keep the per-fixture stats.
#
# A fixture whose IR cannot be decoded writes no out.ll. Deleting out.ll before
# each run is what stops the previous fixture's module from being copied in its
# place, which is how the count of "modules emitted" came to be wrong.
set -u
mkdir -p ll
missing=0
for f in fixtures/*.json; do
  name=$(basename "$f" .json)
  cp "$f" in.json
  rm -f out.ll
  gleam run --module eyg2llvm/main --target javascript --runtime node >"ll/$name.stats" 2>/dev/null
  if [ -s out.ll ]; then
    cp out.ll "ll/$name.ll"
  else
    missing=$((missing + 1))
    rm -f "ll/$name.ll"
    echo "$name: no module emitted" >>missing.txt
  fi
done
echo "emitted $(ls ll/*.ll | wc -l) modules; $missing fixtures produced none"
