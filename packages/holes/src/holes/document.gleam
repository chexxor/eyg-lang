//// The document model of the typed-holes prototype (P0.3).
////
//// The document is an IR term - `ir.Node(ir.Expression(Nil))` - that may
//// contain `ir.Vacant` holes anywhere a sub-expression may sit. Every
//// operation below is pure and every result is again a legal IR term:
//// the editor's bet is that no edit can take the document outside the
//// language, so the checker (see `holes/classify`) can classify every
//// intermediate state without a new pass.
////
//// Positions are `Path = List(Int)`: the sequence of child indices from the
//// root. Children are the IR's own structural children (`ir.children`):
//// a Lambda's body, an Apply's function then argument, a Let's definition
//// then body. Leaves have none, so every position names a node or is a
//// failed walk - `NoNode` says which.
////
//// The three operations move terms through holes:
////
//// - `fill`     a term enters a hole: the hole becomes the term.
//// - `abstract` a term leaves a position into a hole: the position becomes
////   `Vacant` and the term is handed back as a snippet the editor holds.
//// - `split`    a structural term is hollowed out: the same constructor
////   stays, every direct child becomes a hole, and the original term is
////   handed back as a snippet. Filling each hole with the matching piece
////   of the snippet restores the term - the scaffold is the term's shape
////   with its contents unknown.
////
//// `fill_by_name` is the declared-hole form: the IR already carries
//// `ir.link.fill`, which replaces each `Let(name, Vacant, body)` that has an
//// answer. That is the mechanism the checker's extern-declaration table
//// names (a `Vacant` bound to a declared name is a declared hole), so the
//// prototype reuses it rather than re-deriving it.

import eyg/ir/link
import eyg/ir/tree as ir
import gleam/list
import gleam/result

/// A position in the document: child indices from the root. `[]` is the root
/// itself.
pub type Path =
  List(Int)

/// Why an edit was refused. Nothing is refused halfway: a refused edit leaves
/// the document untouched.
pub type EditError {
  /// The path does not name a node of this document.
  NoNode
  /// `fill`: the node at the path is not a hole.
  NotAHole
  /// `abstract`: the node at the path is already a hole.
  AlreadyAHole
  /// `split`: the node at the path is a leaf - it has no children to split.
  NotStructural
}

/// The direct sub-expressions of a node, in source order. The IR's own
/// enumeration: Lambda's body, Apply's function then argument, Let's
/// definition then body; leaves have none.
pub fn children(node: ir.Node(Nil)) -> List(ir.Node(Nil)) {
  ir.children(node)
}

/// The node at `path`, or `NoNode` if the path does not name one.
pub fn node_at(
  doc: ir.Node(Nil),
  path: Path,
) -> Result(ir.Node(Nil), EditError) {
  walk(doc, path)
}

fn walk(node: ir.Node(Nil), path: Path) -> Result(ir.Node(Nil), EditError) {
  case path {
    [] -> Ok(node)
    [step, ..rest] ->
      case kid_at(children(node), step) {
        Error(Nil) -> Error(NoNode)
        Ok(child) -> walk(child, rest)
      }
  }
}

/// The child at `index`, or `Nil` when the list is too short.
fn kid_at(kids: List(ir.Node(Nil)), index: Int) -> Result(ir.Node(Nil), Nil) {
  case kids {
    [] -> Error(Nil)
    [kid, ..rest] ->
      case index {
        0 -> Ok(kid)
        _ -> kid_at(rest, index - 1)
      }
  }
}

/// Every position that names a node, root first, pre-order.
pub fn all_paths(doc: ir.Node(Nil)) -> List(Path) {
  paths_at(doc, [])
}

fn paths_at(node: ir.Node(Nil), at: Path) -> List(Path) {
  list.append([at], go_children(children(node), at, 0))
}

fn go_children(kids: List(ir.Node(Nil)), at: Path, index: Int) -> List(Path) {
  case kids {
    [] -> []
    [kid, ..rest] ->
      list.append(
        paths_at(kid, list.append(at, [index])),
        go_children(rest, at, index + 1),
      )
  }
}

/// Replace the node at `path` with `replacement`. The path must name a node;
/// the replacement is any legal IR term - that is what keeps every intermediate
/// state legal.
pub fn replace_at(
  doc: ir.Node(Nil),
  path: Path,
  replacement: ir.Node(Nil),
) -> Result(ir.Node(Nil), EditError) {
  go_replace(doc, path, replacement)
}

