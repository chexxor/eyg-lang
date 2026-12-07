---
name: How the EYG-IR interpreter runs a program
description: The CEK machine in packages/gleam_interpreter — its registers, its step function, how builtins and effects work, and where to change it.
---

# How the EYG-IR interpreter runs a program

**Why this document exists.** EYG programs are IR documents, and the reference implementation that
runs them is a small, explicit machine: a control expression, an environment, and a continuation
stack. Almost every surprising EYG behaviour — why `perform` does not need an effect declaration,
why a handler can wrap a computation, why `f(a, b)` is `f(a)(b)`, why an unbounded `!fix` can eat
memory — is a direct consequence of how that machine steps. This document explains the machine.
Read it before touching `packages/gleam_interpreter`, and read it when an error message tells you
something you cannot explain from the syntax guide.

The representation being executed is described in [`guides/ir.md`](./ir.md); what this document
covers is execution.

---

## The machine in one picture

```mermaid
flowchart TD
    S["start: control = E(root node), env = scope + builtins, stack = empty"] --> T{"step(control, env, stack)"}
    T -->|control is an expression| EV["eval(node, env, stack)"]
    T -->|control is a value and stack is empty| DONE["done: the value is the result"]
    T -->|control is a value and stack is not empty| AP["apply(value, env, frame, meta, rest)"]
    EV --> T
    AP --> T
    EV -->|nothing left to do| B["break: a reason + env + stack"]
    AP -->|nothing left to do| B
```

That is the entire evaluator. `state.gleam`'s `step/3` is seven lines (`state.gleam:74-80`):

```
step(c, env, k):
  E(exp), _          -> try(eval(exp, env, k))
  V(value), Empty    -> Break(Ok(value))
  V(value), Stack(f, meta, rest) -> try(apply(value, env, f, meta, rest))
```

The loop itself is in `block.gleam` (or `expression.gleam`): keep stepping until the machine
returns `Loop` or `Break`.

```
loop(next):
  Loop(c, e, k) -> loop(step(c, e, k))
  Break(result)  -> result
```

**CEK** stands for the three registers the machine carries: **C**ontrol, **E**nvironment, **K**ontinuation.

| register | type | what it holds |
| --- | --- | --- |
| control | `Control(m) = E(ir.Node(m)) \| V(Value(m))` | either an expression still to evaluate, or a value just produced |
| environment | `Env(m) = #(scope: List(#(String, Value)), builtins: Dict(String, Builtin))` | the variables in scope, and the builtins |
| stack | `Stack(m) = Stack(Kontinue, meta, Stack) \| Empty` | the work left to do after the current value is produced |

The machine is *explicit*: there is no host call stack. That is what makes effects and resumable
breaks possible, and it is also why a runtime error can print a stack trace built out of the
machine's own frames.

---

## What each constructor does

`eval/3` in `packages/gleam_interpreter/src/eyg/interpreter/state.gleam` turns a node into either a
value or more work. Everything is an expression, so there is no statement handling:

| node | effect on the machine |
| --- | --- |
| `Integer`, `String`, `Binary`, `Empty`, `Tail` | becomes a value immediately |
| `Lambda(param, body)` | becomes a `Closure(param, body, env.scope)` — the scope is captured, not looked up later |
| `Variable(x)` | looks up `x` in the scope; missing → `UndefinedVariable` |
| `Apply(f, a)` | pushes `Arg(a, env)` and evaluates `f` first |
| `Let(x, v, t)` | pushes `Assign(x, t, env)` and evaluates `v` |
| `Cons`, `Extend(l)`, `Select(l)`, `Overwrite(l)`, `Tag(l)`, `Case(l)`, `NoCases` | become `Partial(op, [])` — a function waiting for its arguments |
| `Perform(l)`, `Handle(l)` | become `Partial(Perform l, [])` / `Partial(Handle l, [])` |
| `Builtin(x)` | becomes `Partial(Builtin x, [])`; unknown → `UndefinedBuiltin` |
| `Vacant` | `break.Vacant` — a hole cannot be run, but it is a valid program to store |
| `Reference(r)` | `break.UndefinedReference(r)` — not an error, a request to the host |

Two details worth noticing:

- **Partial application is not a special case.** `Cons`, `Select`, `Tag`, `Case` are values that are
  functions. Applying one once gives `Partial(op, [arg])`; applying again gives a result, or a
  longer partial. That is why `f(a, b)` is `Apply(Apply(f, a), b)`.
- **`Reference` breaks rather than resolves.** The interpreter has no I/O. The host loop resolves it.

