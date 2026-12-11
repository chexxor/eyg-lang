# eyg_compile

[EYG](https://eyg.run) compiler that transpiles to JavaScript.

[![Package Version](https://img.shields.io/hexpm/v/eyg_compile)](https://hex.pm/packages/eyg_compile)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/eyg_compile/)

```sh
gleam add eyg_compiler
```
```gleam
import eyg/compiler
import eyg/compiler/capability
import eyg/compiler/js
import eyg/ir/tree as ir
import gleam/dict

pub fn main() {
  let source = ir.let_("x", ir.integer(5), ir.variable("x"))
  let refs = dict.new()
  compiler.to_js(source, refs, js.basic())
  // let x$0 = 5;
  // x$0
}
```

Further documentation can be found at <https://hexdocs.pm/eyg_compile>.

## Development

```sh
gleam run
gleam format --check src test
gleam build --target javascript --warnings-as-errors
gleam test --target javascript --runtime bun
```

### Shared specification tests

`test/eyg/compile/spec_test.gleam` discovers every `*_suite.json` under
`../../spec`. Evaluation fixtures go through the compiler and
`plinth/browser/window.eval`, checking values, language breaks, and ordered
effects. The IR suite checks encoding roundtrips and content identifiers.
Expected values are decoded independently; failures identify the suite and
fixture.

The shared suites cover binary operations, structural equality, recursion,
integer and string builtins, resumable folds, effect sequencing, and structured
language breaks. The core suite also checks that compiled strings preserve HTML
characters and line terminators: JavaScript string literals need JavaScript
escaping rather than HTML entities.

### Host effects

`compiler.to_js(program, refs, handler)` accepts a JavaScript expression for a
synchronous `(label, value) => reply` callback. `js.basic()` is the table for a
program that runs on its own, with no EYG host under it: `js.effects` names the
labels it performs - `Alert` and `Log` - and a label outside that table throws an
`eygBreak` naming the label rather than failing as a JavaScript `TypeError`. The
spec tests provide a callback that supplies replies and records effects.
Language breaks are thrown as objects with an `eygBreak` field, for example
`{eygBreak: {UndefinedVariable: "x"}}`.

### What this compiler refuses

`eyg/compiler/capability` says, before anything is emitted, what a program uses
that this backend has no shape for: a `match` with no branch, fields added onto
something that is not a record, and an effect label the emitted runtime does not
perform.

```gleam
let refused = capability.unsupported(node)
// #(meta, capability.Reason) for each construct, in program order
```

`unsupported` is generic in the node's annotation, so a caller that runs it on a
parsed tree gets the positions back and can print a positioned diagnostic; the
CLI does exactly that (`eyg/cli/diagnostics.from_capability`). `render_reason`
and `hint` are the compiler's own words for a reason.

It runs on the input tree because `compiler.to_js` erases the meta for codegen.
A tree that skips the check still cannot make the compiler crash: every shape in
`ir.Expression` is named, and the two constructs that used to `panic as
"unsupported compilation expression"` and `panic as "improper record"` now emit
an `eygBreak` (`UnsupportedExpression`, `ImproperRecord`).

## Notes

Compilation path follows two main resources.

- [MinCaml](https://www.kb.ecei.tohoku.ac.jp/~sumii/pub/FDPE05.pdf)
- [Generalized Evidence Passing for Effect Handler](https://www.microsoft.com/en-us/research/uploads/prod/2021/08/genev-icfp21.pdf)
  - Long version (https://www.microsoft.com/en-us/research/uploads/prod/2021/03/multip-tr-v4.pdf)

The current implementation uses a `js` version of a monad, something is an instance of an `Eff` or not.
If not is is assumed a value. This is similar to thinking of value or `null` being an `Option`.

This allows the transpiled JS to look as similar as possible to the original source.
There is no lambda lifting or closure conversion and there is no global `yielding` variable.
These are not necessary when relying on the dynamism of JS.

Such an implementation is ineffecient as it always bubbles the effect, there is no evidence passing.
A future version could add the evidence vector and other optimisation, however:
- readability would be effected.
- performance should not be sort before measurement.
- A fast interpreter with flat AST may be faster and simpler.

It's probably worth considering what compilation to tiny go or an arduino interpreter looks like.

- Is there a way to check for tail resumption if handler is passed as var and not AST? 
  This is needed if trying to optimise away bubbling in the general case
