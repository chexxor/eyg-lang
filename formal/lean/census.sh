#!/bin/sh
# The mirror's own two boundary facts, printed rather than remembered:
#
#   1. every `blob <sha>` cited in formal/lean/Theorems.lean is the current hash of a
#      mirrored Gleam file - the citation describes the code that is here;
#   2. how much of the repository the mirror does *not* model, counted from the live
#      sources, so that "the pass is mirrored" cannot be read as "the IR is modelled"
#      or "the surface language is modelled".
#
# No Lean toolchain is needed: this reads the Lean file as text and the Gleam sources as
# files. `sh formal/lean/check.sh` runs it; so does the docs gate, and so can a reader who
# wants to check a number in guides/understanding_the_formal_proof.md without building.
#
#   sh formal/lean/census.sh
#
# It installs nothing and writes nothing.

set -u

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$here" || { echo "FAIL cannot cd to $here"; exit 1; }
repo=$(CDPATH= cd -- "$here/../.." && pwd)

fail() { echo "FAIL $1"; exit 1; }
say() { printf '%-42s %s\n' "$1" "$2"; }

git_bin=$(command -v git) || fail "git is not on PATH (the blob-sha check needs it)"
[ -f Theorems.lean ] || fail "$here/Theorems.lean is missing"

# --- the mirror seam: each header `/-! ### \`path\` (blob <sha>) -/` names one mirrored Gleam
# file. The sha must equal `git hash-object` of that file as it sits on disk (so an
# uncommitted edit to a mirrored file fails here too), and every sha mentioned anywhere in
# the file must be the hash of one of them. A stale sha means the mirror is describing a
# reading of code that is no longer there: the citation went stale, not the proof.
# Derived from the headers, so a newly mirrored file is checked without editing this script.
headers=$(sed -n 's|^/-! ### `\([^`]*\)` (blob \([0-9a-f]\{40\}\).*|\1 \2|p' Theorems.lean)
[ -n "$headers" ] || fail "no section header names a mirrored file with a blob sha"
live_shas=""; mirrored_files=0; mirrored_ir=0; mirrored_parser=0; mirrored_analysis=0
while read -r name sha; do
  [ -n "$name" ] || continue
  # tracked files only: build/ holds copies of these same sources, and matching those
  # would make every name ambiguous and the hash meaningless
  matches=$("$git_bin" -C "$repo" ls-files "*$name")
  count=$(printf '%s\n' "$matches" | grep -c . || true)
  [ "${count:-0}" = 1 ] || fail "mirrored name \`$name\` matched ${count:-0} tracked paths (name it unambiguously in the header)"
  path=$matches
  live=$("$git_bin" -C "$repo" hash-object "$path")   # @gate blob-sha-recompute
  [ "$live" = "$sha" ] || fail "cited blob $sha is not the current hash of $path (it is $live): the mirror describes a stale reading of the Gleam code"   # @gate blob-sha-equality
  mirrored_files=$((mirrored_files + 1))
  case "$path" in
    packages/gleam_ir/src/*) mirrored_ir=$((mirrored_ir + 1)) ;;
    packages/gleam_parser/src/*) mirrored_parser=$((mirrored_parser + 1)) ;;
    packages/gleam_analysis/src/*) mirrored_analysis=$((mirrored_analysis + 1)) ;;
  esac
  live_shas="$live_shas $live"
  say "  blob sha current: $path" "$sha"
done <<EOF
$headers
EOF
say "mirrored Gleam files, each blob sha equal to git hash-object" "$mirrored_files"
shas=$(grep -oE 'blob [0-9a-f]{40}' Theorems.lean | sed 's/blob //' | sort -u)
say "distinct blob shas cited in the file" "$(printf '%s\n' "$shas" | grep -c . || true)"
for s in $shas; do
  case " $live_shas " in *" $s "*) ;; *) fail "blob sha $s matches no mirrored file" ;; esac
done

# --- the coverage boundary. Every count below is re-derived from the live sources on this
# run. The obligation number names where the gap is written down in the Lean file's header.
glit() { # a tracked package's src file count and total line count
  n=$("$git_bin" -C "$repo" ls-files "$1" | grep -c . || true)
  l=$("$git_bin" -C "$repo" ls-files "$1" | sed "s|^|$repo/|" | xargs wc -l 2>/dev/null | awk '/ total$/{print $1}')
  say "$2 (files, lines)" "$n ${l:-0}"
}
gct() { # constructors of a Gleam `pub type`, between its braces
  awk -v t="$2" '
    $0 ~ "^pub type " t "(\\([A-Za-z0-9_(), ]*\\))? \\{$" {f=1; next}
    f && /^}/ {f=0}
    f && /^  [A-Z][A-Za-z0-9_]*([({].*)?$/ {c++}
    END {print c+0}' "$1"
}
lct() { # constructors of a Lean `inductive`
  awk -v t="$1" '
    $0 ~ "^inductive " t " " {f=1; next}
    f && /^[^ |]/ {f=0}
    f && /^  \| / {c++}
    END {print c+0}' Theorems.lean
}
tree=$repo/packages/gleam_ir/src/eyg/ir/tree.gleam
[ -f "$tree" ] || fail "$tree is missing (the census needs the live IR)"
expr_live=$(gct "$tree" Expression)
expr_mirror=$(lct Expr)
catchall=$(grep -c '^  | other :' Theorems.lean || true)
[ "${catchall:-0}" = 1 ] || fail "the \`other\` catch-all of \`Expr\` is gone ($catchall): the census no longer bounds what the mirror covers"
[ "$expr_mirror" -le "$expr_live" ] || fail "$expr_mirror mirrored Expr constructors for $expr_live live ones"
say "ir/tree.gleam#Expression constructors, live" "$expr_live"
say "  Lean Expr constructors standing for them" "$expr_mirror (one is the other catch-all: obligation 8)"
say "ir/tree.gleam#Reference constructors, live vs Lean Ref" "$(gct "$tree" Reference) vs $(lct Ref) (Cid stands as Nat: obligation 2)"
err=$repo/packages/gleam_analysis/src/eyg/analysis/type_/binding/error.gleam
[ -f "$err" ] || fail "$err is missing (the census needs the live report type)"
say "type_/binding/error.gleam#Reason constructors, live vs Lean Reason" "$(gct "$err" Reason) vs $(lct Reason) (obligation 1)"
elab=$repo/packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam
[ -f "$elab" ] || fail "$elab is missing (the census needs the live pass)"
say "class_/elaborate.gleam#Failure constructors, live vs Lean Failure" "$(gct "$elab" Failure) vs $(lct Failure) (stuck is mirror-only: obligation 3)"
glit 'packages/gleam_ir/src/*.gleam' 'packages/gleam_ir'
say "  of those, mirrored by this file" "$mirrored_ir"
glit 'packages/gleam_parser/src/*.gleam' 'packages/gleam_parser'
say "  of those, mirrored by this file" "$mirrored_parser (no surface-syntax theorem: the gap claim docs/world/proposed/surface-ir-bridge.md)"
glit 'packages/gleam_analysis/src/*.gleam' 'packages/gleam_analysis'
say "  of those, mirrored by this file" "$mirrored_analysis"
ctx=$repo/packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam
[ -f "$ctx" ] || fail "$ctx is missing (the census names its size: obligation 9)"
ctx_defs=$(grep -cE '^(pub )?(fn|type) ' "$ctx" || true)
ctx_mirrored=$(grep -c 'Mirrors `contextual.gleam#' Theorems.lean || true)
[ "${ctx_defs:-0}" -gt 0 ] || fail "no definitions found in $ctx: the census cannot bound the inference mirror"
say "inference/levels_j/contextual.gleam, report side mirrored, do_infer not (obligation 9)" "$ctx_mirrored of $ctx_defs definitions cited here, $(wc -l < "$ctx") lines"

# --- the unifier probes. These numbers come from the fixture files themselves, so the corpus
# cannot claim coverage it does not have: adding a probe raises the counts here and the reader
# documents have to quote the gate that prints them.
ucorpus="$here/corpus/unify"
[ -d "$ucorpus" ] || fail "$ucorpus is missing (the corpus gate needs the unifier probes)"
probe_count=$(ls "$ucorpus" | grep -c '\.txt$' || true)
probe_count=$((probe_count - 1))   # ids.txt is the manifest, not a probe
pin_list=$(sed -n 's/^pins //p' "$ucorpus"/*.txt | tr ',' ' ' | tr -s ' ' '\n' | sort -u | grep -c . || true)
arm_list=$(sed -n 's/^arm //p' "$ucorpus"/*.txt | sort -u | grep -c . || true)
unify_cited=$(grep -c 'Mirrors `unify.gleam#' Theorems.lean || true)
[ "${probe_count:-0}" -gt 0 ] || fail "no unifier probes in $ucorpus"
say "unifier probes in corpus/unify/" "$probe_count"
say "  distinct unify.gleam functions pinned by a probe" "$pin_list of $unify_cited unify definitions cited in the mirror"
say "  distinct unifier arms exercised" "$arm_list"