`apply/5` is the other half — it decides what to do with the value that just came back, based on the
frame on top of the stack:

| frame | meaning | what happens when a value arrives |
| --- | --- | --- |
| `Assign(x, then, env)` | the `let` value is ready | bind `x`, then evaluate `then` |
| `Arg(a, env)` | the function part of an application is ready | evaluate the argument, push `Apply(f, env)` |
| `Apply(f, env)` | the argument is ready | `call(f, value, ...)` |
| `CallWith(a, env)` | call `value` with the already-evaluated argument `a` | `call(value, a, ...)` |
| `Delimit(label, handler, env, _)` | an effect boundary | the value escapes the handler: pop the frame, return the value |
| `Trace(value, env)` | a closure call site | pop it, return the value, restore the caller's environment |

`call/5` is where the semantics live:

```
call(closure(param, body, captured), arg, ...)
    -> control = E(body), env = scope [arg, ..captured], stack gets a Trace frame

call(Partial(op, applied), arg, ...)
    -> op + arg, if that completes an operation, do it
    -> otherwise Partial(op, applied ++ [arg])   # still waiting

call(anything else, ...)  ->  break.NotAFunction
```

```mermaid
flowchart LR
    A["Apply(f, arg)"] --> B["eval f"] --> C["stack: Arg(arg)"]
    C --> D["eval arg"] --> E["stack: Apply(f)"]
    E --> F{"what is f?"}
    F -->|Closure| G["extend captured scope, run body"]
    F -->|Partial op| H{"enough arguments?"}
    H -->|yes| I["perform the operation"]
    H -->|no| J["Partial op, one more argument"]
    F -->|not a function| K["break: NotAFunction"]
```

---

## Builtins

There are **30** builtins, registered in `builtin.gleam`'s `default/1` and `all/0`: integers,
strings, binary, list, `equal`, `fix`, `never`. They are ordinary values in the environment —
`env.builtins` — not a special syntax, so a builtin can be passed around and partially applied like
any other function.

Each is one of four arities:

```gleam
pub type Builtin(m) {
  Arity1(fn(Value, meta, Env, Stack) -> Return)
  Arity2(...)  Arity3(...)  Arity4(...)
}
```

A builtin is called with the *machine*, not with a host function: it receives the values, the
metadata, the environment and the continuation stack, and it returns either more work or a break.
That is how `list_fold` and `fix` can build recursion without a host call stack.

```
fix(builder) = call(builder, Partial(Builtin "fixed", [builder]))
```

`!fix` is the only way to write recursion, and it is why a general EYG program has no memory
guarantee: a program without `fix` terminates, one with it may not. The spec says this plainly
(`spec/README.md`).

Builtins also enforce the runtime contract at the boundary. `cast.gleam` is the gate: `as_integer`,
`as_string`, `as_record`, `as_list`, `as_tagged` each fail with `IncorrectTerm(expected, got)` when
the value has the wrong shape. That is the runtime equivalent of a type error, and it is what
`eyg eval -c 'let x = 5 !int_add(x, "a")'` reports:

```
error: unexpected term, expected: Integer got: "a"
```

Integers must be exactly representable on the target. `int_add` checks `integer.is_safe` and
breaks with `Unrepresentable` rather than silently rounding — see
[`notes/integer-precision-on-javascript.md`](../notes/integer-precision-on-javascript.md).

---

## Effects: install a handler, then discharge it

Effects are the reason the machine has an explicit continuation stack. There are two nodes and two
operations.

**Install a handler.** `handle Label(handler, body)` is `Apply(Apply(Handle(Label), handler), body)`:

```
eval Handle(Label)        -> Partial(Handle Label, [])
apply handler             -> Partial(Handle Label, [handler])
apply body                -> push Delimit(Label, handler, env), then run body with unit
```

So the handler is not called when it is installed. `handle` brackets a computation, and the body is
run as a function of one argument - the unit value - which is why every handler in the examples is
written `(_) -> { ... }`. One label per `handle`; nest them for more than one effect. See
[`guides/advanced_effects.md`](./advanced_effects.md).

**Discharge an effect.** `perform Label(value)` calls the `Perform` partial, and `perform/4` walks
the stack looking for a matching `Delimit`:

```mermaid
sequenceDiagram
    participant M as machine
    participant S as continuation stack
    participant H as handler
    M->>S: perform Log("hi")
    S-->>M: walk frames looking for Delimit(Log)
    alt a handler is installed
        S->>M: frames between perform and handler are collected
        M->>H: call handler with the effect value, then with a resume
        Note over H: resume(value) restores those frames and continues
        H-->>M: the handler's own value
    else no handler
        M-->>M: break UnhandledEffect(Label, value)
    end
```

