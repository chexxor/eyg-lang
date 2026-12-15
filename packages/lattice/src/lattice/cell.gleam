//// The cell model and the three core editors (lattice.md L0.2).
////
//// A cell tree is a PURE PROJECTION of the IR: `editor` maps an IR node to
//// cells and the IR stays the only document (L0.3). Nothing here is
//// imperative - every editor is a pure function from a node to cells, and
//// the tree is built compositionally by recursion. That is the M0 signal:
//// *is a cell tree expressible without per-node imperative code?*
////
//// The plan's cell shape, one constructor per role:
//// - `Constant(text)`  - fixed text (keywords, punctuation, names). Never
////   edited, carries no lens.
//// - `Property(lens)`  - an editable value. The lens carries the IR path the
////   edit patches, the literal kind so a replacement parses the same shape,
////   and the current value as text to prefill the editor.
//// - `Collection(cells)` - an ordered group of cells (a block, an argument
////   list, a definition chain).
//// - `Child(cell)`     - a single nested cell (a lambda body, an apply
////   operand, a let definition).
////
//// Path convention (matches the trunk navigation spec and weave's selection
//// algebra): a path is the chain of CHILD indices from the document root, in
//// `ir.children` order - `Lambda` -> `[body]`, `Apply` -> `[func, argument]`,
//// `Let` -> `[definition, body]`. A leaf at depth d therefore has a path of
//// length d, and L0.3's update function walks that path back down with the
//// same convention.
////
//// Scope note (recorded, not a kill signal): the three core editors decompose
//// `lambda`, `apply` and `let` structurally - one cell per child, no chain
//// gathering. Gathering a curried-apply chain into `f(a, b)` or a let chain
//// into a flat block is a NOTATION choice and belongs to M2's text notation,
//// not to the M0 structural default. Every simple leaf (variable, integer,
//// string and the rest) goes through the ONE shared grammar-cell editor
//// below; none of them needed hand-written per-node code, which is the datum
//// the kill gate asks for.

import eyg/ir/tree as ir
import gleam/int
import gleam/list
import gleam/string

/// A cell is one node of the projection tree.
pub type Cell {
  /// Fixed text: a keyword, a punctuation mark, a name. Never edited.
  Constant(text: String)
  /// An editable value, focused into the IR by a lens.
  Property(lens: Lens)
  /// An ordered group of cells.
  Collection(children: List(Cell))
  /// A single nested cell.
  Child(child: Cell)
}

/// A lens focuses one position in the IR document. `path` is the chain of
/// child indices from the root (see the module comment); `kind` is the literal
/// shape so a replacement parses the same way; `current` is the value as text,
/// to prefill the editor.
pub type Lens {
  Lens(path: List(Int), kind: Kind, current: String)
}

/// The literal kind of an editable leaf. Capped at the M0 set (lever's
/// precedent): an integer, a string, a variable name. There is no general lens
/// library here.
pub type Kind {
  IntKind
  StrKind
  VarKind
}

/// Build the cell tree for an IR node: the top-level entry. The document root
/// starts at the empty path.
pub fn editor(node: ir.Node(Nil)) -> Cell {
  editor_at([], node)
}

/// The dispatch, and the only place an IR constructor is matched. The three
/// core constructors get their own editor; every other node goes to the shared
/// grammar-cell editor. Pure and total - the M0 signal in one function.
/// Public since L1.1: the sugar layer (lattice/sugar) falls back to it for
/// every node it does not sugar.
pub fn editor_at(path: List(Int), node: ir.Node(Nil)) -> Cell {
  let #(exp, _meta) = node
  case exp {
    ir.Lambda(label, body) -> lambda_editor(path, label, body)
    ir.Apply(func, argument) -> apply_editor(path, func, argument)
    ir.Let(label, definition, body) -> let_editor(path, label, definition, body)
    _ -> grammar_cell(path, node)
  }
}

/// The lambda editor: `(label) -> body`. The body is child 0. The parameter
/// name is a Constant at M0 depth - renaming a binder is a field edit, and the
/// child-index path only reaches children (recorded boundary, M1 sugar).
fn lambda_editor(path: List(Int), label: String, body: ir.Node(Nil)) -> Cell {
  Collection([
    Constant("("),
    Constant(label),
    Constant(") -> "),
    Child(editor_at(descend(path, 0), body)),
  ])
}

