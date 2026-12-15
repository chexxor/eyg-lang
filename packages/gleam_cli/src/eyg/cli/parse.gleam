import eyg/cli/internal/config
import eyg/cli/internal/opt_in
import eyg/cli/report
import eyg/ir/dag_json
import gleam/json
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
    use Nil <- system.then(
      system.stdout(json.to_string(dag_json.to_data_model(program))),
    )
    system.Done(Ok(0))
  })
}
