#!/bin/sh
# formal/lean/check_audit.sh - the audit trail is in the repository, not in a session.
#
# notes/mirror-seam-audit.md is the register of everything the mirror-seam audit found. Its
# claims ("recall 2/2", "every citation 1-70 was reached", "0 of 9 open") are only inspectable
# if the runs that produced them are in the tree. They are, under formal/lean/audit/. This
# script checks four things:
#
#   1. every run the digest lists has a transcript, and that transcript's sha256 is the one
#      the digest records, so the trail cannot be quietly edited;
#   2. the packets cover every `Mirrors` citation of the live Theorems.lean - the count is
#      read from the file, never typed here, so a citation added to the mirror makes an
#      incomplete audit fail instead of silently passing;
#   3. every finding in the register is reported by some transcript, with the kind and
#      severity that transcript gave it;
#   4. every finding a transcript reports is in the register - a finding that was found and
#      never dispositioned is the failure mode this whole file exists to prevent.
#
# Run: sh formal/lean/check_audit.sh

set -u

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$here" || { echo "FAIL cannot cd to $here"; exit 1; }

audit=audit
fail() { echo "FAIL $1"; exit 1; }
say() { printf '%-42s %s\n' "$1" "$2"; }

[ -f "$audit/digest.tsv" ] || fail "$audit/digest.tsv is missing: the trail needs a digest of every run"
[ -f "$audit/README.md" ] || fail "$audit/README.md is missing: the trail needs its own explanation"
[ -f "$audit/prompts/prompt-A.txt" ] || fail "$audit/prompts/prompt-A.txt is missing (role A's prompt)"
[ -f "$audit/prompts/prompt-B.txt" ] || fail "$audit/prompts/prompt-B.txt is missing (role B's prompt)"

rows=$(tail -n +2 "$audit/digest.tsv")
[ -n "$rows" ] || fail "$audit/digest.tsv has no rows"

# --- 1. the digest and the transcripts agree
badsha=$(printf '%s\n' "$rows" | while IFS= read -r row; do
  packet=$(printf '%s' "$row" | cut -f1)
  path=$(printf '%s' "$row" | cut -f5)
  sha=$(printf '%s' "$row" | cut -f6)
  [ -f "$audit/$path" ] || { echo "$packet: transcript $audit/$path does not exist"; continue; }
  [ -s "$audit/$path" ] || { echo "$packet: transcript $audit/$path is empty"; continue; }
  live=$(sha256sum "$audit/$path" | cut -d' ' -f1)
  [ "$live" = "$sha" ] || echo "$packet: $path sha is $live, the digest records $sha"
done
)
[ -z "$badsha" ] || { printf '%s\n' "$badsha"; fail "the audit digest does not match the transcripts it indexes"; }
say "digest rows / shas that match" "$(printf '%s\n' "$rows" | grep -c .) / $(printf '%s\n' "$rows" | grep -c .)"

packet_files=$(printf '%s\n' "$rows" | grep -E '^[AB][0-9]+' | cut -f5 | sed "s|^|$audit/|")
packets=$(printf '%s\n' "$packet_files" | grep -c .)
bytes=$(printf '%s\n' "$packet_files" | xargs wc -c | tail -1 | awk '{print $1}')
say "audit packets / transcript bytes" "$packets / $bytes"

# --- 2. coverage of every citation, derived from the live mirror
citations=$(grep -c 'Mirrors ' Theorems.lean)
[ "$citations" -gt 0 ] || fail "Theorems.lean has no Mirrors citations to audit"
cover=$(awk -F'\t' '
  NR == 1 { next }
  $1 ~ /^[AB][0-9]+$/ {
    role = substr($1, 1, 1)
    if ($3 > $4) { print "packet " $1 " range " $3 "-" $4 " is backwards"; exit 1 }
    for (i = $3; i <= $4; i++) {
      k = role " " i
      if (k in seen) { print "citation " i " is covered twice by role " role; exit 1 }
      seen[k] = 1
    }
  }
  END {
    for (i = 1; i <= max; i++) {
      if (!("A " i in seen)) { print "role A never reaches citation " i; exit 1 }
      if (!("B " i in seen)) { print "role B never reaches citation " i; exit 1 }
    }
  }
' "$audit/digest.tsv" max="$citations")
[ -z "$cover" ] || { printf '%s\n' "$cover"; fail "the audit does not cover every citation of the mirror"; }
say "citation coverage (both roles)" "1-$citations, no gap, no overlap"

# --- 3 and 4. the register and the transcripts are the same set of findings
register=$(CDPATH= cd -- "$here/../.." && pwd)/notes/mirror-seam-audit.md
[ -f "$register" ] || fail "notes/mirror-seam-audit.md is missing (the findings register)"

# one line per finding, as the register states it: id | kind | severity
register_findings=$(awk '
  function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
  /^- `#[0-9]+ \|/ {
    line = $0
    sub(/^- `#/, "", line)
    sub(/`$/, "", line)
    split(line, f, "|")
    print trim(f[1]) " " trim(f[2]) " " trim(f[3])
  }
' "$register" | sort -n)
transcript_findings=$(printf '%s\n' "$packet_files" | xargs awk '
  function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
  /^FINDING #[0-9]+ \|/ || /^OBL #[0-9]+ NOT COVERED \|/ {
    line = $0
    sub(/^(FINDING #|OBL #)/, "", line)
    sub(/ NOT COVERED/, "", line)
    split(line, f, "|")
    kind = ""; sev = ""
    for (i = 2; i <= length(f); i++) {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", f[i])
      if (f[i] ~ /^kind /) kind = substr(f[i], 6)
      if (f[i] ~ /^severity /) sev = substr(f[i], 10)
    }
    print trim(f[1]) " " kind " " sev
  }
' | sort -n -k1)

untraced=$(printf '%s\n' "$register_findings" | while read -r id rest; do
  printf '%s\n' "$transcript_findings" | grep -q "^$id " || echo "$id"
done)
[ -z "$untraced" ] || fail "findings in the register that no transcript reports: $(printf '%s\n' "$untraced" | tr '\n' ' ')"

orphan=$(printf '%s\n' "$transcript_findings" | while read -r id rest; do
  printf '%s\n' "$register_findings" | grep -q "^$id " || echo "$id"
done)
[ -z "$orphan" ] || fail "a transcript reports finding(s) the register does not list: $(printf '%s\n' "$orphan" | tr '\n' ' ')"

tmpf=$here/audit/.found.tmp; tmpr=$here/audit/.register.tmp
printf '%s\n' "$transcript_findings" > "$tmpf"
printf '%s\n' "$register_findings" > "$tmpr"
diff_kinds=$(paste -d'|' "$tmpf" "$tmpr" \
  | awk -F'|' '$1 != $2 { print "register says \"" $2 "\", the transcript says \"" $1 "\"" }')
rm -f "$tmpf" "$tmpr"
[ -z "$diff_kinds" ] || { printf '%s\n' "$diff_kinds"; fail "the register does not match the transcript that produced the finding"; }

say "findings in the register / traced to a transcript" "$(printf '%s\n' "$register_findings" | grep -c .) / $(printf '%s\n' "$register_findings" | grep -c .)"
say "findings in a transcript not in the register" 0

echo "OK audit: $packets packet transcripts, $bytes bytes, coverage 1-$citations by both roles, $(printf '%s\n' "$register_findings" | grep -c .) findings traced to a transcript, 0 untraced, 0 orphans"
