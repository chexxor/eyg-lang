import eyg/cli/report.{type Format, Json, Text}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import touch_grass/source

/// A parsed command line. The commands that read a program also carry the class table
/// the caller opted in with; `None` means no `--classes` flag was given.
pub type Args {
  Shell(Option(source.Input))
  Tui(Option(source.Input))
  Run(
    input: source.Input,
    policy: Option(source.Input),
    answers: List(#(String, String)),
    classes: Option(source.Input),
  )
  Script(
    input: source.Input,
    arguments: List(String),
    policy: Option(source.Input),
    classes: Option(source.Input),
  )
  Eval(
    input: source.Input,
    policy: Option(source.Input),
    classes: Option(source.Input),
  )
  Check(input: source.Input, classes: Option(source.Input))
  Compile(input: source.Input, classes: Option(source.Input))
  Parse(input: source.Input, classes: Option(source.Input))
  Elaborate(input: source.Input, table: source.Input)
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

/// What the host declared before the program ran.
///
/// `--contract <file>` says which file declares the builtin set. `--ffi <module.mjs>`
/// says which module the host is willing to run; it may be given more than once.
/// `--certificate <file>` says where a host's declaration is written, which lets a
/// module keep its own source untouched: the declaration is data the host supplies,
/// not something the module has to export.
///
/// All three are pulled out of argv in one pass, before the command is read, so they
/// may sit on either side of the program.
pub type Declared {
  Declared(
    contract: Option(String),
    ffi: List(String),
    certificates: List(String),
  )
}

pub const undeclared: Declared =
  Declared(contract: None, ffi: [], certificates: [])

pub fn take_declared(
  args: List(String),
) -> Result(#(List(String), Declared), String) {
  pull_declared(args, [], undeclared)
}

fn pull_declared(
  args: List(String),
  before: List(String),
  declared: Declared,
) -> Result(#(List(String), Declared), String) {
  case args {
    [] -> Ok(#(list.reverse(before), declared))
    ["--ffi", module, ..rest] ->
      pull_declared(
        rest,
        before,
        Declared(..declared, ffi: list.append(declared.ffi, [module])),
      )
    ["--ffi"] -> Error("--ffi needs a module: --ffi <file.mjs>")
    ["--contract", file, ..rest] ->
      pull_declared(rest, before, Declared(..declared, contract: Some(file)))
    ["--contract"] ->
      Error("--contract needs the contract file: --contract <builtins.json>")
    ["--certificate", file, ..rest] ->
      pull_declared(
        rest,
        before,
        Declared(
          ..declared,
          certificates: list.append(declared.certificates, [file]),
        ),
      )
    ["--certificate"] ->
      Error(
        "--certificate needs the certificate file: --certificate <declarations.json>",
      )
    [first, ..rest] -> pull_declared(rest, [first, ..before], declared)
  }
}

/// `--classes <table>` turns on the class-dictionary pass and, with it, the `"""`
/// string blocks: one flag, both experiments, and without it a program means exactly
/// what it meant before.
///
/// The flag is pulled out of the argument list before the command is read, so it may
/// sit on either side of the program. For `elaborate`, which already names its table,
/// `--classes` is a synonym of `--table`.
pub fn take_classes(
  args: List(String),
) -> Result(#(List(String), Option(source.Input)), String) {
  case args {
    ["elaborate", ..rest] ->
      Ok(#(
        [
          "elaborate",
          ..list.map(rest, fn(arg) {
            case arg {
              "--classes" -> "--table"
              _ -> arg
            }
          })
        ],
        None,
      ))
    _ -> pull(args, [])
  }
}

fn pull(
  args: List(String),
  before: List(String),
) -> Result(#(List(String), Option(source.Input)), String) {
  case args {
    [] -> Ok(#(list.reverse(before), None))
    ["--classes", table, ..rest] ->
      Ok(#(
        list.append(list.reverse(before), rest),
        Some(class_table_input(table)),
      ))
    ["--classes"] ->
      Error("--classes needs a class table: --classes <file> or --classes -")
    [first, ..rest] -> pull(rest, [first, ..before])
  }
}

fn class_table_input(table: String) -> source.Input {
  case table {
    "-" -> source.Stdin
    _ -> source.File(table)
  }
}

/// Parse CLI arguments and the encoding the diagnostic channel should use.
///
/// The declaration flags are taken out before this, by the caller: they name files
/// the host has to open before a program can be checked or run. The class table is
/// pulled next, because it may sit on either side of the program too. The format is
/// taken out after that, because it is a flag on the tool, not an argument to the
/// program being run: `--format` belongs first or straight after the command word,
/// and anywhere else it is refused rather than handed to a script that never asked
/// for it.
pub fn parse(arguments: List(String)) -> #(Args, Format) {
  case take_classes(arguments) {
    Ok(#(rest, classes)) ->
      case take_format(rest) {
        Ok(#(format, words)) -> #(command(words, classes), format)
        Error(message) -> #(InvalidArguments(message), Text)
      }
    Error(message) -> #(InvalidArguments(message), Text)
  }
}

/// The commands, so a flag straight after one is a flag on the tool.
const commands = [
  "shell", "tui", "run", "eval", "script", "check", "compile", "parse",
  "elaborate", "share", "fetch", "publish", "signatory", "overlay", "help",
  "version",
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

/// The class table a parsed command line asked for, `None` when it named no flag. The
/// commands that can take one are the ones that read a program.
pub fn classes(parsed: Args) -> Option(source.Input) {
  case parsed {
    Run(input: _, policy: _, answers: _, classes: classes) -> classes
    Script(input: _, arguments: _, policy: _, classes: classes) -> classes
    Eval(input: _, policy: _, classes: classes) -> classes
    Check(input: _, classes: classes) -> classes
    Compile(input: _, classes: classes) -> classes
    Parse(input: _, classes: classes) -> classes
    _ -> option.None
  }
}

fn command(args: List(String), classes: Option(source.Input)) -> Args {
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
    ["run", ..rest] -> run_args(rest, classes)
    ["eval", ..rest] -> eval_args(rest, classes)
    ["script", ..rest] -> script_args(rest, classes)
    ["check", "-c", code] | ["check", "--code", code] ->
      Check(source.Code(code), classes: classes)
    ["check", "-"] | ["check", "--stdin"] ->
      Check(source.Stdin, classes: classes)
    ["check", "#" <> _ as code] | ["check", "@" <> _ as code] ->
      Check(source.Code(code), classes: classes)
    ["check", file] -> Check(source.File(file), classes: classes)
    ["compile", "-c", code] | ["compile", "--code", code] ->
      Compile(source.Code(code), classes: classes)
    ["compile", "-"] | ["compile", "--stdin"] ->
      Compile(source.Stdin, classes: classes)
    ["compile", "#" <> _ as code] | ["compile", "@" <> _ as code] ->
      Compile(source.Code(code), classes: classes)
    ["compile", file] -> Compile(source.File(file), classes: classes)
    ["parse", "-c", code] | ["parse", "--code", code] ->
      Parse(source.Code(code), classes: classes)
    ["parse", "-"] | ["parse", "--stdin"] ->
      Parse(source.Stdin, classes: classes)
    ["parse", "#" <> _ as code] | ["parse", "@" <> _ as code] ->
      Parse(source.Code(code), classes: classes)
    ["parse", file] -> Parse(source.File(file), classes: classes)
    ["elaborate"]
    | ["elaborate", "--help"]
    | ["elaborate", "-h"]
    | ["elaborate", "--table"] -> InvalidArguments(elaborate_usage)
    // inline program, class table on stdin
    ["elaborate", "-c", code, "--table", "-"]
    | ["elaborate", "--table", "-", "-c", code]
    | ["elaborate", "--code", code, "--table", "-"]
    | ["elaborate", "--table", "-", "--code", code] ->
      Elaborate(source.Code(code), source.Stdin)
    // inline program, class table from a file
    ["elaborate", "-c", code, "--table", table]
    | ["elaborate", "--table", table, "-c", code]
    | ["elaborate", "--code", code, "--table", table]
    | ["elaborate", "--table", table, "--code", code] ->
      Elaborate(source.Code(code), source.File(table))
    // program on stdin, class table from a file
    ["elaborate", "-", "--table", table]
    | ["elaborate", "--table", table, "-"]
    | ["elaborate", "--stdin", "--table", table]
    | ["elaborate", "--table", table, "--stdin"] ->
      Elaborate(source.Stdin, source.File(table))
    // program from a file, class table on stdin
    ["elaborate", file, "--table", "-"] | ["elaborate", "--table", "-", file] ->
      Elaborate(source.File(file), source.Stdin)
    // program and class table both from files
    ["elaborate", file, "--table", table]
    | ["elaborate", "--table", table, file] ->
      Elaborate(source.File(file), source.File(table))
    // no class table: an empty one, so every class name is a hole with nothing to pick
    ["elaborate", "-c", code] | ["elaborate", "--code", code] ->
      Elaborate(source.Code(code), source.Code("[]"))
    ["elaborate", "-"] | ["elaborate", "--stdin"] ->
      Elaborate(source.Stdin, source.Code("[]"))
    ["elaborate", file] -> Elaborate(source.File(file), source.Code("[]"))
    ["elaborate", ..] -> InvalidArguments(elaborate_usage)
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
      Script(source.Code(code), arguments, None, classes)
    [file, ..arguments] -> Script(source.File(file), arguments, None, classes)
  }
}

pub const elaborate_usage =
  "usage: eyg elaborate <file> | - | -c <code> [--table <file> | --table -]"
  <> " (--classes is a synonym of --table)"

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
  script --policy <m> <file> [args...]
                         run a script with every effect decided by the policy
                         module <m>
  <file> [args...]       run a script with the remaining CLI args
  #<cid> [args...]       run a script fetched by content id
  @<pkg> [args...]       run a script from a published package
  eval <file>            evaluate and print an expression with no side effects
  eval -, --stdin        evaluate EYG source read from stdin
  eval -c, --code <code> evaluate inline EYG source with no side effects
  eval --policy <m>      load the policy module <m>, then evaluate as above
  eval #<mod>, @<pkg>    evaluate a module or package
  check <file>           type check a script
  check -, --stdin       type check EYG source read from stdin
  check -c, --code <code>type check inline EYG source
  check #<mod>, @<pkg>   type check a module or package
  run <file>             run EYG source from file
  run -, --stdin         run EYG source read from stdin
  run -c, --code <code>  run inline EYG source
  run --policy <m> <src>
                         run EYG source with every effect decided by the policy
                         module <m>; <src> is a file, -, --stdin, -c <code> or #<cid>
  run --answer <name>=<source> <src>
                         run EYG source with <source> as the host answer for the
                         extern <name>; repeat --answer for each extern. Coverage
                         and ascription refusals come before any module code
                         runs; does not combine with --policy yet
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
  elaborate <file>       run the class-dictionary pass over a script
  elaborate -, --stdin   elaborate EYG source read from stdin
  elaborate -c, --code <code>
                         elaborate inline EYG source
  elaborate --table <file>
                         the class table, as JSON (see the flag after any form;
                         --table - reads the table from stdin)
  --classes <file>
                         opt in to the class-dictionary pass and the \"\"\" string
                         blocks for run, eval, check, compile, parse and script;
                         --classes - reads the table from stdin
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

// `--policy <module.eyg>` is a runner side flag: it is read before the source
// argument so one flag form covers every way of giving the program a source.
// `--answer <name>=<source>` is a runner side flag too, repeatable: it supplies
// the host answers `loam/link` checks and fills before any module code runs.
// The two do not combine yet - the policy path links separately - so the
// parser refuses the pairing instead of dropping either flag.
fn run_args(rest, classes) {
  case take_answers(rest, [], []) {
    Error(message) -> InvalidArguments(message)
    Ok(#(answers, remaining)) ->
      case list.contains(remaining, "--policy"), answers {
        True, [] -> run_source_args(remaining, answers, classes)
        True, _ ->
          InvalidArguments(
            "eyg run --answer does not combine with --policy yet; drop one of the two",
          )
        False, _ -> run_source_args(remaining, answers, classes)
      }
  }
}

/// Pull every `--answer <name>=<source>` out of `words`, wherever it sits among
/// the tool's own flags; the words that are not answers stay, in order, for the
/// source-form match. A pair without `=`, an empty name or source, or a
/// repeated name is refused rather than guessed at.
fn take_answers(
  words: List(String),
  answers: List(#(String, String)),
  keep: List(String),
) -> Result(#(List(#(String, String)), List(String)), String) {
  case words {
    [] -> Ok(#(list.reverse(answers), list.reverse(keep)))
    ["--answer"] ->
      Error("usage: eyg run --answer <name>=<source> [<file> | -c <code> | -]")
    ["--answer", pair, ..rest] ->
      case string.split_once(pair, "=") {
        Error(Nil) ->
          Error("an answer is `name=source`; `" <> pair <> "` has no `=`")
        Ok(#(name, code)) ->
          case name, code {
            "", _ -> Error("an answer needs a name before its `=`")
            _, "" -> Error("the answer for `" <> name <> "` is empty")
            _, _ ->
              case list.any(answers, fn(answer) { answer.0 == name }) {
                True ->
                  Error(
                    "a second answer for `"
                    <> name
                    <> "`; one answer per extern",
                  )
                False -> take_answers(rest, [#(name, code), ..answers], keep)
              }
          }
      }
    [word, ..rest] -> take_answers(rest, answers, [word, ..keep])
  }
}

fn run_source_args(
  rest: List(String),
  answers: List(#(String, String)),
  classes: Option(source.Input),
) {
  case rest {
    ["--policy", file, "-c", code]
    | ["--policy", file, "--code", code]
    | ["--policy", file, "#" <> _ as code]
    | ["--policy", file, "@" <> _ as code] ->
      Run(source.Code(code), Some(source.File(file)), answers, classes)
    ["--policy", file, "-"] | ["--policy", file, "--stdin"] ->
      Run(source.Stdin, Some(source.File(file)), answers, classes)
    ["--policy", file, program] ->
      Run(source.File(program), Some(source.File(file)), answers, classes)
    ["--policy"] ->
      InvalidArguments(
        "usage: eyg run --policy <module.eyg> <file> | -c <code> | -",
      )
    ["-c", code] | ["--code", code] ->
      Run(source.Code(code), None, answers, classes)
    ["-"] | ["--stdin"] -> Run(source.Stdin, None, answers, classes)
    ["#" <> _ as code] | ["@" <> _ as code] ->
      Run(source.Code(code), None, answers, classes)
    [file] -> Run(source.File(file), None, answers, classes)
    [] -> InvalidArguments("usage: eyg run <file> | -c <code> | -")
    [_, ..] -> InvalidArguments("usage: eyg run <file> | -c <code> | -")
  }
}

fn eval_args(rest, classes) {
  case rest {
    ["--policy", file, "-c", code]
    | ["--policy", file, "--code", code]
    | ["--policy", file, "#" <> _ as code]
    | ["--policy", file, "@" <> _ as code] ->
      Eval(source.Code(code), Some(source.File(file)), classes)
    ["--policy", file, "-"] | ["--policy", file, "--stdin"] ->
      Eval(source.Stdin, Some(source.File(file)), classes)
    ["--policy", file, program] ->
      Eval(source.File(program), Some(source.File(file)), classes)
    ["--policy"] ->
      InvalidArguments(
        "usage: eyg eval --policy <module.eyg> <file> | -c <code> | -",
      )
    ["-c", code] | ["--code", code] -> Eval(source.Code(code), None, classes)
    ["-"] | ["--stdin"] -> Eval(source.Stdin, None, classes)
    ["#" <> _ as code] | ["@" <> _ as code] ->
      Eval(source.Code(code), None, classes)
    [file] -> Eval(source.File(file), None, classes)
    [] -> InvalidArguments("usage: eyg eval <file> | -c <code> | -")
    [_, ..] -> InvalidArguments("usage: eyg eval <file> | -c <code> | -")
  }
}

fn script_args(rest, classes) {
  case rest {
    ["--policy", _] | ["--policy"] ->
      InvalidArguments(
        "usage: eyg script --policy <module.eyg> <file> [args...]",
      )
    ["--policy", file, "-c", code, ..arguments]
    | ["--policy", file, "--code", code, ..arguments]
    | ["--policy", file, "#" <> _ as code, ..arguments]
    | ["--policy", file, "@" <> _ as code, ..arguments] ->
      Script(source.Code(code), arguments, Some(source.File(file)), classes)
    ["--policy", file, "-", ..arguments]
    | ["--policy", file, "--stdin", ..arguments] ->
      Script(source.Stdin, arguments, Some(source.File(file)), classes)
    ["--policy", file, program, ..arguments] ->
      Script(source.File(program), arguments, Some(source.File(file)), classes)
    ["-c", code, ..arguments] | ["--code", code, ..arguments] ->
      Script(source.Code(code), arguments, None, classes)
    ["-", ..arguments] | ["--stdin", ..arguments] ->
      Script(source.Stdin, arguments, None, classes)
    ["#" <> _ as code, ..arguments] | ["@" <> _ as code, ..arguments] ->
      Script(source.Code(code), arguments, None, classes)
    [file, ..arguments] -> Script(source.File(file), arguments, None, classes)
    [] -> InvalidArguments("usage: eyg script <file> [args...]")
  }
}
