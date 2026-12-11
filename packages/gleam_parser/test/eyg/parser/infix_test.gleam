// The Agda-style infix sugar: a `let` declaration makes a function usable
// between its operands at a declared precedence. The sugar is erased at parse
// time - `x op y` parses to the same term as `op(x, y)` - so these tests pin
// the desugar structurally (spans aside) and pin the errors the declaration
// itself can raise.
import eyg/ir/dag_json
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/debug
import gleam/string

const subtract = "let infixl 6 subtract = (x, y) -> { !int_subtract(x, y) }  "

/// The structure of a parsed program, spans aside: the desugar claim is that
/// `x op y` and `op(x, y)` are the same term, not the same bytes.
fn structure(src: String) -> String {
  let assert Ok(source) = parser.all_from_string(src)
  dag_json.to_string(source)
}

fn error_text(src: String) -> String {
  let assert Error(reason) = parser.all_from_string(src)
  debug.describe(reason)
}

pub fn infix_desugars_to_the_call_test() {
  assert structure(subtract <> "10 subtract 3")
    == structure(subtract <> "subtract(10, 3)")
}

pub fn left_associative_groups_test() {
  assert structure(subtract <> "10 subtract 3 subtract 2")
    == structure(subtract <> "subtract(subtract(10, 3), 2)")
}

pub fn right_associative_groups_test() {
  let program = "let infixr 6 f = (x, y) -> { !int_subtract(x, y) }  10 f 3 f 2"
  assert structure(program)
    == structure("let f = (x, y) -> { !int_subtract(x, y) }  f(10, f(3, 2))")
}

pub fn precedence_orders_the_grouping_test() {
  let declarations =
    "let infixl 5 add = (x, y) -> { !int_add(x, y) }  let infixl 7 mul = (x, y) -> { !int_multiply(x, y) }  "
  assert structure(declarations <> "1 add 2 mul 3")
    == structure(declarations <> "add(1, mul(2, 3))")
}

pub fn non_associative_nests_with_a_different_precedence_test() {
  let declarations =
    "let infix 6 add = (x, y) -> { !int_add(x, y) }  let infix 7 mul = (x, y) -> { !int_multiply(x, y) }  "
  // A non-associative operator still nests with operators of another
  // precedence; only a same-precedence successor is refused.
  assert structure(declarations <> "1 add 2 mul 3")
    == structure(declarations <> "add(1, mul(2, 3))")
  assert structure(declarations <> "1 mul 2 add 3")
    == structure(declarations <> "add(mul(1, 2), 3)")
}

pub fn non_associative_chain_is_an_error_test() {
  let declarations =
    "let infix 6 add = (x, y) -> { !int_add(x, y) }  let infix 6 sub = (x, y) -> { !int_subtract(x, y) }  "
  let message = error_text(declarations <> "1 add 2 sub 3")
  // The position is `sub`'s: byte 109 in the program above.
  assert message
    == "`add` is non-associative, so `sub` (precedence 6) cannot follow it at position 109"
}

pub fn undeclared_names_between_operands_stay_errors_test() {
  // Without the declaration, `subtract` is a leftover token, exactly as it
  // was before the sugar existed.
  let message = error_text("10 subtract 3")
  assert string.contains(message, "leftover tokens")
}

pub fn modifier_words_stay_usable_as_names_test() {
  // The modifier words are recognised contextually: what follows `infix` is
  // `=`, not a precedence, so this binds an ordinary name.
  let assert Ok(_) = parser.all_from_string("let infix = 5  infix")
  let assert Ok(_) = parser.all_from_string("let infixl = 5  infixl")
  let assert Ok(_) = parser.all_from_string("let infixr = 5  infixr")
}

pub fn redeclaration_shadows_test() {
  // The latest declaration of a name wins: non-associative `f` refuses the
  // chain, left-associative `f` (declared later) accepts it.
  let refused = "let infix 6 f = (x, y) -> { !int_add(x, y) }  1 f 2 f 3"
  assert string.contains(error_text(refused), "non-associative")
  let accepted =
    "let infix 6 f = (x, y) -> { !int_add(x, y) }  let infixl 6 f = (x, y) -> { !int_add(x, y) }  1 f 2 f 3"
  let assert Ok(_) = parser.all_from_string(accepted)
}

pub fn declaration_without_an_operator_name_test() {
  let message = error_text("let infix 6 = 5")
  assert message
    == "expected an operator name after the precedence, found `=` at position 12"
}

pub fn declaration_span_covers_the_application_test() {
  // `10 f 3` starts at byte 47 and ends at byte 53 in the program below; the
  // desugared application carries the whole span, operator included.
  let program = "let infixl 6 f = (x, y) -> { !int_add(x, y) }  10 f 3"
  let assert Ok(source) = parser.all_from_string(program)
  let #(expression, _) = source
  let assert ir.Let("f", _, body) = expression
  let #(_, #(body_start, body_end)) = body
  assert body_start == 47
  assert body_end == 53
}
