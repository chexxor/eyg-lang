import eyg/cli/check
import eyg/cli/helpers
import eyg/cli/report
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/string
import loam/sandbox
import multiformats/cid/v1
import simplifile
import touch_grass/source

pub fn check_simple_expression_test() {
  let input = source.Code("3")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  assert ["Integer"] == sandbox.stdout
}

pub fn check_accepts_a_computer_effect_test() {
  let assert #(sandbox.Returned(result), sandbox) =
    check.execute(
      source.Code("perform Random(10)"),
      helpers.config,
      report.Text,
    )
    |> sandbox.run(sandbox.sandbox())
  assert result == Ok(0)
  assert sandbox.stdout == ["Integer"]
}

pub fn check_fails_test() {
  let input = source.Code("x")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable")
}

// The hint offers a near-miss bound name instead of restating the name, and
// stays silent when nothing in scope is close enough to be worth a guess.
pub fn check_offers_a_near_miss_candidate_test() {
  let input = source.Code("let count = 1  counnt")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable 'counnt'")
  assert string.contains(message, "did you mean 'count'?")
}

pub fn check_lists_every_candidate_test() {
  let input = source.Code("let cat = 1  let cot = 2  let cut = 3  cvt")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "did you mean 'cat', 'cot' or 'cut'?")
}

pub fn check_stays_silent_below_the_threshold_test() {
  let input = source.Code("let count = 1  zzzz")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable 'zzzz'")
  assert string.contains(message, "check 'zzzz' is defined")
  assert !string.contains(message, "did you mean")
}

// Corpus B4: the perform clash speaks the effect vocabulary, and its advice is
// the runtime's own - `run` says `unhandled effect Log("x")` with the same
// hint, so the two stages agree on the words and on the fix.
pub fn check_names_an_unhandled_effect_test() {
  let input = source.Code("perform Log(\"x\")")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "unhandled effect 'Log'")
  assert string.contains(
    message,
    "handle this effect or run the program in a runtime that supports it",
  )
  assert !string.contains(message, "missing row")
}

// Builtin names are candidates too, offered in the form the reader types
// them - with the `!` prefix.
pub fn check_offers_a_near_miss_builtin_test() {
  let input = source.Code("!int_ad(1)")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable '!int_ad'")
  assert string.contains(message, "did you mean '!int_add'?")
}

// The candidates are the near-miss effect labels the checker knows: the row
// the check seeds from the computer harness.
pub fn check_offers_a_near_miss_effect_label_test() {
  let input = source.Code("perform StandrdOut(\"x\")")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "unhandled effect 'StandrdOut'")
  assert string.contains(message, "did you mean 'StandardOut'?")
}

pub fn check_pulls_absolute_deps_test() {
  let files = [
    #("/main.eyg", "import \"/lib/foo.eyg\""),
    #("/lib/foo.eyg", "\"Hi\""),
  ]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(0) == output
  assert ["String"] == sandbox.stdout
}

// TODO pull from CWD
// The batch is one write: the checker's errors arrive in the order it found
// them, each naming the file it came from.
pub fn check_gathers_errors_test() {
  let files = [
    #(
      "/main.eyg",
      "let x = import \"/lib/foo.eyg\"
y",
    ),
    #("/lib/foo.eyg", "z"),
  ]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [block] = sandbox.stderr
  let reports =
    string.split(block, "error: ")
    |> list.filter(fn(report) { report != "" })
  assert list.length(reports) == 2
  let assert Ok(first) = list.first(reports)
  let assert Ok(last) = list.last(reports)
  // Imported first: the dependency is checked on the way to the failure in the
  // file that imported it.
  assert string.starts_with(first, "missing variable 'z'")
  assert string.contains(first, "→ in /lib/foo.eyg:1")
  assert string.starts_with(last, "missing variable 'y'")
  assert string.contains(last, "→ in /main.eyg:2")
}

