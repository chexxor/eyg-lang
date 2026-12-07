import gleam/list
import gleam/option.{type Option, None, Some}
import loam/source

/// A parsed command line. The commands that read a program also carry the class table
/// the caller opted in with; `None` means no `--classes` flag was given.
pub type Args {
  Shell(Option(source.Input))
  Tui(Option(source.Input))
  Run(input: source.Input, classes: Option(source.Input))
  Script(
    input: source.Input,
    arguments: List(String),
    classes: Option(source.Input),
  )
  Eval(input: source.Input, classes: Option(source.Input))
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
pub fn parse(args: List(String)) -> Args {
  case take_classes(args) {
    Ok(#(rest, classes)) -> command(rest, classes)
    Error(message) -> InvalidArguments(message)
  }
}

fn take_classes(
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

/// The class table a parsed command line asked for, `None` when it named no flag. The
/// commands that can take one are the ones that read a program.
pub fn classes(parsed: Args) -> Option(source.Input) {
  case parsed {
    Run(input: _, classes: classes) -> classes
    Script(input: _, arguments: _, classes: classes) -> classes
    Eval(input: _, classes: classes) -> classes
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
    ["run", "-c", code] | ["run", "--code", code] ->
      Run(source.Code(code), classes: classes)
    ["run", "-"] | ["run", "--stdin"] -> Run(source.Stdin, classes: classes)
    ["run", "#" <> _ as code] | ["run", "@" <> _ as code] ->
      Run(source.Code(code), classes: classes)
    ["run", file] -> Run(source.File(file), classes: classes)
    ["eval", "-c", code] | ["eval", "--code", code] ->
      Eval(source.Code(code), classes: classes)
    ["eval", "-"] | ["eval", "--stdin"] -> Eval(source.Stdin, classes: classes)
    ["eval", "#" <> _ as code] | ["eval", "@" <> _ as code] ->
      Eval(source.Code(code), classes: classes)
    ["eval", file] -> Eval(source.File(file), classes: classes)
    ["script", "-c", code, ..arguments]
    | ["script", "--code", code, ..arguments] ->
      Script(source.Code(code), arguments, classes: classes)
    ["script", "-", ..arguments] | ["script", "--stdin", ..arguments] ->
      Script(source.Stdin, arguments, classes: classes)
    ["script", "#" <> _ as code, ..arguments]
    | ["script", "@" <> _ as code, ..arguments] ->
      Script(source.Code(code), arguments, classes: classes)
    ["script", file, ..arguments] ->
      Script(source.File(file), arguments, classes: classes)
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
      Script(source.Code(code), arguments, classes: classes)
    [file, ..arguments] ->
      Script(source.File(file), arguments, classes: classes)
  }
}

pub const elaborate_usage =
  "usage: eyg elaborate <file> | - | -c <code> [--table <file> | --table -]"
  <> " (--classes is a synonym of --table)"

pub const help_text =
  "eyg — run EYG programs and interact with the EYG hub
usage: eyg [<command> [<args>]]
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
environment:
  EYG_ORIGIN             override the hub origin (default: https://eyg.run)
"
