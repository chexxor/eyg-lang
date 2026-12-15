//// Every ```eyg fence in guides/class_dictionaries.md is a program, and this test runs
//// it.
////
//// The guide teaches the class-dictionary pass with examples. An example whose result is
//// not recorded is an example nobody checked, so each fence carries its own protocol:
////
////   ```eyg
////   // run              <- or // eval, or // check, or // elaborate
////   <the program>       <- a complete, self-contained EYG program
////   // -> 7             <- one line per line the command printed, in order
////   // error: missing   <- the command failed, and its report contains this
////   ```
////
//// A `// run` fence is executed by `eyg/cli/run.execute`, an `// eval` fence by
//// `eyg/cli/eval.execute`, a `// check` fence by `eyg/cli/check.execute` - all three
//// against the sandbox, so a fence runs exactly what the CLI would run. An `// elaborate`
//// fence is executed by `eyg/cli/elaborate.execute` against the class table in the nearest
//// preceding ```json fence, because a class has no surface syntax and the table is data.
////
//// `run`, `eval` and `check` are in the guide on purpose: the page claims that a program
//// writing a class name in a value position still fails in them, and a claim about what a
//// command does is only worth printing if something runs that command.
////
//// A successful elaboration prints one `<class> <head> -> <instance>` line per hole and
//// then the rewritten program as one line of IR JSON; a fence records the selection lines
//// and leaves the JSON out, since the CLI's own elaborate tests pin that JSON byte for
//// byte. A failing command prints `error:` and `hint:` lines, and a fence records the
//// failure with `// error:` needles instead of pretending it printed nothing.
////
//// A fence with no mode line, or with no recorded result, fails this test. That is the
//// point: the guide cannot drift into "imagine this prints ...".

import eyg/cli/check
import eyg/cli/elaborate
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/internal/config
import eyg/cli/report
import eyg/cli/run
import gleam/int
import gleam/list
import gleam/option.{Some}
import gleam/string
import loam/sandbox
import simplifile
import touch_grass/source

const class_guide: String = "../../guides/class_dictionaries.md"

const syntax_guide: String = "../../guides/syntax.md"

/// Two guides, two policies.
///
/// `guides/class_dictionaries.md` is written entirely in runnable examples, so every
/// `eyg` fence in it must carry a mode line; a fence without one is a mistake and this
/// test says so. `guides/syntax.md` is a tour of the surface, most of it fragments -
/// `let x = 42` is not a program - so there a fence is executed only when it declares a
/// mode line. Either way, a fence that declares a mode must record what really happened.
type Fence {
  Fence(
    line: Int,
    mode: String,
    program: String,
    flag: String,
    table: String,
    printed: List(String),
    errors: List(String),
  )
}

/// Split the guide into fences in reading order, remembering the class table that each
/// `elaborate` fence is elaborated against.
fn fences(text: String) -> List(Fence) {
  let segments = string.split(text, "```")
  // segments[0] is the prose before the first fence; then code, prose, code, prose...
  let #(_, _, found) =
    list.fold(segments, #(0, "", []), fn(acc, segment) {
      let #(index, table, found) = acc
      let next = #(index + 1, table, found)
      case index % 2 {
        0 -> next
        _ -> {
          let lines = string.split(segment, "\n")
          let info = case lines {
            [first, ..] -> first
            [] -> ""
          }
          let body = case lines {
            [_, ..rest] -> rest
            [] -> []
          }
          case string.trim(info) {
            "json" -> #(index + 1, string.trim(string.join(body, "\n")), found)
            "eyg" -> {
              let mode_line = case body {
                [first, ..] -> string.trim(first)
                [] -> ""
              }
              let #(mode, flag) = mode_and_flag(mode_line)
              let record = fn(prefix) {
                list.filter(body, fn(line) {
                  string.starts_with(string.trim(line), prefix)
                })
                |> list.map(fn(line) {
                  let trimmed = string.trim(line)
                  string.trim(string.slice(
                    trimmed,
                    string.length(prefix),
                    string.length(trimmed),
                  ))
                })
              }
              let program =
                list.filter(body, fn(line) {
                  let trimmed = string.trim(line)
                  trimmed != mode_line
                  && !string.starts_with(trimmed, "// -> ")
                  && !string.starts_with(trimmed, "// error:")
                })
                |> string.join("\n")
              #(index + 1, table, [
                Fence(
                  line: fence_line(text, index),
                  mode: mode,
                  program: program,
                  flag: flag,
                  table: table,
                  printed: record("// -> "),
                  errors: record("// error:"),
                ),
                ..found
              ])
            }
            _ -> next
          }
        }
      }
    })
  list.reverse(found)
}

