//// L0.1 coverage probe (docs/plan/structured-editors/lattice.md): which
//// corpus IRs can `morph.editable.from_annotated` represent?
////
//// `from_annotated` panics on a bare `Cons`/`Extend`/`Overwrite` node at a
//// DISPATCH position (`packages/morph/src/morph/editable.gleam` lines
//// 105/113/120, each printing its name first). Not every such node in a
//// tree is dispatched: the chain patterns consume their heads (the
//// `Extend("x")` of `Apply(Apply(Extend("x"), 3), base)` is matched, never
//// dispatched), and two residues degrade instead of recursing
//// (`gather_extends`'s non-Empty residue becomes a `Variable`; the
//// commented-out panic shows it was once meant to panic).
////
//// So this module simulates `from_annotated`'s dispatch: it walks exactly
//// the positions the real function recurses into - the arm order and
//// patterns are copied from the real arms - and reports the first bare
//// trivium in a dispatch position. A program is `Representable` exactly
//// when the real `from_annotated` does not panic on it.
////
//// Two simplifications, both argued rather than assumed:
//// - `is_free` (which decides whether a destructuring let chain is consumed
////   or kept) cannot change the verdict: the only node whose dispatch
////   differs is the destructuring value, whose shape is fixed by the
////   pattern (`Apply(Select, Variable)`) and holds no trivium.
//// - The real function is the alarm: `coverage_test.gleam` runs the real
////   `from_annotated` on every `Representable` program, so a simulation
////   that under-classifies crashes the suite. Morph changes are caught the
////   same way; the arm citations below are the drift map.
////
//// The probe is pure: the simulation never performs the panic.

import eyg/ir/dag_json
import eyg/ir/tree as ir
import gleam/json
import gleam/result

/// The three constructors `from_annotated` panics on, bare.
pub type Trivium {
  Cons
  Extend
  Overwrite
}

pub type Coverage {
  /// No bare trivium in a dispatch position: `from_annotated` represents the
  /// program, and M0 may demonstrate on it.
  Representable
  /// A bare trivium in a dispatch position: `from_annotated` panics on it.
  /// The payload is the first one found, pre-order - a finding, not a repair
  /// list.
  Bare(Trivium)
}

/// Decode a dag_json document (the `eyg parse` output) and classify it.
/// `Error(Nil)` when the document does not decode: the snapshot is generated
/// from `eyg parse`, so a decode failure here is a toolchain change to
/// investigate, not corpus data to drop.
pub fn classify(document: String) -> Result(Coverage, Nil) {
  case decode(document) {
    Error(_) -> Error(Nil)
    Ok(tree) -> Ok(classify_node(tree))
  }
}

/// The dag_json decode path M0 storage uses: text -> `ir.Node(Nil)`.
pub fn decode(document: String) -> Result(ir.Node(Nil), Nil) {
  json.parse(document, dag_json.decoder(Nil))
  |> result.map_error(fn(_) { Nil })
}

/// Classify an already-decoded tree: the exact panic predicate of
/// `from_annotated` (the module comment above is the argument).
pub fn classify_node(node: ir.Node(Nil)) -> Coverage {
  dispatch(node)
}

