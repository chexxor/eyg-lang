// The infix sugar end to end: a declared operator evaluates through the real
// interpreter, in the grouping its declaration states, and the prefix spelling
// keeps working beside it.
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/report
import gleam/string
import loam/sandbox
import touch_grass/source

fn eval_code(
  code: String,
) -> #(Result(Int, String), List(String), List(String)) {
  let assert #(sandbox.Returned(result), sandbox) =
    eval.execute(source.Code(code), helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox() |> sandbox.with_cwd("/project"))
  #(result, sandbox.stdout, sandbox.stderr)
}

pub fn infix_evaluation_test() {
  let code =
    "let infixl 6 subtract = (x, y) -> { !int_subtract(x, y) }  10 subtract 3 subtract 2"
  let assert #(Ok(0), ["5"], []) = eval_code(code)
}

pub fn right_associative_grouping_evaluates_test() {
  // Right-associative: 100 - (10 - 5) is 95; a left reading would be 85.
  let code = "let infixr 6 f = (x, y) -> { !int_subtract(x, y) }  100 f 10 f 5"
  let assert #(Ok(0), ["95"], []) = eval_code(code)
}

pub fn precedence_evaluates_by_strength_test() {
  // `mul` binds tighter than `add`: 1 + 2 * 3 is 7, not 9.
  let code =
    "let infixl 5 add = (x, y) -> { !int_add(x, y) }  let infixl 7 mul = (x, y) -> { !int_multiply(x, y) }  1 add 2 mul 3"
  let assert #(Ok(0), ["7"], []) = eval_code(code)
}

pub fn prefix_spelling_still_evaluates_test() {
  let code =
    "let infixl 6 subtract = (x, y) -> { !int_subtract(x, y) }  subtract(10, 3)"
  let assert #(Ok(0), ["7"], []) = eval_code(code)
}

pub fn non_associative_chain_is_a_parse_error_test() {
  let code =
    "let infix 6 add = (x, y) -> { !int_add(x, y) }  let infix 6 sub = (x, y) -> { !int_subtract(x, y) }  1 add 2 sub 3"
  let assert #(Ok(1), [], stderr) = eval_code(code)
  let assert [error] = stderr
  assert string.contains(error, "non-associative")
}
