#!/usr/bin/env bash
# bin/agent/branch-index.sh - live branch inventory for branch management.
#
# Prints every local branch grouped by project family with its tip, last-commit
# date, upstream, whether it is merged into the integration branch, and any
# worktree currently holding it. This is the volatile half of the branch index;
# the curated family -> goal/planner tie-back lives in notes/branch-index.md.
#
# Usage:  bin/agent/branch-index.sh [integration-branch]
#         (default integration branch: refs/heads/chexxor)
#
# Read-only: it only inspects refs and worktrees, it never deletes or moves one.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

INTEGRATION="${1:-refs/heads/chexxor}"
if ! git rev-parse --verify --quiet "$INTEGRATION" >/dev/null; then
  echo "branch-index: integration branch '$INTEGRATION' not found" >&2
  exit 1
fi

# Project family of a branch, by name. Order matters: first match wins.
family() {
  case "$1" in
    chexxor | main) echo "integration" ;;
    er2/*) echo "error-reporting: er2 re-cut slices" ;;
    er/*) echo "error-reporting: compact er stack" ;;
    error-reporting | error-reporting-p0 | error-reporting-gap-analysis | infix-operators | chore/world-model)
      echo "error-reporting: stack + vault" ;;
    feat/externs* | feat/extern-check) echo "externs" ;;
    *literate*) echo "literate" ;;
    feat/tui-* | tui-improvements) echo "tui" ;;
    docs/* | docs-nav-structure) echo "docs" ;;
    fix/*) echo "fixes" ;;
    modula | backup-modula) echo "modula (research)" ;;
    pre-layout-tidy/*) echo "pre-layout-tidy snapshots" ;;
    scratch/*) echo "scratch" ;;
    backup*) echo "backups" ;;
    notes/*) echo "notes" ;;
    *) echo "other" ;;
  esac
}

# Map branch -> worktree path (empty when no worktree holds it).
worktree_for() {
  git worktree list --porcelain | awk -v b="$1" '
    /^worktree / { p = substr($0, 10) }
    /^branch refs\/heads\// {
      sub(/^branch refs\/heads\//, "", $0)
      if ($0 == b) { print p; exit }
    }'
}

# Print one row per branch, grouped by family, then by date (newest first).
# Use the FULL refname and strip refs/heads/ ourselves: %(refname:short)
# disambiguates a branch whose name collides with a remote (e.g. the branch
# `chexxor` vs the remote `chexxor`) and would hand us `heads/chexxor`.
git for-each-ref --format='%(refname)' refs/heads/ |
  while IFS= read -r ref; do
    branch="${ref#refs/heads/}"
    fam="$(family "$branch")"
    tip="$(git rev-parse --short "refs/heads/$branch")"
    date="$(git log -1 --format='%cd' --date=short "refs/heads/$branch")"
    if git merge-base --is-ancestor "refs/heads/$branch" "$INTEGRATION" 2>/dev/null; then
      merged="merged"
    else
      merged="UNIQUE"
    fi
    wt="$(worktree_for "$branch")"
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$fam" "$date" "$branch" "$tip" "$merged" "$wt"
  done |
  sort -t$'\t' -k1,1 -k2,2r |
  awk -F'\t' '
    BEGIN {
      printf "%-38s %-11s %-42s %-9s %-7s %s\n", "family", "date", "branch", "tip", "status", "worktree"
      cur = ""
    }
    {
      if ($1 != cur) {
        if (cur != "") printf "\n"
        printf "== %s ==\n", $1
        cur = $1
      }
      printf "  %-38s %-11s %-42s %-9s %-7s %s\n", "", $2, $3, $4, $5, ($6 == "" ? "-" : $6)
      count[$1]++
      if ($5 == "UNIQUE") uniq[$1]++
    }
    END {
      printf "\n== summary ==\n"
      for (f in count) printf "  %-38s %3d branches, %3d carry unique work\n", f, count[f], (f in uniq ? uniq[f] : 0)
    }'