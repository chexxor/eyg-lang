#!/usr/bin/env bash
# bin/agent/ref-hook.sh - install, stop, check or test the stray-ref hook.
#
# The hook (bin/agent/hooks/reference-transaction) refuses ref
# transactions that would create or update a ref under refs/heads/refs/ -
# the shape `git branch -f refs/heads/NAME` leaves behind when a caller
# passes a full ref name to git branch and git prepends its own prefix
# (two sightings on this host, 2026-12-11 and 2026-12-14, both agent
# sessions; docs/world/traps.md and .ai-work/externs-c4-stray-ref/).
# Deletion of a nested ref passes, so cleanup keeps working.
#
# Usage
#   bin/agent/ref-hook.sh install   copy the hook into the common hooks dir
#   bin/agent/ref-hook.sh stop      remove it
#   bin/agent/ref-hook.sh status    say whether it is installed
#   bin/agent/ref-hook.sh test      run the scenarios in a throwaway repo
#
# install copies into `git rev-parse --git-common-dir`/hooks, so every
# worktree of this repository is covered by one install. The watcher in
# .ai-work/ref-watch/ keeps running as the detection backstop; this hook is
# the prevention layer at its source.
#
# Why a hook and not the harness policy: the pattern was created by agents
# running `git` through the shell, which the EYG policy gate never sees;
# and changing a policy default in eyg_packages/overlay/policy.eyg is an
# operator decision (AGENTS.md escalation), while a hooks-directory copy is
# local, reversible and per-repository.

set -eu

here=$(cd "$(dirname "$0")" && pwd)
hook_src=$here/hooks/reference-transaction

git_common=$(git rev-parse --path-format=absolute --git-common-dir)
hook_dst=$git_common/hooks/reference-transaction

case "${1:-}" in
  install)
    [ -f "$hook_src" ] || {
      echo "missing $hook_src" >&2
      exit 1
    }
    cp "$hook_src" "$hook_dst"
    chmod +x "$hook_dst"
    echo "installed: $hook_dst"
    ;;
  stop)
    if [ -e "$hook_dst" ]; then
      rm "$hook_dst"
      echo "removed: $hook_dst"
    else
      echo "not installed: $hook_dst"
    fi
    ;;
  status)
    if [ -x "$hook_dst" ]; then
      echo "installed: $hook_dst"
    else
      echo "not installed: $hook_dst"
    fi
    ;;
  test)
    exec "$here/ref-hook-test.sh"
    ;;
  *)
    echo "usage: ref-hook.sh install|stop|status|test" >&2
    exit 2
    ;;
esac