#!/usr/bin/env bash
# One fixture per IR constructor (the 22 in spec/ir_suite.json). For each: does
# the LLVM IR compile, and does the printed value match `eyg eval`?
#
# clang is not on this host, so the whole batch is compiled in one container;
# bind mounts are refused, so the modules go in as a tar.
set -u
SPEC=../../spec/ir_suite.json
mkdir -p ctor
for f in fixtures/n*.json; do
  name=$(basename "$f" .json)
  cp "$f" in.json
  gleam run --module eyg2llvm/main --target javascript --runtime node >"ctor/$name.stats" 2>/dev/null
  cp out.ll "ctor/$name.ll"
done

tar czf - ctor | podman run -i --rm alpine:latest sh -c '
  apk add --no-cache clang gcc >/dev/null 2>&1
  cat > /x.tgz; tar xzf /x.tgz -C /
  for f in /ctor/*.ll; do
    name=$(basename "$f" .ll)
    if clang "$f" -o /p 2>/tmp/c.err; then
      printf "%s\t%s\n" "$name" "$(/p 2>&1)"
    else
      printf "%s\tCOMPILE-FAILED\n" "$name"
    fi
  done
' > ctor/results.tsv

pass=0; total=0
printf '%-24s %-8s %s\n' constructor match
for f in fixtures/n*.json; do
  name=$(basename "$f" .json)
  ctor_name=$(node -e 'const s=require(require("path").resolve(process.argv[1]));console.log(s[Number(process.argv[2].match(/n(\d+)/)[1])-1].name)' "$SPEC" "$f")
  got=$(grep "^$name	" ctor/results.tsv | cut -f2-)
  rej=$(grep 'rejected nodes:' "ctor/$name.stats" | sed 's/rejected nodes: //')
  ref=$(eyg eval -c "$(cat "$f")" 2>&1 | head -1)
  total=$((total+1))
  if [ -n "$rej" ]; then
    printf '%-24s %-8s  refused: %s\n' "$ctor_name" no "$rej"
  elif [ "$got" = "$ref" ]; then
    pass=$((pass+1)); printf '%-24s %-8s  %s\n' "$ctor_name" yes "$ref"
  else
    printf '%-24s %-8s  eyg=%s llvm=%s\n' "$ctor_name" no "$ref" "$got"
  fi
done
echo "constructors matching the reference interpreter: $pass / $total"
