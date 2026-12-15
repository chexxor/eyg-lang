//// The sugar editors (lattice.md L1.1): gathered presentations of the
//// document, over the SAME Cell/Lens vocabulary as cell.gleam.
////
//// The design decision (lattice.md, "L1.1 design decision") binds this
//// module:
////
//// - The document stays the IR (L0.3). `editable.from_annotated` computes
////   the Editable projection of a node; the sugar editors present the
////   gathered forms the IR does not - a curried apply as `f(a, b)`, a let
////   chain as a flat block, a record as rows - while the IR stays the tree.
//// - One editor per sugared Editable variant the plan names: Function,
////   Block, Call, Record, List, Case (six). With the 3 M0 core editors and
////   the one shared grammar-cell editor that is 10 - inside the ~15 bound.
//// - Every editable leaf carries an ordinary `cell.Lens`: the sugar editor
////   maps the Editable leaf to the IR node underneath it and hands the
////   child-index path to the same lens type M0 uses. An edit therefore
////   commits through `document.update` unchanged - the view and the message
////   surface do not fork, and there is still ONE surgery primitive
////   (`document.replace_at`).
//// - `commit` is the construct-level channel: an edited Editable subtree
////   goes back to IR with `editable.to_annotated` and replaces the
////   construct's IR subtree with `document.replace_at`. Structural sugar
////   edits (adding or removing a field, say) use it; leaf edits do not need
////   it. Recorded limit (finding F1): `to_annotated` renames a destructured
////   base to `$`, so `commit` must NOT be used on a destructuring construct
////   at M1 depth - it rewrites the document's binder. Leaf edits on the same
////   construct are safe (they touch one IR leaf, never the whole subtree).
////
//// Recorded boundaries (M1 depth, not oversights):
//// - Binder, field and tag NAMES are Constants (the M0 boundary; renaming a
////   binder is a field edit the child-index lens cannot reach).
//// - A Block assignment with a Destructure pattern maps its value to the
////   base let's definition and consumes the fused chain - the walk mirrors
////   morph's `gather_destructure` on the IR (a field let is a let whose
////   value selects the base variable), so no destructuring introspection is
////   needed and the `non_empty_list` dependency stays out of this package.
////   The destructured binder names are not editable (F1 area; also F5).
//// - A Function with a Destructure parameter pattern, a Record with a
////   spread base and a List with a spread tail fall back to the M0 editors.
//// - Everything `from_annotated` does not sugar (Select, leaves, anything
////   else) falls back to `cell.editor` - the sugar layer is a superset view,
////   never a competing surface.

import eyg/ir/tree as ir
import gleam/list
import gleam/option.{type Option, None, Some}
import lattice/cell.{type Cell}
import lattice/document
import morph/editable as e

/// Render the sugar cell tree for the node at `path`. Total: a node without a
/// sugared form falls back to the M0 editors, so the app can call this for
/// every node and never forks the message surface.
pub fn editor(node: ir.Node(Nil), path: List(Int)) -> Cell {
  editor_with(
    fn(child_path: List(Int), child_node: ir.Node(Nil)) -> Cell {
      editor(child_node, child_path)
    },
    node,
    path,
  )
}

/// The threaded renderer (lattice.md, L2.2 design refinement): `render` is
/// the child renderer the caller wants every recursive cell to go through -
/// the notation registry supplies its own `render` here, so a nested record
/// inside a let block still meets the table notation. `editor` is exactly
/// `editor_with` with the self-recursive renderer (pinned by the test
/// suite: the two agree on the whole corpus).
pub fn editor_with(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  node: ir.Node(Nil),
  path: List(Int),
) -> Cell {
  case editable_of(node) {
    e.Block(assigns, then, _) ->
      with_fallback(path, node, block_editor(render, path, node, assigns, then))
    e.Function(patterns, body) ->
      with_fallback(
        path,
        node,
        function_editor(render, path, node, patterns, body),
      )
    e.Call(func, args) ->
      with_fallback(path, node, call_editor(render, path, node, func, args))
    e.Record(fields, rest) ->
      with_fallback(path, node, record_editor(render, path, node, fields, rest))
    e.List(items, tail) ->
      with_fallback(path, node, list_editor(render, path, node, items, tail))
    e.Case(top, matches, otherwise) ->
      with_fallback(
        path,
        node,
        case_editor(render, path, node, top, matches, otherwise),
      )
    // Leaves, Select and anything else the sugar layer does not cover: the M0
    // dispatch (which is itself total).
    _ -> cell.editor_at(path, node)
  }
}

