---
id: publish-local-gate
type: adr
owner: delegate
status: current
verified_at: 2026-12-15
verify: "grep -q 'share.upload(source.File(file), config)' packages/gleam_cli/src/eyg/cli/publish.gleam && grep -q '\"publish\", package, file' packages/gleam_cli/src/eyg/cli/args.gleam && grep -q 'api_reason(422, \"unsound\")' packages/hub/src/hub/modules/controller.gleam && ! eyg check -c 'todo' >/dev/null 2>&1 && grep -q 'pub fn render' packages/gleam_parser/src/eyg/parser/diagnostic.gleam && grep -q 'check_all(modules, cache: Cache, db)' packages/hub/src/hub/modules/controller.gleam"
confidence: high
sources: [packages/gleam_cli/src/eyg/cli/publish.gleam, packages/gleam_cli/src/eyg/cli/share.gleam, packages/gleam_cli/src/eyg/cli/check.gleam, packages/gleam_cli/src/eyg/cli/args.gleam, packages/gleam_hub/src/eyg/hub/client.gleam, packages/hub/src/hub/modules/controller.gleam, packages/hub/test/hub/modules/controller_test.gleam, docs/world/proposed/publish-check-gate.md, docs/world/proposed/publish-dialect-parity.md]
supersedes: null
superseded_by: null
---

# publish-local-gate

The concrete version of options A and B in [publish-check-gate](publish-check-gate.md):
run the hub's gate in the CLI before the upload, and make the hub's refusal explain
itself. Two changes, one commit each.

## Why

The gate is correct and it is remote. `publish` uploads first
(`packages/gleam_cli/src/eyg/cli/publish.gleam:33`); the hub checks the bundle and
answers `422 "unsound"` (`packages/hub/src/hub/modules/controller.gleam:78`); the client
turns that into `"Could not upload module (POST /modules/share)."` plus the raw body
(`packages/gleam_hub/src/eyg/hub/client.gleam:215-216`). The user learns that something
is wrong with their file and not what, where, or why.

Two facts make the local gate cheap:

- the CLI already has the renderer. `check.render_error` takes a location and a reason
  and prints the `error:` / `hint:` pair with the offending line
  (`packages/gleam_cli/src/eyg/cli/check.gleam:94-102`);

  Update 2026-12-15 (modula merge): `check.render_error` no longer exists. The renderer is
  the shared `eyg/parser/diagnostic.render` (`packages/gleam_parser/src/eyg/parser/diagnostic.gleam`),
  reached from every command through `eyg/cli/report.write` - the one diagnostic channel.
  Step 3 below prints through `report.write`, not a per-command renderer; the rest of the
  proposal is unchanged.
- the hub's gate is a fold over the bundle that threads a cache of already-checked CIDs
  (`packages/hub/src/hub/modules/controller.gleam:88-102`). Re-implementing that fold in
  Gleam in the CLI is a few dozen lines, and the CLI's `check_loop`
  (`packages/gleam_cli/src/eyg/cli/check.gleam:104-187`) is the same shape.

## What is proposed

**Step 1 - the local gate, using the hub's rule, not the CLI's.**

Inside `share.upload`, after parsing and before `client.share_bundle`:

1. build the bundle exactly as today (`pin_k`, then the rewrite that turns relative
   references into content CIDs, `packages/gleam_cli/src/eyg/cli/share.gleam:97-137`);
2. run `infer.pure()` over each module in bundle order with a cache of types already
   inferred for the CIDs in the bundle - the hub's `check_all` verbatim;
3. if `all_errors` is non-empty, print each error through the shared renderer (`report.write`;
   formerly `check.render_error`) and exit
   1. Nothing is uploaded.

Using `infer.pure()` deliberately, not `check.gleam`'s
`infer.pure() |> infer.with_effects(interface.types(computer.effects()))`
(`packages/gleam_cli/src/eyg/cli/check.gleam:35`). A published module is a value with no
top-level effects; the hub enforces that (`reject_impure_fragment_test`,
`packages/hub/test/hub/modules/controller_test.gleam:230`). A local gate that uses the
platform's effect set would say "fine" and then be refused, which is worse than either
gate alone.

**Step 2 - the 422 carries the reason.**

`process_bundle` has `Error(Unsound(List(#(Nil, error.Reason))))` in hand and drops the
list (`packages/hub/src/hub/modules/controller.gleam:78`). Change the body to

```json
{"error": "unsound", "reasons": [{"kind": "todo"}, {"kind": "missing_variable", "name": "foo"}]}
```

keeping `"unsound"` as the value of `error` so any client that greps for the string still
works. The CLI then prints the reasons when the local gate somehow disagrees with the
hub - which is the only case where a remote refusal means anything.

## Cost and risk

- One extra inference pass per publish. Inference of a 400-node program measured ~2 ms
  (see the 2026-12-03 entry in `docs/world/traps.md`), so the local gate is noise
  compared to the upload it prevents.
- Divergence risk: two implementations of the same rule. Mitigation: put the fold in
  `eyg_hub` or `eyg_analysis` so the hub and the CLI call the same function rather than
  two copies of it. That is the one design decision worth making before writing code.
- Step 2 changes a response body. Existing consumers are the CLI and the website; both
  read the status code, not the body, today.

## Verification performed

Run on 2026-12-03 from the repository root, branch `modula`, installed CLI `eyg v0.1.0`.

```sh
eyg check -c 'todo'
```

exits 1 with `error: code incomplete`. The renderer exists and works; it is just not
reachable from the publish path.

```sh
grep -n 'publish' packages/gleam_cli/src/eyg/cli/args.gleam | head -2
```

shows `Publish(package: String, file: String)` - no flag, no table, so no dialect.

```sh
grep -n 'Could not upload module' packages/gleam_hub/src/eyg/hub/client.gleam
```

returns line 215.

The hub tests named here (`reject_unsound_bundle_modules_test`, `reject_unsound_fragment_test`,
`reject_impure_fragment_test`) require Postgres and were not run; the refusal path was
read at `packages/hub/src/hub/modules/controller.gleam:65-118`. No publish was attempted
against a live hub.
