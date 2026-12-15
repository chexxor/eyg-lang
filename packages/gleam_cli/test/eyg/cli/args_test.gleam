import eyg/cli/args
import eyg/cli/report
import gleam/option.{None, Some}
import gleam/string
import touch_grass/source

// CLI arguments answer two questions: what to run, and how the diagnostic
// channel should encode a failure. The assertions here name the command; the
// flag tests at the bottom pin `--format`.
fn command(arguments: List(String)) -> args.Args {
  let #(parsed, _format) = args.parse(arguments)
  parsed
}

pub fn run_test() {
  let file = "example.eyg.json"
  assert args.Run(source.File(file), None, []) == command(["run", file])
}

pub fn run_code_test() {
  let code = "!print(\"hello\")"
  assert args.Run(source.Code(code), None, []) == command(["run", "-c", code])
}

pub fn run_code_long_flag_test() {
  let code = "!print(\"hello\")"
  assert args.Run(source.Code(code), None, [])
    == command(["run", "--code", code])
}

pub fn run_stdin_test() {
  assert args.Run(source.Stdin, None, []) == command(["run", "-"])
}

pub fn run_stdin_long_flag_test() {
  assert args.Run(source.Stdin, None, []) == command(["run", "--stdin"])
}

pub fn run_with_policy_test() {
  assert args.Run(source.File("a.eyg"), Some(source.File("policy.eyg")), [])
    == command(["run", "--policy", "policy.eyg", "a.eyg"])
}

pub fn run_policy_code_test() {
  let code = "!print(\"hello\")"
  assert args.Run(source.Code(code), Some(source.File("policy.eyg")), [])
    == command(["run", "--policy", "policy.eyg", "-c", code])
}

pub fn policy_without_program_is_usage_test() {
  let assert args.InvalidArguments(message) = command(["run", "--policy"])
  assert string.starts_with(message, "usage: eyg run --policy")
}

pub fn eval_code_test() {
  let code = "!int_add(1, 1)"
  assert args.Eval(source.Code(code), None) == command(["eval", "-c", code])
}

pub fn eval_stdin_test() {
  assert args.Eval(source.Stdin, None) == command(["eval", "-"])
}

pub fn eval_stdin_long_flag_test() {
  assert args.Eval(source.Stdin, None) == command(["eval", "--stdin"])
}

pub fn eval_with_policy_test() {
  let code = "!int_add(1, 1)"
  assert args.Eval(source.Code(code), Some(source.File("policy.eyg")))
    == command(["eval", "--policy", "policy.eyg", "-c", code])
}

pub fn run_policy_is_documented_test() {
  assert string.contains(args.help_text, "run --policy <m> <src>")
  assert string.contains(args.help_text, "eval --policy <m>")
  assert string.contains(args.help_text, "script --policy <m> <file> [args...]")
}

pub fn check_stdin_test() {
  assert args.Check(source.Stdin) == command(["check", "-"])
}

pub fn check_stdin_long_flag_test() {
  assert args.Check(source.Stdin) == command(["check", "--stdin"])
}

pub fn compile_code_test() {
  let code = "!int_add(1, 1)"
  assert args.Compile(source.Code(code)) == command(["compile", "-c", code])
}

pub fn compile_stdin_test() {
  assert args.Compile(source.Stdin) == command(["compile", "-"])
}

pub fn compile_stdin_long_flag_test() {
  assert args.Compile(source.Stdin) == command(["compile", "--stdin"])
}

pub fn script_from_cid_test() {
  let cid = "#baguqeerat6kjk2gjedpjcv4tuh5qiozijzgbhenep5cjfbe7vgc2ehjcqlma"
  assert args.Script(source.Code(cid), [], None) == command([cid])
}

pub fn script_from_cid_with_args_test() {
  let cid = "#baguqeerat6kjk2gjedpjcv4tuh5qiozijzgbhenep5cjfbe7vgc2ehjcqlma"
  assert args.Script(source.Code(cid), ["a", "b"], None)
    == command([cid, "a", "b"])
}

pub fn script_from_package_test() {
  assert args.Script(source.Code("@standard"), [], None)
    == command(["@standard"])
}

pub fn script_with_policy_test() {
  assert args.Script(
      source.File("a.eyg"),
      ["x"],
      Some(source.File("policy.eyg")),
    )
    == command(["script", "--policy", "policy.eyg", "a.eyg", "x"])
}

pub fn signatory_inspection_commands_test() {
  assert command(["signatory", "list"]) == args.SignatoryList
  assert command(["signatory", "show", "personal"])
    == args.SignatoryShow("personal")
  assert string.contains(args.help_text, "signatory list")
  assert string.contains(args.help_text, "signatory show <name>")
}

pub fn malformed_signatory_commands_are_not_scripts_test() {
  let assert args.InvalidArguments(message) = command(["signatory", "show"])
  assert string.starts_with(message, "usage: eyg signatory initial <name>")
  assert command(["script", "signatory", "list"])
    == args.Script(source.File("signatory"), ["list"], None)
}

pub fn script_with_policy_none_for_plain_script_test() {
  assert args.Script(source.File("a.eyg"), [], None) == command(["a.eyg"])
}

