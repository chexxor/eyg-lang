import eyg/cli/diagnostics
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
  use #(result, _, produced) <- system.then(execute.block_tracked(
    source,
    [],
    state,
  ))
  case result {
    // A program that performed no effect of its own had nothing to show. The
    // rule is about the program's own effects, not about what reached standard
    // output: a program that read the clock and dropped the value did something,
    // while one that only computed a value did nothing observable, and exiting 0
    // here is silent success - nothing tells the two apart afterwards (corpus
    // `C7`, `E3`, bottleneck `bn15`). The message is info, not a failure - the
    // program did not crash - but the command exits non-zero so a script can
    // notice, and the report travels on the one channel, in whichever encoding
    // was asked for.
    Ok(_) ->
      case produced {
        True -> system.Done(Ok(0))
        False -> {
          use Nil <- report.write(
            report.diagnostics([diagnostics.produced_nothing()]),
            format,
          )
          system.Done(Ok(1))
        }
      }
    Error(#(reason, location, _, k)) -> {
      use Nil <- report.write(
        report.diagnostics([execute.diagnose(reason, location, k, cwd)]),
        format,
      )
      system.Done(Ok(1))
    }
  }
}
