import eyg/ir/tree
import gleam/list
import gleam/result

//// Guards and their discharge.
////
//// A guard is a run-time check of a precondition. The JavaScript backend emits
//// one for every call site of a builtin whose result has to stay inside the
//// range the target represents exactly. The guard is a branch, paid on every
//// call, including the calls the checker could have proved safe from the
//// program text alone.
////
//// A precondition is *discharged* when the term already proves it: the
//// arguments are integer literals and the arithmetic they imply is exact on the
//// target. Discharge is a property of a call site, never of the builtin, so one
//// program can have a discharged call next to a guarded one.
////
//// This is not a rewrite. The IR term is untouched - it is the address, and a
//// discharged call has the same CID as a guarded one. Only the emitted
//// JavaScript changes, which is where the guard was costing anything.

/// The largest integer the JavaScript target represents exactly: 2^53 - 1. The
/// emitted guard is `Number.isSafeInteger`, whose range is exactly this.
const safe_max = 9007199254740991

/// Builtins whose emitted guard is "the result of this operator is an exact
/// integer on the target", paired with the JavaScript operator the guard guards.
///
/// `int_add` and `int_subtract` carry the same precondition and are one row each
/// away; the pilot ships `int_multiply` alone so the rule is proven on one
/// builtin before it is applied to the rest.
const exact_result_operators: List(#(String, String)) = [
  #("int_multiply", "*"),
]

/// A call site whose guard the checker discharged, and what it discharged it
/// from.
pub type Discharge {
  Discharge(
    builtin: String,
    operator: String,
    precondition: String,
    arguments: List(Int),
  )
}

/// True when `left op right` is exactly representable on the target.
///
/// The test is "the computed value is inside the safe range", and computing the
/// product first is safe rather than circular: every integer below 2^53 is
/// representable, so a product whose true value is in the range is computed
/// exactly, and a product outside it rounds to a value of magnitude at least
/// 2^53 - never back into the range. The predicate is therefore equivalent to
/// "the guard would not have fired", which is what discharge has to mean.
fn magnitude(value: Int) -> Int {
  case value < 0 {
    True -> -value
    False -> value
  }
}

fn operator_is_exact(operator: String, left: Int, right: Int) -> Bool {
  case operator {
    "*" ->
      magnitude(left) <= safe_max &&
        magnitude(right) <= safe_max &&
        magnitude(left * right) <= safe_max
    _ -> False
  }
}

/// The JavaScript operator guarding a builtin's result, when there is a rule for
/// it.
fn operator_for(builtin: String) -> Result(String, Nil) {
  list.find(exact_result_operators, fn(row) {
    let #(name, _operator) = row
    name == builtin
  })
  |> result.map(fn(row) {
    let #(_name, operator) = row
    operator
  })
}

/// Decide whether one expression is a call site whose guard can be discharged.
///
/// Only a fully applied call whose arguments are both integer literals is
/// discharged. A partial application, a name, or an argument computed at run
/// time leaves the guard in place.
pub fn discharged_call(exp: tree.Expression(a)) -> Result(Discharge, Nil) {
  case exp {
    tree.Apply(#(tree.Apply(#(tree.Builtin(name), _), left), _), right) ->
      case left, right {
        #(tree.Integer(left_value), _), #(tree.Integer(right_value), _) ->
          case operator_for(name) {
            Ok(operator) ->
              case operator_is_exact(operator, left_value, right_value) {
                True ->
                  Ok(
                    Discharge(
                      builtin: name,
                      operator: operator,
                      precondition: "the result is an exact integer on the target",
                      arguments: [left_value, right_value],
                    )
                  )
                False -> Error(Nil)
              }
            Error(Nil) -> Error(Nil)
          }
        _, _ -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

/// Every call site in the term whose guard the checker discharged.
pub fn discharged_calls(term: tree.Node(a)) -> List(Discharge) {
  collect(term, [])
}

fn collect(node: tree.Node(a), acc: List(Discharge)) -> List(Discharge) {
  let #(exp, _meta) = node
  let acc =
    case discharged_call(exp) {
      Ok(discharge) -> [discharge, ..acc]
      Error(_) -> acc
    }
  case exp {
    tree.Lambda(_label, body) -> collect(body, acc)
    tree.Apply(function, argument) -> collect(argument, collect(function, acc))
    tree.Let(_label, definition, body) -> collect(body, collect(definition, acc))
    _ -> acc
  }
}

/// Does the backend still need a definition of this builtin?
///
/// The walk counts two things: how many times the builtin name appears, and how
/// many of those appearances are the head of a discharged call. They are equal
/// exactly when every appearance was inlined at its call site, in which case the
/// guarded definition has no caller and is not emitted.
pub fn needs_definition(term: tree.Node(a), builtin: String) -> Bool {
  let #(appearances, discharged) = tally(term, builtin, 0, 0)
  appearances > discharged
}

// Count this node, then walk into its children. A discharged application's
// `Builtin` node is itself an appearance, so a program whose every call is
// discharged ends with the two counts equal.
fn tally(
  node: tree.Node(a),
  builtin: String,
  appearances: Int,
  discharged: Int,
) -> #(Int, Int) {
  let #(exp, _meta) = node
  let counted =
    case exp {
      tree.Builtin(name) ->
        case name == builtin {
          True -> #(appearances + 1, discharged)
          False -> #(appearances, discharged)
        }
      tree.Apply(#(tree.Apply(#(tree.Builtin(name), _), _), _), _) ->
        case name == builtin && result.is_ok(discharged_call(exp)) {
          True -> #(appearances, discharged + 1)
          False -> #(appearances, discharged)
        }
      _ -> #(appearances, discharged)
    }

  let #(here, done) = counted

  case exp {
    tree.Lambda(_label, body) -> tally(body, builtin, here, done)
    tree.Apply(function, argument) ->
      tally(function, builtin, here, done)
      |> tally_pair(argument, builtin)
    tree.Let(_label, definition, body) ->
      tally(definition, builtin, here, done)
      |> tally_pair(body, builtin)
    _ -> #(here, done)
  }
}

fn tally_pair(
  acc: #(Int, Int),
  node: tree.Node(a),
  builtin: String,
) -> #(Int, Int) {
  let #(appearances, discharged) = acc
  tally(node, builtin, appearances, discharged)
}
