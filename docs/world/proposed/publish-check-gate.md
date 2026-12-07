---
id: publish-check-gate
type: adr
owner: delegate
status: proposed
verified_at: 2026-12-07
verify: "grep -q 'share.upload(source.File(file), config)' packages/gleam_cli/src/eyg/cli/publish.gleam && ! grep -q 'check' packages/gleam_cli/src/eyg/cli/publish.gleam && ! eyg check -c 'todo' >/dev/null 2>&1 && grep -q 'infer.all_errors(analysis)' packages/hub/src/hub/modules/controller.gleam && grep -q 'infer.pure()' packages/hub/src/hub/modules/controller.gleam && ! grep -q 'opt_in' packages/gleam_cli/src/eyg/cli/share.gleam"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/publish.gleam, packages/gleam_cli/src/eyg/cli/share.gleam, packages/gleam_cli/src/eyg/cli/check.gleam, packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam, packages/gleam_hub/src/eyg/hub/client.gleam, packages/gleam_hub/src/eyg/hub/publisher.gleam, packages/hub/src/hub/modules/controller.gleam, packages/hub/test/hub/modules/controller_test.gleam, packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam, spec/README.md]
supersedes: null
superseded_by: null
---

# publish-check-gate

Proposal: run the analysis pass locally, before any network call, when publishing.
Nothing here is decided. This page records what the gate is today, where it is
inconsistent, and what fixing it costs.

## Why

A published module **already** has to be sound. The hub runs the same inference the CLI
does on every upload:

- `process_bundle` calls `check_all` before inserting anything
  (`packages/hub/src/hub/modules/controller.gleam:65-81`);
- `check_single` runs `infer.pure() |> infer.check(source)` and returns
  `Error(Unsound(errors))` when `infer.all_errors(analysis)` is non-empty
  (`packages/hub/src/hub/modules/controller.gleam:104-118`);
- the response is `422 "unsound"` (`packages/hub/src/hub/modules/controller.gleam:78`).

Because `Vacant` writes `Error(error.Todo)` into its own meta during inference
(`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:449-452`)
and `all_errors` collects every node whose meta is an `Error`
(`packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam:127-139`),
a module containing a hole cannot be published. Today a skeleton is not a publishable
artifact, even though `spec/README.md:35` calls `vacant` "a valid expression node for
hole in the program".

So the gap is not "is there a gate". It is three smaller things:

1. **The gate is remote.** `eyg publish` uploads before any check
   (`packages/gleam_cli/src/eyg/cli/publish.gleam:33` → `share.upload` →
   `client.share_bundle`). A typo in a local file costs a round trip.
2. **The message is unusable.** A 422 surfaces as `"Could not upload module (POST
   /modules/share)."` plus the raw response (`packages/gleam_hub/src/eyg/hub/client.gleam:215-216`)
   - no label, no span, no hint. The CLI has the rendering already: `eyg check` prints
   `error: code incomplete / hint: this expression is not yet implemented` with the
   offending line and exits 1.
3. **The two gates disagree.** `eyg check` closes the effect row with the platform's
   effects (`packages/gleam_cli/src/eyg/cli/check.gleam:35`); the hub's gate is
   `infer.pure()` (`packages/hub/src/hub/modules/controller.gleam:110`), so a module
   whose top level performs an effect checks locally and is refused remotely
   (`reject_impure_fragment_test`, `packages/hub/test/hub/modules/controller_test.gleam:230`).
   Separately, `publish` and `share` parse with `source.parse_input`
   (`packages/gleam_cli/src/eyg/cli/share.gleam:39`) and never go through
   `opt_in.program`, so the `--classes` elaboration pass that `run`, `eval`, `check`,
   `compile`, `parse` and `script` apply is **not** applied to what gets uploaded. The
   bytes a release addresses are not the bytes the program was run as.

## What is proposed

- **A - local gate, hub rules.** Before uploading, run the pass the hub will run:
  `infer.pure()` over the parsed tree, print `all_errors` with the existing
  `error:`/`hint:` renderer, exit 1 on any error. This makes the first failure local,
  located, and worded like every other EYG error. It is deliberately the *hub's* rule,
  not the CLI's, so a file that passes locally is a file the hub accepts.
- **B - carry the reason in the 422 body.** The hub already has the structured
  `List(#(Nil, error.Reason))`; `api_reason(422, "unsound")` throws it away. Returning
  it lets any client explain *why* the upload failed.
- **C - decide what happens to the class pass in the publish path.** Either run
  `opt_in.program` in `share.upload` so the published IR is the elaborated one, or
  document that a program needing `--classes` cannot be published as-is. The current
  silence is the worst of the two.

A, B and C are independent. A is the cheapest and removes most of the pain.

## Cost

- A needs the parsed tree, which `share.upload` already builds
  (`packages/gleam_cli/src/eyg/cli/share.gleam:39`); the natural shape is to check
  inside `upload` right after parsing, before `client.share_bundle`.
- A's reference lookups must resolve for the check to be complete; `check_from` walks
  the dependency loop with a cache and a gate (`packages/gleam_cli/src/eyg/cli/check.gleam:69-90`).
  The hub's `check_all` checks every module in the bundle in order and threads a cache of
  already-checked CIDs (`packages/hub/src/hub/modules/controller.gleam:88-102`), so a
  local gate can copy that structure instead of the CLI's filesystem gate.
- B changes an API response body; anything parsing it as a bare string still works if
  the body stays a string and the detail is appended.
- C touches the class-dictionary work in progress; changing the publish path changes
  what a published release *is*, which is the load-bearing part of the design.

## Options

- **A only.** Local failure, located message, hub unchanged. No behaviour change for
  anything that already publishes.
- **A + B.** Same, plus remote failures become explainable.
- **A + B + C.** The publish path is one coherent gate. Most work, most risk.
- **Do nothing.** The gate exists and is correct; only the ergonomics are bad. Acceptable
  if publishing rarely fails.

Recommendation: A now, B in the same change if the hub is being touched anyway, C as a
separate decision recorded once the class pass settles.

## Verification performed

Run on 2026-12-03 from the repository root, branch `modula`, `eyg v0.1.0`.

```sh
eyg check -c 'todo'
```

prints `error: code incomplete` and exits 1.

```sh
grep -q 'infer.all_errors(analysis)' packages/hub/src/hub/modules/controller.gleam
grep -q 'infer.all_errors(analysis)' packages/gleam_cli/src/eyg/cli/check.gleam
```

both exit 0: the hub's gate and the CLI's are the same function.

```sh
grep -c 'opt_in' packages/gleam_cli/src/eyg/cli/share.gleam
```

prints `0`, exit 1 - the publish path never sees the class flag.

```sh
grep -n 'infer.pure()' packages/hub/src/hub/modules/controller.gleam
```

returns lines 110 and 211; `check.gleam:35` adds
`with_effects(interface.types(computer.effects()))`.

The hub's rejection of unsound and impure uploads is asserted by existing tests
(`reject_unsound_bundle_modules_test`, `reject_unsound_fragment_test`,
`reject_impure_fragment_test`) which require Postgres and were not run here; the
rejection path itself was read at `packages/hub/src/hub/modules/controller.gleam:65-118`.