fn go_replace(
  node: ir.Node(Nil),
  path: Path,
  replacement: ir.Node(Nil),
) -> Result(ir.Node(Nil), EditError) {
  case path {
    [] -> Ok(replacement)
    [step, ..rest] -> {
      let #(exp, meta) = node
      case exp, step {
        ir.Lambda(label, body), 0 -> {
          use new_body <- result.try(go_replace(body, rest, replacement))
          Ok(#(ir.Lambda(label, new_body), meta))
        }
        ir.Apply(func, argument), 0 -> {
          use new_func <- result.try(go_replace(func, rest, replacement))
          Ok(#(ir.Apply(new_func, argument), meta))
        }
        ir.Apply(func, argument), 1 -> {
          use new_arg <- result.try(go_replace(argument, rest, replacement))
          Ok(#(ir.Apply(func, new_arg), meta))
        }
        ir.Let(label, definition, body), 0 -> {
          use new_def <- result.try(go_replace(definition, rest, replacement))
          Ok(#(ir.Let(label, new_def, body), meta))
        }
        ir.Let(label, definition, body), 1 -> {
          use new_body <- result.try(go_replace(body, rest, replacement))
          Ok(#(ir.Let(label, definition, new_body), meta))
        }
        _, _ -> Error(NoNode)
      }
    }
  }
}

/// How many holes the document carries.
pub fn count_holes(doc: ir.Node(Nil)) -> Int {
  let #(exp, _) = doc
  let own = case exp {
    ir.Vacant -> 1
    _ -> 0
  }
  own + list.fold(children(doc), 0, fn(acc, child) { acc + count_holes(child) })
}

/// Fill: the hole at `path` becomes `term`. Refused with `NotAHole` when the
/// node there is not a hole.
pub fn fill(
  doc: ir.Node(Nil),
  path: Path,
  term: ir.Node(Nil),
) -> Result(ir.Node(Nil), EditError) {
  use node <- result.try(node_at(doc, path))
  case node {
    #(ir.Vacant, _) -> replace_at(doc, path, term)
    _ -> Error(NotAHole)
  }
}

/// Abstract: the term at `path` becomes a hole, and the term is handed back as
/// a snippet the editor holds. Refused with `AlreadyAHole` when the node there
/// is already a hole.
pub fn abstract(
  doc: ir.Node(Nil),
  path: Path,
) -> Result(#(ir.Node(Nil), ir.Node(Nil)), EditError) {
  use node <- result.try(node_at(doc, path))
  case node {
    #(ir.Vacant, _) -> Error(AlreadyAHole)
    other -> {
      use updated <- result.try(replace_at(doc, path, ir.vacant()))
      Ok(#(updated, other))
    }
  }
}

/// Split: the structural term at `path` is hollowed out - the same
/// constructor stays, every direct child becomes a hole - and the original
/// term is handed back as a snippet. Refused with `NotStructural` for a leaf,
/// which has nothing to split (abstract it instead).
pub fn split(
  doc: ir.Node(Nil),
  path: Path,
) -> Result(#(ir.Node(Nil), ir.Node(Nil)), EditError) {
  use node <- result.try(node_at(doc, path))
  case children(node) {
    [] -> Error(NotStructural)
    _ -> {
      use updated <- result.try(replace_at(doc, path, hollow(node)))
      Ok(#(updated, node))
    }
  }
}

fn hollow(node: ir.Node(Nil)) -> ir.Node(Nil) {
  let #(exp, meta) = node
  case exp {
    ir.Lambda(label, _body) -> #(ir.Lambda(label, ir.vacant()), meta)
    ir.Apply(_func, _argument) -> #(ir.Apply(ir.vacant(), ir.vacant()), meta)
    ir.Let(label, _definition, _body) -> #(
      ir.Let(label, ir.vacant(), ir.vacant()),
      meta,
    )
    // A leaf has no children to hollow; `split` refuses those before here.
    _ -> node
  }
}

/// Fill a declared hole by name: each `Let(name, Vacant, body)` whose name has
/// an answer becomes `Let(name, answer, body)` (`ir.link.fill`, the mechanism
/// the checker's extern-declaration table names). A `Vacant` with no answer is
/// left alone, so an unfilled document still fails loudly.
pub fn fill_by_name(
  doc: ir.Node(Nil),
  label: String,
  answer: ir.Node(Nil),
) -> ir.Node(Nil) {
  link.fill([#(label, answer)], doc)
}
