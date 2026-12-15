// The guide's examples, run.
//
// Every `eyg` command documented in guides/reading_error_messages.md is executed
// here through the real command module, in the loam sandbox, and the recorded
// message line and exit code are asserted. The guide cannot drift from what the
// CLI prints without this suite going red: an example that no longer produces its
// recorded first line, or an example this test cannot parse, fails the suite.
//
// A file-path example runs against the input files the guide prints inline -
// every ```eyg block whose first line is `-- <path>` - so a multi-file program
// is shown and pinned without a fixture directory.
import eyg/cli/check
import eyg/cli/compile
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/run
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import loam/sandbox
import loam/system
import simplifile
import touch_grass/source

const guide_path = "../../guides/reading_error_messages.md"

/// One documented example: the command line as the guide writes it, the inline
/// code it carries (`-c`), the file path it names, the `--answer` pairs it
/// carries, the format it asks for, and the first line of its recorded output
/// - the message the reader sees first.
type Example {
  Example(
    line: String,
    command: String,
    code: Option(String),
    path: Option(String),
    answers: List(#(String, String)),
    format: report.Format,
  )
}

pub fn reading_guide_examples_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let files = guide_files(guide)
  let failures =
    list.filter_map(pairs(guide), fn(pair) {
      case check_example(pair.0, pair.1, files) {
        Some(failure) -> Ok(failure)
        None -> Error(Nil)
      }
    })
  // Each failure names the example that drifted, so the first one is actionable.
  assert failures == []
}

/// The input files the guide prints inline: every ```eyg block whose first line
/// is `-- <path>`, the source verbatim below it (a trailing newline added, so a
/// program ends the way a file does). A file-path example runs against these.
/// The sandbox needs absolute paths, so the guide's relative labels are mounted
/// under `/`; the command resolves its relative path against the sandbox cwd
/// (`/`), landing on the same file.
fn guide_files(guide: String) -> List(#(String, String)) {
  do_guide_files(string.split(guide, "\n"), [])
}

