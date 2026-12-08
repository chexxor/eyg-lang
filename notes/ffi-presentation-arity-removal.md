---
name: ffi-presentation-arity-removal
description: Presentation for the owner on backlog item 10 - removing the Arity1..Arity4 wrappers from the reference runtime's builtin table. The argument, the evidence inline, what must be narrowed first, the cost. Persuasion only: no code is shipped, and nothing here implies authorisation.
date: 2026-12-07
---

# Presentation: `Arity1..Arity4` is a marshalling artefact, and it has a cap

**Backlog item 10. The claim:** the reference interpreter's builtin table encodes arity four times
over - in the contract, in a wrapper constructor, and in a pattern match - and the wrapper constructor
has a hard ceiling of four. Removing it makes one number authoritative and closes a live defect. No
code is shipped here; item 10 is not authorised, and this page asks for a decision, not a merge.

**Status, 2026-12-07.** The bound half was landed by the goal that authorised it: `max_host_arity` in
`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:68` refuses a declared arity outside 1..4 where
the declaration is read, and the policy is `docs/world/decisions/ADR-006-host-binding-audit.md`. The
wrapper removal described below is still unauthorised and still blocked on milestone 6's callback rule.
Everything quoted here is from the state before that commit.

## 1. What the wrappers are

`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:49-54`:

```gleam
pub type Builtin(m) {
  Arity1(fn(Value(m), m, Env(m), Stack(m)) -> Return(m))
  Arity2(fn(Value(m), Value(m), m, Env(m), Stack(m)) -> Return(m))
  Arity3(fn(Value(m), Value(m), Value(m), m, Env(m), Stack(m)) -> Return(m))
  Arity4(
    fn(Value(m), Value(m), Value(m), Value(m), m, Env(m), Stack(m)) -> Return(m),
  )
}
```

`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:213-224`:

```gleam
fn call_builtin(key, applied, meta, env: Env(m), kont) {
  case dict.get(env.builtins, key) {
    Ok(func) ->
      case func, applied {
        Arity1(impl), [x] -> impl(x, meta, env, kont)
        Arity2(impl), [x, y] -> impl(x, y, meta, env, kont)
        Arity3(impl), [x, y, z] -> impl(x, y, z, meta, env, kont)
        Arity4(impl), [x, y, z, a] -> impl(x, y, z, a, meta, env, kont)
        _, _args -> Ok(#(V(v.Partial(v.Builtin(key), applied)), env, kont))
      }
    Error(Nil) -> Error(break.UndefinedBuiltin(key))
  }
}
```

EYG applies everything one argument at a time - the IR is curried:
`Apply(Apply(Builtin("int_multiply"), a), b)`. The implementations are Gleam functions with a fixed
number of value arguments. The wrapper is the translator between those two shapes.

**The contract already has the number.** `spec/builtins.json` declares 29 builtins; the arity
histogram is 13 × 1, 13 × 2, 3 × 3. **No declared builtin has arity 4.** The `Arity4` constructor
exists only for host-declared functions.

```
$ grep -o "state.Arity[1-4]" packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam | sort | uniq -c
     13 state.Arity1
     14 state.Arity2
      3 state.Arity3
```

Thirty implementations: the 29 declared builtins plus `fixed`, which `builtins.json` lists as
`internal`.

**The emitted JavaScript has no such wrappers.** `packages/gleam_compiler/src/eyg/compiler/js.gleam:443`
already emits the curried form directly:

```gleam
"int_add" ->
  "let int_add = (x) => (y) => { const result = x + y; ... }"
```

So the wrappers are a property of one runtime, not of the language.

## 2. The cap is a live defect, not a theoretical one

`packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234` builds a host builtin from its
declaration; the `_ ->` arm at 229-232 is the silent truncation:

```gleam
fn builtin(declaration: Declaration) -> state.Builtin(m) {
  case declaration.arity {
    1 -> state.Arity1(...)
    2 -> state.Arity2(...)
    3 -> state.Arity3(...)
    4 -> state.Arity4(...)
    _ ->
      state.Arity1(fn(first, _meta, env, k) {
        invoke(declaration, [first], env, k)
      })
  }
}
```

Nothing anywhere validated the declared arity. `packages/gleam_cli/src/eyg/cli/internal/contract.gleam:238`
decoded it as an int with a default of 1; there was no upper bound. So a declaration with arity 5 was
accepted by the checker - the type is a five-argument arrow chain, and `check` infers the result - and
then mis-executed by the runtime. That half is closed (see the status line above); what is left is the
wrapper itself. The two fixture files are not part of the repository; they are eight
lines, quoted here so the commands can be re-run:

```js
// five.mjs
export function five(a, b, c, d, e) {
  return [a, b, c, d, e];
}
```