The frames between the `perform` and its handler are not discarded. They are reified as
`Partial(Resume(#(frames, env)), [])` and handed to the handler. Calling that `resume` puts the
frames back on the stack and continues the computation with whatever value the handler supplies:

```gleam
v.Resume(#(popped, captured)), [] ->
  Ok(#(V(arg), captured, move(popped, k)))
```

That is a delimited continuation, and it is what makes a stateful handler, a retry, or a
short-circuit expressible in a language that has no statements and no exceptions. Note the shape a
handler must have: the value arrives first, `resume` second — `(value, resume) -> ...`.

Only *deep* handlers exist today. `state.gleam:272-274` installs `Delimit(label, handler, env, False)`;
the shallow variant is commented out at `state.gleam:277-280`, and the `shallow` flag is always
false (`state.gleam:250`). If you are adding a handler mechanism, that is the seam.

**When nothing handles the effect**, the break leaves the interpreter and the host decides:

| context | what happens |
| --- | --- |
| `eyg run` / `eyg script` / `eyg shell` | the label is cast against the harness (`loam/platform/computer.gleam`), the host runs it, and `block.resume` continues the computation |
| `eyg eval` | there is no effect loop, so the program fails: `error: unhandled effect StandardOut("hello\n")` |

That asymmetry is the reason `eval` is described as "pure": evaluation stops at the first effect.

---

## The resumable break: the interpreter's only interface to the world

`break.gleam` lists the reasons the machine stops. Only two of them are not errors — they are
requests:

| break | meaning | who answers it |
| --- | --- | --- |
| `UnhandledEffect(label, value)` | this program wants to do something | the harness (`loam/platform/computer.gleam`) |
| `UndefinedReference(reference)` | this program needs a module it does not have | the hub cache, via `Fetch` and `Hash` effects |

Everything else — `UndefinedVariable`, `Vacant`, `NotAFunction`, `MissingField`, `NoMatch`,
`IncorrectTerm`, `Unrepresentable` — is a real failure and is rendered by
`loam/execute.gleam`'s `render_error`.

```mermaid
flowchart TD
    A["interpreter: Break(Error(reason, meta, env, stack))"] --> B{"kind of reason"}
    B -->|UnhandledEffect| C["computer.cast(label, value)"] --> D["computer.extrinsic(effect, origin)"] --> E["block.resume(value, env, stack)"]
    B -->|UndefinedReference| F["lookup(reference)"] --> G["hub cache: Fetch + Hash"] --> E
    B -->|anything else| H["render_error: description, hint, stack trace"]
```

