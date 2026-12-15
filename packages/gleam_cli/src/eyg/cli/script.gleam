import eyg/cli/internal/arguments as cli_arguments
import eyg/cli/internal/config
import eyg/cli/internal/opt_in
import eyg/cli/report
import eyg/hub/cache
import eyg/interpreter/cast
import eyg/interpreter/state
import gleam/option.{None, Some}
import loam/execute
import loam/source as source_io
import loam/system
import touch_grass/source

pub fn execute(
  input: source.Input,
  arguments: List(String),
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
  use node <- report.try_parse(
    source.parse_diagnostic_with(code, input, cwd, opt_in.blocks(config.opt_in)),
    format,
  )
  opt_in.with_classes(node, cwd, config, fn(source) {
    let state = execute.State(config.client.origin, cache.empty())
    // The synthetic `.script(arguments)` wrapper carries the user source's
    // location so any error here is rendered against the actual source.
    let user_meta = source.1
    let source = cli_arguments.wrap_call(source, arguments, user_meta)

    use #(result, _) <- system.then(execute.block(source, [], state))
    case result {
      Ok(#(Some(exit_code), _)) ->
        case cast.as_integer(exit_code) {
          Ok(exit_code) -> system.Done(Ok(exit_code))
          Error(reason) -> {
            use Nil <- report.write(
              report.diagnostics([
                execute.diagnose(reason, user_meta, state.Empty, cwd),
              ]),
              format,
            )
            system.Done(Ok(1))
          }
        }
      Ok(#(None, _)) -> system.Done(Ok(0))
      Error(#(reason, location, _, k)) -> {
        use Nil <- report.write(
          report.diagnostics([execute.diagnose(reason, location, k, cwd)]),
          format,
        )
        system.Done(Ok(1))
      }
    }
  })
}
