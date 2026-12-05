---
id: guide.ffi-overview
type: entity
owner: delegate
status: current
verified_at: 2026-12-05
verify: "test -f guides/ffi_overview.md && grep -q 'Why this guide exists' guides/ffi_overview.md && grep -q 'host grant is the outer bound' guides/ffi_overview.md && grep -q 'ADR-005' guides/ffi_overview.md && grep -q 'not built yet' guides/ffi_overview.md && eyg check -c 'perform StandardOut(\"x\")' >/dev/null && ! eyg check -c 'perform Log(\"x\")' >/dev/null && grep -q 'let int_multiply = (x) => (y) => x \\* y' packages/gleam_compiler/src/eyg/compiler/js.gleam"
confidence: high
sources: [guides/ffi_overview.md, docs/world/decisions/ADR-002-ffi-two-axes.md, docs/world/decisions/ADR-003-capability-ffi.md, docs/world/decisions/ADR-004-performance-ffi.md, docs/world/decisions/ADR-005-grant-precedence.md, notes/ffi-plan.md, notes/ffi-backlog.md, spec/builtins.json, spec/evaluation/builtins_suite.json, packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/gleam_compiler/src/eyg/compiler/js.gleam]
supersedes: null
superseded_by: null
---

# guide.ffi_overview.md

`guides/ffi_overview.md` is the one-page, non-expert account of how an EYG program reaches the
outside world. It exists because the reasoning is spread over four decision pages and a plan, and a
reader with no context cannot tell which of those statements is enforced by code and which is a
milestone. The guide's own first screen says so: it claims that every sentence is either a command
someone ran or a reference to a decision.

It carries four claims, each checked:

- the boundary splits into capability and performance, and the two need opposite guarantees;
- the host grant is the outer bound and a declared surface may only narrow inside it;
- a replacement is legal only where its observable behaviour is pinned in `spec/evaluation/`, not
  where it has an EYG body;
- what is not built is labelled as not built.

```
$ eyg check -c 'perform StandardOut("x")'  -> {}                       exit 0
$ eyg check -c 'perform Log("x")'          -> error: missing row 'Log' exit 1
```

The numbers it quotes are the current ones: a CLI harness of 22 effect labels
(`packages/touch_grass/src/touch_grass/harness/computer.gleam:49-73`), 29 builtins in
`spec/builtins.json` with 28 total, and 70 builtin cases in `spec/evaluation/builtins_suite.json`
of which 2 express a break.

## Not this

The guide is not the normative source. The decisions live in `docs/world/decisions/`; this page
restates them for a reader who does not want to read them. If the guide and a decision page
disagree, the decision page wins and the guide is wrong. It also does not document any mechanism
that does not exist: it deliberately lists what is unbuilt so that a reader cannot mistake an
approved plan for a language feature.
