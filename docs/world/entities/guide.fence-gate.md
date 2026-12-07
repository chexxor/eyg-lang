---
id: guide.fence-gate
type: entity
owner: delegate
status: current
verified_at: 2026-12-07
verify: 'G=guides/class_dictionaries.md; S=guides/syntax.md; T=packages/gleam_cli/test/eyg/cli/guide_fences_test.gleam; test -f "$T" && [ "$(grep -cE "^.{3}eyg$" "$G")" = 21 ] && [ "$(grep -cE "^// (run|eval|check|elaborate)$" "$G")" = 21 ] && [ "$(grep -c "^// -> " "$G")" = 30 ] && [ "$(grep -c "^// error:" "$G")" = 6 ] && [ "$(grep -c "^// needs:" "$G")" = 8 ] && [ "$(grep -cE "^// (run|eval|check|elaborate)" "$S")" = 2 ] && [ "$(grep -c "^// -> " "$S")" = 2 ] && [ "$(grep -c "^// error:" "$S")" = 1 ] && grep -q every_fence_in_the_guide_runs_test "$T" && grep -q guides/syntax.md "$T" && grep -q "173 passed, no failures" "$G"'
confidence: high
sources: [guides/class_dictionaries.md, packages/gleam_cli/test/eyg/cli/guide_fences_test.gleam, README.md, guides/syntax.md]
supersedes: null
superseded_by: null
---

# guide.fence-gate

Every `eyg` fence in `guides/class_dictionaries.md` is a complete program, and a test runs
it. Measured 2026-12-02 on `modula`: the guide contains 21 `eyg` fences, each beginning with
one of the mode lines `// run`, `// eval`, `// check` or `// elaborate`, and the fence records
what the command actually did — 30 `// -> ` lines and 6 `// error:` lines. An `elaborate`
fence also names the command that produced it in a `// needs:` line (8 of them).

The same gate also reads `guides/syntax.md`. That guide is a tour written in fragments, so
there a fence is executed only when it carries a mode line; measured at the same revision it
carries 2 mode lines, 2 recorded outputs and 1 recorded error. On the class-dictionary page
every fence still has to carry a mode line.

`packages/gleam_cli/test/eyg/cli/guide_fences_test.gleam` reads the guide, splits it into
fences, and executes each one through the real CLI entry points: `eyg/cli/run.execute`,
`eyg/cli/eval.execute`, `eyg/cli/check.execute`, or `eyg/cli/elaborate.execute` against the
class table in the nearest preceding `json` fence. A mode line may name the opt-in flag the
fence was run with, written inline (`// run --classes []`); a fence that names it is run with
the flag, one that does not is run without it. A fence with no mode line, a fence with no
recorded result, a recorded output that differs from what the command printed, or a fence
that fails without recording an error all fail the test.

`gleam test --target javascript --runtime bun` in `packages/gleam_cli` prints
`173 passed, no failures`, exit 0, at this revision.

## Not this

The gate proves that the outputs on the page are the outputs the commands produce. It says
nothing about the Lean mirror: the guide's `elaborate` fences go through the Gleam pass, not
the mirror. See [formal.corpus](formal.corpus.md) for the mirror comparison and
[formal.mirror-coverage](formal.mirror-coverage.md) for what the mirror does not model.

Reproduced 2026-11-29, drift-tested twice and restored:

- changing a fence's recorded `// -> 7` to `// -> 8` printed
  `guide line 103: the fence records 8 | 11,5 | 4,6 but the command printed 7 | 11,5 | 4,6`
  and exited 1 with `158 passed, 1 failures`;
- breaking a fence's type (rewriting `append: (a, b) ->` as `append: (a) ->`) printed
  `guide line 74: the command failed but the fence records no error`, also exit 1.

Both were restored; the suite is green again.
