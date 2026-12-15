---
name: From text to a running program
description: The stages an EYG program passes through, which package owns each stage, and where to look when one stage behaves surprisingly.
---

# From text to a running program

**Why this document exists.** EYG is not one compiler; it is a chain of packages, and the thing
you type is only an adapter for the real program. When a program fails, the question is *which
stage failed* — the lexer, the elaboration pass, the type checker, the interpreter, the host
effect layer, or the hub that resolves a reference. This document names each stage and the file
that implements it, so an end user can read an error correctly and a maintainer can open the
right package before changing anything.

For the representation itself, read [`guides/ir.md`](./ir.md) first. This document is about what
happens to it.

---

## The short version

```
argv ─▶ read source ─▶ parse ─▶ (optional elaboration) ─▶ (optional type check) ─▶ run | compile
                         │
                         └── IR JSON is parsed *before* text: an IR document is a program
```

1. **There is no syntax to compile.** The parser is one of several *adapters* into the IR. A
   `.eyg.json` IR document is accepted by the same entry point as text.
2. **The pipeline is one function per stage**, all of them reachable from `packages/gleam_cli`.
3. **Type checking is not part of running.** `eyg run` and `eyg eval` never type-check; `eyg check`
   does. A program with a type error can still run, and the builtins catch at runtime what
   inference would have caught statically.
4. **Effects are not calls.** `perform` produces a break out of the evaluator, and the CLI's host
   layer decides what to do with it. That is the seam between "the language" and "the machine".

---

## The pipeline end to end

```mermaid
flowchart TD
    A["argv: eyg run file.eyg -c ... --classes table.json"] --> B["args.parse<br/>cli/args.gleam"]
    B --> C["config.load + with_classes<br/>cli/internal/config.gleam"]
    C --> D["read_input: file, inline or stdin<br/>loam/source.gleam"]
    D --> E["parse_with<br/>loam/source.gleam"]
    E --> F{"is the text valid dag-json?"}
    F -->|yes| G["Node(Location)<br/>IR is already the program"]
    F -->|no| H["lex -> tokens -> expression<br/>gleam_parser"]
    H --> G
    G --> I{"--classes table given?"}
    I -->|no| J["program: Node(Location)"]
    I -->|yes| K["decode table + elaborate pass<br/>analysis/class_/elaborate.gleam"]
    K -->|rewritten| J
    K -->|unsolvable hole| X["error: / hint: ... exit 1<br/>nothing is run"]
    J --> L{"command"}
    L -->|parse| M["print IR JSON"]
    L -->|elaborate| N["print selections + IR JSON"]
    L -->|check| O["type inference<br/>analysis/inference/levels_j/contextual.gleam"]
    L -->|eval| P["expression.execute - pure<br/>gleam_interpreter"]
    L -->|run, script, shell| Q["block.execute - effects<br/>loam/execute.gleam"]
    L -->|compile| R["compiler.to_js<br/>gleam_compiler"]
```

Every arrow is a function you can find in the repository; the file names in the labels are the
ones to open.

---

## Stage by stage

### 1. Arguments and config

`packages/gleam_cli/src/eyg_cli.gleam` is the entry point: it parses argv, loads the config, and
dispatches to one module per subcommand. Each subcommand lives in
`packages/gleam_cli/src/eyg/cli/<command>.gleam`.

The only dialect switch the CLI carries is `--classes <table>`; it is pulled out of the argument
list before the command is read and stamped onto the config
(`packages/gleam_cli/src/eyg/cli/internal/config.gleam`).

| subcommand | what it does | source |
| --- | --- | --- |
| `eyg parse` | text (or IR) → IR JSON, printed | `cli/parse.gleam` |
| `eyg elaborate` | run the class-dictionary pass and print every rewrite | `cli/elaborate.gleam` |
| `eyg check` | type inference only, prints the inferred type | `cli/check.gleam` |
| `eyg eval` | evaluate a **pure** expression and print the value | `cli/eval.gleam` |
| `eyg run` | evaluate an expression, running its effects | `cli/run.gleam` |
| `eyg script` | run a module exposing `script: (List(String)) -> Int`; the Int is the exit code | `cli/script.gleam` |
| `eyg compile` | IR → JavaScript text | `cli/compile.gleam` |
| `eyg shell` | REPL: keeps the scope between lines | `cli/shell.gleam` |
| `eyg share` | bundle local imports into content references | `cli/share.gleam` |
| `eyg fetch` | fetch a CID from the configured origin | `cli/fetch.gleam` |
| `eyg publish` | upload a module to the hub | `cli/publish.gleam` |
| `eyg overlay` | run a program under the overlay policy gate | `cli/overlay.gleam` |

### 2. Reading the source

`loam/source.gleam` defines `Input = File | Code | Stdin`, resolves a relative file path against
the working directory (`normalize_input`), and strips a `#!` shebang so a script can be executable.

The origin is remembered, because it is what error messages are rendered against later:

| origin | meaning |
| --- | --- |
| `Disk(path)` | a file on disk; relative imports resolve against its directory |
| `Inline` | `-c '<code>'` |
| `Pipe` | stdin |
| `Repl` | the shell |
| `Content(cid)` / `Release(package, version, cid)` | a module fetched from the hub — no text, so no code span |

### 3. Parsing: two parsers, one of which is not a parser

`loam/source.gleam`'s `parse_with/3` is the whole of "how text becomes IR":

```
strip_shebang
   |
   +--> json.parse(code, dag_json.decoder(...))   # an IR document is a program
   |
   +--> parser.all_from_string_with(code, blocks) # lexer -> tokens -> expression
```

- Lexer: `packages/gleam_parser/src/eyg/parser/lexer.gleam`
- Tokens, whitespace and comments dropped: `.../parser/token.gleam`
- Expression grammar: `.../parser/parser.gleam`
- Every node is annotated with `source.Location(origin, Text(code, span))`, so later stages can
  print a caret under the failing expression. A hand-written IR document carries
  `Location(origin, Json)` and therefore no span.

The output of both parsers is the same type, `ir.Node(source.Location)`. That single line is the
reason "EYG has no syntax" is true in code, not just in the manifesto.

### 4. The opt-in dialect, and the elaboration pass

`packages/gleam_cli/src/eyg/cli/internal/opt_in.gleam` is the *only* place the switch is read, so
every command that runs the pass runs the same code:

- `blocks = config.opt_in.classes != None` — the lexer accepts `"""` string blocks only then.
- If a table is given, `elaborate.elaborate` rewrites every unbound identifier whose label names a
  declared class into the dictionary chosen for the type at that use site.
- If any class hole cannot be filled, the pass emits `error:`/`hint:` pairs and the command exits 1
  **before** anything is run. A half-rewritten program is not a program.

```mermaid
flowchart LR
    A["--classes table.json"] --> B{"table present?"}
    B -->|no| C["plain dialect: triple quotes are three empty strings, a class name is an ordinary variable"]
    B -->|yes| D["lex with blocks on"] --> E["infer, pin the type at each class hole"] --> F["rewrite the hole to the chosen dictionary"]
    F --> G["the rewritten IR is what run/check/compile see"]
```

See [`guides/class_dictionaries.md`](./class_dictionaries.md) for the semantics and
[`notes/metatheory-class-dictionaries.md`](../notes/metatheory-class-dictionaries.md) for the
normative rules.

### 5. Type inference (optional)

Inference lives in `packages/gleam_analysis/src/eyg/analysis/inference/levels_j/contextual.gleam`
and works directly on the IR. It is contextual and level-based, and it returns a `Step` that may
ask for a reference:

```
infer.check(context, program)
   └─ infer.Lookup(reference:, resume:)   # "I need the type of #bafyrei... / @standard / ./fs/index.eyg"
```

`cli/check.gleam` answers those lookups: fetch from the hub, read the file for a relative import,
recurse into the dependency with its own directory, guard against import cycles, and pass each
path through a **gate** — for `overlay` this is the policy check that decides whether a program may
read a given file.

The effect types come from the harness itself:

```gleam
infer.pure() |> infer.with_effects(interface.types(computer.effects()))
```

so a program's inferred type records *which effects it can perform* — that is what makes effect
capabilities visible to the type checker without the language having effect declarations.

### 6. Running: the interpreter and the host loop

`eyg eval` and `eyg run` both end up in `packages/loam/src/loam/execute.gleam`:

| command | entry | effect handling | prints value | exit code |
| --- | --- | --- | --- | --- |
| `eval` | `execute.pure_loop(expression.execute(program, []))` | references resolve, effects do **not** | yes | 0, or 1 on error |
| `run` | `execute.block(program, [], state)` | effects run through the harness | no | 0, or 1 on error |
| `script` | `execute.block(<source>.script(argv), [], state)` | effects run | no | the `Int` the script returns |
| `shell` | `execute.block(<source>.shell(...), scope, state)` | effects run, scope persists | yes, per line | 0 |

The interpreter stops whenever it needs something the language cannot provide: an effect that no
handler installed, or a module it has not fetched yet. Those are not crashes — they are
resumable breaks, and the loop in `loam/execute.gleam` is what answers them:

```mermaid
sequenceDiagram
    participant I as Interpreter
    participant L as HostLoop
    participant H as Harness
    participant C as HubCache
    I->>L: Error(UnhandledEffect("StandardOut", value), env, k)
    L->>H: computer.cast("StandardOut", value)
    H->>H: computer.extrinsic(effect, origin)
    L->>I: block.resume(result_value, env, k)
    Note over I: evaluation continues exactly where it stopped
    I->>L: Error(UndefinedReference(#bafy...), env, k)
    L->>C: cache.fetch(cid) -> Fetch + Hash effects
    L->>I: block.resume(module_value, env, k)
```

The same `resume` mechanism is what makes a reference transparent to a program: `@standard` looks
like a value, and the runtime quietly fetches it.

Errors are turned into the trace you see on the terminal by `execute.render_error`, which walks the
continuation stack for `Trace` frames and marks the deepest frame whose origin is your code.

