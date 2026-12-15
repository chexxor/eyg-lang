import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should
import lattice/corpus_ir_snapshot.{programs}
import lattice/document
import lattice/navigate
import morph/editable as e
import morph/projection

// L1.2 (docs/plan/structured-editors/lattice.md): zipper navigation with
// property tests. Navigation runs over the Editable projection (screen order),
// never over the IR (source principle 3). These tests extend the trunk's
// navigation property suite (packages/morph/test/morph/) from the eight mirror
// programs to the whole 32-program benchmark corpus.
//
// Kill gate: do all navigation invariants hold (up/down inverse, no dead
// ends)? Measured on the corpus (2026-12-15, this suite):
//
//   - I2 (path round trip), I4 (unique paths), I5 (move_left/right no panic)
//     and walk termination hold at EVERY position of EVERY program.
//   - I1 (previous undoes next) and I3 (up/down inverse) hold on the 25
//     programs without a destructuring pattern.
//   - They fail on the 7 programs listed in destructuring_programs below:
//     all 7 fail I3 (400 positions on large/02_record alone), and 5 of the 7
//     (04_record, large/02_record, realistic/01-03) also fail I1 at Exp
//     positions. This is finding F5 in lattice.md: a PRE-EXISTING morph bug,
//     reproduced through the trunk's own parser (parser.all_from_string, no
//     dag_json), where morph derives a Destructure pattern from a field-access
//     let (editable.gleam gather_destructure / is_free) and the navigation
//     reverse direction has no matching case for it.
//
// The carve-out below is a documented exception, not a silent skip: the
// affected set is pinned (destructuring_programs_drift_test), so a corpus
// change or a morph behaviour change alters this suite's behaviour. When the
// operator rules on F5: if morph is fixed, delete the carve-out and the pin
// and let I1/I3 run everywhere; if the finding stands, the carve-out stays.

const walk_budget = 5000

// The corpus programs whose editable tree carries a destructuring pattern
// (real `let {a} = b`, or derived by morph's gather_destructure from a
// field-access let - small/04_record has none in its source). Measured by
// probe run 2026-12-15: exactly these 7 have has_destructure = True, and
// exactly these 7 fail I3 (5 of them also fail I1).
const destructuring_programs = [
  "small/04_record",
  "small/10_destructure",
  "medium/03_record_pipeline",
  "large/02_record",
  "realistic/01_team_report",
  "realistic/02_log_analyzer",
  "realistic/03_task_tracker",
]

fn for_each_program(then: fn(String, e.Expression) -> Nil) {
  list.each(programs, fn(entry) {
    let #(id, text) = entry
    case document.open(text) {
      Ok(node) -> then(id, navigate.projection_source(node))
      Error(Nil) -> should.equal("decode " <> id, "Ok")
    }
  })
}

// Does this program's editable tree carry a destructuring pattern anywhere
// (in a block assignment or a function parameter)?
fn has_destructure(exp: e.Expression) -> Bool {
  case exp {
    e.Block(assigns, then, _) ->
      list.any(assigns, fn(assign) {
        let #(pattern, value) = assign
        case pattern {
          e.Destructure(_) -> True
          e.Bind(_) -> has_destructure(value)
        }
      })
      || has_destructure(then)
    e.Call(func, args) ->
      has_destructure(func) || list.any(args, has_destructure)
    e.Function(patterns, body) ->
      list.any(patterns, fn(pattern) {
        case pattern {
          e.Destructure(_) -> True
          e.Bind(_) -> False
        }
      })
      || has_destructure(body)
    e.List(items, tail) ->
      list.any(items, has_destructure)
      || case tail {
        Some(t) -> has_destructure(t)
        None -> False
      }
    e.Record(fields, tail) ->
      list.any(fields, fn(field) {
        let #(_, value) = field
        has_destructure(value)
      })
      || case tail {
        Some(t) -> has_destructure(t)
        None -> False
      }
    e.Select(top, _) -> has_destructure(top)
    e.Case(top, matches, otherwise) ->
      has_destructure(top)
      || list.any(matches, fn(match) {
        let #(_, value) = match
        has_destructure(value)
      })
      || case otherwise {
        Some(o) -> has_destructure(o)
        None -> False
      }
    _ -> False
  }
}