pub fn check_pulls_relative_deps_test() {
  let files = [
    #("/main.eyg", "import \"./lib/a.eyg\""),
    #("/lib/a.eyg", "import \"./b.eyg\""),
    #("/lib/b.eyg", "{}"),
  ]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert ["{}"] == sandbox.stdout
  assert Ok(0) == output
}

pub fn check_relative_input_imports_above_its_directory_test() {
  let files = [
    #("/project/index.eyg", "{}"),
    #("/project/examples/entry.eyg", "import \"./uptime.eyg\""),
    #("/project/examples/uptime.eyg", "import \"../index.eyg\""),
  ]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
    |> sandbox.with_cwd("/project/examples")
  let input = source.File("entry.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert ["{}"] == sandbox.stdout
  assert Ok(0) == output
}

pub fn check_inline_code_imports_from_cwd_test() {
  let files = [#("/project/lib.eyg", "\"Hi\"")]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
    |> sandbox.with_cwd("/project/examples")
  let input = source.Code("import \"../lib.eyg\"")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert ["String"] == sandbox.stdout
  assert Ok(0) == output
}

pub fn check_fails_unknown_import_test() {
  let files = [#("/main.eyg", "import \"/lib/foo.eyg\"")]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [e] = sandbox.stderr
  assert string.contains(e, "missing reference")
}

pub fn check_out_of_range_import_test() {
  let files = [#("/main.eyg", "import \"../../foo.eyg\"")]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [e] = sandbox.stderr
  assert string.contains(e, "missing reference")
}

pub fn check_fail_recursive_test() {
  let files = [#("/main.eyg", "import \"/main.eyg\"")]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [e] = sandbox.stderr
  assert string.contains(e, "missing reference")
}

pub fn check_fails_bad_import_test() {
  let files = [
    #("/main.eyg", "import \"/lib/foo.eyg\""),
    #("/lib/foo.eyg", ":"),
  ]
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files(files)
  let input = source.File("/main.eyg")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [e] = sandbox.stderr
  assert string.contains(e, "missing reference")
}

pub fn check_fails_unknown_ref_test() {
  let #(cid, _src) = helpers.random_code()
  let sandbox = sandbox.sandbox()
  let input = source.Code("#" <> v1.to_string(cid))
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox)
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing reference")
}

// A report names types by what owns them, never by the number inference gave
// them. Each case is a type the reader could not have written down: an empty
// list, a lambda, a call to something that is not a function.
pub fn check_names_types_by_their_owner_test() {
  let cases = [
    #("!int_add(1, \"2\")", "type mismatch: Integer required, String supplied"),
    #(
      "let f = (x) -> { !int_add(x, 1) }\nf(\"s\")",
      "type mismatch: Integer required, String supplied",
    ),
    #("[1, \"a\"]", "type mismatch: Integer required, String supplied"),
    #("1(2)", "Integer is not a function, so it cannot be applied"),
    #(
      "let a = []\n!int_add(a, 1)",
      "type mismatch: Integer required, List(?a.element) supplied",
    ),
    #(
      "let h = (x) -> { x }\nlet k = (y) -> { !int_add(y, 1) }\nk(h)",
      "type mismatch: Integer required, (?h.argument <?h.effect>) -> ?h.argument supplied",
    ),
  ]

  list.each(cases, fn(entry) {
    let #(code, expected) = entry
    let assert #(sandbox.Returned(output), sandbox) =
      check.execute(source.Code(code), helpers.config, report.Text)
      |> sandbox.run(sandbox.sandbox())
    assert Ok(1) == output
    let assert [report] = sandbox.stderr
    // The block names the line the caret is on, which has a digit in it; the
    // message above it does not.
    let assert Ok(message) = list.first(string.split(report, "\n"))
    assert string.contains(message, expected)
    // No digit appears in a type name, so a digit here is a leaked index.
    assert False == has_digit(message)
  })
}

/// An inference index is a number where a type belongs: `List(3)`, `..12`,
/// `[Ok: 2]`. Type names in EYG are words, so a digit in a message means the
/// renderer leaked its internals.
fn has_digit(message: String) -> Bool {
  message
  |> string.split("")
  |> list.any(fn(character) {
    case character {
      "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" -> True
      _ -> False
    }
  })
}

// A mismatch also says where its requirement came from: a frame line under the
// caret, at the construct that set the type the position needs.
pub fn check_frames_the_origin_of_a_mismatch_test() {
  let cases = [
    // The callee's parameter set the requirement.
    #("!int_add(1, \"2\")", "  in <inline>:1 (needs Integer)"),
    // The body use that fixed the parameter set it; the caret is on line 2.
    #(
      "let f = (x) -> { !int_add(x, 1) }\nf(\"s\")",
      "  in <inline>:1 (needs Integer)",
    ),
    // The first element of the list set the element type.
    #("[1, \"a\"]", "  in <inline>:1 (needs Integer)"),
    // An application needs a function; the frame names what it was given.
    #("1(2)", "  in <inline>:1 (Integer)"),
  ]

  list.each(cases, fn(entry) {
    let #(code, frame) = entry
    let assert #(sandbox.Returned(output), sandbox) =
      check.execute(source.Code(code), helpers.config, report.Text)
      |> sandbox.run(sandbox.sandbox())
    assert Ok(1) == output
    let assert [report] = sandbox.stderr
    assert string.contains(report, frame)
  })
}

