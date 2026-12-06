import eyg/cli/internal/config
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
import eyg/hub/cache
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import loam/execute
import loam/source
import loam/system

pub fn execute(
  input: source.Input,
  config: config.Config,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use input <- system.try(source.normalize_input(cwd, input))
  use code <- system.then(source.read_input(input))
  use code <- system.try(code)
  use program <- system.then(opt_in.program(code, input, config))
  use program <- system.try(program)
  // The declared boundary is read before the program runs: a name the host never
  // registered is not callable, exactly as a name the contract never granted is
  // not typeable.
  use declared <- system.then(contract.declare(config))
  use _ok <- system.try(declared)

  let state = execute.State(config.client.origin, cache.empty())
  use #(result, _) <- system.then(execute.pure_loop(
    expression.execute(program, []),
    state,
  ))
  case result {
    Ok(value) -> {
      use Nil <- system.map(system.stdout(simple_debug.inspect(value)))
      Ok(0)
    }
    Error(#(reason, location, _env, k)) ->
      system.Done(Error(execute.render_error(reason, location, k, cwd)))
  }
}
