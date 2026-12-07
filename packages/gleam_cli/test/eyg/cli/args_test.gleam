import eyg/cli/args
import gleam/option.{None, Some}
import gleam/string
import loam/source

pub fn run_test() {
  let file = "example.eyg.json"
  assert args.Run(source.File(file), classes: None) == args.parse(["run", file])
}

pub fn run_code_test() {
  let code = "!print(\"hello\")"
  assert args.Run(source.Code(code), classes: None)
    == args.parse(["run", "-c", code])
}

pub fn run_code_long_flag_test() {
  let code = "!print(\"hello\")"
  assert args.Run(source.Code(code), classes: None)
    == args.parse(["run", "--code", code])
}

pub fn run_stdin_test() {
  assert args.Run(source.Stdin, classes: None) == args.parse(["run", "-"])
}

pub fn run_stdin_long_flag_test() {
  assert args.Run(source.Stdin, classes: None) == args.parse(["run", "--stdin"])
}

pub fn eval_code_test() {
  let code = "!int_add(1, 1)"
  assert args.Eval(source.Code(code), classes: None)
    == args.parse(["eval", "-c", code])
}

pub fn eval_stdin_test() {
  assert args.Eval(source.Stdin, classes: None) == args.parse(["eval", "-"])
}

pub fn eval_stdin_long_flag_test() {
  assert args.Eval(source.Stdin, classes: None)
    == args.parse(["eval", "--stdin"])
}

pub fn check_stdin_test() {
  assert args.Check(source.Stdin, classes: None) == args.parse(["check", "-"])
}

pub fn check_stdin_long_flag_test() {
  assert args.Check(source.Stdin, classes: None)
    == args.parse(["check", "--stdin"])
}

pub fn compile_code_test() {
  let code = "!int_add(1, 1)"
  assert args.Compile(source.Code(code), classes: None)
    == args.parse(["compile", "-c", code])
}

pub fn compile_stdin_test() {
  assert args.Compile(source.Stdin, classes: None)
    == args.parse(["compile", "-"])
}

pub fn compile_stdin_long_flag_test() {
  assert args.Compile(source.Stdin, classes: None)
    == args.parse(["compile", "--stdin"])
}

pub fn script_from_cid_test() {
  let cid = "#baguqeerat6kjk2gjedpjcv4tuh5qiozijzgbhenep5cjfbe7vgc2ehjcqlma"
  assert args.Script(source.Code(cid), [], classes: None) == args.parse([cid])
}

pub fn script_from_cid_with_args_test() {
  let cid = "#baguqeerat6kjk2gjedpjcv4tuh5qiozijzgbhenep5cjfbe7vgc2ehjcqlma"
  assert args.Script(source.Code(cid), ["a", "b"], classes: None)
    == args.parse([cid, "a", "b"])
}

pub fn script_from_package_test() {
  assert args.Script(source.Code("@standard"), [], classes: None)
    == args.parse(["@standard"])
}

pub fn signatory_inspection_commands_test() {
  assert args.parse(["signatory", "list"]) == args.SignatoryList
  assert args.parse(["signatory", "show", "personal"])
    == args.SignatoryShow("personal")
  assert string.contains(args.help_text, "signatory list")
  assert string.contains(args.help_text, "signatory show <name>")
}

pub fn malformed_signatory_commands_are_not_scripts_test() {
  let assert args.InvalidArguments(message) = args.parse(["signatory", "show"])
  assert string.starts_with(message, "usage: eyg signatory initial <name>")
  assert args.parse(["script", "signatory", "list"])
    == args.Script(source.File("signatory"), ["list"], classes: None)
}

pub fn overlay_without_file_shows_usage_test() {
  let assert args.InvalidArguments(message) = args.parse(["overlay"])
  assert message
    == "usage: eyg overlay <file> | eyg overlay -c <code> | eyg overlay -"
  let assert args.InvalidArguments(_) = args.parse(["overlay", "--help"])
}

