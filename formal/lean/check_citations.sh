#!/bin/sh
# formal/lean/check_citations.sh - the cross-document line citations.
#
# The reader documents and the working note quote Lean positions as `name` :NNNN. Those numbers
# are the ones most likely to go stale, because inserting a theorem shifts every line after it.
# This script re-derives them: every `name` :NNNN citation in the guide, in formal/README.md or
# in notes/formal-proof-plan.md must point either at the line where that name is declared, or at
# a section header that names it (the reading order cites headers, and a header line is a
# legitimate thing to cite).
#
# A citation wrapped across two lines is invisible to a line-based grep, so the documents are
# first folded: a line ending in a closing backtick is joined to a following line that begins
# `:NNN`. Both documents keep their citations on one line in practice; the fold is the safety net.
#
# It checks the *line numbers*, not the faithfulness of anything: a citation can be exact and the
# correspondence still be a cited reading. Exit 0 when every checkable citation agrees.

set -e
lean=formal/lean/Theorems.lean
docs="guides/understanding_the_formal_proof.md formal/README.md notes/formal-proof-plan.md"

fold() {
  awk '
    NR == 1 { line = $0; next }
    {
      if (line ~ /`$/ && $0 ~ /^[[:space:]]*`?:[0-9][0-9][0-9]/) { sub(/^[[:space:]]*`?/, " ", $0); line = line $0 }
      else { print line; line = $0 }
    }
    END { print line }
  ' "$1"
}

# `name` :NNNN in any of the shapes the documents use: `name` :123, `name` `:123`,
# `name` [`:123`](./lean/Theorems.lean). The gap between the name and the colon is at most four
# non-digit, non-backtick characters, so a citation cannot reach across a table cell.
pairs=$(for f in $docs; do fold "$f"; done \
  | grep -ohE '`[A-Za-z_][A-Za-z0-9_.]*`[^0-9]{0,4}:[0-9]{3,4}' \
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
    if (text[line] ~ /^-\/!/ && text[line] ~ name) next   # points at a section header naming it
    print name " cites :" line ", declared at :" decl[name]
  }' | sort -u)

# the two notes quote the Lean file's own size in their prose and frontmatter. Those numbers are
# as stale-prone as a line citation, and nothing else reads them:
counts=$(sed -nE 's/.*Theorems\.lean \(([0-9]+) lines, ([0-9]+) theorems.*/\1 \2/p; s/.*lines and ([0-9]+) theorems.*/0 \1/p' \
  notes/formal-proof-plan.md notes/metatheory-class-dictionaries.md)
live_lines=$(wc -l < "$lean")
live_theorems=$(grep -c '^theorem ' "$lean")
live_citations=$(grep -c 'Mirrors ' "$lean")
badcounts=$(printf '%s\n' "$counts" | while read -r l t; do
  [ -z "$t" ] && continue
  if [ "$l" -gt 0 ] && [ "$l" != "$live_lines" ]; then
    echo "a note claims $l lines, the file has $live_lines"
  fi
  if [ "$t" != "$live_theorems" ]; then
    echo "a note claims $t theorems, the file has $live_theorems"
  fi
done)
if [ -n "$badcounts" ]; then
  printf '%s\n' "$badcounts"
  echo "STALE: a note quotes a Lean count that no longer matches the file"
  exit 1
fi

# pointers into the gate scripts themselves. The reader documents cite `check.sh:61` to say "this
# is the line that counts the citation lines". When a check moves and the citation does not, the
# page points a reader at the wrong line. The scripts mark the lines the documents may cite with a
# trailing `# @gate <name>`; a citation must land on a marked line, and every mark must be cited by
# at least one document, so the marked set is exactly the cited set.
pointers=$(for f in $docs; do fold "$f"; done \
  | grep -ohE '`(check\.sh|check_citations\.sh|census\.sh|check_corpus\.sh|check_obligations\.sh):[0-9]{1,4}' | tr -d '`' || true)
badpoint=$(mktemp)
while read -r p; do
  [ -n "$p" ] || continue
  script=${p%%:*}; line=${p##*:}; path=formal/lean/$script
  if [ ! -f "$path" ]; then echo "$p: $path is missing" >> "$badpoint"; continue; fi
  if ! sed -n "${line}p" "$path" | grep -qE '# @gate [a-z-]+[[:space:]]*$'; then
    echo "$p lands on a line with no @gate mark; $script marks its citable lines at $(grep -nE '# @gate [a-z-]+[[:space:]]*$' "$path" | cut -d: -f1 | tr '\n' ' ')" >> "$badpoint"
  fi
done <<EOF
$pointers
EOF
# every mark must be cited: an uncited mark is a line the gate thinks a reader will look for
# scanned over the scripts that carry citable marks; check_citations.sh's own prose about the
# mechanism is not a mark, so it is not in this list
for script in check.sh census.sh check_corpus.sh check_obligations.sh; do
  path=formal/lean/$script
  grep -nE '# @gate [a-z-]+[[:space:]]*$' "$path" 2>/dev/null | cut -d: -f1 | while read -r ln; do
    if ! printf '%s\n' "$pointers" | grep -qx "$script:$ln"; then
      echo "$script:$ln carries @gate but no reader document cites it" >> "$badpoint"
    fi
  done
done
pointer_count=$(printf '%s\n' "$pointers" | grep -c . || true)
if [ -s "$badpoint" ]; then
  sort -u "$badpoint"
  echo "STALE: a gate-script pointer in the reader documents no longer lands on the check it names"
  rm -f "$badpoint"
  exit 1
fi
rm -f "$badpoint"

# Citations into the class-dictionary guide. That guide is prose rewritten more often than the
# Lean file, so a line number into it is the least stable thing the reader documents quote. The
# rule: every `class_dictionaries.md:NNN` citation must point at a section header in the guide,
# and the sentence carrying it must name that header. A citation that lands mid-paragraph is a
# line the guide can move without anyone noticing, which is exactly what this gate refuses.
guide=guides/class_dictionaries.md
badguide=$(for f in $docs; do fold "$f"; done | awk -v guide="$guide" '
  BEGIN { while ((getline g < guide) > 0) { n++; head[n] = g } close(guide) }
  { buf = buf $0 " " }
  END {
    tag = "class_dictionaries.md:"
    pos = 1
    while ((r = index(substr(buf, pos), tag)) > 0) {
      start = pos + r - 1
      rest = substr(buf, start + length(tag))
      m = 0
      while (m < length(rest) && substr(rest, m + 1, 1) >= "0" && substr(rest, m + 1, 1) <= "9") m++
      ln = substr(rest, 1, m) + 0
      pre = substr(buf, (start > 400 ? start - 400 : 1), 400)
      if (head[ln] == "") print "class_dictionaries.md:" ln " cites a line the guide does not have"
      else if (head[ln] !~ /^#/) print "class_dictionaries.md:" ln " (" head[ln] ") is not a section header"
      else {
        t = head[ln]; sub(/^#+ /, "", t)
        if (index(pre, t) == 0) print "class_dictionaries.md:" ln " is the header \"" t "\" but the citing sentence does not name it"
      }
      pos = start + length(tag) + m
    }
  }')
if [ -n "$badguide" ]; then
  printf '%s\n' "$badguide"
  echo "STALE: a line citation into guides/class_dictionaries.md no longer lands on the section it names"
  exit 1
fi
guide_cites=$(for f in $docs; do fold "$f"; done | grep -ohE 'class_dictionaries\.md:[0-9]+' | grep -c . || true)

# the corpus gate's summary lines, quoted by the reader documents, must be what the gate
# actually prints right now. A fixture added or removed changes the count, and the page must change
# with it. Every line the gate prints that states a number is checked, so a probe added to either
# half of the corpus cannot be quietly dropped from the prose.
corpus_out=$(sh formal/lean/check_corpus.sh) || { echo "STALE: the corpus gate does not pass, so nothing it quotes can be confirmed"; exit 1; }
corpus_lines=$(printf '%s\n' "$corpus_out" | grep -E '^(report kinds covered by the corpus: |idempotence: |OK corpus: |unifier functions pinned by the probes: |unifier arms exercised by the probes: |OK unifier: )')
badcorpus=$( {
  [ -n "$corpus_lines" ] || echo "check_corpus.sh prints no summary line"
  for f in guides/understanding_the_formal_proof.md formal/README.md; do
    while IFS= read -r line; do
      grep -qF "$line" "$f" || echo "$f does not quote the line the corpus gate prints: $line"
    done <<EOF
$corpus_lines
EOF
  done
} )
if [ -n "$badcorpus" ]; then
  printf '%s\n' "$badcorpus"
  echo "STALE: a corpus number quoted by the reader documents is not what check_corpus.sh prints"
  exit 1
fi

# Which commands can reach the class pass, and whether the prose still says so. The pass is
# reached through `opt_in.program`, so the set of commands that can run it is whatever calls
# that function - it is not a sentence someone remembers. A page that still says "only
# elaborate runs the pass" describes a branch that no longer exists, and that is precisely the
# kind of sentence that invites a wrong reading of what the proof covers. Both directions are
# checked: every command the source wires is named in the guide, and the stale claim is
# refused wherever it appears.
reach=$(grep -rl 'opt_in\.program' packages/gleam_cli/src/eyg/cli | sed 's#.*/##; s#\.gleam$##' | sort)
badreach=$(mktemp)
for c in $reach; do
  grep -q "eyg $c" guides/class_dictionaries.md || echo "guides/class_dictionaries.md never names eyg $c, which calls opt_in.program" >> "$badreach"
done
for f in README.md guides/syntax.md guides/class_dictionaries.md guides/understanding_the_formal_proof.md; do
  grep -q -- '--classes' "$f" || echo "$f does not name the --classes flag that gates the pass" >> "$badreach"
  if grep -qE 'Nothing else calls the pass|Only .eyg elaborate. runs (that|the) pass|not wired to the pass|pass runs only under .eyg elaborate' "$f"; then
    echo "$f claims the pass is reachable from elaborate alone, which the source contradicts" >> "$badreach"
  fi
done
if [ -s "$badreach" ]; then
  sort -u "$badreach"
  echo "STALE: the prose about which commands run the class pass disagrees with the source"
  rm -f "$badreach"
  exit 1
fi
rm -f "$badreach"
reach_count=$(printf '%s\n' "$reach" | grep -c .)

# Gleam source lines quoted in the reader documents, of the shape
#   # packages/.../file.gleam:122:  the text of line 122
# That is a claim about one specific line of one specific file, and until now nothing read it.
# The gate re-reads the file and compares, trimmed.
quotes=$(for f in $docs; do fold "$f"; done | grep -E '^[[:space:]]*# *[A-Za-z0-9_/.-]+\.gleam:[0-9]+: ' || true)
badquote=$(mktemp)
quote_count=0
while IFS= read -r q; do
  [ -n "$q" ] || continue
  body=$(printf '%s' "$q" | sed 's/^[[:space:]]*# //')
  path=${body%%:*}
  rest=${body#*:}
  n=${rest%%:*}
  text=${rest#*:}
  quote_count=$((quote_count + 1))
  if [ ! -f "$path" ]; then echo "$q names a file that is not in the tree" >> "$badquote"; continue; fi
  actual=$(sed -n "${n}p" "$path")
  a=$(printf '%s' "$actual" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  b=$(printf '%s' "$text" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
  [ "$a" = "$b" ] || echo "$path:$n is quoted as \"$b\" but the file reads \"$a\"" >> "$badquote"
done <<EOF
$quotes
EOF
if [ -s "$badquote" ]; then
  sort -u "$badquote"
  echo "STALE: a Gleam source line quoted in the reader documents is not the line the file has"
  rm -f "$badquote"
  exit 1
fi
rm -f "$badquote"

# Bare citations into Gleam source, `path/file.gleam:NNN` or `:NNN-MMM`. They quote no text, so
# the gate cannot check what the line says; it checks that the path resolves to exactly one
# file in the tree and that the cited line is inside it.
gitfiles=$(git ls-files 'packages/*/*.gleam')
badpath=$(mktemp)
path_count=0
for c in $(for f in $docs; do fold "$f"; done | grep -ohE '[A-Za-z0-9_/.-]+\.gleam:[0-9]+(-[0-9]+)?' | sort -u); do
  p=${c%:*}
  spec=${c##*.gleam:}
  file=$(printf '%s\n' "$gitfiles" | awk -v p="$p" '$0 == p || $0 ~ "/" p "$"' | head -1)
  matches=$(printf '%s\n' "$gitfiles" | awk -v p="$p" '$0 == p || $0 ~ "/" p "$"' | grep -c .)
  if [ "$matches" = "0" ]; then echo "$c names a Gleam file that is not in the tree" >> "$badpath"; continue; fi
  if [ "$matches" -gt 1 ]; then echo "$c is ambiguous: $matches files match the cited path" >> "$badpath"; continue; fi
  path_count=$((path_count + 1))
  lines=$(wc -l < "$file")
  first=${spec%%-*}; last=${spec##*-}
  if [ "$first" -lt 1 ] || [ "$last" -gt "$lines" ]; then
    echo "$c cites line $spec of $file, which has $lines lines" >> "$badpath"
  fi
done
if [ -s "$badpath" ]; then
  sort -u "$badpath"
  echo "STALE: a citation into Gleam source points outside the file it names"
  rm -f "$badpath"
  exit 1
fi
rm -f "$badpath"

# the coverage-boundary block the reader documents quote must be the live output of
# formal/lean/census.sh, not a remembered copy of it. Both directions: a line the gate prints and
# the page does not quote is a fact the reader never sees; a line the page quotes and the gate no
# longer prints is a fact that stopped being true.
census=$(sh formal/lean/census.sh)
census_dir=$(mktemp -d)
census_core=$census_dir/core; census_all=$census_dir/all
guide_block=$census_dir/guide; readme_block=$census_dir/readme
printf '%s\n' "$census" | sed -n '/^mirrored Gleam files/,/^inference\/levels_j/p' > "$census_core"
printf '%s\n' "$census" | sed -n '/^  blob sha current:/,/^inference\/levels_j/p' > "$census_all"
sed -n '/^mirrored Gleam files/,/^inference\/levels_j/p' guides/understanding_the_formal_proof.md > "$guide_block"
sed -n '/^  blob sha current:/,/^inference\/levels_j/p' formal/README.md > "$readme_block"
census_lines=$(grep -c . "$census_all")
badcensus=$( {
  [ -s "$census_core" ] || echo "census.sh prints no coverage boundary block"
  [ -s "$guide_block" ] || echo "the guide quotes no coverage boundary block"
  [ -s "$readme_block" ] || echo "formal/README.md quotes no coverage boundary block"
  cmp -s "$census_core" "$guide_block" || echo "the guide's coverage block differs from census.sh in $(diff "$census_core" "$guide_block" | grep -c '^[<>]') lines"
  cmp -s "$census_all" "$readme_block" || echo "formal/README.md's coverage block differs from census.sh in $(diff "$census_all" "$readme_block" | grep -c '^[<>]') lines"
} )
if [ -n "$badcensus" ]; then
  printf '%s\n' "$badcensus"
  echo "STALE: a coverage-boundary number in the reader documents does not match census.sh"
  rm -rf "$census_dir"
  exit 1
fi
rm -rf "$census_dir"

# the reader documents state the Lean file's own size, theorem count and block boundaries in
# prose. Line citations of the form `name` :NNNN are re-derived above; a sentence like "the whole
# development: 3059 lines, 88 theorems" or a table row `| Group C | :2290 | 24 |` is not a name
# citation, so nothing else reads it. Every such number is re-derived here against the file.
docbad=$(awk -v lean="$lean" -v lines="$live_lines" -v thms="$live_theorems" -v cites="$live_citations" '
  function nextnum() {
    if (match(rest, /[0-9]+/)) { v = substr(rest, RSTART, RLENGTH) + 0; rest = substr(rest, RSTART + RLENGTH); return v }
    return -1
  }
  BEGIN {
    n = 0
    while ((getline l < lean) > 0) {
      n++
      head[n] = (l ~ /^\/-! /)
      if (l ~ /^def /) nd++
      if (l ~ /^inductive /) ni++
      if (l ~ /^theorem /) nt++
    }
    close(lean)
  }
  {
    if (match($0, /whole development: [0-9]+ lines, [0-9]+ theorems/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum(); b = nextnum()
      if (a != lines) print FILENAME ": says the mirror has " a " lines, the file has " lines
      if (b != thms) print FILENAME ": says the mirror has " b " theorems, the file has " thms
    }
    if (match($0, /^[0-9]+ theorems, in the blocks the file itself is written in/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum()
      if (a != thms) print FILENAME ": says " a " theorems in the blocks, the file has " thms
    }
    if (match($0, /The file is [0-9]+ lines and holds [0-9]+ `def`s, [0-9]+ `inductive` declarations and [0-9]+ `theorem`s/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum(); b = nextnum(); c = nextnum(); d = nextnum()
      if (a != lines) print FILENAME ": says the file is " a " lines, it has " lines
      if (b != nd) print FILENAME ": says " b " defs, the file has " nd
      if (c != ni) print FILENAME ": says " c " inductives, the file has " ni
      if (d != nt) print FILENAME ": says " d " theorems, the file has " nt
    }
    if (match($0, /installed and [0-9]+ theorems are/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum()
      if (a != thms) print FILENAME ": says " a " theorems are checked, the file has " thms
    }
    if (match($0, /OK formal\/lean: [0-9]+ theorems, [0-9]+ #print axioms lines, [0-9]+ citation lines/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum(); b = nextnum(); c = nextnum()
      if (a != thms) print FILENAME ": quotes " a " theorems, the gate counts " thms
      if (b != thms) print FILENAME ": quotes " b " #print axioms lines for " thms " theorems"
      if (c != cites) print FILENAME ": quotes " c " citation lines, the file has " cites
    }
    if (match($0, /[0-9]+ lines \/ [0-9]+ theorems quoted by the notes/)) {
      rest = substr($0, RSTART, RLENGTH)
      a = nextnum(); b = nextnum()
      if (a != lines) print FILENAME ": quotes " a " lines, the file has " lines
      if (b != thms) print FILENAME ": quotes " b " theorems, the file has " thms
    }
  }
' formal/README.md guides/understanding_the_formal_proof.md notes/formal-proof-plan.md notes/metatheory-class-dictionaries.md) # @gate document-counts
if [ -n "$docbad" ]; then
  printf '%s\n' "$docbad"
  echo "STALE: a reader document quotes a count of the Lean file that is not the file's count"
  exit 1
fi

# the block table in formal/README.md: each row's start line must be a `/-!` section header in
# the mirror, and each row's theorem count must be what the file has between that header and the
# next row's start. The rows are read in document order; their starts must be increasing and must
# account for every theorem in the file.
blockbad=$(awk -v lean="$lean" '
  BEGIN {
    n = 0
    while ((getline l < lean) > 0) { n++; head[n] = (l ~ /^\/-! /); th[n] = (l ~ /^theorem /) }
    close(lean)
  }
  /^\| [^|]* \| \[`?:[0-9]+`?\]\(\.\/lean\/Theorems\.lean\) \| [0-9]+ \|/ {  # @gate block-table
    split($0, f, "|")
    s = f[3]; gsub(/[^0-9]/, "", s)
    c = f[4]; gsub(/[^0-9]/, "", c)
    m++
    start[m] = s + 0
    count[m] = c + 0
  }
  END {
    for (i = 1; i <= m; i++) {
      if (!head[start[i]]) print "row " i " starts at " start[i] ", which is not a section header in the mirror"
      hi = (i < m ? start[i + 1] - 1 : n)
      k = 0
      for (j = start[i]; j <= hi; j++) if (th[j]) k++
      if (k != count[i]) print "row " i " (:" start[i] ") claims " count[i] " theorems, the file has " k " between :" start[i] " and :" (i < m ? start[i + 1] - 1 : n)
    }
  }
' formal/README.md) # @gate block-table
if [ -n "$blockbad" ]; then
  printf '%s\n' "$blockbad"
  echo "STALE: the block table in formal/README.md no longer matches the shape of the mirror"
  exit 1
fi

# the obligation gate's summary line, quoted by the reader documents, must be what it prints
# now: a tag removed from the header, or a check removed from the script, changes the line.
oblig_out=$(sh formal/lean/check_obligations.sh) || { echo "STALE: the obligation gate does not pass, so nothing it quotes can be confirmed"; exit 1; }
oblig_ok=$(printf '%s\n' "$oblig_out" | grep -m1 '^OK obligations: ')
badaudit2=$( {
  [ -n "$oblig_ok" ] || echo "check_obligations.sh prints no OK obligations line"
  for f in formal/README.md guides/understanding_the_formal_proof.md; do
    grep -qF "$oblig_ok" "$f" || echo "$f does not quote the obligation line the gate prints"
  done
} )
if [ -n "$badaudit2" ]; then
  printf '%s\n' "$badaudit2"
  echo "STALE: the obligation count quoted by the reader documents is not what check_obligations.sh reports"
  exit 1
fi

# the audit-trail gate's summary line, quoted by formal/README.md, must be what it prints now.
audit_out=$(sh formal/lean/check_audit.sh) || { echo "STALE: the audit trail gate does not pass, so nothing it quotes can be confirmed"; exit 1; }
audit_ok=$(printf '%s\n' "$audit_out" | grep -m1 '^OK audit: ')
badaudit=$( {
  [ -n "$audit_ok" ] || echo "check_audit.sh prints no OK audit line"
  grep -qF "$audit_ok" formal/README.md || echo "formal/README.md does not quote the audit-trail line the gate prints"
} )
if [ -n "$badaudit" ]; then
  printf '%s\n' "$badaudit"
  echo "STALE: the audit trail quoted in formal/README.md is not what check_audit.sh reports"
  exit 1
fi

corpus_count=$(printf '%s\n' "$corpus_lines" | grep -c .)
checked=$(printf '%s\n' "$pairs" | grep -c .)
if [ -n "$bad" ]; then
  printf '%s\n' "$bad"
  echo "STALE: $(printf '%s\n' "$bad" | grep -c .) of $checked name citations point at the wrong line"
  exit 1
fi
ok_line="OK citations: $checked name citations checked, 0 stale, $live_lines lines / $live_theorems theorems quoted by the notes and confirmed, $pointer_count gate-script pointers landing on their @gate line, $guide_cites guide line citations anchored to a named section header, $census_lines coverage-boundary lines quoted verbatim by both reader documents, $corpus_count corpus output lines quoted verbatim by both reader documents, 1 audit-trail line quoted verbatim by formal/README.md, $quote_count quoted Gleam source lines re-read from the file, $path_count Gleam path citations resolved in range, $reach_count commands that reach the class pass named in the guide"
grep -qF "$ok_line" formal/README.md || { echo "formal/README.md quotes a result of this gate that is not the current one"; exit 1; }
echo "$ok_line"
