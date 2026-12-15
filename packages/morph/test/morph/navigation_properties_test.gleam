// Trunk T2 navigation properties (docs/plan/structured-editors/navigation-spec.md).
//
// The programs mirror editors/corpus/ hermetically: they add the constructs
// the corpus carries over the original six in property_test.gleam - holes,
// infix operators, nested blocks, record overwrite, list spread,
// function-form match, destructuring parameters, extern declarations.
import eyg/parser
import gleam/io
import gleam/list
import morph/editable
import morph/navigation
import morph/projection

const programs = [
  // mirrors corpus small/09_hole: Vacant must not break the walk
  "let unfinished = (x) -> { todo }
let value = 1
let result = unfinished(value)
result",
  // mirrors corpus small/11_infix: declared operators
  "let infixl 6 subtract = (x, y) -> { !int_subtract(x, y) }
let infixl 6 add = (x, y) -> { !int_add(x, y) }
10 subtract 3 add 2",
  // nested block: assignments inside a value
  "let a = 1
let b = 
  let d = 4
  !int_add(a, d)
!int_multiply(a, b)",
  // record overwrite
  "let original = {x: 1, y: 2}
let updated = {x: 5, ..original}
updated.x",
  // list spread
  "let rest = [2, 3]
let all = [1, ..rest]
all",
  // function-form match (`handle` is a reserved word, hence handle_result)
  "let handle_result = match {
  Ok(value) -> { value }
  Error(_) -> { 0 }
}
handle_result(Ok(42))",
  // destructuring parameters
  "let f = ({a: x, b: y}, z) -> { !int_add(x, z) }
f({a: 1, b: 2}, 3)",
  // extern declarations desugar to Vacant bindings
  "extern fetch : (Unit) -> String
let name = fetch({})
name",
]

fn for_each_program(then) {
  list.each(programs, fn(code) {
    case parser.all_from_string(code) {
      Ok(source) -> then(editable.open_all(editable.from_annotated(source)))
      Error(reason) -> {
        io.println(parser.format_error(reason, code))
        panic
      }
    }
  })
}

fn walk_leaves(editable) {
  let first = navigation.first(editable)
  do_walk_leaves(first, [first])
}

fn do_walk_leaves(current, seen) {
  let next = navigation.next(current)
  case list.contains(seen, next) {
    True -> list.reverse(seen)
    False -> do_walk_leaves(next, [next, ..seen])
  }
}

// I1 on the extended program set: previous undoes next at every leaf.
pub fn previous_undoes_next_test() {
  use program <- for_each_program
  use leaf <- list.each(walk_leaves(program))
  assert leaf == navigation.previous(navigation.next(leaf))
}

// move_up/move_down operate at statement granularity: a round trip can come
// back at AssignStatement where the walk started at AssignPattern (finding
// F2 in navigation-spec.md). Demote statement focus to pattern focus before
// comparing; everything else (value, pre/post, tail, zoom) must be identical.
fn at_statement_granularity(proj) {
  case proj {
    #(
      projection.Assign(
        projection.AssignStatement(pattern),
        value,
        pre,
        post,
        then,
      ),
      zoom,
    ) -> #(
      projection.Assign(
        projection.AssignPattern(pattern),
        value,
        pre,
        post,
        then,
      ),
      zoom,
    )
    other -> other
  }
}

// I3: move_up and move_down are inverses wherever both are defined, at
// statement granularity, for top-level statements only. Two limitations are
// recorded as findings in navigation-spec.md: F2 (the round trip conflates
// statement/pattern focus granularity, handled here by demoting) and the
// block-boundary escape (move_up from a nested assignment jumps to the
// enclosing statement, so nested leaves are not checked - they are covered
// by I1's next/previous round trip instead).
pub fn move_up_down_are_inverses_test() {
  use program <- for_each_program
  use leaf <- list.each(walk_leaves(program))
  case leaf {
    #(projection.Assign(..), []) -> {
      let leaf_stmt = at_statement_granularity(leaf)
      case navigation.move_up(leaf) {
        Ok(up) -> {
          case navigation.move_down(up) {
            Ok(down) -> {
              assert at_statement_granularity(down) == leaf_stmt
            }
            Error(Nil) -> {
              panic as "move_down failed after move_up succeeded"
            }
          }
        }
        Error(Nil) -> {
          case navigation.move_down(leaf) {
            Ok(down) -> {
              case navigation.move_up(down) {
                Ok(back) -> {
                  assert at_statement_granularity(back) == leaf_stmt
                }
                Error(Nil) -> {
                  panic as "move_up failed after move_down succeeded"
                }
              }
            }
            Error(Nil) -> {
              Nil
            }
          }
        }
      }
    }
    _ -> Nil
  }
}

// I4: the screen-order walk visits each path at most once.
pub fn walk_visits_unique_paths_test() {
  use program <- for_each_program
  let leaves = walk_leaves(program)
  let paths = list.map(leaves, fn(leaf) { projection.path(leaf) })
  assert list.length(list.unique(paths)) == list.length(paths)
}

// I5: move_left and move_right never panic on the corpus programs.
// A panic in morph fails this test run - that is the detection.
pub fn move_left_right_never_panic_test() {
  use program <- for_each_program
  use leaf <- list.each(walk_leaves(program))
  let _ = navigation.move_right(leaf)
  let _ = navigation.move_left(leaf)
  Nil
}
// I6 is recorded as finding F3 in navigation-spec.md instead of a test:
// the walk's last position is not a fixed point - next() from it revisits an
// earlier projection (the lambda parameter of the hole program), and the walk
// terminates on that revisit.