/// The construct-level commit channel (design decision, point 3): rebuild the
/// IR for `edited` with `to_annotated` and replace the construct's IR subtree
/// at `root`. MUST NOT be used on a destructuring construct (finding F1: the
/// base renames to `$`). Structural sugar edits use it; the test suite proves
/// the gathered form is a true projection with it.
pub fn commit(
  doc: ir.Node(Nil),
  root: List(Int),
  edited: e.Expression,
) -> Result(ir.Node(Nil), document.EditError) {
  // to_annotated carries the rev path as its meta; the document's meta is
  // Nil (ir.clear_annotation is the trunk's own meta-erasure).
  let rebuilt = e.to_annotated(edited, [])
  document.replace_at(doc, root, ir.clear_annotation(rebuilt))
}

// ---------------------------------------------------------------------------
// Chain helpers (L2.2): the peeled shapes the notations render, with IR
// paths. They are the sugar editors' own peels, exposed so a notation renders
// the SAME chain the sugar layer would - one peel, two consumers.
// ---------------------------------------------------------------------------

/// A record chain in display order (lattice.md, canonical-inverse rule):
/// fields in `Record.fields` order (source order - `gather_extends` peels
/// outside-in and reverses), each with its value node and IR path. The first
/// field is the OUTERMOST layer of the IR chain (`to_annotated`'s fold_right
/// shape). Error for anything but a plain record chain - a spread base is a
/// recorded fallback boundary.
pub fn record_chain(
  path: List(Int),
  node: ir.Node(Nil),
) -> Result(List(#(String, ir.Node(Nil), List(Int))), Nil) {
  case editable_of(node) {
    e.Record(fields, None) -> {
      case peel_record(path, node, fields, []) {
        Ok(#(value_nodes, _tail_node)) -> {
          Ok(
            list.map2(fields, value_nodes, fn(field, value) {
              let #(label, _value) = field
              let #(value_path, value_node) = value
              #(label, value_node, value_path)
            }),
          )
        }
        Error(Nil) -> Error(Nil)
      }
    }
    _ -> Error(Nil)
  }
}

/// A list chain: items with their IR paths. Error for a spread tail (a
/// recorded fallback boundary) or anything but a plain list chain.
pub fn list_chain(
  path: List(Int),
  node: ir.Node(Nil),
) -> Result(List(#(ir.Node(Nil), List(Int))), Nil) {
  case editable_of(node) {
    e.List(items, None) -> {
      case peel_cons(path, node, items, []) {
        Ok(#(item_nodes, tail_node, _tail_path)) -> {
          case tail_node {
            #(ir.Tail, _) -> {
              Ok(
                list.map(item_nodes, fn(item) {
                  let #(item_path, item_node) = item
                  #(item_node, item_path)
                }),
              )
            }
            _ -> Error(Nil)
          }
        }
        Error(Nil) -> Error(Nil)
      }
    }
    _ -> Error(Nil)
  }
}

/// A case chain: the scrutinee node and path, the branches in display order
/// (label, node, path), and the optional otherwise (node, path). Error for
/// anything but a plain case chain.
pub fn case_chain(
  path: List(Int),
  node: ir.Node(Nil),
) -> Result(
  #(
    ir.Node(Nil),
    List(Int),
    List(#(String, ir.Node(Nil), List(Int))),
    Option(#(ir.Node(Nil), List(Int))),
  ),
  Nil,
) {
  let #(exp, _meta) = node
  case exp {
    // The outermost Apply wraps the match chain with the scrutinee (the
    // shape case_editor matches).
    ir.Apply(chain, top_node) -> {
      case editable_of(node) {
        e.Case(_top, matches, otherwise) -> {
          case peel_case(descend(path, 0), chain, matches, []) {
            Ok(#(branch_nodes, other_node, other_path)) -> {
              case otherwise, other_node {
                None, #(ir.NoCases, _) -> {
                  Ok(#(
                    top_node,
                    descend(path, 1),
                    branches(matches, branch_nodes),
                    None,
                  ))
                }
                Some(_), #(ir.NoCases, _) -> Error(Nil)
                None, _ -> Error(Nil)
                Some(_), _ -> {
                  Ok(#(
                    top_node,
                    descend(path, 1),
                    branches(matches, branch_nodes),
                    Some(#(other_node, other_path)),
                  ))
                }
              }
            }
            Error(Nil) -> Error(Nil)
          }
        }
        _ -> Error(Nil)
      }
    }
    _ -> Error(Nil)
  }
}

