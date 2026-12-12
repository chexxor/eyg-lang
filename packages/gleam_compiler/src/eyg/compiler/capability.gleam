//// What this compiler cannot compile, said before it emits anything.
////
//// `eyg compile` produces a JavaScript program that runs on its own: there is
//// no EYG host under it. A `match` with no branch has no shape in the backend.
//// Until now it died in `js.gleam` with `panic as "unsupported compilation
//// expression"` - a Gleam backtrace about the compiler, naming nothing the
//// user typed. This module clears the parsed tree before anything is rendered
//// and hands the CLI a reason it can turn into a positioned diagnostic.
////
//// The rule mirrors the shapes `js.do_render` handles: what this module
//// clears, the renderer emits code for. The check is generic in the node's
//// annotation on purpose - the CLI runs it on the parsed tree, whose meta is
//// the position the reader needs.
////
//// Other constructs this renderer cannot emit (improper record extensions,
//// unresolved package references) still reach the renderer's catch-all; they
//// are separate reports with their own messages. This check clears the
//// empty-match crash first.

import eyg/ir/tree as ir
import gleam/list

/// Why a node cannot be compiled.
pub type Reason {
  /// A `match` with no branch at all: `match x {}`.
  EmptyMatch
}

/// Every construct in the tree this compiler cannot compile, each with the
/// annotation of the construct to blame - the enclosing `match` - in the order
/// they appear in the program. An empty list means the program can be
/// compiled: every construct in it has a shape in the backend.
pub fn unsupported(node: ir.Node(a)) -> List(#(a, Reason)) {
  scan(node, False, [])
}

/// The compiler's own words for a reason.
pub fn render_reason(reason: Reason) -> String {
  case reason {
    EmptyMatch -> "this match has no branch"
  }
}

/// What to do about it.
pub fn hint(reason: Reason) -> String {
  case reason {
    EmptyMatch -> "add a branch, e.g. `match x { Ok(a) -> { a } }`"
  }
}

/// The parser folds a match's clauses over its terminating tail, so an empty
/// match is `Apply(NoCases, scrutinee)` and a real clause chain ends with a
/// `NoCases` in the *argument* position, which is legal there. Blame the whole
/// match - the construct the reader has to fix, not its empty braces.
fn scan(
  node: ir.Node(a),
  in_otherwise: Bool,
  found: List(#(a, Reason)),
) -> List(#(a, Reason)) {
  let #(exp, meta) = node
  case exp {
    ir.Apply(#(ir.NoCases, _), scrutinee) ->
      scan(scrutinee, False, list.append(found, [#(meta, EmptyMatch)]))
    // A `NoCases` anywhere else has no branch list behind it either. Legal only
    // as the tail of a `Case` chain, which `in_otherwise` records.
    ir.NoCases ->
      case in_otherwise {
        True -> found
        False -> list.append(found, [#(meta, EmptyMatch)])
      }
    ir.Apply(func, argument) -> {
      // The second argument of `Apply(Apply(Case(label), branch), otherwise)`
      // is the otherwise chain, where a terminating `NoCases` is legitimate.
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
