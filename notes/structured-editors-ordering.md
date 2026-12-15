---
name: structured-editors-ordering
description: The structured-editors effort builds lever first, not weave, even though the source plan argues weave-first.
date: 2026-12-15
---

The source plan (`docs/plan/structured-editors/SOURCE.md`, section 6) orders
weave → lever → lattice because weave's LSP + lossless-CST work is reused by
the other two. This effort builds lever first because:

- the operator wants browser-runnable editors, and weave is a host-editor
  plugin by design;
- weave's gating prerequisite (lossless `.eyg` round-trip) is unproven — the
  current parser drops comments — and the source doc itself says to stop if
  the round-trip fails;
- lever needs no CST and reuses the IR, interpreter and `morph` already in
  the tree.

Cost accepted: the reuse argument is deferred — whatever lever's provenance
work shows about IR↔value mapping may need re-deriving for weave. A
weave-first start that blocks at its M0 kill gate would idle the whole
effort; lever-first cannot idle.

Full reasoning: `docs/plan/structured-editors/PLAN.md` decision D2.