//// What this compiler cannot compile, said before it emits anything.
////
//// `eyg compile` produces a JavaScript program that runs on its own: there is
//// no EYG host under it. Two things follow, and a reader has to be told both
//// rather than handed a crash or a value they never asked for.
////
//// * A `match` with no branch has no shape in the backend. Until now it died in
////   `js.gleam` with `panic as "unsupported compilation expression"` - a Gleam
////   backtrace about the compiler, naming nothing the user typed (corpus `E1`).
//// * An effect label is only real if the emitted runtime performs it. The table
////   `js.gleam` emits has `Alert` and `Log`; a label outside it reached the host
////   as a raw JavaScript `TypeError` that printed the table (`E2`), and `Ask`,
////   which was in that table as `(_) => 10`, silently returned a stub value for
////   an effect the user believed was real (`E3`).
////
//// The rules here mirror the shapes `js.do_render` handles: what this module
//// clears, the renderer emits code for, and `capability_test` pins both halves
//// - every rule has a program it reports, and a program each rule leaves alone
//// renders without an `eygBreak`. The renderer also has a non-panicking break of
//// its own, so IR that skips this check still fails as EYG vocabulary rather
//// than as a Gleam panic.
////
//// `unsupported` is generic in the node's annotation on purpose: the CLI runs it
//// on the parsed tree, whose meta is the position the reader needs, and gets
//// those positions back to build a positioned diagnostic. The renderer cannot do
//// that - `compiler.to_js` erases the meta - so this check runs on the untouched
//// input tree instead.

import eyg/compiler/js
import eyg/ir/tree as ir
import gleam/list
import gleam/string

/// Why a node cannot be compiled. The compiler's own vocabulary, turned into the
/// shared diagnostic container by the CLI (`eyg/cli/diagnostics.from_capability`).
pub type Reason {
  /// A `match` with no branch at all: `match x {}`.
  EmptyMatch
  /// Fields added onto something that is not a record.
  ImproperRecord
  /// The program performs or handles an effect this runtime does not perform.
  UnsupportedEffect(label: String)
}

/// The effect labels the emitted runtime performs, in the order it prints them.
/// `js` builds its table from the same list, so this cannot drift from what is
/// emitted; it is what a hint can promise.
pub fn supported_effects() -> List(String) {
  js.supported_effects()
}

/// Every construct in the tree this compiler cannot compile, each with the
/// annotation of the construct to blame - the enclosing `match`, the field
/// extension, the effect use - in the order they appear in the program.
///
/// An empty list means the program can be compiled: every construct in it has a
/// shape in the backend and every effect it uses is one the emitted runtime
/// performs.
pub fn unsupported(node: ir.Node(a)) -> List(#(a, Reason)) {
  scan(node, False, [])
}

/// The compiler's own words for a reason.
pub fn render_reason(reason: Reason) -> String {
  case reason {
    EmptyMatch -> "this match has no branch"
    ImproperRecord -> "fields can only be added to a record"
    UnsupportedEffect(label) ->
      label <> " is not an effect this runtime compiles"
  }
}

/// What to do about it. Only an effect failure has an action that is not obvious
/// from the message: the program still runs, just not as compiled JavaScript.
pub fn hint(reason: Reason) -> String {
  case reason {
    EmptyMatch -> "add a branch, e.g. `match x { Ok(a) -> { a } }`"
    ImproperRecord -> "add fields to a record, e.g. `{ key: value }`"
    UnsupportedEffect(_) ->
      "compiled code has no host: the effects it can perform are "
      <> string.join(supported_effects(), ", ")
      <> " - run this program with `eyg run` to use the effects your runtime has"
  }
}

/// True when the node is a construct this compiler can compile.
pub fn can_compile(node: ir.Node(a)) -> Bool {
  list.is_empty(unsupported(node))
}

fn scan(
  node: ir.Node(a),
  in_otherwise: Bool,
  found: List(#(a, Reason)),
) -> List(#(a, Reason)) {
  let #(exp, meta) = node
  case exp {
    // The parser folds a match's clauses over its terminating tail, so an empty
    // match is `Apply(NoCases, scrutinee)` and a real chain ends with `NoCases`
    // in the *argument* position. Blame the whole match - the way the runtime
    // blames the call that matched nothing (`C1`, `C4`) - so the caret covers the
    // construct the reader has to fix, not its empty braces.
    ir.Apply(#(ir.NoCases, _), scrutinee) ->
      scan(scrutinee, False, list.append(found, [#(meta, EmptyMatch)]))
    // A `NoCases` anywhere else has no branch list behind it either. Legal only
    // as the tail of a `Case` chain, which `in_otherwise` records.
    ir.NoCases ->
      case in_otherwise {
        True -> found
        False -> list.append(found, [#(meta, EmptyMatch)])
      }
    // `{ ... }.field(value)`: the whole extension chain peels to one tail, and
    // `js.do_render` can only render it when that tail is the empty record. The
    // chain's own nodes are accounted for here, so they are not walked again -
    // peeling from each link would report one program as many failures.
    ir.Apply(#(ir.Apply(#(ir.Extend(_), _), _), _), _) -> {
      let #(fields, tail) = gather_extends(node, [])
      let found = case tail.0 {
        ir.Empty -> found
        _ -> list.append(found, [#(meta, ImproperRecord)])
      }
      let after_fields =
        list.fold(fields, found, fn(acc, field) { scan(field.1, False, acc) })
      scan(tail, False, after_fields)
    }
    ir.Perform(label) | ir.Handle(label) ->
      case list.contains(supported_effects(), label) {
        True -> found
        False -> list.append(found, [#(meta, UnsupportedEffect(label))])
      }
    ir.Apply(func, argument) -> {
      // The second argument of `Apply(Apply(Case(label), branch), otherwise)` is
      // the otherwise chain, where a terminating `NoCases` is legitimate.
      let otherwise = case func.0 {
        ir.Apply(#(ir.Case(_), _), _) -> True
        _ -> False
      }
      let after_func = scan(func, False, found)
      scan(argument, otherwise, after_func)
    }
    ir.Lambda(_, body) -> scan(body, False, found)
    ir.Let(_, definition, body) -> {
      let after_definition = scan(definition, False, found)
      scan(body, False, after_definition)
    }
    _ -> found
  }
}

/// The same peel `js.gleam`'s `gather_extends` does: `{a: 1}.b <- 2` and
/// `{a: 1}.b(2)` are one chain of `Apply(Apply(Extend(label), value), tail)`
/// applications, and the shape is only well formed when the last `tail` is the
/// empty record.
fn gather_extends(
  node: ir.Node(a),
  acc: List(#(String, ir.Node(a))),
) -> #(List(#(String, ir.Node(a))), ir.Node(a)) {
  let #(exp, _) = node
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Extend(label), _), value), _), tail) ->
      gather_extends(tail, list.append(acc, [#(label, value)]))
    _ -> #(acc, node)
  }
}
