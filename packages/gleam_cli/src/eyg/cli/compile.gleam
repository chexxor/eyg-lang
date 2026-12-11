//// Compiling a program, and saying what this runtime cannot compile.
////
//// `capability.unsupported` runs on the parsed tree, before `compiler.to_js`
//// erases the meta for codegen. That is the only moment the positions the reader
//// typed are still attached to the nodes, so a construct with no shape in the
//// backend is reported at the bytes it appears in rather than crashing the
//// compiler (`E1`), and an effect the compiled runtime does not perform is named
//// before it reaches the host as a raw JavaScript failure (`E2`) or silently
//// returns a stub value (`E3`).
////
//// Nothing is emitted when the check fails: standard output stays empty and the
//// report travels on the one channel, in whichever encoding was asked for.

import eyg/cli/diagnostics
import eyg/cli/internal/config
import eyg/cli/report
import eyg/compiler
import eyg/compiler/capability
import eyg/compiler/js
import gleam/dict
import loam/source as source_io
import loam/system
import touch_grass/source

pub fn execute(
  input: source.Input,
  _config: config.Config,
  format: report.Format,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  use node <- report.try_parse(
    source.parse_diagnostic(code, input, cwd),
    format,
  )
  let refused = diagnostics.from_capability(capability.unsupported(node), cwd)
  use Nil <- report.halt_on(refused, format)
  use Nil <- system.then(
    system.stdout(compiler.to_js(node, dict.new(), js.basic())),
  )
  system.Done(Ok(0))
}
