import eyg/cli/internal/config
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
import eyg/compiler
import eyg/compiler/js
import gleam/dict
import gleam/list
import loam/source
import loam/system

pub fn execute(
  input: source.Input,
  config: config.Config,
) -> system.Effect(Result(Int, String)) {
  use code <- system.then(source.read_input(input))
  use code <- system.try(code)
  use program <- system.then(opt_in.program(code, input, config))
  use program <- system.try(program)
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
    system.stdout(compiler.to_js_with(program, dict.new(), js.basic, emitted)),
  )
  system.Done(Ok(0))
}
