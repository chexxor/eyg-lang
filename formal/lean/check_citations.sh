#!/bin/sh
# formal/lean/check_citations.sh - the cross-document line citations.
#
# The two reader documents quote Lean declarations as `name` :NNNN. Those numbers are the
# ones most likely to go stale, because inserting a theorem shifts every line after it.
# This script re-derives them: every `name` :NNNN citation in the guide or in formal/README.md
# must point at the line where that name is actually declared in Theorems.lean.
#
# It checks the *line numbers*, not the faithfulness of anything: a citation can be exact and
# the correspondence still be a cited reading. Exit 0 when every checkable citation agrees.

set -e
lean=formal/lean/Theorems.lean
docs="guides/understanding_the_formal_proof.md formal/README.md"

# declarations: "name line"
decls=$(grep -nE '^(theorem|def|abbrev|inductive|structure) ' "$lean" \
  | sed 's/:/ /' | awk '{print $2" "$1}')

# citations: "name line", from `name` :NNNN and `name` | :NNNN shapes
pairs=$(grep -ohE '`[A-Za-z_][A-Za-z0-9_.]*`[^|`]{0,3}:[0-9]{3,4}' $docs \
  | tr -d '`' | tr -s ' ' | sed 's/ :/:/')

bad=$( { echo "$decls"; echo "--"; echo "$pairs"; } | awk '
  $1 == "--" { mode = 1; next }
  mode == 0  { line[$1] = $2; next }
  { split($0, p, ":"); n = p[1]; l = p[2] + 0
    if (n in line && line[n] != l) print n " cites :" l ", declared at :" line[n] }' | sort -u)

checked=$(printf '%s\n' "$pairs" | grep -c .)
if [ -n "$bad" ]; then
  printf '%s\n' "$bad"
  echo "STALE: $(printf '%s\n' "$bad" | grep -c .) of $checked name citations point at the wrong line"
  exit 1
fi
echo "OK citations: $checked name citations checked, 0 stale"
