#!/usr/bin/env bash
# The stray-ref hook's scenarios, in a throwaway repository: a nested
# refs/heads/refs/... creation is refused and writes nothing, legitimate
# creation passes, deletion of a stray ref passes, and the per-update cost
# is measured with and without the hook. Run: bin/agent/ref-hook-test.sh
#
# The scenarios need the repository's own hook source, not an installed
# hook, so the test never touches the live .git/hooks directory.
set -u

here=$(cd "$(dirname "$0")" && pwd)
hook_src=$here/hooks/reference-transaction

repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT

git init -q "$repo"
git -C "$repo" -c user.email=hook@test -c user.name=hook commit -q --allow-empty -m seed
sha=$(git -C "$repo" rev-parse HEAD)

# A stray nested ref to delete later: created before the hook is installed,
# because the hook refuses its creation by design.
git -C "$repo" update-ref refs/heads/refs/heads/stray "$sha"

cp "$hook_src" "$repo/.git/hooks/reference-transaction"
chmod +x "$repo/.git/hooks/reference-transaction"

pass=0
fail=0
check() {
  label=$1
  expect=$2
  actual=$3
  if [ "$expect" = "$actual" ]; then
    pass=$((pass + 1))
    echo "PASS  $label"
  else
    fail=$((fail + 1))
    echo "FAIL  $label (expected $expect, got $actual)"
  fi
}

# 1. The stray pattern is refused, the refusal names the ref, and nothing
#    is written: `git branch -f refs/heads/nested <sha>` is the exact shape
#    both sightings used.
out=$(git -C "$repo" branch -f refs/heads/nested "$sha" 2>&1)
rc=$?
# git exits 128 (fatal) when a hook aborts the transaction; any non-zero
# exit is the refusal.
case "$rc" in
0) rc_state=zero ;;
*) rc_state=nonzero ;;
esac
check "nested creation refused" "nonzero" "$rc_state"
case "$out" in
*"ref-hook: refusing refs/heads/refs/heads/nested"*) said=yes ;;
*) said=no ;;
esac
check "refusal names the ref" "yes" "$said"
if git -C "$repo" rev-parse --verify --quiet refs/heads/refs/heads/nested >/dev/null; then
  written=yes
else
  written=no
fi
check "no nested ref written" "no" "$written"

# 2. Legitimate creation by short name passes.
git -C "$repo" branch -f legit "$sha"
check "short-name creation passes" "0" "$?"

# 3. Legitimate creation by full ref name passes.
git -C "$repo" update-ref refs/heads/full "$sha"
check "full-ref creation passes" "0" "$?"

# 4. Deleting a stray nested ref passes - cleanup keeps working.
git -C "$repo" update-ref -d refs/heads/refs/heads/stray
check "stray deletion passes" "0" "$?"
if git -C "$repo" rev-parse --verify --quiet refs/heads/refs/heads/stray >/dev/null; then
  left=yes
else
  left=no
fi
check "stray ref gone" "no" "$left"

# 5. An ordinary commit with the hook installed passes: the branch ref and
#    HEAD move in one transaction the hook must not touch.
git -C "$repo" -c user.email=hook@test -c user.name=hook commit -q --allow-empty -m with-hook
check "commit passes with the hook" "0" "$?"

# 6. Cost: 100 ref updates with the hook, then without. The hook runs once
#    per transaction state (preparing, prepared, committed), so the delta is
#    three short-lived shells per update.
n=100
start=$(date +%s%N)
for i in $(seq -w 0 $((n - 1))); do
  git -C "$repo" update-ref "refs/heads/cost$i" "$sha"
done
with_hook=$(($(date +%s%N) - start))

rm "$repo/.git/hooks/reference-transaction"

start=$(date +%s%N)
for i in $(seq -w 0 $((n - 1))); do
  git -C "$repo" update-ref "refs/heads/nohook$i" "$sha"
done
no_hook=$(($(date +%s%N) - start))

echo "cost: $n updates with hook $((with_hook / n / 1000000)) ms each; without $((no_hook / n / 1000000)) ms each (integer ms)"

echo "$pass passed, $fail failed"
[ "$fail" = "0" ]