import eyg/cli/internal/config
import eyg/cli/report
import eyg/compiler
import eyg/compiler/js
import gleam/dict
import loam/source as source_io
import loam/system
import touch_grass/source

pub fn execute(
  input: source.Input,
  _config: config.Config,
  format: report.Format,
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  use source <- report.try_parse(
    source.parse_diagnostic(code, input, cwd),
    format,
  )
  use Nil <- system.then(
    system.stdout(compiler.to_js(source, dict.new(), js.basic)),
  )
  system.Done(Ok(0))
}
