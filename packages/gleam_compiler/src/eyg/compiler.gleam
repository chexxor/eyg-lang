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

  tree.map_annotation(exp, fn(types) {
    let #(checked, _, effect, _) = types
    // Failed inference is not evidence of purity. Preserve sequencing so
    // evaluation still works for programs with type errors.
    checked == Ok(Nil) && binding.resolve(effect, bindings) == t.Empty
  })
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
