//// The notation registry (lattice.md L2.1): notation is data, not code paths.
////
//// A notation is a RECORD in a fixed-order registry: an `id`, a pure
//// `applies_to` predicate over the node, a pure `cell_tree` renderer in the
//// `cell.editor_at` shape, and a `default_for` flag. Lookup is first match;
//// the deterministic default is the M0 `cell.editor_at` dispatch, total and
//// proven on all 32 corpus programs at L0.2.
////
//// "Notation is data, not code paths" (source principle 2) is read as: the
//// CHOICE of notation is data - a registry entry selected by node - and every
//// entry renders on the SAME Cell/Lens vocabulary. The view never branches on
//// a notation id; it asks the registry. `document.update`,
//// `document.replace_at` and the IR child-index path convention are
//// notation-independent by construction: a notation changes how a node is
//// PRESENTED, never how it is stored or edited (the L2.4 property tests this).
////
//// Scope (L2.1, per the recorded decision): registry + lookup + default only.
//// The three notations (text, table, diagram) land at L2.2; the layout
//// sidecar, which persists notation CHOICES per document, at L2.3.

import eyg/ir/tree as ir
import gleam/option.{type Option, None, Some}
import lattice/cell.{type Cell}

/// One notation: data describing how a node is presented.
pub type Notation {
  Notation(
    /// Stable identifier - the layout sidecar (L2.3) stores this, never a
    /// renderer.
    id: String,
    /// Pure predicate: does this notation apply to this node?
    applies_to: fn(ir.Node(Nil)) -> Bool,
    /// Pure renderer, the `cell.editor_at` shape: path + node -> cell tree.
    cell_tree: fn(List(Int), ir.Node(Nil)) -> Cell,
    /// This entry wins when no other entry matches.
    default_for: Bool,
  )
}

/// A fixed-order registry. Lookup is first match.
pub type Registry {
  Registry(entries: List(Notation))
}

/// The M0 structural dispatch: the deterministic default. Total, and proven
/// on all 32 corpus programs at L0.2.
pub fn structural() -> Notation {
  Notation(
    id: "structural",
    applies_to: fn(_) { True },
    cell_tree: cell.editor_at,
    default_for: True,
  )
}

/// An empty registry (no entries at all).
pub fn empty() -> Registry {
  Registry(entries: [])
}

/// The default registry: the structural default alone.
pub fn default() -> Registry {
  Registry(entries: [structural()])
}

/// Add a notation with HIGHER priority than everything already in the
/// registry (entries are prepended; lookup is first match).
pub fn extend(registry: Registry, notation: Notation) -> Registry {
  Registry(entries: [notation, ..registry.entries])
}

/// Resolve the notation for a node: the first entry whose `applies_to` holds;
/// failing that, the entry marked `default_for`; failing that, the structural
/// dispatch. Total and pure - the same node always resolves to the same
/// notation (the determinism the L2.4 signal rests on).
pub fn lookup(registry: Registry, node: ir.Node(Nil)) -> Notation {
  case first_match(registry.entries, node) {
    Some(notation) -> notation
    None -> {
      case default_entry(registry.entries) {
        Some(notation) -> notation
        None -> structural()
      }
    }
  }
}

/// The cell tree for a node under `registry`, at `path`.
pub fn render(registry: Registry, path: List(Int), node: ir.Node(Nil)) -> Cell {
  let notation = lookup(registry, node)
  notation.cell_tree(path, node)
}

fn first_match(
  entries: List(Notation),
  node: ir.Node(Nil),
) -> Option(Notation) {
  case entries {
    [] -> None
    [entry, ..rest] ->
      case entry.applies_to(node) {
        True -> Some(entry)
        False -> first_match(rest, node)
      }
  }
}

fn default_entry(entries: List(Notation)) -> Option(Notation) {
  case entries {
    [] -> None
    [entry, ..rest] ->
      case entry.default_for {
        True -> Some(entry)
        False -> default_entry(rest)
      }
  }
}
