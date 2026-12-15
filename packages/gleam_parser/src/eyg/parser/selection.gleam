//// Structural selection over the lossless CST (weave M1 W1.4,
//// docs/plan/structured-editors/weave.md).
////
//// A selection is a **path**: the list of child indices from the root that
//// reaches the selected node, root-first. `[]` is the root. The CST carries
//// no parent pointers, so the path is the selection: an adapter holds it,
//// and the server recomputes every answer from it plus the document text.
////
//// The algebra is total - the trunk navigation invariants
//// (docs/plan/structured-editors/navigation-spec.md) applied to the CST:
//// `expand` is the identity at the root and `shrink` is the identity at a
//// leaf (or at a branch with no child under the anchor), so neither
//// direction has a dead end. `select_at` and `enclosing` are the
//// position-driven entry points the LSP custom requests use; `all_paths`
//// enumerates the tree for the property tests (W1.4 gate, W2.1).
////
//// Anchor rule (recorded): where several children of a branch contain a
//// position, the first in source order wins - the same first-sibling rule
//// the CST build uses to claim tokens, so selection never disagrees with
//// the tree it selects over.
////
//// What selection can and cannot promise (weave W1.4 finding): the IR spans
//// are synthesized - a node's first child often starts at the parent's own
//// first byte, and sibling spans can overlap. "Selecting at a node's own
//// first byte returns that node" therefore holds only where no earlier or
//// deeper sibling shadows the position. What always holds is the anchored
//// round trip (the trunk's I2 path round trip, position-defined): every
//// in-document offset lands on a node whose span covers it, and expanding
//// that landing to the root and shrinking back at the same anchor returns
//// the same landing. `corpus_selection_test.gleam` measures the
//// reachability loss per program.

import eyg/parser/cst.{type Cst, type Node, type Span, Branch, Leaf}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// A node path: child indices from the root, root-first. `[]` is the root.
pub type Path =
  List(Int)

/// Every path in the tree, pre-order. Enumeration for the property tests and
/// the demo; selection itself never enumerates.
pub fn all_paths(parsed: Cst) -> List(Path) {
  case list.first(parsed.nodes) {
    Ok(root) -> list.reverse(collect(root, [], []))
    Error(Nil) -> []
  }
}

fn collect(node: Node, path: Path, out: List(Path)) -> List(Path) {
  case node {
    Leaf(span: _, token: _) -> [path, ..out]
    Branch(node: _, children: children) -> {
      let out = [path, ..out]
      collect_children(children, path, 0, out)
    }
  }
}

fn collect_children(
  children: List(Node),
  path: Path,
  index: Int,
  out: List(Path),
) -> List(Path) {
  case children {
    [] -> out
    [child, ..rest] -> {
      let child_path = list.append(path, [index])
      collect_children(rest, path, index + 1, collect(child, child_path, out))
    }
  }
}

/// The node a path reaches, or `None` when the path does not exist.
pub fn node_at(parsed: Cst, path: Path) -> Option(Node) {
  case list.first(parsed.nodes) {
    Ok(root) -> walk_to(Some(root), path)
    Error(Nil) -> None
  }
}

fn walk_to(node: Option(Node), path: Path) -> Option(Node) {
  case path {
    [] -> node
    [index, ..rest] ->
      case node {
        Some(Branch(node: _, children: children)) ->
          walk_to(child_at(children, index), rest)
        _ -> None
      }
  }
}

fn child_at(children: List(Node), index: Int) -> Option(Node) {
  case children {
    [] -> None
    [child, ..rest] ->
      case index {
        0 -> Some(child)
        _ -> child_at(rest, index - 1)
      }
  }
}

/// The span of the node a path reaches, or `None` for a missing path.
pub fn span_at(parsed: Cst, path: Path) -> Option(Span) {
  case node_at(parsed, path) {
    Some(node) -> Some(span_of(node))
    None -> None
  }
}

