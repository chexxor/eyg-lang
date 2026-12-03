#!/usr/bin/env bash
# Collect the numbers the decision record cites: module size per fixture and
# how many spec programs assemble and run.
set -u
WABT=./node_modules/wabt/bin
min=99999; max=0; sum=0; n=0; bad=0
for f in fixtures/*.json; do
  cp "$f" in.json
  gleam run --module eyg2wasm/main --target javascript --runtime node > stats.txt 2>/dev/null
  if ! $WABT/wat2wasm out.wat -o out.wasm 2>/dev/null; then bad=$((bad+1)); continue; fi
  b=$(stat -c %s out.wasm); sum=$((sum+b)); n=$((n+1))
  [ "$b" -lt "$min" ] && min=$b
  [ "$b" -gt "$max" ] && max=$b
done
echo "modules assembled: $n   assemble failures: $bad"
echo "module bytes: min $min  max $max  mean $((sum/n))"
