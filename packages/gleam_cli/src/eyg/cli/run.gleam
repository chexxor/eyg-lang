import eyg/cli/internal/config
import eyg/cli/report
import eyg/hub/cache
import loam/execute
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
  use input <- system.try(source.normalize_input(cwd, input))
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  use source <- report.try_parse(
    source.parse_diagnostic(code, input, cwd),
    format,
  )

  let state = execute.State(config.client.origin, cache.empty())
  use #(result, _) <- system.then(execute.block(source, [], state))
  case result {
    Ok(_) -> system.Done(Ok(0))
    Error(#(reason, location, _, k)) -> {
      use Nil <- report.write(
        report.diagnostics([execute.diagnose(reason, location, k, cwd)]),
        format,
      )
      system.Done(Ok(1))
    }
  }
}
