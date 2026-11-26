#!/bin/sh
# formal/lean/check_citations.sh - the cross-document line citations.
#
# The two reader documents quote Lean positions as `name` :NNNN. Those numbers are the ones
# most likely to go stale, because inserting a theorem shifts every line after it. This script
# re-derives them: every `name` :NNNN citation in the guide or in formal/README.md must point
# either at the line where that name is declared, or at a section header that names it (the
# reading order cites headers, and a header line is a legitimate thing to cite).
#
# It checks the *line numbers*, not the faithfulness of anything: a citation can be exact and
# the correspondence still be a cited reading. Exit 0 when every checkable citation agrees.

set -e
lean=formal/lean/Theorems.lean
docs="guides/understanding_the_formal_proof.md formal/README.md"

# `name` :NNNN in any of the shapes the documents use: `name` :123, `name` `:123`,
# `name` [`:123`](./lean/Theorems.lean). The gap between the name and the colon is at most
# four non-digit, non-backtick characters, so a citation cannot reach across a table cell.
pairs=$(grep -ohE '`[A-Za-z_][A-Za-z0-9_.]*`[^0-9]{0,4}:[0-9]{3,4}' $docs \
  | tr -d '`' | tr -s ' ' | sed 's/ :/:/')

bad=$(printf '%s\n' "$pairs" | awk -v lean="$lean" '
  BEGIN {
    n = 0
    while ((getline l < lean) > 0) {
      n++
      text[n] = l
      if (l ~ /^(theorem|def|abbrev|inductive|structure) /) {
        split(l, w, /[ (:{]/)
        if (!(w[2] in decl)) decl[w[2]] = n
      }
    }
    close(lean)
  }
  {
    split($0, p, ":"); name = p[1]; line = p[2] + 0
    if (!(name in decl)) next            # not a declaration name: nothing to check
    if (decl[name] == line) next         # points at the declaration
    if (text[line] ~ /^-\/!|^-\/ / && text[line] ~ name) next   # points at a header naming it
    print name " cites :" line ", declared at :" decl[name]
  }' | sort -u)

checked=$(printf '%s\n' "$pairs" | grep -c .)
if [ -n "$bad" ]; then
  printf '%s\n' "$bad"
  echo "STALE: $(printf '%s\n' "$bad" | grep -c .) of $checked name citations point at the wrong line"
  exit 1
fi
echo "OK citations: $checked name citations checked, 0 stale"
