import eyg/cli/internal/config
import eyg/compiler
import eyg/compiler/capability
import eyg/compiler/js
import eyg/parser
import gleam/dict
import gleam/list
import gleam/string
import loam/source as source_io
import loam/system
import touch_grass/source

pub fn execute(
  input: source.Input,
  _config: config.Config,
) -> system.Effect(Result(Int, String)) {
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  use source <- system.try(source.parse_input(code, input))
  // What this compiler cannot compile is said before anything is emitted:
  // rendering used to die with a Gleam panic about the compiler instead.
  case capability.unsupported(source) {
    [] -> emit(source)
    found -> system.Done(Error(render_unsupported(found)))
  }
}

fn emit(source) -> system.Effect(Result(Int, String)) {
  use Nil <- system.then(
    system.stdout(compiler.to_js(source, dict.new(), js.basic)),
  )
  system.Done(Ok(0))
}

/// One message per unsupported construct, each with the source line and a
/// caret under the construct, in the shape parse errors already use.
fn render_unsupported(
  found: List(#(source.Location, capability.Reason)),
) -> String {
  found
  |> list.map(fn(entry) {
    let #(location, reason) = entry
    let description = capability.render_reason(reason)
    let hint = capability.hint(reason)
    case location.source {
      source.Text(code, span) ->
        parser.render_error(description, hint, code, span)
      source.Json -> parser.render_error(description, hint, "", #(0, 0))
    }
  })
  |> string.join("\n\n")
}
