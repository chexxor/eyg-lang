import eyg/cli/internal/config
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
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
  use node <- report.try_parse(
    source.parse_diagnostic_with(code, input, cwd, opt_in.blocks(config.opt_in)),
    format,
  )
  opt_in.with_classes(node, cwd, config, fn(program) {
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
  })
}