A `Trace` frame is pushed on every closure call (`state.gleam`'s `trace/3`), which is what a
runtime stack trace is made of: the failing node's location plus every `Trace` frame, innermost
first, with the deepest frame from your own source marked with `→`.

```
error: unhandled effect StandardOut("hello\n")
hint: handle this effect or run the program in a runtime that supports it

→ in <inline>:1
 1 | perform StandardOut("hello\n")
     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
```

---

## A worked trace

`perform StandardOut("hi\n")` parses to `Apply(Perform("StandardOut"), String("hi\n"))`.

| step | control | stack | what happened |
| --- | --- | --- | --- |
| 1 | `E(Apply(Perform, String))` | `[]` | start |
| 2 | `E(Perform("StandardOut"))` | `[Arg(String)]` | application pushes the argument, evaluates the function first |
| 3 | `V(Partial(Perform("StandardOut"), []))` | `[Arg(String)]` | an effect is a function waiting for its value |
| 4 | `E(String("hi\n"))` | `[Apply(Partial...)]` | now evaluate the argument |
| 5 | `V(String("hi\n"))` | `[Apply(Partial...)]` | argument ready |
| 6 | — | — | `call(Partial(Perform), "hi\n")` → `perform` walks the stack, finds no `Delimit` → `Break(Error(UnhandledEffect))` |
| 7 | — | — | the host casts `StandardOut` to a harness effect, writes the text, and resumes with the result |

Same program with a handler installed:

```eyg
handle Log ((msg, resume) -> {
  let _ = perform StandardOut(!string_append("seen: ", msg))
  resume({})
}, (_) -> {
  perform Log("hi\n")
})
```

```
$ eyg run -c '...'
seen: hi
```

The `perform Log` stops at the `Delimit(Log, handler, env)` frame. The handler is called with `"hi\n"`,
then with `resume`. `resume({})` puts the frames between the `perform` and the handler back on the
stack and continues the body as if the effect had returned `{}`.

---

## Two entry points

| entry | signature | returns | used by |
| --- | --- | --- | --- |
| `expression.execute(exp, scope)` | `Result(Value, Debug)` | one value | `eval`, module evaluation, the hub |
| `block.execute(exp, scope)` | `Result(#(Option(Value), Scope), Debug)` | a value *or nothing*, plus the scope | `run`, `script`, `shell`, the REPL |

`block` exists for shells: a block whose last line is a bare `let` produces no value, and the scope
is handed back so the next line can use it. Both start from `builtin.default(scope)`, which is why
the builtins are in the environment rather than in the IR.

There is also `block.call(f, args, env)` and `block.resume(value, env, k)` — the same loop, entered
from a different place. `resume` is the general mechanism: *continue from a break with this value*.

---

## Values are not IR

`value.gleam` defines eight value constructors, and one of them is a function in progress:

```
Value = Binary | Integer | String | LinkedList | Record | Tagged | Closure | Partial
Partial = (Switch, [Value])
Switch  = Cons | Extend | Overwrite | Select | Tag | Match | NoCases | Perform | Handle | Resume | Builtin
```

`Partial` is the whole trick: in a language where every operation is a one-argument application,
"an operation that has not received all its arguments yet" is a value, and values are what the
machine can put on its stack.

`capture.gleam` goes the other way: it turns a *value* back into an IR expression by reifying
closures and partial applications as `Let` chains. That is what the editor and overlay use to store
and display a computed result.

---

## Guarantees, and where they come from

| guarantee | source |
| --- | --- |
| every program is one expression | `eval` only ever handles a `Node` |
| application takes one argument | `Apply` has one argument; `Partial` accumulates the rest |
| integers are exactly representable | `ir/integer.gleam`'s `is_safe`, checked by every arithmetic builtin |
| no exceptions | failures are values in a `Result` (`break.Reason`), never host throws |
| effects are delimited | `Delimit` frames and `Resume` |
| a program without `fix` terminates | nothing else can self-reference |

These are the properties `spec/evaluation/` tests: `core_suite.json` (27 cases),
`builtins_suite.json` (70), `effects_suite.json` (10). The interpreter is the reference
implementation those suites are written against, so a change here is a language change.

---

## How the JS backend differs

The transpiler in `packages/gleam_compiler` reads the same IR but has no machine of its own: it
emits a `bind`/`handle` trampoline. The correspondence is worth knowing, because bugs in one are
usually mirrored in the other:

| CEK interpreter | emitted JavaScript |
| --- | --- |
| control `E(exp)` / `V(value)` | the JS expression being built |
| environment scope | JS `let` bindings, alpha-renamed to `x$0` |
| `Arg` / `Apply` frames | nested calls |
| `Delimit` frame | `handle(label)(handler)(exec)` |
| `Resume` | the `k` continuation passed to the handler |
| unhandled effect | `extrinsic(label, value)` in the generated `run` loop |

See [`guides/ir_backends.md`](./ir_backends.md) for the contract both must keep.

---

## If you are going to change the interpreter

1. Read `state.gleam` end to end. It is 280 lines and it is the whole machine.
2. Run the suites before and after: `eyg script entry.eyg` from the repository root runs every
   suite in `eyg_packages/`.
3. A new builtin goes in `builtin.gleam` and must be added to `all/0`, documented in
   `guides/builtins_reference.md`, and covered in `spec/evaluation/builtins_suite.json`.
4. A new *node* is a compatibility event: the IR is published as CIDs. Follow
   [`docs/world/runbooks/adding-an-ir-node.md`](../docs/world/runbooks/adding-an-ir-node.md).
5. Do not add I/O here. The interpreter's interface to the world is the break; the harness in
   `packages/loam/src/loam/platform/computer.gleam` is where effects live.

---

## Related documents

- [`guides/ir.md`](./ir.md) — the representation the machine reads.
- [`guides/compilation_pipeline.md`](./compilation_pipeline.md) — the stages before and after this one.
- [`guides/ir_backends.md`](./ir_backends.md) — writing another runtime for the same IR.
- [`guides/advanced_effects.md`](./advanced_effects.md) — handlers as a programming pattern.
- [`guides/cli_effects_reference.md`](./cli_effects_reference.md) — what the CLI's harness can actually do.
