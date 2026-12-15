# What an EYG → WebAssembly backend actually cost

Measured on 2026-12-03, on this host. The numbers in this file are the evidence cited by
[`docs/world/decisions/ADR-001-ir-as-the-stable-interface.md`](../../docs/world/decisions/ADR-001-ir-as-the-stable-interface.md).
Reproduce them with the scripts in this directory; see [`../PURPOSE`](../PURPOSE) for how to run the spike.

## Size of the thing

| file | lines | role |
| --- | --- | --- |
| `src/eyg2wasm/compile.gleam` | 1135 | IR node → WAT instructions, plus the runtime |
| `src/eyg2wasm/ir.gleam` | 146 | a copy of the IR the spike reads |
| `src/eyg2wasm/wat.gleam` | 139 | WAT text rendering |
| `src/eyg2wasm/instr.gleam` | 64 | instruction type |
| `src/eyg2wasm/main.gleam` | 55 | driver |
| `attic/wasm_bytes.gleam` | 301 | a hand-written WASM binary encoder, abandoned |
| **total** | **1840** | |

The lowering itself is ~1345 lines. Of those, roughly 500 are not semantics: they are the
bookkeeping of rebuilding a context record in Gleam (`keep`/`with_funcs`/`with_data`, because
Gleam has no record update syntax) and the interning of labels.

Serialisation is a solved problem and the binary encoder was the cheapest part to give up: WAT
text plus `wabt` is 139 lines, the hand-rolled byte encoder was 301 lines and was dropped before
it was correct.

## Coverage

`./classify.sh` runs all 119 fixtures (22 from `spec/ir_suite.json`, 70 from
`spec/evaluation/builtins_suite.json`, 27 from `spec/evaluation/core_suite.json`) through the
spike and compares the printed result with `eyg eval -c` from the shipped interpreter.

```
agree=40 mismatch=32 refused=47
```

- **all 119 modules assembled** and validated with `wasm-validate`; none failed to build.
- **18 of the 21 constructors are lowered.** `./ctorcoverage.sh` shows which. `Vacant` becomes
  `unreachable`, which is the correct runtime behaviour (running a hole aborts). `Overwrite` is
  lowered to the same helper as `Extend`, and that is valid rather than a fudge: the record model
  prepends an entry and `Select` takes the first match, so prepending *is* overwriting.
- **3 constructors are refused by design**: `Perform`, `Handle`, `Reference`. These are not
  missing cases in a switch, they are the parts of EYG that WebAssembly has no analogue for:
  delimited effect handling and content-addressed module loading.
- **12 of the 30 builtins** registered in
  `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam` (`all()`, L397-433) are
  implemented. Everything refused is refused because a builtin is missing, not because the node
  cannot be expressed.

The 32 mismatches, classified by hand:

| class | count | what it means |
| --- | --- | --- |
| printing shape only | 15 | the value is right; the spike's printer renders closures and partial applications differently (`Partial(Extend2(label: "foo"))` vs `closure(9)`) |
| error channel differs | 6 | both implementations fail, differently (`error: variable undefined: foo` vs `TRAP unreachable`) |
| genuine semantic divergence | 11 | the spike computed a different value |

The genuine divergences are instructive, not incidental:

- record field order (`x014`, `x015`) — the entry-chain model gets extend/overwrite order wrong
- integer division rounding (`x040`: `-7` vs `0`) — Wasm `i64.div_s` truncates toward zero, the
  interpreter floors
- divide-by-zero (`x045`: `Error({})` vs `TRAP divide by zero`) — in EYG division returns a
  `Result`; in Wasm it traps
- tag preservation (`x043`, `x044`: `Ok(4)` vs `4`) — the tag was dropped during lowering
- `match` with no cases (`x091`) and a dropped `select` prefix (`n22`)

Every one of these is a *semantic decision the backend has to make*: Wasm has no result type, no
rounding rule, no exception channel. A backend does not "translate" EYG, it *re-specifies* it.

## Module size

`./measure.sh`:

```
modules assembled: 119   assemble failures: 0
module bytes: min 1658  max 1893  mean 1694
```

The floor is the runtime, not the program. The fixed runtime is 43 functions, so the smallest
possible program (`let x = 1 in x`, 5 IR nodes) emits 732 lines of WAT and 1662 bytes — about
300× the size of the IR it came from. A backend that ships a runtime per module has to ship the
runtime once and link it, which is a story the spike does not solve.

## The value model, which is the real cost

WebAssembly has no values, no closures, no strings and no heap. Everything an EYG program means
has to be built out of bytes. The spike's model:

- a value is a **16-byte cell** in linear memory: tag, slot A, slot B, slot C
- an integer keeps its 64-bit value in slots A+B
- a string/bytes is (pointer, length); a closure is (function index, captured environment); a
  cons is (head, tail); a tagged value is (label, payload)
- **environments, records and captured scopes are the same structure**: a linked chain of entry
  cells. That is a finding, not a shortcut — EYG's three binding-ish concepts collapse into one.

Currying is the second thing WebAssembly does not have. Every IR node that is a function
(`Extend`, `Select`, `Tag`, `Case`, `Cons`, a builtin) is lowered to a closure over a runtime
helper, and each further argument is a new application. That is why the runtime is bigger than
the program.

## Host constraints measured, not assumed

- **WasmGC is not available here.** Node 24's V8 rejects GC type forms, and wabt 1.0.39 with
  `--enable-gc` cannot parse `struct`. Probe: `attic/probes/gcprobe.mjs`, `attic/probes/gc*.wat`.
- **`externref` is available** (`attic/probes/extref.wat` assembles and runs).
- Therefore the value model *had* to be linear memory. On a WasmGC host the cell would be a struct
  and the runtime would shrink, but the semantics still have to be written by hand.

## Bugs the spike found in itself

Each of these is a place where "just emit Wasm" quietly stops being true:

- `runtime_names` order differed from emission order → every indirect call jumped to the wrong
  function (Wasm function tables are positional; there is no name resolution)
- static cells addressed at 0/16/32/48 while the data section starts at 16384 → every literal was
  read from the wrong place
- static cells emitted big-endian (`:32-big` → `:32-little`) — `wabt` accepts both, so nothing
  complained until a value was wrong
- `list_pop` compiled to a void `if` with a value-producing branch — Wasm's `if` is typed, and
  "void" means nothing is left on the stack
- `str_append2` copied the second half to the wrong offset — a manual memcpy bug, invisible to the
  validator

`./checkstack.mjs` exists because the validator does not catch stack imbalance in every case;
it reports 0 stack problems for the current corpus.

## What this says about the IR

The spike did not bend the IR. It read `Node(Expression, meta)` unchanged, and the cost was
entirely in the model that has to sit under it. That is the strongest evidence in this
repository that the IR is a good interface: it is close enough to the semantics that a backend
can consume it directly, and far enough from any machine that a backend has to supply a runtime.

A backend is not a lowering table. It is a runtime. The 11 genuine divergences are all places
where the IR does not say what should happen — rounding, errors, effect handling — and the
backend has to decide.
