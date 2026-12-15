# Second backend, measured: IR → LLVM IR

Throwaway. Not shipped, not run by `entry.eyg`. This is the LLVM half of the measurement
started in [`../eyg2wasm/RESULTS.md`](../eyg2wasm/RESULTS.md): if a WebAssembly backend costs
this much, what does a *real* compiled target cost?

Run it:

```sh
cd spike/eyg2llvm
./gen.sh          # 119 fixtures out of spec/
./emit.sh         # one .ll per fixture into ll/
./classify.sh     # clang each one, run it, diff against `eyg eval`
./ctorcoverage.sh # one fixture per IR constructor
```

`clang` is not installed on this host. The toolchain comes from a container
(`podman run -i --rm alpine:latest`, `apk add clang llvm gcc`; Alpine clang 22.1.3). Bind
mounts are refused by the sandbox here, so the sources are piped in as a tar. `gcc` is
required as well: clang links through `posix_spawn` and fails without it.

## What was written, and how much of it

| file | lines | what it is |
| --- | --- | --- |
| `runtime.ll` | 890 | hand-written LLVM IR: value cells, closures, partial application, records, lists, the printer, 12 builtins |
| `src/eyg2llvm/compile.gleam` | 430 | the lowering, IR node → LLVM instructions |
| `src/eyg2llvm/ir.gleam` | 146 | an independent reader for the dag-json encoding (deliberately not imported from `packages/gleam_ir`) |
| `src/eyg2llvm/main.gleam` | 58 | driver |
| | **1524** | total backend code |

The split is the point. LLVM gives you calls, typed memory, libc and a linker. It does **not**
give you values, closures, partial application, records, a result channel or a printer, and the
runtime is 890 of the 1524 lines — 58% of the backend is the value model, not the lowering.

For a whole program the emitted `.ll` averages 907 lines and 24,810 bytes. The runtime is 890
lines / 24,280 bytes of that. The actual lowering per program is **10–69 lines, mean 17**. The
lowering is trivial; the runtime is the cost.

## The value model

A value is one 40-byte cell:

```
%V = type { i64, i64, ptr, ptr, ptr }   tag, a, b, c, d
```

with tags `0 integer, 1 string, 2 binary, 3 cons, 4 tagged, 5 closure, 6 partial, 7 vacant,
8 record, 9 tail, 10 unapplied tag`.

One 24-byte cell serves environments, record fields and captured partial arguments at the same
time:

```
%E = type { ptr, ptr, ptr }   next, label, value
```

That collapse is not a shortcut in this spike; it is a property of EYG. Single-argument
application, a record field and a captured constructor argument are all the same shape — one
label-less link holding one value. The WebAssembly spike found the identical structure and had to
pack it into 16 bytes because Wasm has no pointers. Here it fits in a struct.

**This is the one real advantage LLVM has over WebAssembly.** Function pointers and linked
chains can be stored as `ptr` fields instead of laundered through `i64`. Everything else had to
be written by hand in both cases.

## Coverage

| measure | result |
| --- | --- |
| fixtures emitted | 119 of 119 |
| fixtures that compile with clang | 119 of 119 |
| output identical to `eyg eval` | 68 |
| output differs | 6 |
| nodes the backend refuses | 45 fixtures |
| IR constructors expressible | 18 of 21 |
| constructors refused | `Perform`, `Handle`, `Reference` |
| builtins implemented | 12 of the 30 in `packages/gleam_interpreter/src/eyg/interpreter/builtin.gleam` (`all()`, L397-433) |
| native binary size | 24,864–25,192 bytes, mean 24,904 |
| constructor fixtures matching the interpreter | 17 of 22 (`./ctorcoverage.sh`) |

The three refusals are the same three as in the WebAssembly spike, for the same reason. LLVM has
no resumable stack, so `Perform`/`Handle` have nothing to suspend; and resolving a CID needs a
fetch, which is an effect, not a lowering. A compiled backend has to ship a runtime *for*
references, which is exactly the "backend is a runtime project" finding.

## What the six mismatches are

| fixture | EYG | LLVM spike | class |
| --- | --- | --- | --- |
| n5, x27, x28 | `Binary(1 bytes): AQ==` | `"..."` raw bytes | printing shape |
| x36, x37 | `{person: "new", place: "Burnley"}` | duplicate fields, insertion order | record semantics |
| x94 | `3` (`string_length` of `"ß↑e̊"`) | `8` | graphemes vs bytes |