fn branches(
  matches: List(#(String, e.Expression)),
  branch_nodes: List(#(List(Int), ir.Node(Nil))),
) -> List(#(String, ir.Node(Nil), List(Int))) {
  list.map2(matches, branch_nodes, fn(match, branch) {
    let #(label, _value) = match
    let #(branch_path, branch_node) = branch
    #(label, branch_node, branch_path)
  })
}

fn with_fallback(
  path: List(Int),
  node: ir.Node(Nil),
  sugared: Result(Cell, Nil),
) -> Cell {
  case sugared {
    Ok(built) -> built
    Error(Nil) -> cell.editor_at(path, node)
  }
}

fn editable_of(node: ir.Node(Nil)) -> e.Expression {
  e.from_annotated(node)
}

fn descend(path: List(Int), index: Int) -> List(Int) {
  list.append(path, [index])
}

// The path after `times` [1] steps (one per consumed let / chain layer).
fn steps(path: List(Int), times: Int) -> List(Int) {
  case times {
    0 -> path
    _ -> steps(list.append(path, [1]), times - 1)
  }
}

// The path after `times` [0] steps (the child-0 spine: lambda bodies, apply
// function sides).
fn zeros(path: List(Int), times: Int) -> List(Int) {
  case times {
    0 -> path
    _ -> zeros(list.append(path, [0]), times - 1)
  }
}

fn const_cell(text: String) -> Cell {
  cell.Constant(text)
}

fn join_cells(cells: List(Cell), sep: String) -> List(Cell) {
  case cells {
    [] -> []
    [_] -> cells
    [first, ..rest] ->
      list.append([first, const_cell(sep)], join_cells(rest, sep))
  }
}

// ---------------------------------------------------------------------------
// Block: a flat block of assignments (the gathered let chain).
// ---------------------------------------------------------------------------

fn block_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  assigns: List(#(e.Pattern, e.Expression)),
  _then: e.Expression,
) -> Result(Cell, Nil) {
  case walk_block(render, path, node, assigns, []) {
    Ok(#(rows, tail_node, tail_path)) ->
      Ok(cell.Collection(list.append(rows, [render(tail_path, tail_node)])))
    Error(Nil) -> Error(Nil)
  }
}

fn walk_block(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  assigns: List(#(e.Pattern, e.Expression)),
  acc: List(Cell),
) -> Result(#(List(Cell), ir.Node(Nil), List(Int)), Nil) {
  case assigns {
    [] -> Ok(#(list.reverse(acc), node, path))
    [assign, ..rest] ->
      case consume_assign(render, path, node, assign) {
        Ok(#(next_node, consumed, row)) ->
          walk_block(render, steps(path, consumed), next_node, rest, [
            row,
            ..acc
          ])
        Error(Nil) -> Error(Nil)
      }
  }
}

// Consume the IR let(s) behind one Editable assignment. Returns the next IR
// node, how many lets were consumed (one [1] step each from the assignment's
// path), and the row cell.
fn consume_assign(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  assign: #(e.Pattern, e.Expression),
) -> Result(#(ir.Node(Nil), Int, Cell), Nil) {
  let #(pattern, _value) = assign
  let #(exp, _meta) = node
  case exp {
    ir.Let(label, definition, body) ->
      case pattern {
        // A Bind assignment consumes exactly the current let; the label must
        // match (gather_assignments binds the let's own name).
        e.Bind(name) ->
          case name == label {
            False -> Error(Nil)
            True ->
              Ok(#(
                body,
                1,
                assign_row(
                  render,
                  [const_cell("let "), const_cell(name), const_cell(" = ")],
                  path,
                  definition,
                ),
              ))
          }
        // A Destructure assignment maps its value to the base let's
        // definition and consumes the base let plus the fused field lets.
        e.Destructure(_) ->
          consume_destructure(render, path, label, definition, body)
      }
    _ -> Error(Nil)
  }
}

fn assign_row(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  prefix: List(Cell),
  path: List(Int),
  value: ir.Node(Nil),
) -> Cell {
  cell.Collection(
    list.append(prefix, [render(descend(path, 0), value), const_cell("\n")]),
  )
}

// The fused chain: field lets whose value selects the base variable
// (the shape morph's do_gather_destructure matches). Collect the field names
// for the pattern text; the final continuation is the node the walk stops at.
fn consume_destructure(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  base_label: String,
  base_definition: ir.Node(Nil),
  body: ir.Node(Nil),
) -> Result(#(ir.Node(Nil), Int, Cell), Nil) {
  case walk_field_lets(descend(path, 1), base_label, body, []) {
    Ok(#(fields, final_node)) ->
      case fields {
        // A Destructure pattern is non-empty by construction; zero field
        // lets means the IR and the projection disagree.
        [] -> Error(Nil)
        [_first, ..] -> {
          let pattern_text = "let {" <> join_strings(fields, ", ") <> "} = "
          Ok(#(
            final_node,
            list.length(fields) + 1,
            assign_row(
              render,
              [const_cell(pattern_text)],
              path,
              base_definition,
            ),
          ))
        }
      }
    Error(Nil) -> Error(Nil)
  }
}

fn walk_field_lets(
  path: List(Int),
  base_label: String,
  node: ir.Node(Nil),
  acc: List(String),
) -> Result(#(List(String), ir.Node(Nil)), Nil) {
  let #(exp, _meta) = node
  case exp {
    ir.Let(_label, let_value, body) ->
      case let_value {
        // Select(field)(Variable(base_label)) - a field access on the base.
        #(ir.Apply(#(ir.Select(field), _), #(ir.Variable(v), _)), _) ->
          case v == base_label {
            False -> Error(Nil)
            True ->
              walk_field_lets(descend(path, 1), base_label, body, [field, ..acc])
          }
        _ -> Error(Nil)
      }
    _ -> Ok(#(list.reverse(acc), node))
  }
}

fn join_strings(items: List(String), sep: String) -> String {
  case items {
    [] -> ""
    [last] -> last
    [first, ..rest] -> first <> sep <> join_strings(rest, sep)
  }
}

// ---------------------------------------------------------------------------
// Function: fn(params) -> body (the gathered curried lambda chain).
// ---------------------------------------------------------------------------

fn function_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  patterns: List(e.Pattern),
  _body: e.Expression,
) -> Result(Cell, Nil) {
  case list.all(patterns, is_bind) {
    False -> Error(Nil)
    True ->
      case peel_lambdas(path, node, patterns) {
        Ok(final_node) -> {
          let k = list.length(patterns)
          let param_cells =
            list.map(patterns, fn(pattern) {
              case pattern {
                e.Bind(name) -> const_cell(name)
                e.Destructure(_) -> const_cell("?")
              }
            })
          Ok(
            cell.Collection(list.append(
              [const_cell("fn(")],
              list.append(
                join_cells(param_cells, ", "),
                list.append([const_cell(") -> ")], [
                  render(zeros(path, k), final_node),
                ]),
              ),
            )),
          )
        }
        Error(Nil) -> Error(Nil)
      }
  }
}

fn is_bind(pattern: e.Pattern) -> Bool {
  case pattern {
    e.Bind(_) -> True
    e.Destructure(_) -> False
  }
}

fn peel_lambdas(
  path: List(Int),
  node: ir.Node(Nil),
  patterns: List(e.Pattern),
) -> Result(ir.Node(Nil), Nil) {
  case patterns {
    [] -> Ok(node)
    [e.Bind(name), ..rest] -> {
      let #(exp, _meta) = node
      case exp {
        ir.Lambda(label, body) ->
          case name == label {
            False -> Error(Nil)
            True -> peel_lambdas(descend(path, 0), body, rest)
          }
        _ -> Error(Nil)
      }
    }
    [e.Destructure(_), ..] -> Error(Nil)
  }
}

// ---------------------------------------------------------------------------
// Call: f(a, b, ...) (the gathered curried apply chain).
// ---------------------------------------------------------------------------

fn call_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  _func: e.Expression,
  args: List(e.Expression),
) -> Result(Cell, Nil) {
  let n = list.length(args)
  case peel_call(path, node, n, []) {
    Ok(#(func_node, arg_nodes)) -> {
      let arg_cells = build_arg_cells(render, path, arg_nodes, n, 0, [])
      Ok(
        cell.Collection(list.append(
          [render(zeros(path, n), func_node), const_cell("(")],
          list.append(join_cells(arg_cells, ", "), [const_cell(")")]),
        )),
      )
    }
    Error(Nil) -> Error(Nil)
  }
}

// The argument cells in source order: args[i] sits at [0^(n-1-i), 1].
fn build_arg_cells(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  nodes: List(ir.Node(Nil)),
  n: Int,
  i: Int,
  acc: List(Cell),
) -> List(Cell) {
  case nodes {
    [] -> list.reverse(acc)
    [node, ..rest] -> {
      let cell = render(list.append(zeros(path, n - 1 - i), [1]), node)
      build_arg_cells(render, path, rest, n, i + 1, [cell, ..acc])
    }
  }
}

// Peel n Apply layers down the child-0 spine, collecting the argument nodes
// in source order: peeling runs outside-in, and each argument is prepended,
// so the accumulator is already innermost-first (the Editable order).
fn peel_call(
  path: List(Int),
  node: ir.Node(Nil),
  n: Int,
  acc: List(ir.Node(Nil)),
) -> Result(#(ir.Node(Nil), List(ir.Node(Nil))), Nil) {
  case n {
    0 -> Ok(#(node, acc))
    _ -> {
      let #(exp, _meta) = node
      case exp {
        ir.Apply(func, argument) ->
          peel_call(descend(path, 0), func, n - 1, [argument, ..acc])
        _ -> Error(Nil)
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Record: {label: value, ...} (the gathered Extend chain).
// ---------------------------------------------------------------------------

fn record_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  fields: List(#(String, e.Expression)),
  rest: Option(e.Expression),
) -> Result(Cell, Nil) {
  // A spread base is a recorded boundary: M0 fallback.
  case rest {
    Some(_) -> Error(Nil)
    None ->
      case peel_record(path, node, fields, []) {
        Ok(#(value_nodes, _tail_node)) -> {
          let row_cells =
            list.map2(fields, value_nodes, fn(field, value) {
              let #(label, _value) = field
              let #(value_path, value_node) = value
              cell.Collection([
                const_cell(label <> ": "),
                render(value_path, value_node),
              ])
            })
          Ok(
            cell.Collection(list.append(
              [const_cell("{")],
              list.append(join_cells(row_cells, ", "), [const_cell("}")]),
            )),
          )
        }
        Error(Nil) -> Error(Nil)
      }
  }
}

// Peel the Extend chain: each layer is Apply(Apply(Extend(label), value),
// acc). The value of field i sits at C_i_path + [0, 1]; the chain descends
// with [1]. The final node is the record's empty base (rest = None).
fn peel_record(
  path: List(Int),
  node: ir.Node(Nil),
  fields: List(#(String, e.Expression)),
  acc: List(#(List(Int), ir.Node(Nil))),
) -> Result(#(List(#(List(Int), ir.Node(Nil))), ir.Node(Nil)), Nil) {
  case fields {
    [] -> Ok(#(list.reverse(acc), node))
    [first, ..rest] -> {
      let #(label, _value) = first
      let #(exp, _meta) = node
      case exp {
        ir.Apply(func, argument) ->
          case func {
            #(ir.Apply(#(ir.Extend(field), _), value), _) ->
              case field == label {
                False -> Error(Nil)
                True ->
                  peel_record(steps(path, 1), argument, rest, [
                    #(list.append(descend(path, 0), [1]), value),
                    ..acc
                  ])
              }
            _ -> Error(Nil)
          }
        _ -> Error(Nil)
      }
    }
  }
}

// ---------------------------------------------------------------------------
// List: [a, b, ...] (the gathered Cons chain).
// ---------------------------------------------------------------------------

fn list_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  items: List(e.Expression),
  tail: Option(e.Expression),
) -> Result(Cell, Nil) {
  // A spread tail is a recorded boundary: M0 fallback.
  case tail {
    Some(_) -> Error(Nil)
    None ->
      case peel_cons(path, node, items, []) {
        Ok(#(item_nodes, tail_node, _tail_path)) -> {
          let item_cells =
            list.map(item_nodes, fn(item) {
              let #(item_path, item_node) = item
              render(item_path, item_node)
            })
          // rest = None means the chain ends at the bare Tail node.
          case tail_node {
            #(ir.Tail, _) ->
              Ok(
                cell.Collection(list.append(
                  [const_cell("[")],
                  list.append(join_cells(item_cells, ", "), [const_cell("]")]),
                )),
              )
            _ -> Error(Nil)
          }
        }
        Error(Nil) -> Error(Nil)
      }
  }
}

// Peel the Cons chain: each layer is Apply(Apply(Cons, element), acc). The
// element of item i sits at C_i_path + [0, 1]; the chain descends with [1].
fn peel_cons(
  path: List(Int),
  node: ir.Node(Nil),
  items: List(e.Expression),
  acc: List(#(List(Int), ir.Node(Nil))),
) -> Result(#(List(#(List(Int), ir.Node(Nil))), ir.Node(Nil), List(Int)), Nil) {
  case items {
    [] -> Ok(#(list.reverse(acc), node, path))
    [_, ..rest] -> {
      let #(exp, _meta) = node
      case exp {
        ir.Apply(func, argument) ->
          case func {
            #(ir.Apply(#(ir.Cons, _), element), _) ->
              peel_cons(steps(path, 1), argument, rest, [
                #(list.append(descend(path, 0), [1]), element),
                ..acc
              ])
            _ -> Error(Nil)
          }
        _ -> Error(Nil)
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Case: match top { label -> branch; ... } (the gathered Case chain).
// ---------------------------------------------------------------------------

fn case_editor(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
  _top: e.Expression,
  matches: List(#(String, e.Expression)),
  otherwise: Option(e.Expression),
) -> Result(Cell, Nil) {
  let #(exp, _meta) = node
  case exp {
    // The outermost Apply wraps the match chain with the scrutinee.
    ir.Apply(chain, top_node) ->
      case peel_case(descend(path, 0), chain, matches, []) {
        Ok(#(branch_nodes, other_node, other_path)) ->
          // otherwise = None means the chain ends at the bare NoCases node.
          case otherwise, other_node {
            None, #(ir.NoCases, _) ->
              build_case(render, path, top_node, matches, branch_nodes, [])
            Some(_), #(ir.NoCases, _) -> Error(Nil)
            None, _ -> Error(Nil)
            Some(_), _ ->
              build_case(render, path, top_node, matches, branch_nodes, [
                const_cell("; otherwise "),
                render(other_path, other_node),
              ])
          }
        Error(Nil) -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn build_case(
  render: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  top_node: ir.Node(Nil),
  matches: List(#(String, e.Expression)),
  branch_nodes: List(#(List(Int), ir.Node(Nil))),
  otherwise_cells: List(Cell),
) -> Result(Cell, Nil) {
  let row_cells =
    list.map2(matches, branch_nodes, fn(match, branch) {
      let #(label, _value) = match
      let #(branch_path, branch_node) = branch
      cell.Collection([
        const_cell(label <> " -> "),
        render(branch_path, branch_node),
      ])
    })
  Ok(
    cell.Collection(list.append(
      [
        const_cell("match "),
        render(descend(path, 1), top_node),
        const_cell(" { "),
      ],
      list.append(
        join_cells(row_cells, "; "),
        list.append(otherwise_cells, [const_cell(" }")]),
      ),
    )),
  )
}

// Peel the match chain: each layer is Apply(Apply(Case(label), branch), acc).
// The branch of match i sits at C_i_path + [0, 1]; the chain descends with
// [1]. The final node is the otherwise value (or the bare NoCases node).
fn peel_case(
  path: List(Int),
  node: ir.Node(Nil),
  matches: List(#(String, e.Expression)),
  acc: List(#(List(Int), ir.Node(Nil))),
) -> Result(#(List(#(List(Int), ir.Node(Nil))), ir.Node(Nil), List(Int)), Nil) {
  case matches {
    [] -> Ok(#(list.reverse(acc), node, path))
    [first, ..rest] -> {
      let #(label, _value) = first
      let #(exp, _meta) = node
      case exp {
        ir.Apply(func, argument) ->
          case func {
            #(ir.Apply(#(ir.Case(match_label), _), branch), _) ->
              case match_label == label {
                False -> Error(Nil)
                True ->
                  peel_case(steps(path, 1), argument, rest, [
                    #(list.append(descend(path, 0), [1]), branch),
                    ..acc
                  ])
              }
            _ -> Error(Nil)
          }
        _ -> Error(Nil)
      }
    }
  }
}