pub fn overlay_without_file_shows_usage_test() {
  let assert args.InvalidArguments(message) = command(["overlay"])
  assert message
    == "usage: eyg overlay <file> | eyg overlay -c <code> | eyg overlay -"
  let assert args.InvalidArguments(_) = command(["overlay", "--help"])
}

/// Text is the default, so nothing about the existing commands changes.
pub fn format_defaults_to_text_test() {
  assert args.parse(["check", "-c", "1"])
    == #(args.Check(source.Code("1")), report.Text)
}

pub fn format_json_after_the_command_test() {
  assert args.parse(["check", "--format", "json", "-c", "1"])
    == #(args.Check(source.Code("1")), report.Json)
}

pub fn format_json_before_the_command_test() {
  assert args.parse(["--format", "json", "eval", "-c", "1"])
    == #(args.Eval(source.Code("1"), None), report.Json)
}

pub fn format_text_is_the_default_spelled_out_test() {
  assert args.parse(["eval", "--format", "text", "-c", "1"])
    == #(args.Eval(source.Code("1"), None), report.Text)
}

/// A format the tool does not have is refused, and the usage message that
/// reports it is written in the encoding a reader expects.
pub fn unknown_format_is_refused_test() {
  let assert args.InvalidArguments(message) =
    command(["check", "--format", "yaml", "-c", "1"])
  assert message == "unknown format 'yaml', expected text or json"
  assert args.parse(["check", "--format", "yaml", "-c", "1"]).1 == report.Text
}

/// Past the command position a `--format` token is one of the program's own
/// arguments. It is refused rather than handed to a program that never asked
/// for it, because a flag that silently changes hands is the failure mode this
/// whole change is about.
pub fn format_past_the_command_is_refused_test() {
  let assert args.InvalidArguments(message) =
    command(["script", "prog.eyg", "--format", "json"])
  assert string.contains(message, "straight after the command")
  let assert args.InvalidArguments(_) =
    command(["prog.eyg", "--format", "json"])
  let assert args.InvalidArguments(_) =
    command(["script", "-c", "1", "--format", "json"])
  let assert args.InvalidArguments(_) = command(["--format"])
  // The refusal does not silence the encoding question for the report itself.
  assert args.parse(["prog.eyg", "--format", "json"]).1 == report.Text
}

/// The rule is only about `--format`: a script's other arguments still reach
/// the script.
pub fn a_script_keeps_its_other_arguments_test() {
  assert command(["script", "prog.eyg", "--name", "x"])
    == args.Script(source.File("prog.eyg"), ["--name", "x"], None)
}

/// A duplicated `--format` is refused, not consumed: the first one taken and
/// a second one further along would otherwise hand the flag - and the words
/// around it - to a program that never asked for it.
pub fn a_duplicated_format_is_refused_test() {
  let assert args.InvalidArguments(message) =
    command(["--format", "json", "--format", "text", "check", "-c", "1"])
  assert string.contains(message, "straight after the command")
  let assert args.InvalidArguments(_) =
    command(["check", "--format", "json", "--format", "text", "-c", "1"])
  // The refusal does not silence the encoding question for the report itself.
  assert args.parse(["--format", "json", "--format", "text", "check", "-c", "1"]).1
    == report.Text
}

pub fn help_documents_the_format_flag_test() {
  assert string.contains(args.help_text, "--format json")
  assert string.contains(args.help_text, "--format text")
  assert string.contains(args.help_text, "standard error")
}

pub fn run_with_one_answer_test() {
  assert args.Run(source.File("example.eyg"), None, [#("clock", "\"noon\"")])
    == command(["run", "--answer", "clock=\"noon\"", "example.eyg"])
}

pub fn run_with_repeated_answers_test() {
  let answers = [#("clock", "\"noon\""), #("http", "\"hello\"")]
  assert args.Run(source.File("example.eyg"), None, answers)
    == command([
      "run",
      "--answer",
      "clock=\"noon\"",
      "--answer",
      "http=\"hello\"",
      "example.eyg",
    ])
}

pub fn run_answer_after_the_source_test() {
  assert args.Run(source.File("example.eyg"), None, [#("clock", "\"noon\"")])
    == command(["run", "example.eyg", "--answer", "clock=\"noon\""])
}

pub fn run_answer_without_an_equals_test() {
  let assert args.InvalidArguments(message) =
    command(["run", "--answer", "clock", "example.eyg"])
  assert string.contains(message, "no `=`")
}

pub fn run_answer_with_an_empty_source_test() {
  let assert args.InvalidArguments(message) =
    command(["run", "--answer", "clock=", "example.eyg"])
  assert string.contains(message, "empty")
}

pub fn run_duplicate_answer_test() {
  let assert args.InvalidArguments(message) =
    command([
      "run",
      "--answer",
      "clock=1",
      "--answer",
      "clock=2",
      "example.eyg",
    ])
  assert string.contains(message, "a second answer")
}

pub fn run_answer_with_policy_test() {
  let assert args.InvalidArguments(message) =
    command([
      "run",
      "--answer",
      "clock=1",
      "--policy",
      "policy.eyg",
      "example.eyg",
    ])
  assert string.contains(message, "does not combine")
}

pub fn help_documents_the_answer_flag_test() {
  assert string.contains(args.help_text, "--answer <name>=<source>")
}
