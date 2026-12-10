import eyg/cli/report.{type Format, Json, Text}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import touch_grass/source

pub type Args {
  Shell(Option(source.Input))
  Tui(Option(source.Input))
  Run(input: source.Input)
  Script(input: source.Input, arguments: List(String))
  Eval(input: source.Input)
  Check(input: source.Input)
  Compile(input: source.Input)
  Parse(input: source.Input)
  Share(input: source.Input)
  Fetch(cid: String)
  SignatoryInitial(name: String)
  SignatoryList
  SignatoryShow(alias: String)
  Publish(package: String, file: String)
  Overlay(input: source.Input)
  InvalidArguments(message: String)
  Help
  Version
}

/// Parse CLI arguments and the encoding the diagnostic channel should use.
///
/// The format is taken out first because it is a flag on the tool, not an
/// argument to the program being run: `--format` belongs first or straight
/// after the command word, and anywhere else it is refused rather than handed
/// to a script that never asked for it.
pub fn parse(arguments: List(String)) -> #(Args, Format) {
  case take_format(arguments) {
    Ok(#(format, words)) -> #(command(words), format)
    Error(message) -> #(InvalidArguments(message), Text)
  }
}

/// The commands, so a flag straight after one is a flag on the tool.
const commands = [
  "shell", "tui", "run", "eval", "script", "check", "compile", "parse", "share",
  "fetch", "publish", "signatory", "overlay", "help", "version",
]

const flag_usage =
  "--format takes text or json and goes first or straight after the command; the arguments after a script are the script's own"

