import eyg/cli/internal/config
import eyg/cli/report
import eyg/hub/cache
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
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
  // A syntax error is a diagnostic like every other failure: it names the file
  // and the bytes, and it goes on the channel.
  use source <- report.try_parse(
    source.parse_diagnostic(code, input, cwd),
    format,
  )

  let state = execute.State(config.client.origin, cache.empty())
  use #(result, _) <- system.then(execute.pure_loop(
    expression.execute(source, []),
    state,
  ))
  case result {
    Ok(value) -> {
      use Nil <- system.map(system.stdout(simple_debug.inspect(value)))
      Ok(0)
    }
    // A runtime failure is a diagnostic, so it goes to standard error here
    // rather than as a value the CLI entry happens to print.
    Error(#(reason, location, _env, k)) -> {
      use Nil <- report.write(
        report.diagnostics([execute.diagnose(reason, location, k, cwd)]),
        format,
      )
      system.Done(Ok(1))
    }
  }
}
