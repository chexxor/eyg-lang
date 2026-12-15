import argv
import eyg/cli/args
import eyg/cli/check
import eyg/cli/compile
import eyg/cli/elaborate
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
///
/// The declaration flags are read before the command is, because they name files the
/// host has to open before a program can be checked or run: the contract and each
/// `--ffi` module.
pub fn start(arguments: List(String)) -> promise.Promise(Nil) {
  case args.take_declared(arguments) {
    Ok(#(rest, declared)) -> run(args.parse(rest), declared)
    Error(message) ->
      // A malformed declaration flag is refused before a command is read, so
      // there is no `--format` to honour yet: the refusal still goes through the
      // one diagnostic channel, in the default encoding.
      run(#(args.InvalidArguments(message), report.Text), args.undeclared)
  }
}

fn run(
  parsed: #(args.Args, report.Format),
  declared: args.Declared,
) -> promise.Promise(Nil) {
  let #(parsed, format) = parsed
  use result <- promise.await(execute(parsed, format, declared))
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
  declared: args.Declared,
) -> promise.Promise(Result(Int, String)) {
  case parsed {
    args.Help -> help() |> system.run()
    args.Version -> version() |> system.run()
    args.InvalidArguments(message) ->
      system.Done(Error(message)) |> system.run()

    _ -> with_config(parsed, format, declared)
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
  declared: args.Declared,
) -> promise.Promise(Result(Int, String)) {
  use config <- promise.await(config.load() |> system.run())
  use config <- promisex.try_sync(
    config |> result.replace_error("failed to load config"),
  )
  // The dialect is the flag the command line can turn on, and the declared boundary is
  // the one the host names. Both are stamped on the config the commands read.
  let config =
    config.with_dialect(
      config,
      args.classes(parsed),
      declared.contract,
      declared.ffi,
      declared.certificates,
    )
  case parsed {
    args.Help | args.Version | args.InvalidArguments(_) ->
      panic as "handled above"
    args.Shell(input) -> shell.execute(input, config) |> system.run()
    args.Tui(input) -> tui.execute(input, config)
    args.Run(input:, policy: Some(policy), answers: [], classes: _) ->
      policy_runner.run(input, policy, config) |> system.run()
    args.Run(input: _, policy: Some(_), answers: _, classes: _) ->
      panic as "run_args refuses --answer with --policy"
    args.Run(input:, policy: None, answers: [], classes: _) ->
      run.execute(input, config, format) |> system.run()
    args.Run(input:, policy: None, answers: answers, classes: _) ->
      run.linked_execute(input, config, format, answers) |> system.run()
    args.Script(input:, arguments:, policy: Some(policy), classes: _) ->
      policy_runner.script(input, arguments, policy, config) |> system.run()
    args.Script(input:, arguments:, policy: None, classes: _) ->
      script.execute(input, arguments, config, format) |> system.run()
    args.Eval(input:, policy: Some(policy), classes: _) ->
      policy_runner.eval(input, policy, config, format) |> system.run()
    args.Eval(input:, policy: None, classes: _) ->
      eval.execute(input, config, format) |> system.run()
    args.Check(input:, classes: _) ->
      check.execute(input, config, format) |> system.run()
    args.Compile(input:, classes: _) ->
      compile.execute(input, config, format) |> system.run()
    args.Parse(input:, classes: _) ->
      parse.execute(input, config, format) |> system.run()
    args.Elaborate(input:, table:) ->
      elaborate.execute(input, table, config) |> system.run()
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