fn take_format(
  arguments: List(String),
) -> Result(#(Format, List(String)), String) {
  case arguments {
    ["--format"] -> Error("--format needs a value: text or json")
    ["--format", value, ..rest] ->
      // A second `--format` is refused, not consumed: the flag is on the tool,
      // and one that silently means something else is the failure mode this
      // whole rule is about.
      case duplicated_format(rest) {
        True -> Error(flag_usage)
        False ->
          value
          |> format_value
          |> result.map(fn(format) { #(format, rest) })
      }
    [command, "--format", value, ..rest] ->
      case list.contains(commands, command) {
        // `check --format json -c 'x'`: the flag is on the tool.
        True ->
          case duplicated_format(rest) {
            True -> Error(flag_usage)
            False ->
              value
              |> format_value
              |> result.map(fn(format) { #(format, [command, ..rest]) })
          }
        // `prog.eyg --format json`: past the command position that token is one
        // of the script's own arguments, so it is refused rather than handed to
        // a program that never asked for it.
        False -> Error(flag_usage)
      }
    _ ->
      // A `--format` further down the line is in a script's arguments. It is
      // refused: a flag that silently means something else is worse than one
      // that says where it belongs.
      case list.contains(arguments, "--format") {
        True -> Error(flag_usage)
        False -> Ok(#(Text, arguments))
      }
  }
}

fn format_value(value: String) -> Result(Format, String) {
  case value {
    "text" -> Ok(Text)
    "json" -> Ok(Json)
    other -> Error("unknown format '" <> other <> "', expected text or json")
  }
}

/// A `--format` still in the words after the tool's own flag was taken: a
/// duplicated flag is refused, not consumed into the program's arguments.
fn duplicated_format(words: List(String)) -> Bool {
  list.contains(words, "--format")
}

fn command(args) {
  case args {
    [] -> Shell(None)
    ["shell", "-c", code] | ["shell", "--code", code] ->
      Shell(Some(source.Code(code)))
    ["shell", "-"] | ["shell", "--stdin"] -> Shell(Some(source.Stdin))
    ["shell", "#" <> _ as code] | ["shell", "@" <> _ as code] ->
      Shell(Some(source.Code(code)))
    ["shell", file] -> Shell(Some(source.File(file)))
    ["tui"] -> Tui(None)
    ["tui", "-c", code] | ["tui", "--code", code] ->
      Tui(Some(source.Code(code)))
    ["tui", "-"] | ["tui", "--stdin"] -> Tui(Some(source.Stdin))
    ["tui", "#" <> _ as code] | ["tui", "@" <> _ as code] ->
      Tui(Some(source.Code(code)))
    ["tui", file] -> Tui(Some(source.File(file)))
    ["run", "-c", code] | ["run", "--code", code] -> Run(source.Code(code))
    ["run", "-"] | ["run", "--stdin"] -> Run(source.Stdin)
    ["run", "#" <> _ as code] | ["run", "@" <> _ as code] ->
      Run(source.Code(code))
    ["run", file] -> Run(source.File(file))
    ["eval", "-c", code] | ["eval", "--code", code] -> Eval(source.Code(code))
    ["eval", "-"] | ["eval", "--stdin"] -> Eval(source.Stdin)
    ["eval", "#" <> _ as code] | ["eval", "@" <> _ as code] ->
      Eval(source.Code(code))
    ["eval", file] -> Eval(source.File(file))
    ["script", "-c", code, ..arguments]
    | ["script", "--code", code, ..arguments] ->
      Script(source.Code(code), arguments)
    ["script", "-", ..arguments] | ["script", "--stdin", ..arguments] ->
      Script(source.Stdin, arguments)
    ["script", "#" <> _ as code, ..arguments]
    | ["script", "@" <> _ as code, ..arguments] ->
      Script(source.Code(code), arguments)
    ["script", file, ..arguments] -> Script(source.File(file), arguments)
    ["check", "-c", code] | ["check", "--code", code] ->
      Check(source.Code(code))
    ["check", "-"] | ["check", "--stdin"] -> Check(source.Stdin)
    ["check", "#" <> _ as code] | ["check", "@" <> _ as code] ->
      Check(source.Code(code))
    ["check", file] -> Check(source.File(file))
    ["compile", "-c", code] | ["compile", "--code", code] ->
      Compile(source.Code(code))
    ["compile", "-"] | ["compile", "--stdin"] -> Compile(source.Stdin)
    ["compile", "#" <> _ as code] | ["compile", "@" <> _ as code] ->
      Compile(source.Code(code))
    ["compile", file] -> Compile(source.File(file))
    ["parse", "-c", code] | ["parse", "--code", code] ->
      Parse(source.Code(code))
    ["parse", "-"] | ["parse", "--stdin"] -> Parse(source.Stdin)
    ["parse", "#" <> _ as code] | ["parse", "@" <> _ as code] ->
      Parse(source.Code(code))
    ["parse", file] -> Parse(source.File(file))
    ["share", "-c", code] | ["share", "--code", code] ->
      Share(source.Code(code))
    ["share", "-"] | ["share", "--stdin"] -> Share(source.Stdin)
    ["share", file] -> Share(source.File(file))
    ["fetch", cid] -> Fetch(cid:)
    ["publish", package, file] -> Publish(package:, file:)
    ["signatory", "initial", name] -> SignatoryInitial(name:)
    ["signatory", "list"] -> SignatoryList
    ["signatory", "show", alias] -> SignatoryShow(alias:)
    ["signatory", ..] ->
      InvalidArguments(
        "usage: eyg signatory initial <name> | eyg signatory list | eyg signatory show <name>",
      )
    ["overlay"] | ["overlay", "--help"] | ["overlay", "-h"] ->
      InvalidArguments(
        "usage: eyg overlay <file> | eyg overlay -c <code> | eyg overlay -",
      )
    ["overlay", "-c", code] | ["overlay", "--code", code] ->
      Overlay(source.Code(code))
    ["overlay", "-"] | ["overlay", "--stdin"] -> Overlay(source.Stdin)
    ["overlay", file] -> Overlay(source.File(file))
    // overlay doesn't support using a release or content reference as auth should not be included
    ["help"] | ["--help"] | ["-h"] -> Help
    ["version"] | ["--version"] | ["-V"] -> Version
    ["#" <> _ as code, ..arguments] | ["@" <> _ as code, ..arguments] ->
      Script(source.Code(code), arguments)
    [file, ..arguments] -> Script(source.File(file), arguments)
  }
}

pub const help_text =
  "eyg — run EYG programs and interact with the EYG hub
usage: eyg [--format text|json] [<command> [<args>]]
commands:
  (no args)              start the shell
  shell <file>           start a shell with the file as shell config
  shell #<mod>, @<pkg>   start a shell with a module or package as shell config
  shell -, --stdin       start a shell with stdin as shell config
  shell -c, --code <code>start a shell with inline shell config
  tui                    start the tui
  tui <file>             start a tui with the file as shell config
  tui #<mod>, @<pkg>     start a tui with a module or package as shell config
  tui -, --stdin         start a tui with stdin as shell config
  tui -c, --code <code>  start a tui with inline shell config
  script <file>          run the script from the provided file
  script -, --stdin      run a script read from stdin
  script -c, --code <code>
  script #<mod>, @<pkg>  run a script from a module or package
                         run a script from inline source
  <file> [args...]       run a script with the remaining CLI args
  #<cid> [args...]       run a script fetched by content id
  @<pkg> [args...]       run a script from a published package
  eval <file>            evaluate and print an expression with no side effects
  eval -, --stdin        evaluate EYG source read from stdin
  eval -c, --code <code> evaluate inline EYG source with no side effects
  eval #<mod>, @<pkg>    evaluate a module or package
  check <file>           type check a script
  check -, --stdin       type check EYG source read from stdin
  check -c, --code <code>type check inline EYG source
  check #<mod>, @<pkg>   type check a module or package
  run <file>             run EYG source from file
  run -, --stdin         run EYG source read from stdin
  run -c, --code <code>  run inline EYG source
  run #<mod>, @<pkg>     run a module or package
  compile <file>         compile a script to JavaScript
  compile -, --stdin     compile EYG source read from stdin
  compile -c, --code <code>
                         compile inline EYG source to JavaScript
  compile #<mod>, @<pkg> Compile a module or package to JavaScript
  parse <file>           parse EYG source from file and write JSON to stdout
  parse -, --stdin       parse EYG source read from stdin and write JSON to stdout
  parse -c, --code <code>parse inline EYG source and write JSON to stdout
  parse #<mod>, @<pkg>   parse a module or package and write JSON to stdout
  share <file>           share EYG source from file
  share -, --stdin       share EYG source read from stdin
  share -c, --code <code>share inline EYG source
  fetch <cid>            fetch a module by content id
  publish <pkg> <file>   publish a module under a package name
  signatory initial <n>  create a signatory principal called <n>
  signatory list         list local signatory metadata and current hub status
  signatory show <name>  show signatory metadata and complete hub event history
  overlay <file>         start an overlay session with config file
  overlay -, --stdin     start an overlay session with config from stdin
  overlay -c, --code <code>
                         start an overlay session with inline config
  help, --help, -h       show this message
  version, --version, -V show the eyg version
diagnostics:
  A command that fails writes its report to standard error and exits non-zero;
  standard output keeps only what the command produced. --format chooses the
  encoding of that report, the stream does not change with it.
  --format text          default: error:, hint:, then the file, line and caret
  --format json          the same diagnostics as a JSON array
  --format goes first or straight after the command; a script's own arguments
  are passed to the script
environment:
  EYG_ORIGIN             override the hub origin (default: https://eyg.run)
"