A seventh row used to be `n20`, a `Reference` node, listed as a reference-handling mismatch. It
was not a mismatch: the spike's independent IR reader could not decode a CID at all, so `n20`
produced no module and `emit.sh` copied the previous fixture's `out.ll` into `ll/n20.ll`. `n20`
is decoded now and classified as a refusal (`rejected nodes: Reference`), which is why refusals
are 45 and mismatches 6.

Two of these are honest host limits. LLVM has no notion of a Unicode grapheme, so
`string_length` returns bytes; EYG's reference implementation uses Gleam graphemes. A compiled
target that wants graphemes must ship or link a Unicode library — that is a dependency, not a
lowering detail. Record field ordering is the same story: the reference implementation uses a
`Dict`, the spike uses a cons chain, and the two disagree on what "the record" means when a field
is extended twice. The IR does not say.

That is the general result: **every mismatch is a place where the IR is silent and the backend
had to invent an answer.**

## Things LLVM genuinely cannot do here, and one it can

**Cannot**, without a runtime: partial application, records, a result channel, `Vacant`.

**Can**: represent all of them *as data*. `Vacant` is tag 7 in the cell — a hole is a perfectly
valid LLVM value as long as every value is boxed. What LLVM cannot do is give a hole a *type*.
The ADR's earlier claim that "a hole is not a valid LLVM value" was wrong in the narrow sense and
right in the important one: you get a hole only by abandoning the type system LLVM exists for.

### The bugs the measurement surfaced

Writing the backend by hand was the cost. Four classes of error each cost a round trip, and none
of them are documented in LLVM tutorials aimed at people coming from a high-level language:

1. `ret ptr @f(x)` is not legal — a call must be its own instruction, then `ret` the register.
2. `store i64 x, ptr p, i64 8` (indexed store) is rejected by clang 22; use `getelementptr` +
   `store`.
3. A global string's declared array length must equal the *decoded* byte count including the
   terminator; `\22` is one byte, not two. Getting this wrong fails the whole translation unit.
4. Two nodes needing the same constructor emitted the same function twice. Names have to be
   derived from the constructor, not from a counter.
5. `emit.sh` wrote `ll/$name.ll` from whatever `out.ll` was lying around. A fixture the reader
   could not decode wrote no `out.ll`, so its entry in the corpus was another fixture's module.
   The reader also misread the reference node: dag-cbor writes a CID as the tagged map
   `{"/": "baguq..."}`, and `ir.gleam` looked for a `"/"` field on the node itself. Both are fixed
   (`rm -f out.ll` before each run; a `cid()` decoder reading `l` as a map) and the corpus was
   regenerated.

Those are not language problems, they are the friction of hand-writing IR. A real backend would
generate through a library, not a string concat.

## MLIR: what it would take, estimated

MLIR could not be installed on this host or in the Alpine container used above
(`podman run -i --rm alpine:latest sh -c 'apk search mlir'` returns nothing), so this section is
an **estimate, not a measurement**, and it is labelled as such wherever it is cited.

The estimate is anchored on the LLVM number. MLIR is a framework for building IRs; you would
define a dialect for EYG's semantics, then lower it to the LLVM dialect, then use `mlir-translate`
to get LLVM IR. That means:

- the same 890-line value model, because MLIR's builtin types are integers, floats and
  aggregates — no closures, no records, no holes;
- plus a dialect definition (operations, verifiers, type registration), which is C++;
- plus at least two lowering passes (EYG dialect → LLVM dialect).

EYG already has the dialect idea informally: `Node(Expression, m)` is the source dialect,
`gleam_compiler`'s `unnest`/`alpha`/`k` is a private lowering, and the emitted JS is the target.
MLIR would make that structure explicit and give it pass infrastructure, but it would move the
compatibility surface — the thing published CIDs depend on — into a C++ library the repository
does not control. The cost is not "write MLIR instead of LLVM IR", it is "let an external
toolchain own the interface".

## Read this alongside

- [`../eyg2wasm/RESULTS.md`](../eyg2wasm/RESULTS.md) — the same measurement on Wasm, including
  the abandoned byte encoder and the WasmGC dead end.
- [`../../docs/world/decisions/ADR-001-ir-as-the-stable-interface.md`](../../docs/world/decisions/ADR-001-ir-as-the-stable-interface.md)
  — the decision these two spikes support.
