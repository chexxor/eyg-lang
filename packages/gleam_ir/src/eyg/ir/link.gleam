import eyg/ir/tree as ir
import gleam/list
import gleam/string

/// Change B of the module-as-lambda proposal (spike/module-as-lambda/
/// PROPOSAL.md §3): the link step between a module that declares externs and
/// a runnable module.
///
/// Linking is a pure transform over existing IR nodes — no new nodes, no
/// evaluator changes. The loader follows §3's order: coverage first (every
/// extern must have an answer), then shape (answers must fit their
/// ascriptions), then fill (the answer's IR replaces the named Vacant
/// binding). Externs left unanswered stay Vacant, so an unfilled module still
/// fails loudly with the existing todo condition.
/// The one reason a link could not proceed.
pub type Failure {
  /// Coverage: the module declares an extern that was given no answer.
  UndefinedSymbol(name: String)
  /// Shape: the answer's structure contradicts the extern's ascription.
  /// `position` is the answer's `line:column`, rendered by the loader from
  /// the answer's own source through the bytes-in-characters-out walk
  /// (ADR-008), of the part that does not fit; `""` when the answer carries
  /// no position. A byte offset never reaches this field - the loader
  /// renders before it constructs the refusal.
  ShapeMismatch(name: String, ascribed: String, found: String, position: String)
}

/// The loader's error wording (§3): "link error: undefined symbol: clock",
/// and with Change C4's position: "link error: the answer for `clock` at
/// 1:1 does not fit its ascription `(Unit) -> Int` (found a string)".
pub fn report(failure: Failure) -> String {
  case failure {
    UndefinedSymbol(name) -> "link error: undefined symbol: " <> name
    ShapeMismatch(name, ascribed, found, position) ->
      "link error: the answer for `"
      <> name
      <> "`"
      <> at_clause(position)
      <> " does not fit its ascription `"
      <> ascribed
      <> "` (found "
      <> found
      <> ")"
  }
}

/// Change C4: ` at <position>` when the refusal carries the answer's
/// rendered position, nothing when it does not - the clause is absent
/// rather than printed empty.
fn at_clause(position: String) -> String {
  case position {
    "" -> ""
    _ -> " at " <> position
  }
}

/// Coverage, in declaration order: the first declared extern with no answer.
pub fn first_undefined(
  declarations: List(#(String, String)),
  answered: List(String),
) -> Result(Nil, String) {
  case declarations {
    [] -> Ok(Nil)
    [#(name, _type), ..rest] ->
      case list.contains(answered, name) {
        True -> first_undefined(rest, answered)
        False -> Error(name)
      }
  }
}

/// Shape, structurally: a function ascription (one containing `->`) must be
/// answered with something callable — a lambda or a builtin — and a
/// non-function ascription must not be. This is the category of mismatch the
/// v5 shape probes demonstrated; checking a full ascription is the type
/// checker's job (Change C) — the ascription here is text, not a type.
pub fn shape(
  declaration: #(String, String),
  answer: ir.Expression(a),
  position: String,
) -> Result(Nil, Failure) {
  let #(name, ascribed) = declaration
  case string.contains(ascribed, "->") {
    True ->
      case answer {
        ir.Lambda(..) -> Ok(Nil)
        ir.Builtin(..) -> Ok(Nil)
        _ -> Error(ShapeMismatch(name, ascribed, describe(answer), position))
      }
    False ->
      case answer {
        ir.Lambda(..) | ir.Builtin(..) ->
          Error(ShapeMismatch(name, ascribed, describe(answer), position))
        _ -> Ok(Nil)
      }
  }
}

pub fn describe(exp: ir.Expression(a)) -> String {
  case exp {
    ir.Lambda(..) -> "a function"
    ir.Builtin(identifier) -> "the builtin `" <> identifier <> "`"
    ir.Variable(label) -> "the variable `" <> label <> "`"
    ir.Integer(..) -> "an integer"
    ir.String(..) -> "a string"
    ir.Binary(..) -> "binary data"
    _ -> "an expression"
  }
}

/// Fill: replace each `Let(name, Vacant, body)` that has an answer with
/// `Let(name, answer, body)`. Name-keyed, per SURVEY.md §6: no ambient or
/// type-directed resolution. A Vacant binding with no answer is left alone,
/// so an unfilled module still fails loudly with the existing todo condition.
pub fn fill(
  answers: List(#(String, ir.Node(a))),
  exp: ir.Node(a),
) -> ir.Node(a) {
  let #(exp, meta) = exp
  #(do_fill(answers, exp), meta)
}

fn do_fill(
  answers: List(#(String, ir.Node(a))),
  exp: ir.Expression(a),
) -> ir.Expression(a) {
  case exp {
    ir.Let(label, definition, body) ->
      case definition {
        #(ir.Vacant, _) ->
          case list.key_find(answers, label) {
            Ok(answer) -> ir.Let(label, answer, fill(answers, body))
            Error(Nil) -> ir.Let(label, definition, fill(answers, body))
          }
        _ -> ir.Let(label, fill(answers, definition), fill(answers, body))
      }
    ir.Lambda(parameter, body) -> ir.Lambda(parameter, fill(answers, body))
    ir.Apply(function, argument) ->
      ir.Apply(fill(answers, function), fill(answers, argument))
    _ -> exp
  }
}
