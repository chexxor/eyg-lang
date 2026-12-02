import eyg/cli/internal/config
import eyg/cli/internal/opt_in
import eyg/ir/dag_json
import gleam/json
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
    system.stdout(json.to_string(dag_json.to_data_model(program))),
  )
  system.Done(Ok(0))
}
