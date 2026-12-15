import eyg/cli/diagnostics
import eyg/cli/internal/config
import eyg/cli/internal/contract
import eyg/cli/internal/opt_in
import eyg/cli/report
import eyg/hub/cache
import eyg/ir/link as link_failure
import eyg/ir/tree as ir
import loam/execute
import loam/link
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
    // Registering is what makes a granted name callable in the reference runtime.
    // A module the host did not register breaks the same way an undeclared builtin
    // does, so the declaration is read before the program runs, not on first call.
    use declared <- system.then(contract.declare(config))
    use _ok <- system.try(declared)
    run_module(program, config, format, cwd)
  })
}

/// Run `input` with the host answers for its externs. The linked path checks
/// coverage and ascriptions through `loam/link` before any module code runs,
/// and evaluates the filled IR through the ordinary run path.
pub fn linked_execute(
  input: source.Input,
  config: config.Config,
  format: report.Format,
  answers: List(#(String, String)),
) -> system.Effect(Result(Int, String)) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use input <- system.try(source.normalize_input(cwd, input))
  use code <- system.then(source_io.read_input(input))
  use code <- system.try(code)
  // A syntax error travels first, as the positioned diagnostic the parser
  // makes it. The module is parsed a second time inside the plan, for the
  // declaration table; linking is rare and diagnostic quality wins over the
  // second parse (notes/cli-answer-surface.md).
  use _ <- report.try_parse(source.parse_diagnostic(code, input, cwd), format)
  case link.plan(code, source.input_origin(input), answers) {
    Ok(filled) ->
      // The filled IR goes through the ordinary run path: the produced-nothing
      // rule and the runtime diagnostics are unchanged by the link.
      run_module(filled, config, format, cwd)
    Error(outcome) ->
      case outcome {
        // The module source, or one of the answers, could not be read. The
        // module was just parsed with its diagnostic, so this is an answer's
        // wording: it travels as words on the one channel.
        link.Unreadable(message) -> {
          use Nil <- report.write(report.words(message), format)
          system.Done(Ok(1))
        }
        // Coverage or ascription. A refusal's position names a spot in the
        // answer's own source, not the module file the reader has open, so a
        // caret site would point at the wrong text; `link.report` is
        // self-contained (extern, ascription, found, position) and the words
        // travel on the one channel (ADR-007, ADR-008).
        link.Refused(failure) -> {
          use Nil <- report.write(
            report.words(link_failure.report(failure)),
            format,
          )
          system.Done(Ok(1))
        }
        // `plan` is the pure half and never evaluates; an evaluation failure
        // cannot come back through it. A value here would be a toolchain bug.
        link.EvaluationFailed(_) ->
          panic as "link.plan does not evaluate; no evaluation failure can reach the CLI"
      }
  }
}

/// The ordinary run tail, shared by `execute` and `linked_execute`: evaluate
/// the module and report what happened.
fn run_module(
  module: ir.Node(source.Location),
  config: config.Config,
  format: report.Format,
  cwd: String,
) -> system.Effect(Result(Int, String)) {
  let state = execute.State(config.client.origin, cache.empty())
  use #(result, _, produced) <- system.then(execute.block_tracked(
    module,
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