fn do_guide_files(
  lines: List(String),
  acc: List(#(String, String)),
) -> List(#(String, String)) {
  case lines {
    [] -> list.reverse(acc)
    [line, ..rest] ->
      case string.trim(line) {
        "```eyg" -> {
          let #(block, rest) = until_fence(rest, [])
          case string.split(block, "\n") {
            [first, ..body] ->
              case string.starts_with(string.trim(first), "-- ") {
                True -> {
                  let label =
                    string.trim(string.slice(
                      string.trim(first),
                      3,
                      string.length(string.trim(first)),
                    ))
                  let content = string.join(list.append(body, [""]), "\n")
                  do_guide_files(rest, [#("/" <> label, content), ..acc])
                }
                False -> {
                  let message =
                    "the guide has an input block without a `-- <path>` label"
                  panic as message
                }
              }
            [] -> do_guide_files(rest, acc)
          }
        }
        _ -> do_guide_files(rest, acc)
      }
  }
}

/// Every ```sh block together with the ```text block that follows it. A command
/// block with no recorded output after it is a malformed example: the guide
/// would carry an example nothing pins.
fn pairs(guide: String) -> List(#(String, String)) {
  do_pairs(string.split(guide, "\n"), [], None)
}

fn do_pairs(
  lines: List(String),
  completed: List(#(String, String)),
  pending: Option(String),
) -> List(#(String, String)) {
  case lines {
    [] ->
      case pending {
        Some(command) -> {
          let message =
            "the guide ends with an example that has no output: " <> command
          panic as message
        }
        None -> list.reverse(completed)
      }
    [line, ..rest] ->
      case string.trim(line) {
        "```sh" -> {
          let #(command, rest) = until_fence(rest, [])
          case pending {
            Some(previous) -> {
              let message =
                "the guide has two examples in a row without output: "
                <> previous
              panic as message
            }
            None -> do_pairs(rest, completed, Some(string.trim(command)))
          }
        }
        "```text" -> {
          let #(recorded, rest) = until_fence(rest, [])
          case pending {
            Some(command) ->
              do_pairs(rest, [#(command, recorded), ..completed], None)
            None -> do_pairs(rest, completed, None)
          }
        }
        _ -> do_pairs(rest, completed, pending)
      }
  }
}

/// The lines of a fenced block, up to its closing fence. `acc` collects in
/// reverse, so the join reverses it back into document order.
fn until_fence(
  lines: List(String),
  acc: List(String),
) -> #(String, List(String)) {
  case lines {
    [] -> #(string.join(list.reverse(acc), "\n"), [])
    [line, ..rest] ->
      case string.trim(line) {
        "```" -> #(string.join(list.reverse(acc), "\n"), rest)
        _ -> until_fence(rest, [line, ..acc])
      }
  }
}

/// Run one example and compare its message line. `None` means the example held.
fn check_example(
  line: String,
  recorded: String,
  files: List(#(String, String)),
) -> Option(String) {
  let expected = first_line(recorded)
  case parse(line) {
    Error(_) ->
      Some("the guide has an example this test cannot parse: " <> line)
    Ok(command) -> {
      let input = case command.code {
        Some(code) -> source.Code(code)
        None ->
          case command.path {
            Some(path) -> source.File(path)
            None -> panic as "an example without code must name a path"
          }
      }
      let sandbox = sandbox.with_files(sandbox.sandbox(), files)
      let effect = case command.command, command.answers {
        "eval", _ -> eval.execute(input, helpers.config, command.format)
        "check", _ -> check.execute(input, helpers.config, command.format)
        "run", [] -> run.execute(input, helpers.config, command.format)
        "run", answers ->
          run.linked_execute(input, helpers.config, command.format, answers)
        "compile", _ -> compile.execute(input, helpers.config, command.format)
        other, _ -> {
          let message =
            "the guide documents a command this test does not know: " <> other
          panic as message
        }
      }
      let assert #(sandbox.Returned(result), sandbox) =
        effect |> sandbox.run(sandbox)
      // The CLI's main writes a boundary failure through the report channel,
      // in the encoding the example asked for; the test runs the command only,
      // so it writes the same report the same way.
      let #(exit, stderr) = case result {
        Ok(status) -> #(status, sandbox.stderr)
        Error(reason) -> {
          let write =
            report.write(report.words(reason), command.format, fn(_) {
              system.Done(Nil)
            })
          let assert #(sandbox.Returned(Nil), sandbox) =
            write |> sandbox.run(sandbox)
          #(1, sandbox.stderr)
        }
      }
      // Every documented example fails: a failing command exits 1 and leaves
      // standard output empty.
      case exit, sandbox.stdout, stderr {
        1, [], [output] ->
          case list.first(string.split(output, "\n")) {
            Ok(actual) if actual == expected -> None
            Ok(actual) ->
              Some(
                "the example's message drifted\n  command:  "
                <> line
                <> "\n  expected: "
                <> expected
                <> "\n  actual:   "
                <> actual,
              )
            Error(_) -> Some("the example produced no output: " <> line)
          }
        _, _, _ ->
          Some(
            "the example did not fail as documented\n  command:  "
            <> line
            <> "\n  exit:     "
            <> int.to_string(exit)
            <> "\n  stdout:   "
            <> string.join(sandbox.stdout, "\n"),
          )
      }
    }
  }
}

fn first_line(text: String) -> String {
  case list.first(string.split(text, "\n")) {
    Ok(line) -> line
    Error(_) -> ""
  }
}

/// Pull every `--answer <name>=<source>` pair off the front, in order. The
/// pairs the guide documents sit before the source form; a pair the shape does
/// not allow (no `=`, nothing after the flag) is an example this test cannot
/// parse, and the suite says so.
fn take_answers(
  after: String,
  answers: List(#(String, String)),
) -> Result(#(List(#(String, String)), String), Nil) {
  case string.starts_with(after, "--answer ") {
    False -> Ok(#(list.reverse(answers), after))
    True -> {
      let rest = string.slice(after, 9, string.length(after))
      case string.split_once(rest, " ") {
        Ok(#(pair, tail)) ->
          case string.split_once(pair, "=") {
            Ok(#(name, source)) ->
              take_answers(tail, [#(name, source), ..answers])
            Error(Nil) -> Error(Nil)
          }
        Error(Nil) -> Error(Nil)
      }
    }
  }
}

/// The command line after `eyg `, taken apart: the command word, an optional
/// `--format json`, any `--answer <name>=<source>` pairs, and either
/// `-c '<code>'` or a file path.
fn parse(line: String) -> Result(Example, Nil) {
  case string.starts_with(line, "eyg ") {
    False -> Error(Nil)
    True -> {
      let rest = string.slice(line, 4, string.length(line))
      let word = case string.split(rest, " ") {
        [word, ..] -> word
        [] -> ""
      }
      let after =
        string.slice(rest, string.length(word) + 1, string.length(rest))
      let #(format, after) = case string.starts_with(after, "--format json ") {
        True -> #(report.Json, string.slice(after, 14, string.length(after)))
        False -> #(report.Text, after)
      }
      case take_answers(after, []) {
        Error(Nil) -> Error(Nil)
        Ok(#(answers, after)) ->
          case string.starts_with(after, "-c '") {
            True ->
              case string.ends_with(after, "'") {
                True ->
                  Ok(Example(
                    line: line,
                    command: word,
                    code: Some(string.slice(after, 4, string.length(after) - 5)),
                    path: None,
                    answers: answers,
                    format:,
                  ))
                False -> Error(Nil)
              }
            False ->
              Ok(Example(
                line: line,
                command: word,
                code: None,
                path: Some(after),
                answers: answers,
                format:,
              ))
          }
      }
    }
  }
}
