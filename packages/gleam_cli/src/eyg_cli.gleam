import argv
import eyg/cli/args
import eyg/cli/check
import eyg/cli/compile
import eyg/cli/eval
import eyg/cli/fetch
import eyg/cli/internal/config
import eyg/cli/overlay
import eyg/cli/parse
import eyg/cli/policy_runner
import eyg/cli/publish
import eyg/cli/report
import eyg/cli/run
import eyg/cli/script
import eyg/cli/share
import eyg/cli/shell
import eyg/cli/signatory
import eyg/cli/tui
import eyg/cli/version
import gleam/javascript/promise
import gleam/javascript/promisex
import gleam/option.{None, Some}
import gleam/result
import loam/system

pub fn main() -> promise.Promise(Nil) {
  start(argv.load().arguments)
}

/// Run CLI arguments, including output and process exit, through system effects.
pub fn start(arguments: List(String)) -> promise.Promise(Nil) {
  let #(parsed, format) = args.parse(arguments)
  use result <- promise.await(execute(parsed, format))
  case result {
    Ok(n) -> system.exit(n)
    // Words from a command that has no position to name: the same channel as
    // every diagnostic, and the same encoding the caller asked for.
    Error(reason) -> {
      use Nil <- report.write(report.words(reason), format)
      system.exit(1)
    }
  }
  |> system.run
}

fn execute(
  parsed: args.Args,
  format: report.Format,
) -> promise.Promise(Result(Int, String)) {
  case parsed {
    args.Help -> help() |> system.run()
    args.Version -> version() |> system.run()
    args.InvalidArguments(message) ->
      system.Done(Error(message)) |> system.run()

    _ -> with_config(parsed, format)
  }
}

fn help() {
  use Nil <- system.map(system.stdout(args.help_text))
  Ok(0)
}

fn version() {
  use Nil <- system.map(system.stdout("eyg " <> version.string()))
  Ok(0)
}

fn with_config(
  parsed: args.Args,
  format: report.Format,
) -> promise.Promise(Result(Int, String)) {
  use config <- promise.await(config.load() |> system.run())
  use config <- promisex.try_sync(
    config |> result.replace_error("failed to load config"),
  )
  case parsed {
    args.Help | args.Version | args.InvalidArguments(_) ->
      panic as "handled above"
    args.Shell(input) -> shell.execute(input, config) |> system.run()
    args.Tui(input) -> tui.execute(input, config)
    args.Run(input:, policy: Some(policy), answers: []) ->
      policy_runner.run(input, policy, config) |> system.run()
    args.Run(input: _, policy: Some(_), answers: _) ->
      panic as "run_args refuses --answer with --policy"
    args.Run(input:, policy: None, answers: []) ->
      run.execute(input, config, format) |> system.run()
    args.Run(input:, policy: None, answers: answers) ->
      run.linked_execute(input, config, format, answers) |> system.run()
    args.Script(input:, arguments:, policy: Some(policy)) ->
      policy_runner.script(input, arguments, policy, config) |> system.run()
    args.Script(input:, arguments:, policy: None) ->
      script.execute(input, arguments, config, format) |> system.run()
    args.Eval(input:, policy: Some(policy)) ->
      policy_runner.eval(input, policy, config, format) |> system.run()
    args.Eval(input:, policy: None) ->
      eval.execute(input, config, format) |> system.run()
    args.Check(input:) -> check.execute(input, config, format) |> system.run()
    args.Compile(input:) ->
      compile.execute(input, config, format) |> system.run()
    args.Parse(input:) -> parse.execute(input, config, format) |> system.run()
    args.Share(input:) -> share.execute(input, config) |> system.run()
    args.Fetch(cid:) -> fetch.execute(cid, config) |> system.run()
    args.Publish(package:, file:) ->
      publish.execute(package, file, config) |> system.run()
    args.SignatoryInitial(name:) ->
      signatory.initial(name, config) |> system.run()
    args.SignatoryList -> signatory.list(config) |> system.run()
    args.SignatoryShow(alias:) -> signatory.show(alias, config) |> system.run()
    args.Overlay(input:) ->
      overlay.execute(input, config, format) |> system.run()
  }
}
