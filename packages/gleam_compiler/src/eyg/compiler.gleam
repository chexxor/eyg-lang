import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding
import eyg/analysis/type_/isomorphic as t
import eyg/compiler/ir
import eyg/compiler/js
import eyg/ir/tree
import gleam/dict
import gleam/list
import multiformats/cid/v1

pub fn to_js(
  program: tree.Node(a),
  refs: dict.Dict(v1.Cid, binding.Poly),
  handler: String,
) -> String {
  to_js_with(program, refs, handler, [])
}

/// Compile with the host's declared foreign functions.
///
/// A foreign name is not a builtin the backend has a definition for, so the tree
/// is rewritten: `Builtin(name)` becomes `Variable(name)`, and `js.render_with`
/// emits the `let name = eygForeign(module, export, arity)` that makes it mean
/// something. The rewrite happens after `alpha`, which is what stops a program's
/// own `let int_add = 3` from shadowing the granted name.
pub fn to_js_with(
  program: tree.Node(a),
  refs: dict.Dict(v1.Cid, binding.Poly),
  handler: String,
  foreign: List(js.Foreign),
) -> String {
  program
  |> infer_purity(refs)
  |> ir.alpha
  |> ir.k()
  |> ir.unnest
  |> monadic()
  |> tree.clear_annotation()
  |> name_foreign(foreign)
  |> js.render_with(handler, foreign)
}

fn name_foreign(
  node: tree.Node(Nil),
  foreign: List(js.Foreign),
) -> tree.Node(Nil) {
  let #(exp, meta) = node
  case exp {
    tree.Builtin(identifier) ->
      case list.any(foreign, fn(function) { function.name == identifier }) {
        True -> #(tree.Variable(identifier), meta)
        False -> node
      }
    tree.Lambda(label, body) -> #(
      tree.Lambda(label, name_foreign(body, foreign)),
      meta,
    )
    tree.Apply(function, argument) -> #(
      tree.Apply(
        name_foreign(function, foreign),
        name_foreign(argument, foreign),
      ),
      meta,
    )
    tree.Let(label, definition, body) -> #(
      tree.Let(
        label,
        name_foreign(definition, foreign),
        name_foreign(body, foreign),
      ),
      meta,
    )
    _ -> node
  }
}

fn infer_purity(program, refs) {
  let j.Analysis(bindings:, tree: exp, ..) =
    j.check_with_references(j.unpure(), refs, program)
  mark_purity(exp, bindings)
}

// A node is sequenced as pure only when its own inference succeeded with an
// empty effect row and no node under it failed inference. Failed inference is
// not evidence of purity - below an error the effect rows are best effort -
// and blame in the checker parks the error status on the deepest construct
// that caused it, clear of the applications above it, so the applications
// above must close over the failure: a program with a type error still
// evaluates through `bind` instead of collapsing the effect chain into a
// plain let. An unresolved effect row below the node does not close the
// subtree: that node keeps its own impure verdict, exactly as before, and
// the transformations that wrap impure applications still see it.
fn stamp_purity(node, bindings) -> #(tree.Node(Bool), Bool) {
  let #(exp, #(checked, _, effect, _)) = node
  let own = checked == Ok(Nil) && binding.resolve(effect, bindings) == t.Empty
  let clean = checked == Ok(Nil)
  case exp {
    tree.Lambda(label, body) -> {
      let #(body_node, body_clean) = stamp_purity(body, bindings)
      #(
        #(tree.Lambda(label, body_node), own && body_clean),
        clean && body_clean,
      )
    }
    tree.Apply(func, argument) -> {
      let #(func_node, func_clean) = stamp_purity(func, bindings)
      let #(argument_node, argument_clean) = stamp_purity(argument, bindings)
      let stamp = own && func_clean && argument_clean
      #(
        #(tree.Apply(func_node, argument_node), stamp),
        clean && func_clean && argument_clean,
      )
    }
    tree.Let(label, value, then) -> {
      let #(value_node, value_clean) = stamp_purity(value, bindings)
      let #(then_node, then_clean) = stamp_purity(then, bindings)
      let stamp = own && value_clean && then_clean
      #(
        #(tree.Let(label, value_node, then_node), stamp),
        clean && value_clean && then_clean,
      )
    }
    tree.Variable(label) -> #(#(tree.Variable(label), own), clean)
    tree.Binary(value) -> #(#(tree.Binary(value), own), clean)
    tree.Integer(value) -> #(#(tree.Integer(value), own), clean)
    tree.String(value) -> #(#(tree.String(value), own), clean)
    tree.Tail -> #(#(tree.Tail, own), clean)
    tree.Cons -> #(#(tree.Cons, own), clean)
    tree.Vacant -> #(#(tree.Vacant, own), clean)
    tree.Empty -> #(#(tree.Empty, own), clean)
    tree.Extend(label) -> #(#(tree.Extend(label), own), clean)
    tree.Select(label) -> #(#(tree.Select(label), own), clean)
    tree.Overwrite(label) -> #(#(tree.Overwrite(label), own), clean)
    tree.Tag(label) -> #(#(tree.Tag(label), own), clean)
    tree.Case(label) -> #(#(tree.Case(label), own), clean)
    tree.NoCases -> #(#(tree.NoCases, own), clean)
    tree.Perform(label) -> #(#(tree.Perform(label), own), clean)
    tree.Handle(label) -> #(#(tree.Handle(label), own), clean)
    tree.Builtin(identifier) -> #(#(tree.Builtin(identifier), own), clean)
    tree.Reference(reference) -> #(#(tree.Reference(reference), own), clean)
  }
}

fn mark_purity(node, bindings) -> tree.Node(Bool) {
  stamp_purity(node, bindings).0
}

fn monadic(node: tree.Node(Bool)) -> tree.Node(Bool) {
  let #(exp, meta) = node
  case exp {
    tree.Let(x, #(value, pure), then) ->
      case pure {
        True -> #(tree.Let(x, monadic(#(value, True)), monadic(then)), meta)
        False -> #(
          tree.Apply(
            #(
              tree.Apply(
                #(tree.Builtin("bind"), True),
                monadic(#(value, False)),
              ),
              True,
            ),
            #(tree.Lambda(x, monadic(then)), True),
          ),
          True,
        )
      }
    tree.Apply(func, arg) -> #(tree.Apply(monadic(func), monadic(arg)), meta)
    tree.Lambda(x, body) -> #(tree.Lambda(x, monadic(body)), meta)
    _ -> #(exp, meta)
  }
}