fn span_of(node: Node) -> Span {
  case node {
    Leaf(span:, token: _) -> span
    Branch(node: #(_, span), children: _) -> span
  }
}

/// Grow a selection to its parent. The root is its own parent - the fixed
/// point that makes expand total, with no dead end (the navigation-spec I6
/// shape).
pub fn expand(path: Path) -> Path {
  case path {
    [] -> []
    [_only] -> []
    [first, ..rest] -> [first, ..expand(rest)]
  }
}

/// Shrink a selection to the child under `offset` (a byte position in the
/// document): the first child, in source order, whose span contains the
/// offset. At a leaf - or at a branch with no child under the offset, the
/// anchor sitting on the branch's own trivia - the selection is unchanged:
/// the fixed point that makes shrink total, with no dead end.
pub fn shrink(parsed: Cst, path: Path, offset: Int) -> Path {
  case node_at(parsed, path) {
    Some(Branch(node: _, children: children)) ->
      case first_child_containing_byte(children, offset) {
        Some(#(index, _child)) -> list.append(path, [index])
        None -> path
      }
    _ -> path
  }
}

/// The innermost node containing the byte offset `offset` - the entry point
/// for "select the node under the cursor". Every byte of the document has
/// exactly one leaf home (the M0 tiling property), so an in-range offset
/// always lands on some node; an out-of-range offset is `None`.
pub fn select_at(parsed: Cst, offset: Int) -> Option(Path) {
  case in_document(offset, parsed.text) {
    False -> None
    True ->
      case list.first(parsed.nodes) {
        Error(Nil) -> None
        Ok(root) ->
          case descend_to_child_free(Some(root), offset, []) {
            Some(reversed) -> Some(list.reverse(reversed))
            None -> None
          }
      }
  }
}

fn descend_to_child_free(
  node: Option(Node),
  offset: Int,
  reversed: Path,
) -> Option(Path) {
  case node {
    None -> None
    Some(Leaf(span: _, token: _)) -> Some(reversed)
    Some(Branch(node: _, children: children)) ->
      case first_child_containing_byte(children, offset) {
        Some(#(index, child)) ->
          descend_to_child_free(Some(child), offset, [index, ..reversed])
        None -> Some(reversed)
      }
  }
}

/// The innermost node whose span contains the whole range `start..end`
/// (inclusive on both ends - the same containment the CST build claims
/// tokens with): the entry point for `eyg/expandSelection`, where the
/// selection is a text range the adapter already holds. A range no child
/// contains whole - it crosses sibling spans - stops at the deepest ancestor
/// that does: the fixed point, no dead end. An endpoint outside the document
/// is `None`.
pub fn enclosing(parsed: Cst, start: Int, end: Int) -> Option(Path) {
  case in_document(start, parsed.text), in_document(end, parsed.text) {
    False, _ -> None
    _, False -> None
    True, True ->
      case list.first(parsed.nodes) {
        Error(Nil) -> None
        Ok(root) -> Some(descend_span(root, start, end, []))
      }
  }
}

fn descend_span(node: Node, start: Int, end: Int, reversed: Path) -> Path {
  case node {
    Leaf(span: _, token: _) -> list.reverse(reversed)
    Branch(node: _, children: children) ->
      case first_child_containing_range(children, start, end) {
        Some(#(index, child)) ->
          descend_span(child, start, end, [index, ..reversed])
        None -> list.reverse(reversed)
      }
  }
}

fn first_child_containing_byte(
  children: List(Node),
  offset: Int,
) -> Option(#(Int, Node)) {
  loop_bytes(children, offset, 0)
}

fn loop_bytes(
  children: List(Node),
  offset: Int,
  index: Int,
) -> Option(#(Int, Node)) {
  case children {
    [] -> None
    [child, ..rest] ->
      case byte_in_span(offset, span_of(child)) {
        True -> Some(#(index, child))
        False -> loop_bytes(rest, offset, index + 1)
      }
  }
}

fn first_child_containing_range(
  children: List(Node),
  start: Int,
  end: Int,
) -> Option(#(Int, Node)) {
  loop_range(children, start, end, 0)
}

fn loop_range(
  children: List(Node),
  start: Int,
  end: Int,
  index: Int,
) -> Option(#(Int, Node)) {
  case children {
    [] -> None
    [child, ..rest] ->
      case span_contains_range(span_of(child), start, end) {
        True -> Some(#(index, child))
        False -> loop_range(rest, start, end, index + 1)
      }
  }
}

/// Half-open: a byte offset is in `[start, end)` - the same convention that
/// gives every byte exactly one leaf home under the M0 tiling.
fn byte_in_span(offset: Int, span: Span) -> Bool {
  let #(start, end) = span
  start <= offset && offset < end
}

/// Inclusive on both ends, the CST build's containment.
fn span_contains_range(span: Span, start: Int, end: Int) -> Bool {
  let #(inner_start, inner_end) = span
  inner_start <= start && end <= inner_end
}

fn in_document(offset: Int, text: String) -> Bool {
  offset >= 0 && offset < string.byte_size(text)
}