```json
// five.eygffi.json - arity 5, type a five-argument arrow chain returning Integer
[{"name": "five", "export": "five", "arity": 5, "kind": "pure", "callbacks": "all",
  "type": {"t":"fun","arg":{"t":"integer"},"effect":{"t":"empty"},
    "ret":{"t":"fun","arg":{"t":"integer"},"effect":{"t":"empty"},
      "ret":{"t":"fun","arg":{"t":"integer"},"effect":{"t":"empty"},
        "ret":{"t":"fun","arg":{"t":"integer"},"effect":{"t":"empty"},
          "ret":{"t":"fun","arg":{"t":"integer"},"effect":{"t":"empty"},
            "ret":{"t":"integer"}}}}}}}]
```

Run from the directory holding the two files:

```
$ bun packages/gleam_cli/bin/eyg-dev.mjs --ffi five.mjs --certificate five.eygffi.json check -c '!five(1, 2, 3, 4, 5)'
Integer
$ bun packages/gleam_cli/bin/eyg-dev.mjs --ffi five.mjs --certificate five.eygffi.json eval -c '!five(1, 2, 3, 4, 5)'
error: function expected got: [1, {}, {}, {}, {}]
hint: only functions, builtins, and partially applied operations can be called
```

`five` is called with one argument, returns an array, and the remaining four applications hit a
non-function. A host can write a declaration the type checker accepts and the interpreter then
executes differently. That is exactly the kind of divergence the contract tests in
`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:76-123` exist to prevent - and they
cannot see it, because they compare the contract's arity against the wrapper constructor, and only for
the builtins the language declares.

## 3. Why item 10 cannot come before the callback rule

The `Partial` value in `call_builtin`'s last line is not a detail; it is the re-entrancy mechanism. A
builtin applied to fewer arguments than its arity becomes a value
(`packages/gleam_interpreter/src/eyg/interpreter/value.gleam:17`:
`Partial(switch: Switch(context), arguments: List(Value(m, context))`) that, when applied again,
re-enters `call_builtin` with *the env and continuation of the later application*
(`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:196-197`:
`v.Builtin(key), applied -> call_builtin(key, list.append(applied, [arg]), meta, env, k)`).

The four reentrant builtins - `binary_fold`, `fix`, `fixed`, `list_fold` - resume with whatever effect
row is in scope at that moment. `spec/builtins.json` now records that as data: every reentrant entry
declares `"callbacks": "all"`, and `pure_entries_declare_no_callbacks_test`
(`packages/gleam_interpreter/test/eyg/builtin_contract_test.gleam:208`) pins that a pure entry has
none. The field exists; the narrowing does not.

Removing the arity wrappers changes *when* a call is considered complete, and therefore changes which
row a resumed call sees. Doing it while the rule says "all" means changing resumption semantics with
no written rule saying whether the new behaviour is allowed. That is the dependency, and it is why the
backlog lists item 10 as blocked on item 3 even though item 3 is done: item 3 enumerated the surface,
milestone 6's enforcement is the half that is still missing.

## 4. What removal actually changes

Not the IR. A builtin is `Builtin(identifier: String)`
(`packages/gleam_ir/src/eyg/ir/tree.gleam:42`) and the term is the address
(`invariant.manifest-outside-the-term`). Nothing hashed changes, no CID moves, no Lean definition is
needed - the mirror covers the class-dictionary pass, not the runtime.

The change is one type, thirty implementations, and one function in `ffi.gleam`:

- `state.Builtin(m)` becomes a curried CPS chain, or a single function taking the gathered argument
  list plus the declared arity read from the contract;
- the 30 `state.ArityN(do_x)` sites become plain references;
- `ffi.gleam:212-233` loses its `1..4` ladder, and with it the silent truncation;
- the parity test that reads arity off the constructors
  (`builtin_contract_test.gleam:76-90`, "What the language itself accepts, read off the arity
  constructors") becomes a comparison against `builtins.json` alone - which is what it should have
  been.

## 5. The cost

**Medium.** Two days of focused work, most of it mechanical:

| piece | work |
| --- | --- |
| `state.gleam` | one type, one dispatch function |
| `builtin.gleam` | 30 call sites, mechanical |
| `ffi.gleam` | remove the ladder; add a bound check on declared arity |
| contract tests | two tests in `gleam_interpreter`, one in `gleam_compiler` change shape |
| shared suite | fixtures for partial application of a builtin and for an arity-5 host call |

The risk is not the arithmetic; it is that `Partial` and the effect row are entangled, and that is
precisely the thing milestone 6 has not yet enforced.

## 6. Recommendation

**Do it in two steps, and authorise only the first now.**

1. **Bound the arity the runtime can express** (small, separable, and a defect fix): validate the
   declared arity when the certificate is read, and refuse a declaration the runtime cannot marshal
   rather than silently wrapping it as `Arity1`. This closes the divergence shown above without
   touching the builtin table's shape.
2. **Then remove the wrappers**, once `callbacks` is narrowed and enforced in the checker - the
   remaining half of milestone 6.

If the owner only authorises one thing, authorise step 1. Step 2 is worth doing, but its value is
one fewer representation of arity and its cost is the re-entrancy question, and the question is not
answered yet.

**What this presentation does not claim.** That removing `Arity1..Arity4` is safe today. It is not,
until the callback rule is enforced. That item 10 is authorised. It is not.