### 7. Compiling to JavaScript

`eyg compile` never runs the program. `packages/gleam_compiler/src/eyg/compiler.gleam` is:

```mermaid
flowchart LR
    A["IR"] --> B["infer purity<br/>annotation: Bool"]
    B --> C["alpha - unique variable names"]
    C --> D["k - lift impure applications into lets"]
    D --> E["unnest - flatten nested lets"]
    E --> F["monadic - effectful lets become bind"]
    F --> G["js.render - JavaScript text"]
```

The purity annotation is inferred with the same analysis `check` uses: an expression whose effect
set unifies to `Empty` is pure, and pure code is emitted as plain JS. Only when the program
contains `Perform`, `Handle`, `fix`, `list_fold` or `binary_fold` does the compiler emit the
`bind`/`handle` trampoline and an `extrinsic` handler you supply as a string.

`eyg compile -c 'perform StandardOut("hi\n")'` prints that trampoline;
`eyg compile -c 'let x = 5 !int_add(x, 2)'` prints three lines.

### 8. Publishing: IR becomes an address

A published module is the dag-json encoding of its IR, wrapped in a CAR archive
(`packages/gleam_ir/src/eyg/ir/car.gleam`), addressed by a CIDv1 (sha256, base32). Two
consequences for anyone editing the language:

- the node codes in `dag_json.gleam` are part of the public interface;
- a change to a constructor's *meaning* changes every program that references it.

`eyg share` rewrites `import "relative/path"` into content references so a program can travel
without the local filesystem. See [`guides/publishing_modules.md`](./publishing_modules.md).

---

## A worked example

```eyg
let x = 5
x
```

**parse** — `eyg parse -c 'let x = 5 x'` prints:

```json
{"0":"l","l":"x","t":{"0":"v","l":"x"},"v":{"0":"i","v":5}}
```

**parse again, from IR** — feeding that JSON back to `eyg parse` prints the same JSON. The text
parser is never reached, because the JSON decoder succeeded first.

**evaluate** — `eyg eval -c 'let x = 5 x'` prints `5`.

**check** — `eyg check -c 'let x = 5 x'` prints `Integer`.

**run** — `eyg run -c 'let x = 5 perform StandardOut(!int_to_string(x))'` writes `5` and exits 0.

The three things this shows: the IR is the program, the type checker is a separate pass, and
`perform` is a node in the tree rather than a call.

---

## Where to look when something is wrong

| symptom | first place to look |
| --- | --- |
| `error: unexpected ...` from the parser | `packages/gleam_parser/src/eyg/parser/parser.gleam` (and `lexer.gleam` for tokens) |
| a `"""` block is rejected | the `--classes` flag: `cli/internal/opt_in.gleam` |
| class hole cannot be filled | `packages/gleam_analysis/src/eyg/analysis/class_/elaborate.gleam` |
| type error, but the program ran anyway | inference is only run by `check` and by the elaboration pass |
| `error: unhandled effect Foo(...)` | no handler was installed, and the runtime's harness does not define `Foo` |
| `error: failed to load module #...` | `loam/execute.gleam` and `packages/gleam_hub/src/eyg/hub/cache.gleam` |
| an integer silently breaks the run | `break.Unrepresentable` — integers must be exactly representable on the target |
| the JS output looks wrong | `packages/gleam_compiler/src/eyg/compiler/ir.gleam` first, then `js.gleam` |

---

## Conformance: what "correct" means here

The behaviour of the language is fixed by suites, not by prose:

| suite | cases | what it fixes |
| --- | --- | --- |
| [`spec/ir_suite.json`](../spec/ir_suite.json) | one per constructor | the dag-json encoding and the CID of each node |
| [`spec/evaluation/core_suite.json`](../spec/evaluation/core_suite.json) | 27 | evaluation of the core constructors |
| [`spec/evaluation/builtins_suite.json`](../spec/evaluation/builtins_suite.json) | 70 | every builtin, including edge cases |
| [`spec/evaluation/effects_suite.json`](../spec/evaluation/effects_suite.json) | 10 | `perform` and `handle` semantics |

A change that passes these suites is a compatible change. `eyg script entry.eyg` from the
repository root runs every suite in `eyg_packages/`.

One stale spot to be aware of: `spec/README.md` still lists a `hs` "shallow" node. Neither
`tree.gleam` nor `dag_json.gleam` produces it, and the interpreter's shallow handler is commented
out (`state.gleam:277-280`). The code is right; the spec text is a leftover.

---

## Related documents

- [`guides/ir.md`](./ir.md) — the representation itself, and why it is the interface.
- [`guides/ir_interpreter.md`](./ir_interpreter.md) — how the reference interpreter runs the IR.
- [`guides/ir_backends.md`](./ir_backends.md) — the contract a second runtime or compiler must keep.
- [`guides/syntax.md`](./syntax.md) — the surface syntax the adapter accepts.
- [`guides/cli_effects_reference.md`](./cli_effects_reference.md) — the effects the CLI can run.
