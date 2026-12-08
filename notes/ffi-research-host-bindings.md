---
name: ffi-research-host-bindings
description: How five languages handle a program that names a host binding the machine does not provide - Erlang, Node/JavaScript, Python, Rust and the WASM component model - with the source for each claim and, where a toolchain was available, the error reproduced on this machine.
date: 2026-12-07
---

# When the host does not have the binding

The question milestone 15 has to answer: an EYG IR module can name a host function the machine running
it does not have. What should the language do, and what should it say? This is the evidence, not the
decision.

Each row below is either a quotation from the language's own documentation or an error produced on
this machine on 2026-12-07. Toolchain versions are the ones installed here.

## 1. Erlang - the fallback is mandatory, and that is the friendly answer

"Each NIF must have an implementation in Erlang to be invoked if the function is called before the NIF
library is successfully loaded. A typical such stub implementation is to call `erlang:nif_error` which
will raise an exception. The Erlang function can also be used as a fallback implementation if the NIF
library lacks implementation for some OS or hardware architecture for example."
([erl_nif, OTP 29.1.3](https://www.erlang.org/doc/apps/erts/erl_nif.html), retrieved 2026-12-07)

The rule forces the author to write *both* the native binding and the pure-language version. Nothing
can be called that has no definition at all: either the native code runs, or the stub raises
`nif_error("NIF library not loaded")`. Failure is explicit and localised to the function, and the
program can still run if it never reaches that function. Note the sharp edge Erlang documents in the
same page: an unused local stub is optimised away and the library then fails to load - the rule is
checked, and the check is unforgiving.

**Why it is the most user-friendly.** The user never sees a missing binding as a mystery; they see a
named function that says why it cannot run, and a working alternative for the platforms where native
code is unavailable.

## 2. Node - resolution fails with the thing it looked for and where it looked

Reproduced with Node v24.22.1:

```
$ node -e "require('does-not-exist')"
Error: Cannot find module 'does-not-exist'
Require stack:
- /tmp/[eval]

$ node --input-type=module -e "import nope from 'does-not-exist'"
Error [ERR_MODULE_NOT_FOUND]: Cannot find package 'does-not-exist' imported from /tmp/[eval1]
```

The message names the specifier, names the importing file, and - for CommonJS - prints the require
stack, i.e. the search context. Node's own error taxonomy gives this a code, `ERR_MODULE_NOT_FOUND`
([Node.js Errors documentation](https://nodejs.org/api/errors.html), retrieved 2026-12-07), and the
ESM resolver distinguishes "Invalid Module Specifier", "Invalid Package Configuration", "Package Import
Not Defined", "Module Not Found" and "Unsupported Directory Import"
([Node.js ESM resolution](https://nodejs.org/api/esm.html), retrieved 2026-12-07).

**The lesson for EYG:** a good missing-binding error states the name, the place it was expected, and
the reason it is not there - and separates "I never looked" from "I looked and found nothing". Node's
failure is per-call, not a pre-flight audit: the program dies at the first unresolved import, not at
startup with a list.

## 3. Python - two failure modes, both named

Reproduced with Python 3.15.2:

```
$ python3 -c "import does_not_exist"
ModuleNotFoundError: No module named 'does_not_exist'

$ python3 -c "import ctypes; ctypes.CDLL('does_not_exist.so')"
OSError: does_not_exist.so: cannot open shared object file: No such file or directory
```

C extensions fail as import failures; `ctypes` - the "call something the host already has" path, the
closest analogue to a granted EYG FFI - fails as an OS error carrying the file name and the reason.
Neither is a pre-check: the failure happens at the moment the binding is needed.

## 4. Rust - the check is the linker, and it happens before anything runs

Reproduced with rustc 1.100.0 (0ef1bc386 2026-11-09) (Fedora 1.100.0-1.fc45):

```
$ cat rffi.rs
extern "C" { fn missing_host_binding(x: i32) -> i32; }
fn main() { println!("{}", unsafe { missing_host_binding(1) }); }
$ rustc rffi.rs -o rffi
error: linking with `cc` failed: exit status: 1
  = note: /usr/bin/ld.bfd: rffi.rffi...rcgu.o: in function `rffi::main':
          ...: undefined reference to `missing_host_binding'
  = note: some `extern` functions couldn't be found; some native libraries may need to be installed or have their path specified
  = note: use the `-l` flag to specify native libraries to link
```

Rust does not have a runtime to fail in, so the check is deferred to link time and it is *complete*:
every declared extern is resolved or the program never exists. The compiler's own note even names the
remedy (`-l`). The cost is that the failure is written in the vocabulary of the toolchain, not of the
program.

## 5. WASM component model - imports are declared, and the host must satisfy all of them before the
guest runs

"A type used to supply host functionality to components. Values are defined in a `Linker` by their
import name and then components are instantiated with a `Linker` using the names provided for name
resolution of the component's imports." And under `instantiate_pre`: "Returns an error if this linker
doesn't define a name that the `component` imports or if a name defined doesn't match the type of the
item imported by the `component` provided." ([wasmtime `component::Linker`](https://docs.wasmtime.dev/api/wasmtime/component/struct.Linker.html), retrieved 2026-12-07)

Wasmtime also offers the escape hatch, and documents what it costs:
`define_unknown_imports_as_traps` - "By default a `Linker` will error when unknown imports are
encountered when instantiating a `Component`. This changes this behavior from an instant error to a
trap that will happen if the import is called." Import names are semver-qualified
(`wasi:cli/stdout@0.2.0`), so the host's satisfaction of an import is checked against a *version*, not
a name.

**The lesson for EYG:** this is the shape EYG already has. A certificate declares a name, an export,
an arity and a type; the component model checks exactly those properties, all of them, before any
instruction runs. And it shows the two policies: fail at instantiation, or stub and trap at the call.

## What the five say together

| language | when it fails | does it check everything up front | what the message names |
| --- | --- | --- | --- |
| Erlang | at the call, if the library never loaded | no - load is explicit, per module | the function, and a reason the author wrote |
| Node | at the first unresolved import | no | the specifier, the importer, the search stack |
| Python | at the import or at the `CDLL` call | no | the module or file, plus the OS reason |
| Rust | at link time, before the program exists | yes | the symbol, and how to supply it |
| WASM components | at instantiation, before the guest runs | yes | the import name and the type mismatch |

The two designs that check everything before running are Rust's and Wasmtime's. The two that are kindest
to a human are Erlang's (there is always a fallback) and Node's (the error tells you what it looked for).
A design that takes the check from Wasmtime and the wording from Node gets both: fail at grant time, list
every binding the program needs, and say where the host looked.

## What EYG does today, measured on HEAD

Three commands run 2026-12-07 on branch `modula`, HEAD `864e68d`, from the repository root:

```sh
bun packages/gleam_cli/bin/eyg-dev.mjs check -c '!nope(1)'
# error: missing builtin '!nope'   hint: the builtin contract for this run does not grant '!nope'
bun packages/gleam_cli/bin/eyg-dev.mjs --ffi ./host.mjs --certificate ./c.eygffi.json check -c '!two(1, 2)
# --ffi ./host.mjs: two is declared with export missing_export, which the module does not export
```

The pieces exist, in three places, at three different times:

- **At grant time** the CLI already audits a `--ffi` module against its own certificate before anything
  runs: it reads the module's export list and refuses the grant if a declared `export` is not there
  (`packages/gleam_cli/src/eyg/cli/internal/contract.gleam:410-427`). At HEAD `864e68d` it reported only
  the *first* such name - `[missing, ..]` - not the whole list. Commit `5329630` on 2026-12-07 changed
  that: every declaration whose export is absent is named, with the file the declaration came from and
  the module's export list, and a declared arity outside 1..4 is refused where it is read. The policy is
  `docs/world/decisions/ADR-006-host-binding-audit.md`.
- **At check time** a name the contract does not grant is an `error.MissingBuiltin` type error
  (`packages/gleam_analysis/src/eyg/analysis/type_/binding/debug.gleam:87`), one name per error, with the
  offending line printed.
- **At call time** the reference runtime returns `break.UndefinedBuiltin(identifier)`
  (`packages/gleam_interpreter/src/eyg/interpreter/state.gleam:125`, `:225`), and the emitted JavaScript
  throws `{eygBreak: {UndefinedBuiltin: exported}}` (`packages/gleam_compiler/src/eyg/compiler/js.gleam:200`,
  `:316`).

So the language already has Wasmtime's policy for the case where the bindings are declared in a
`--certificate`, and Node's per-call policy for every other case. What it does not have is a record, beside
a published module, of which host bindings it expects - which is why a module pulled from the hub finds
out one name at a time, at the first call site the checker happens to reach.

## The three candidate designs, evaluated

**A. Bundle the FFI code with the IR package.** The certificate travels with the module: name, export,
arity, type. This is the Erlang shape - the binding and a definition of what it means are published
together.
- *Cost:* a second root in the container, which the hub rejects today - `packages/hub/src/hub/modules/bundle.gleam:13-34`
  errors "bundle must contain single root"; or a separate object the consumer has to fetch and cache
  (`notes/ffi-presentation-manifest-container.md`).
- *Consequence:* the document stops being the whole story, which is exactly what
  `invariant.manifest-outside-the-term` already accepts for the performance manifest. The code itself
  cannot be bundled - a browser cannot ship a Node module - so bundling the *certificate* is the only
  thing that can actually be bundled.
- *Fails to answer:* it cannot tell a consumer what the *machine* they are running on provides.

**B. A pre-run presence check.** Before evaluation, collect every `ir.Builtin` name in the term, intersect
it with the granted set, and refuse the run if anything is missing, listing all of the misses at once.
- *Cost:* one walk of the term - the same walk roadmap item 12 is about - plus a place to put the audit.
  It is a check, and `check` already walks the term, so the cheapest version is to make `check` report
  the full set rather than the first miss.
- *Consequence:* Wasmtime's guarantee, and it is honest: the run never starts with a binding it cannot
  satisfy.
- *Fails to answer:* where the binding was supposed to come from. A name without an origin is a mystery
  to the reader.

**C. A startup error that says what it looked for and where.** Keep the lazy failure; make the message
name the binding, the module it was expected from, and the names the host does provide.
- *Cost:* wording only, plus one field: the grant has to record the *source* of each granted builtin (the
  `--ffi` module path, or the contract file) for the message to say where it looked.
- *Consequence:* Node's kindness, without Rust's completeness. A program that never reaches the missing
  function still runs - which is Erlang's virtue, accidentally.
- *Fails to answer:* nothing, except that the failure can still happen in the middle of a run.

## Recommendation, and the exact wording

**B, worded like C, with Erlang's rule attached where it is cheap.** The grant audit (B) is what makes
the guarantee true; the wording (C) is what makes the failure usable; and the reason not to require a
fallback for every binding is that EYG's builtins are not per-module native code - they are a single
granted set, so an audit is one pass, not a per-function obligation.

The wording for the audit failure, matching the CLI's existing `error:` / `hint:` shape:

```
error: this program needs 2 host bindings that this machine does not provide
hint: '!jQuery' expects export `jQuery` (--ffi ./browser.mjs was not given);
      '!fetch' expects export `fetch` (--ffi ./browser.mjs exports 3 names, none of them `fetch`)
```

And for the single-name case today, upgraded to name the source:

```
error: missing builtin '!nope'
hint: the builtin contract for this run does not grant '!nope'; this run grants 29 builtins from
      spec/builtins.json and 1 host module (--ffi ./host.mjs)
```

Two properties the wording must keep: it names *every* missing binding, not the first, and it names where
the host looked. Both come straight from Node's `ERR_MODULE_NOT_FOUND`, which prints the specifier, the
importing file and the require stack.

The decision itself, with the options inline for the owner: `notes/ffi-presentation-host-ffi-dependency.md`.