// Change C of the module-as-lambda proposal: a declared extern is a hole of
// its ascribed type, not unfinished code (notes/externs-checker-design.md).
// `eyg check` on a module with externs succeeds when the module is otherwise
// well-typed; an undeclared `todo` still reports "code incomplete"; and the
// declared type constrains the extern's use sites, not just its verdict.

pub fn check_accepts_a_declared_extern_test() {
  let input = source.Code("extern http : (Unit) -> String\n{http}")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == output
  assert [] == sandbox.stderr
  let assert [printed] = sandbox.stdout
  // The declared type, rendered as the checker renders every function: the
  // Unit argument, the open effect row, the String result.
  assert "{http: ({} <?>) -> String}" == printed
}

pub fn check_still_flags_an_undeclared_todo_test() {
  let input = source.Code("todo")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "code incomplete")
}

pub fn check_a_declared_extern_constrains_its_use_sites_test() {
  // http is declared (Unit) -> String, so its result is a String; handing it
  // to !int_add, which needs Integer, is a mismatch the checker must report.
  let input =
    source.Code("extern http : (Unit) -> String\n!int_add(http({}), 1)")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "type mismatch")
}

// The checker's builtin set is the contract in spec/builtins.json: a name that is
// not declared there is an error before anything runs, and every declared name
// type checks. This is the end-to-end pin for "declared" - the tables themselves
// are compared with the contract in the compiler and interpreter suites.
//
// The refusal travels on the one diagnostic channel: the command exits non-zero
// and the report is on standard error, in the rendering the analysis gives a
// missing name.
pub fn check_rejects_an_undeclared_builtin_test() {
  let input = source.Code("!not_a_real_builtin")
  let assert #(sandbox.Returned(output), sandbox) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable '!not_a_real_builtin'")
}

fn declared_names() -> List(String) {
  let assert Ok(text) = simplifile.read("../../spec/builtins.json")
  let assert Ok(names) =
    json.parse(text, {
      use builtins <- decode.field(
        "builtins",
        decode.list({
          use name <- decode.field("name", decode.string)
          decode.success(name)
        }),
      )
      decode.success(builtins)
    })
  names
}

pub fn check_accepts_every_declared_builtin_test() {
  let names = declared_names()
  let failures =
    list.filter_map(names, fn(name) {
      let assert #(sandbox.Returned(result), _sandbox) =
        check.execute(source.Code("!" <> name), helpers.config, report.Text)
        |> sandbox.run(sandbox.sandbox())
      case result {
        Ok(0) -> Error(Nil)
        _ -> Ok(name)
      }
    })
  assert [] == failures
}