/// Split the mode line into the command and the opt-in flag it names, if any:
/// `// run`, `// eval`, `// check`, `// elaborate`, or one of those followed by
/// `--classes <table>` written inline. The flag in the mode line is the flag the fence
/// was actually run with, so a guide can show both sides of the switch.
fn mode_and_flag(mode_line: String) -> #(String, String) {
  let words = string.split(mode_line, " ")
  case words {
    ["//", mode, "--classes", ..rest] -> #(mode, string.join(rest, " "))
    ["//", mode] -> #(mode, "")
    _ -> #("missing", "")
  }
}

/// The line of the guide the fence's opening ``` sits on, so a failure names the example.
fn fence_line(text: String, segment_index: Int) -> Int {
  let before =
    string.split(text, "```")
    |> list.take(segment_index)
    |> string.join("```")
  list.length(string.split(before, "\n")) - 1
}

pub fn every_fence_in_the_guide_runs_test() {
  check_guide(class_guide, EveryFenceMustHaveAMode)
  check_guide(syntax_guide, OnlyFencesWithAMode)
}

fn check_guide(path: String, policy: Policy) {
  let assert Ok(text) = simplifile.read(path)
  let all = fences(text)
  assert all != []
  list.each(all, fn(fence) {
    case fence.mode {
      "run" -> run_fence(fence)
      "eval" -> eval_fence(fence)
      "check" -> check_fence(fence)
      "elaborate" -> elaborate_fence(fence)
      _ -> {
        case policy {
          OnlyFencesWithAMode -> Nil
          EveryFenceMustHaveAMode -> {
            let message =
              "guide line "
              <> int.to_string(fence.line)
              <> ": a fence must begin with `// run`, `// eval`, `// check` or `// elaborate`"
            panic as message
          }
        }
      }
    }
  })
}

type Policy {
  EveryFenceMustHaveAMode
  OnlyFencesWithAMode
}

/// The config a fence runs with. A fence that has a class table in front of it is a
/// fence written under `--classes`, so it is run with the flag on: the class pass and
/// the `"""` blocks are the same switch, and a guide that shows one has to mean the
/// other. A fence with no table is run with it off, which is what a reader who has not
/// named a table gets.
fn fence_config(fence: Fence) -> config.Config {
  case fence.flag {
    "" -> helpers.config
    _ -> config.with_classes(helpers.config, Some(source.Code(fence.flag)))
  }
}

/// The stdout a fence produced, as the lines it printed.
///
/// The sandbox stores each write as one chunk, newest first. A program's own
/// `perform StandardOut(text)` writes `text` verbatim, so newlines live inside a chunk;
/// the CLI's own reports go through `system.stdout`, which is a line per chunk. Joining
/// the chunks with a newline is therefore the line list both kinds of fence produce.
fn output_lines(chunks: List(String)) -> List(String) {
  let text = list.reverse(chunks) |> string.join("\n")
  let lines = string.split(text, "\n")
  case string.ends_with(text, "\n") {
    True -> list.take(lines, list.length(lines) - 1)
    False -> lines
  }
}

/// The report a failing command wrote to standard error. A program-level failure is
/// `Ok(1)` with one report on stderr, so the text is the haystack the `// error:`
/// needles are matched against.
fn stderr_text(captured: sandbox.Sandbox(Nil)) -> String {
  list.reverse(captured.stderr) |> string.join("\n")
}

fn fence_label(fence: Fence) -> String {
  "guide line " <> int.to_string(fence.line)
}

/// Fail with a message that names the example, so a stale fence points at the fence.
fn expect(condition: Bool, message: String) {
  case condition {
    True -> Nil
    False -> panic as message
  }
}

