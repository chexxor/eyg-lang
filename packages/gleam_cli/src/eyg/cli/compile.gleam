import eyg/cli/internal/config
import eyg/cli/internal/opt_in
import eyg/compiler
import eyg/compiler/js
import gleam/dict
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
  use Nil <- system.then(
    system.stdout(compiler.to_js(program, dict.new(), js.basic)),
  )
  system.Done(Ok(0))
}