/// The apply editor: `func(argument)`. func is child 0, argument is child 1.
fn apply_editor(
  path: List(Int),
  func: ir.Node(Nil),
  argument: ir.Node(Nil),
) -> Cell {
  Collection([
    Child(editor_at(descend(path, 0), func)),
    Constant("("),
    Child(editor_at(descend(path, 1), argument)),
    Constant(")"),
  ])
}

/// The let editor: `let label = definition` then the body on the next line.
/// definition is child 0, body is child 1. A right-nested let chain therefore
/// renders as a flat block, one definition per line, without needing any
/// gathering logic.
fn let_editor(
  path: List(Int),
  label: String,
  definition: ir.Node(Nil),
  body: ir.Node(Nil),
) -> Cell {
  Collection([
    Constant("let "),
    Constant(label),
    Constant(" = "),
    Child(editor_at(descend(path, 0), definition)),
    Constant("\n"),
    Child(editor_at(descend(path, 1), body)),
  ])
}

/// The shared grammar-cell editor: ONE function for every simple leaf. The
/// plan's "one shared grammar-cell editor" - Variable, Integer and String
/// become editable Properties; the remaining leaves become Constants. No leaf
/// needed hand-written per-node code (the kill-gate datum).
fn grammar_cell(path: List(Int), node: ir.Node(Nil)) -> Cell {
  let #(exp, _meta) = node
  case exp {
    ir.Variable(label) -> Property(Lens(path:, kind: VarKind, current: label))
    ir.Integer(value) ->
      Property(Lens(path:, kind: IntKind, current: int.to_string(value)))
    ir.String(value) -> Property(Lens(path:, kind: StrKind, current: value))
    // The rest of the leaf set: no edit lens at M0 depth, rendered as text.
    // Each is a one-line Constant - none is a hand-written editor.
    ir.Builtin(identifier) -> Constant("!" <> identifier)
    ir.Binary(_) -> Constant("<binary>")
    ir.Vacant -> Constant("vacant")
    ir.Tail -> Constant("tail")
    ir.Cons -> Constant("cons")
    ir.Empty -> Constant("{}")
    ir.Extend(label) -> Constant(label)
    ir.Select(label) -> Constant("." <> label)
    ir.Overwrite(label) -> Constant("overwrite " <> label)
    ir.Tag(label) -> Constant(label)
    ir.Case(label) -> Constant("case " <> label)
    ir.NoCases -> Constant("case")
    ir.Perform(label) -> Constant("perform " <> label)
    ir.Handle(label) -> Constant("handle " <> label)
    ir.Reference(_) -> Constant("<reference>")
    // The three core constructors never reach this editor - `editor_at`
    // dispatches them to their own editors first. The arms exist only to keep
    // this function total; they render an opaque placeholder rather than
    // pretending to project a node that should not be here.
    ir.Lambda(_, _) -> Constant("<lambda>")
    ir.Apply(_, _) -> Constant("<apply>")
    ir.Let(_, _, _) -> Constant("<let>")
  }
}

/// Render a cell tree as flat text, for headless corpus evidence and tests.
/// A Property contributes its current value; structure contributes nothing but
/// the text the editors chose (keywords, punctuation, newlines).
pub fn to_text(cell: Cell) -> String {
  case cell {
    Constant(text) -> text
    Property(lens) -> lens.current
    Collection(children) -> string.join(list.map(children, to_text), "")
    Child(child) -> to_text(child)
  }
}

/// Every editable lens in the tree, in pre-order. The edit surface of a
/// projection: the app and the update layer both navigate by these.
pub fn lenses(cell: Cell) -> List(Lens) {
  case cell {
    Constant(_) -> []
    Property(lens) -> [lens]
    Collection(children) -> list.flat_map(children, lenses)
    Child(child) -> lenses(child)
  }
}

/// The path of child `index` under `path`.
fn descend(path: List(Int), index: Int) -> List(Int) {
  list.append(path, [index])
}