/// A fence must say what happened: either lines it printed, or a failure it reported.
fn has_a_recorded_result(fence: Fence) {
  expect(
    fence.printed != [] || fence.errors != [],
    fence_label(fence) <> ": the fence records no result",
  )
}

fn report(fence: Fence, message: String, printed: List(String)) {
  let haystack = message <> "\n" <> string.join(printed, "\n")
  list.each(fence.errors, fn(needle) {
    expect(
      string.contains(haystack, needle),
      fence_label(fence) <> ": the command reports no `" <> needle <> "`",
    )
  })
}

fn expect_printed(fence: Fence, printed: List(String)) {
  expect(
    printed == fence.printed,
    fence_label(fence)
      <> ": the fence records "
      <> string.join(fence.printed, " | ")
      <> " but the command printed "
      <> string.join(printed, " | "),
  )
}

fn expect_failed_as_recorded(fence: Fence) {
  expect(
    fence.errors == [],
    fence_label(fence) <> ": a fence that records a failure must fail",
  )
}

fn run_fence(fence: Fence) {
  has_a_recorded_result(fence)
  let assert #(sandbox.Returned(outcome), captured) =
    run.execute(source.Code(fence.program), fence_config(fence), report.Text)
    |> sandbox.run(sandbox.sandbox())
  let printed = output_lines(captured.stdout)
  case outcome {
    Ok(0) -> {
      expect_failed_as_recorded(fence)
      expect_printed(fence, printed)
    }
    Ok(1) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, stderr_text(captured), printed)
    }
    Ok(_) -> panic as "an exit code other than 0 or 1"
    Error(message) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, message, printed)
    }
  }
}

fn eval_fence(fence: Fence) {
  has_a_recorded_result(fence)
  let assert #(sandbox.Returned(outcome), captured) =
    eval.execute(source.Code(fence.program), fence_config(fence), report.Text)
    |> sandbox.run(sandbox.sandbox())
  let printed = output_lines(captured.stdout)
  case outcome {
    Ok(0) -> {
      expect_failed_as_recorded(fence)
      expect_printed(fence, printed)
    }
    Ok(1) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, stderr_text(captured), printed)
    }
    Ok(_) -> panic as "an exit code other than 0 or 1"
    Error(message) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, message, printed)
    }
  }
}

fn check_fence(fence: Fence) {
  has_a_recorded_result(fence)
  let assert #(sandbox.Returned(outcome), captured) =
    check.execute(source.Code(fence.program), fence_config(fence), report.Text)
    |> sandbox.run(sandbox.sandbox())
  let printed = output_lines(captured.stdout)
  case outcome {
    Ok(0) -> {
      expect_failed_as_recorded(fence)
      expect_printed(fence, printed)
    }
    // A checker failure is Ok(1) with the report on standard error. The Error("")
    // shape is the class pass' own failure under `--classes`, which prints its
    // lines on stdout; the needles are matched against either.
    Ok(1) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, stderr_text(captured), printed)
    }
    Ok(_) -> panic as "an exit code other than 0 or 1"
    Error(message) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, message, printed)
    }
  }
}

fn elaborate_fence(fence: Fence) {
  has_a_recorded_result(fence)
  expect(
    fence.table != "",
    fence_label(fence)
      <> ": an `elaborate` fence needs a json class table before it",
  )
  let assert #(sandbox.Returned(outcome), captured) =
    elaborate.execute(
      source.Code(fence.program),
      source.Code(fence.table),
      helpers.config,
    )
    |> sandbox.run(sandbox.sandbox())
  let printed = output_lines(captured.stdout)
  case outcome {
    Ok(_) -> {
      expect_failed_as_recorded(fence)
      // The last line is the rewritten program as IR JSON; the fence records the
      // selection lines that came before it.
      let selection = list.take(printed, list.length(printed) - 1)
      expect(
        selection == fence.printed,
        fence_label(fence)
          <> ": the fence records "
          <> string.join(fence.printed, " | ")
          <> " but the pass selected "
          <> string.join(selection, " | "),
      )
    }
    Error(message) -> {
      expect(
        fence.errors != [],
        fence_label(fence)
          <> ": the command failed but the fence records no error",
      )
      report(fence, message, printed)
    }
  }
}