/// Mirrors `from_annotated`'s case arms, in the same order. Every arm here
/// either finds a bare trivium in a dispatch position or says `Representable`
/// - it never constructs an Editable.
fn dispatch(node: ir.Node(Nil)) -> Coverage {
  let #(exp, _meta) = node
  case exp {
    // Lambda arm: gather_destructure (pattern-only, see the module comment)
    // then gather_parameters - the lambda chain ends in a dispatch.
    ir.Lambda(param, body) -> lambda_dispatch(param, body)

    // Let arm: gather_assignments dispatches every definition value and the
    // residual body.
    ir.Let(_label, definition, body) ->
      combine(dispatch(definition), dispatch(body))

    // Cons chain: element values dispatch; the tail after the chain
    // dispatches (gather_cons's `_ ->` recurses).
    ir.Apply(#(ir.Apply(#(ir.Cons, _), value), _), rest) ->
      combine(dispatch(value), cons_tail_dispatch(rest))

    // Tail is a leaf: List([], None), no panic.
    ir.Tail -> Representable

    // bare Cons: the panic.
    ir.Cons -> Bare(Cons)

    // Extend chain: element values dispatch; the residue does NOT dispatch -
    // gather_extends degrades to a Variable (the commented-out panic in
    // editable.gleam).
    ir.Apply(#(ir.Apply(#(ir.Extend(_), _), value), _), rest) ->
      combine(dispatch(value), extend_residue(rest))

    // Empty is a leaf: Record([], None), no panic.
    ir.Empty -> Representable

    // bare Extend: the panic.
    ir.Extend(_) -> Bare(Extend)

    // Overwrite chain: values dispatch; the residue DOES dispatch
    // (gather_overwrite's `_ ->` recurses - unlike gather_extends).
    ir.Apply(#(ir.Apply(#(ir.Overwrite(_), _), value), _), rest) ->
      combine(dispatch(value), overwrite_residue(rest))

    // bare Overwrite: the panic.
    ir.Overwrite(_) -> Bare(Overwrite)

    // Select applied: the `from` dispatches.
    ir.Apply(#(ir.Select(_), _), from) -> dispatch(from)

    // bare Select is a leaf: Function(...), no panic.
    ir.Select(_) -> Representable

    // Case with an otherwise: the value and the branches dispatch; the
    // otherwise residue dispatches (gather_otherwise's `_otherwise ->`).
    ir.Apply(
      #(ir.Apply(#(ir.Apply(#(ir.Case(_), _), branch), _), otherwise), _),
      value,
    ) -> combine(dispatch(value), case_dispatch(otherwise, dispatch(branch)))

    // Case without an otherwise: branches dispatch; same residue rule.
    ir.Apply(#(ir.Apply(#(ir.Case(_), _), branch), _), otherwise) ->
      case_dispatch(otherwise, dispatch(branch))

    // bare Case / NoCases are leaves: they degrade to a Variable, no panic.
    ir.Case(_) -> Representable
    ir.NoCases -> Representable

    // General Apply: func and argument both dispatch.
    ir.Apply(func, argument) -> combine(dispatch(func), dispatch(argument))

    // Leaves: Vacant, Variable, Integer, Binary, String, Tag, Perform,
    // Handle, Builtin, Reference - no children, no panic.
    _ -> Representable
  }
}

// gather_parameters: a Lambda chain recurses through gather_destructure; the
// residue dispatches.
fn lambda_dispatch(param: String, body: ir.Node(Nil)) -> Coverage {
  let residue = destructure_residue(param, body)
  let #(exp, _meta) = residue
  case exp {
    ir.Lambda(next_param, next_body) -> lambda_dispatch(next_param, next_body)
    _ -> dispatch(residue)
  }
}

// do_gather_destructure's pattern walk: consume consecutive lets whose value
// is exactly Apply(Select(l), Variable(param)). The is_free caveat is argued
// in the module comment - it cannot change the verdict.
fn destructure_residue(param: String, node: ir.Node(Nil)) -> ir.Node(Nil) {
  let #(exp, _meta) = node
  case exp {
    ir.Let(_x, value, then) -> {
      case value {
        #(ir.Apply(#(ir.Select(_), _), #(ir.Variable(v), _)), _) if v == param ->
          destructure_residue(param, then)
        _ -> node
      }
    }
    _ -> node
  }
}

// gather_cons's tail: another chain element dispatches, Tail is done,
// anything else dispatches.
fn cons_tail_dispatch(node: ir.Node(Nil)) -> Coverage {
  let #(exp, _meta) = node
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Cons, _), value), _), rest) ->
      combine(dispatch(value), cons_tail_dispatch(rest))
    ir.Tail -> Representable
    _ -> dispatch(node)
  }
}

// gather_extends's residue: chains recurse, Empty is done, anything else
// DEGRADES (no dispatch - the source of the over-classification a naive
// whole-tree walk would produce).
fn extend_residue(node: ir.Node(Nil)) -> Coverage {
  let #(exp, _meta) = node
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Extend(_), _), value), _), rest) ->
      combine(dispatch(value), extend_residue(rest))
    ir.Empty -> Representable
    _ -> Representable
  }
}

// gather_overwrite's residue: chains recurse, anything else dispatches.
fn overwrite_residue(node: ir.Node(Nil)) -> Coverage {
  let #(exp, _meta) = node
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Overwrite(_), _), value), _), rest) ->
      combine(dispatch(value), overwrite_residue(rest))
    _ -> dispatch(node)
  }
}

// gather_otherwise: chains recurse (branches dispatch), NoCases is done,
// anything else dispatches.
fn case_dispatch(node: ir.Node(Nil), branch: Coverage) -> Coverage {
  combine(branch, case_residue(node))
}

fn case_residue(node: ir.Node(Nil)) -> Coverage {
  let #(exp, _meta) = node
  case exp {
    ir.Apply(#(ir.Apply(#(ir.Case(_), _), branch), _), otherwise) ->
      combine(dispatch(branch), case_residue(otherwise))
    ir.NoCases -> Representable
    _ -> dispatch(node)
  }
}

// The first Bare wins; the order does not change the verdict, only which
// trivium is reported.
fn combine(a: Coverage, b: Coverage) -> Coverage {
  case a {
    Bare(_) -> a
    Representable -> b
  }
}