pub fn elaborate_takes_a_program_and_a_class_table_test() {
  assert args.parse(["elaborate", "main.eyg"])
    == args.Elaborate(source.File("main.eyg"), source.Code("[]"))
  assert args.parse(["elaborate", "main.eyg", "--table", "classes.json"])
    == args.Elaborate(source.File("main.eyg"), source.File("classes.json"))
  assert args.parse(["elaborate", "--table", "classes.json", "main.eyg"])
    == args.Elaborate(source.File("main.eyg"), source.File("classes.json"))
  assert args.parse(["elaborate", "-c", "1", "--table", "classes.json"])
    == args.Elaborate(source.Code("1"), source.File("classes.json"))
  assert args.parse(["elaborate", "--table", "classes.json", "-c", "1"])
    == args.Elaborate(source.Code("1"), source.File("classes.json"))
}

pub fn elaborate_can_read_either_input_from_stdin_test() {
  assert args.parse(["elaborate", "-"])
    == args.Elaborate(source.Stdin, source.Code("[]"))
  assert args.parse(["elaborate", "--stdin", "--table", "classes.json"])
    == args.Elaborate(source.Stdin, source.File("classes.json"))
  assert args.parse(["elaborate", "main.eyg", "--table", "-"])
    == args.Elaborate(source.File("main.eyg"), source.Stdin)
  assert args.parse(["elaborate", "--table", "-", "-c", "1"])
    == args.Elaborate(source.Code("1"), source.Stdin)
}

/// A malformed `elaborate` invocation must not fall through to running a script
/// called `elaborate`.
pub fn malformed_elaborate_commands_are_not_scripts_test() {
  let assert args.InvalidArguments(message) = args.parse(["elaborate"])
  assert string.starts_with(message, "usage: eyg elaborate")
  let assert args.InvalidArguments(_) = args.parse(["elaborate", "--table"])
  let assert args.InvalidArguments(_) = args.parse(["elaborate", "--help"])
  let assert args.InvalidArguments(_) = args.parse(["elaborate", "-x", "y"])
  assert string.contains(args.help_text, "elaborate <file>")
}

/// The declaration flags are pulled out of argv before the command is read, so they
/// may sit on either side of the program. They are not part of the command's own
/// argument list.
pub fn declared_flags_are_taken_before_the_command_test() {
  let assert Ok(#(rest, declared)) =
    args.take_declared(["run", "main.eyg", "--ffi", "./host.mjs"])
  assert rest == ["run", "main.eyg"]
  assert declared
    == args.Declared(contract: None, ffi: ["./host.mjs"], certificates: [])

  let assert Ok(#(rest, declared)) =
    args.take_declared([
      "--ffi",
      "./a.mjs",
      "eval",
      "-c",
      "1",
      "--ffi",
      "./b.mjs",
    ])
  assert rest == ["eval", "-c", "1"]
  assert declared.ffi == ["./a.mjs", "./b.mjs"]

  let assert Ok(#(_rest, declared)) =
    args.take_declared([
      "--certificate",
      "./host.eygffi.json",
      "check",
      "-c",
      "1",
    ])
  assert declared.certificates == ["./host.eygffi.json"]
  assert declared.contract == None

  let assert Ok(#(rest, declared)) =
    args.take_declared(["check", "-c", "1", "--contract", "./builtins.json"])
  assert rest == ["check", "-c", "1"]
  assert declared.contract == Some("./builtins.json")
}

pub fn undeclared_means_no_boundary_test() {
  let assert Ok(#(rest, declared)) = args.take_declared(["run", "main.eyg"])
  assert rest == ["run", "main.eyg"]
  assert declared == args.undeclared
}

/// A flag that names a file has to have one; silently ignoring a bare `--ffi` would
/// make a typo look like a successful run.
pub fn declaration_flags_need_their_argument_test() {
  let assert Error(reason) = args.take_declared(["run", "main.eyg", "--ffi"])
  assert string.contains(reason, "--ffi needs a module")
  let assert Error(reason) = args.take_declared(["--contract"])
  assert string.contains(reason, "--contract needs the contract file")
  let assert Error(reason) = args.take_declared(["--certificate"])
  assert string.contains(reason, "--certificate needs the certificate file")
}
