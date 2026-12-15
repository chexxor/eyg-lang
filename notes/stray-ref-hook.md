---
name: stray-ref-hook
description: The reference-transaction hook that refuses nested refs/heads/refs/... - why a hook and not harness policy, and the install-name trap
date: 2026-12-15
---

# The stray-ref prevention hook

`bin/agent/hooks/reference-transaction` - installed with
`bin/agent/ref-hook.sh install` into the common hooks directory (one install
covers every worktree), `stop` removes it, `status` reports, `test` runs the
scenarios in a throwaway repo - refuses any ref transaction that would create
or update a ref under `refs/heads/refs/`. Deletion of a nested ref passes, so
cleanup keeps working. The pattern it prevents: `git branch -f refs/heads/NAME
<sha>` creates `refs/heads/refs/heads/NAME` instead of moving
`refs/heads/NAME` - two sightings on this host, 2026-12-11 and 2026-12-14,
both agent sessions (.ai-work/externs-c4-stray-ref/actor-sweep.md).

Decisions the code does not show:

- **A hook, not the harness policy.** The actors were agents running `git`
  through the shell - effects the EYG policy gate never sees - and changing a
  policy default in `eyg_packages/overlay/policy.eyg` is an operator decision
  (AGENTS.md escalation). A hooks-directory copy is local, reversible and
  per-repository. The watcher (.ai-work/ref-watch/) keeps running as the
  detection backstop; the hook is prevention at its source.
- **The install name has no `.in`.** git invokes `hooks/reference-transaction`
  by exact filename; `.in` is the git source tree's sample suffix. Installed
  with the `.in` suffix the hook silently never runs - the scenario test
  caught it (nested creation passed with exit 0).
- **Only `refs/heads/refs/` is refused.** The observed pattern is git
  prepending `refs/heads/` to a full ref name; a broader rule (any doubled
  `refs/` anywhere) would reach shapes nobody has produced and risk refusing
  a legitimate odd ref.
- **Cost, measured 2026-12-15 on this host:** `bin/agent/ref-hook.sh test`
  reports 100 ref updates at ~5 ms each with the hook vs ~1 ms without - the
  hook runs once per transaction state (preparing, prepared, committed),
  three short-lived shells per update. Wall time, integer ms.