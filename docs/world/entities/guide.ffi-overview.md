---
id: guide.ffi-overview
type: entity
owner: delegate
status: suspect
verified_at: 2026-12-08
verify: "test -f guides/ffi_overview.md && grep -q 'Why this guide exists' guides/ffi_overview.md && grep -q 'host grant is the outer bound' guides/ffi_overview.md && grep -q 'ADR-005' guides/ffi_overview.md && grep -q 'ADR-006' guides/ffi_overview.md && grep -q 'not built yet' guides/ffi_overview.md && grep -q '120 evaluation fixtures' guides/ffi_overview.md && grep -q 'A function the host declares' guides/ffi_overview.md && grep -q 'lists every miss' guides/ffi_overview.md && grep -q 'The arity is bounded at the point the declaration is read' guides/ffi_overview.md && grep -q '2 declarations name an export the module does not export' guides/ffi_overview.md && grep -q '!five declares arity 5' guides/ffi_overview.md && grep -q 'pub const max_host_arity = 4' packages/gleam_cli/src/eyg/cli/internal/contract.gleam && grep -q 'a_declaration_above_the_arity_limit_is_refused_before_the_run_test' packages/gleam_cli/test/eyg/cli/ffi_test.gleam && eyg check -c 'perform StandardOut(\"x\")' >/dev/null && ! eyg check -c 'perform Log(\"x\")' >/dev/null && grep -q 'Number.isSafeInteger(result)' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'precondition.discharged_call' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'analysis/precondition.gleam' guides/ffi_overview.md && grep -q 'process.stdout.write(x)' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'UnhandledEffect: {label, value}' packages/gleam_compiler/src/eyg/compiler/js.gleam && grep -q 'The divergence is closed' guides/ffi_overview.md && grep -q 'ffi_suite.json' guides/ffi_overview.md && test -f examples/ffi_composition/demo.eyg"
confidence: high
sources: [guides/ffi_overview.md, docs/world/decisions/ADR-002-ffi-two-axes.md, docs/world/decisions/ADR-003-capability-ffi.md, docs/world/decisions/ADR-004-performance-ffi.md, docs/world/decisions/ADR-005-grant-precedence.md, docs/world/decisions/ADR-006-host-binding-audit.md, packages/gleam_cli/src/eyg/cli/internal/contract.gleam, packages/gleam_cli/test/eyg/cli/ffi_test.gleam, notes/ffi-plan.md, notes/ffi-backlog.md, spec/builtins.json, spec/evaluation/builtins_suite.json, packages/touch_grass/src/touch_grass/harness/computer.gleam, packages/gleam_compiler/src/eyg/compiler/js.gleam, packages/gleam_analysis/src/eyg/analysis/precondition.gleam]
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
- a primitive is grantable only if it is declared - in `spec/builtins.json` for a builtin, in a
  certificate for a host function - and an undeclared name is a check error, not a run-time break;
- a host declaration is audited before the run: every declared export must exist, every declaration
  whose export is absent is named in one message, and a declared arity outside 1..4 is refused where
  it is read - the policy is ADR-006 and the tests are in `packages/gleam_cli/test/eyg/cli/ffi_test.gleam`;
- a replacement is legal only where its observable behaviour is pinned in `spec/evaluation/`, not
  where it has an EYG body;
- what is not built is labelled as not built.

```
$ eyg check -c 'perform StandardOut("x")'  -> {}                       exit 0
$ eyg check -c 'perform Log("x")'          -> error: missing row 'Log' exit 1
```

The numbers it quotes are the current ones, and each is a count someone can recount: a CLI harness of
22 effect labels (`packages/touch_grass/src/touch_grass/harness/computer.gleam:49-73`), 29 builtins in
`spec/builtins.json` with 28 total, 26 `pure` and 3 `reentrant`, and 120 evaluation fixtures in
`spec/evaluation/` across four suites, 13 of them asserting a break. The guide's parity claim is
bounded to those fixtures and labelled `checked`, never `proved`. The demo program is recorded with
its real output in both runtimes: 26 bytes, `9 words\nmost frequent: the`, identical from the
reference interpreter and from the emitted JavaScript.

## Not this

The guide is not the normative source. The decisions live in `docs/world/decisions/`; this page
restates them for a reader who does not want to read them. If the guide and a decision page
disagree, the decision page wins and the guide is wrong. It also does not document any mechanism
that does not exist: it deliberately lists what is unbuilt so that a reader cannot mistake an
approved plan for a language feature.