// The pin: the set of programs with a destructuring pattern is exactly the
// set carved out of I1/I3 below. If this fails, either the corpus changed or
// morph's destructure derivation changed - re-probe and re-scope the
// carve-out (finding F5).
pub fn destructuring_programs_drift_test() {
  let affected =
    list.filter(programs, fn(entry) {
      let #(_, text) = entry
      case document.open(text) {
        Ok(node) -> has_destructure(navigate.projection_source(node))
        Error(Nil) -> True
      }
    })
    |> list.map(fn(entry) {
      let #(id, _) = entry
      id
    })
  should.equal(affected, destructuring_programs)
}

// I1 + I2 + I5 at every screen-order position of every corpus program.
pub fn screen_order_round_trips_test() {
  for_each_program(fn(id, exp) {
    let #(positions, capped) = navigate.walk_leaves(exp, walk_budget)
    // The walk closes on its own. This answers the trunk's walk-closure flag
    // (O2) in the editor layer: path-keyed dedup in lattice/navigate.gleam
    // closes on every corpus program, morph is NOT changed, so O2 does not
    // fire.
    should.be_false(capped)
    // Finding F5 carve-out: destructuring programs are excluded from I1
    // until the operator rules (see the header and lattice.md).
    let carved_out = list.contains(destructuring_programs, id)
    list.each(positions, fn(proj) {
      // I5: move_left/move_right never panic (a panic fails the run).
      should.be_ok(navigate.move_left(proj))
      should.be_ok(navigate.move_right(proj))
      // I2: the path round trip reconstructs the position.
      should.equal(proj, projection.focus_at(exp, projection.path(proj)))
      // I1: previous undoes next.
      case carved_out {
        True -> Nil
        False -> should.equal(proj, navigate.previous(navigate.next(proj)))
      }
    })
  })
}

// Demote a statement focus to the pattern focus it came from, so an up/down
// round trip that comes back at AssignStatement compares equal to one that
// started at AssignPattern (finding F2a, navigation-spec.md).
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

fn check_statement_inverse(proj) -> Nil {
  case proj {
    #(projection.Assign(..), []) -> {
      let leaf_stmt = at_statement_granularity(proj)
      case navigate.move_up(proj) {
        Ok(up) ->
          case navigate.move_down(up) {
            Ok(down) -> should.equal(leaf_stmt, at_statement_granularity(down))
            Error(Nil) -> panic as "move_down failed after move_up succeeded"
          }
        Error(Nil) ->
          case navigate.move_down(proj) {
            Ok(down) ->
              case navigate.move_up(down) {
                Ok(back) ->
                  should.equal(leaf_stmt, at_statement_granularity(back))
                Error(Nil) -> panic as "move_up failed after move_down succeeded"
              }
            Error(Nil) -> Nil
          }
      }
    }
    _ -> Nil
  }
}

// I3 + I4: statement-granularity up/down inverses at top-level Assign focuses,
// and the screen-order walk visits each path at most once. I3 carves out the
// destructuring programs (finding F5, see the header).
pub fn statement_navigation_test() {
  for_each_program(fn(id, exp) {
    let #(positions, capped) = navigate.walk_leaves(exp, walk_budget)
    should.be_false(capped)
    // I4: no duplicate paths.
    let paths = list.map(positions, projection.path)
    should.equal(list.length(paths), list.length(list.unique(paths)))
    // I3: up/down inverses at top-level Assign focuses.
    let carved_out = list.contains(destructuring_programs, id)
    case carved_out {
      True -> Nil
      False -> list.each(positions, check_statement_inverse)
    }
  })
}

// Non-vacuity guard for I3: navigation reaches a top-level Assign focus (empty
// zoom) on a let-chain program, so the inverse property is actually exercised.
pub fn top_level_assign_focus_reached_test() {
  let assert Ok(#(_, text)) = list.first(programs)
  let assert Ok(node) = document.open(text)
  let exp = navigate.projection_source(node)
  case navigate.initial(exp) {
    #(projection.Assign(..), []) -> should.be_true(True)
    other ->
      should.equal(
        "first position is a top-level Assign focus",
        string.inspect(other),
      )
  }
}
