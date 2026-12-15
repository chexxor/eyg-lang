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
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
import eyg/cli/report
import eyg/compiler
import eyg/compiler/capability
import eyg/compiler/js
import gleam/dict
import gleam/list
import loam/source as source_io
import loam/system
import touch_grass/source

pub fn execute(
  input: source.Input,
  config: config.Config,
  format: report.Format,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  // A syntax error is a diagnostic like every other failure: it names the file
  // and the bytes, and it goes on the channel.
  use node <- report.try_parse(
    source.parse_diagnostic_with(code, input, cwd, opt_in.blocks(config.opt_in)),
    format,
  )
  opt_in.with_classes(node, cwd, config, fn(program) {
    let refused =
      diagnostics.from_capability(capability.unsupported(program), cwd)
    use Nil <- report.halt_on(refused, format)
    // The same declaration the checker used. The backend needs it too: a granted
    // name is only meaningful in the emitted JavaScript if the emitted JavaScript
    // says where the function comes from.
    use grant <- system.then(contract.declare(config))
    use #(_grant, foreign) <- system.try(grant)
    let emitted =
      list.map(foreign, fn(function) {
        js.Foreign(
          name: function.name,
          export: function.export,
          module: function.module,
          arity: function.arity,
        )
      })
    use Nil <- system.then(
      system.stdout(compiler.to_js_with(
        program,
        dict.new(),
        js.basic(),
        emitted,
      )),
    )
    system.Done(Ok(0))
  })
}
