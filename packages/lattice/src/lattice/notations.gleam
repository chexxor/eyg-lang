//// The three notations (lattice.md L2.2) and the view registries.
////
//// Notation is data, not code paths (principle 2): each notation is a
//// `notation.Notation` record - an id, a predicate, a pure renderer - in a
//// fixed-order registry. The views below are the registries the workbench
//// switches between; the layout sidecar (L2.3) will persist WHICH views a
//// document chose, never a renderer.
////
//// - `text`      - the source-like sugar (the L1.1 layer), the blanket view.
//// - `table`     - records and lists as rows: `{` / `label: value` per line /
////   `}`, and `[` / item per line / `]`. Row order is `Record.fields` order
////   (source order) - the canonical-inverse rule (lattice.md) binds it.
//// - `diagram`   - case trees: `match <scrutinee>` then one indented branch
////   per line, `otherwise` last.
////
//// The renderers go through the registry-aware child renderer (the L2.2
//// design refinement), so a record nested in a let block still meets the
//// table notation: notations are views, per-node dispatch. A node a notation
//// does not apply to falls through the registry to `text` (the catch-all in
//// every view), and a node the sugar layer cannot sugar falls back to M0 -
//// the recorded boundaries, never silent.
////
//// Representability precondition (as `navigate.gleam`): the views run on
//// representable documents - the whole corpus (L0.1). A non-representable IR
//// is a toolchain change to investigate, not data to drop.

import eyg/ir/tree as ir
import gleam/list
import gleam/option.{None, Some}
import lattice/cell.{type Cell}
import lattice/notation.{type Notation, type Registry, Notation, Registry}
import lattice/sugar

/// The source-like sugar: applies to every node, renders via the sugar layer
/// with the child renderer threaded (so nested nodes still meet the registry).
pub fn text() -> Notation {
  Notation(
    id: "text",
    applies_to: fn(_) { True },
    cell_tree: fn(child, path, node) { sugar.editor_with(child, node, path) },
    default_for: False,
  )
}

/// Records and lists as rows. Applies to a plain record chain or a plain list
/// chain (the sugar layer's own peel predicates); a spread base or tail does
/// NOT apply - it falls through to `text` and the M0 fallback, the recorded
/// boundary.
pub fn table() -> Notation {
  Notation(
    id: "table",
    applies_to: fn(node) { is_record_or_list(node) },
    cell_tree: fn(child, path, node) { table_render(child, path, node) },
    default_for: False,
  )
}

/// Case trees. Applies to a plain case chain; the branches render through the
/// child renderer, so a nested case meets the diagram notation again.
pub fn diagram() -> Notation {
  Notation(
    id: "diagram",
    applies_to: fn(node) { is_case(node) },
    cell_tree: fn(child, path, node) { diagram_render(child, path, node) },
    default_for: False,
  )
}

/// The plain text view: the document as source-like sugar, everywhere.
pub fn text_view() -> Registry {
  Registry(entries: [text()])
}

/// The table view: records and lists as rows; everything else as sugar.
pub fn table_view() -> Registry {
  Registry(entries: [table(), text()])
}

/// The diagram view: case trees; everything else as sugar.
pub fn diagram_view() -> Registry {
  Registry(entries: [diagram(), text()])
}

fn is_record_or_list(node: ir.Node(Nil)) -> Bool {
  case sugar.record_chain([], node) {
    Ok(_) -> True
    Error(Nil) -> {
      case sugar.list_chain([], node) {
        Ok(_) -> True
        Error(Nil) -> False
      }
    }
  }
}

fn is_case(node: ir.Node(Nil)) -> Bool {
  case sugar.case_chain([], node) {
    Ok(_) -> True
    Error(Nil) -> False
  }
}

// ---------------------------------------------------------------------------
// The table renderer: rows, one per line, braces/brackets on their own lines.
// ---------------------------------------------------------------------------

fn table_render(
  child: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
) -> Cell {
  case sugar.record_chain(path, node) {
    Ok(fields) -> record_rows(child, fields)
    Error(Nil) -> {
      case sugar.list_chain(path, node) {
        Ok(items) -> list_rows(child, items)
        // Unreachable through the registry (table only applies where a chain
        // peels), guarded anyway: the M0 fallback, never a guess.
        Error(Nil) -> cell.editor_at(path, node)
      }
    }
  }
}

fn record_rows(
  child: fn(List(Int), ir.Node(Nil)) -> Cell,
  fields: List(#(String, ir.Node(Nil), List(Int))),
) -> Cell {
  case fields {
    [] -> cell.Constant("{}")
    _ -> {
      let rows =
        list.map(fields, fn(field) {
          let #(label, value_node, value_path) = field
          cell.Collection([
            cell.Constant("  " <> label <> ": "),
            child(value_path, value_node),
          ])
        })
      cell.Collection(list.append(
        [cell.Constant("{\n")],
        list.append(join_rows(rows), [cell.Constant("\n}")]),
      ))
    }
  }
}

fn list_rows(
  child: fn(List(Int), ir.Node(Nil)) -> Cell,
  items: List(#(ir.Node(Nil), List(Int))),
) -> Cell {
  case items {
    [] -> cell.Constant("[]")
    _ -> {
      let rows =
        list.map(items, fn(item) {
          let #(item_node, item_path) = item
          cell.Collection([
            cell.Constant("  "),
            child(item_path, item_node),
          ])
        })
      cell.Collection(list.append(
        [cell.Constant("[\n")],
        list.append(join_rows(rows), [cell.Constant("\n]")]),
      ))
    }
  }
}

// ---------------------------------------------------------------------------
// The diagram renderer: match scrutinee, one indented branch per line.
// ---------------------------------------------------------------------------

fn diagram_render(
  child: fn(List(Int), ir.Node(Nil)) -> Cell,
  path: List(Int),
  node: ir.Node(Nil),
) -> Cell {
  case sugar.case_chain(path, node) {
    Ok(#(top_node, top_path, branches, otherwise)) -> {
      let rows =
        list.map(branches, fn(branch) {
          let #(label, branch_node, branch_path) = branch
          cell.Collection([
            cell.Constant("  " <> label <> " -> "),
            child(branch_path, branch_node),
          ])
        })
      let otherwise_rows = case otherwise {
        Some(#(other_node, other_path)) -> {
          [
            cell.Collection([
              cell.Constant("  otherwise -> "),
              child(other_path, other_node),
            ]),
          ]
        }
        None -> []
      }
      cell.Collection(list.append(
        [
          cell.Collection([
            cell.Constant("match "),
            child(top_path, top_node),
          ]),
          cell.Constant("\n"),
        ],
        list.append(join_rows(list.append(rows, otherwise_rows)), [
          cell.Constant("\n"),
        ]),
      ))
    }
    // Unreachable through the registry (diagram only applies where the chain
    // peels), guarded anyway: the M0 fallback, never a guess.
    Error(Nil) -> cell.editor_at(path, node)
  }
}

fn join_rows(rows: List(Cell)) -> List(Cell) {
  case rows {
    [] -> []
    [_] -> rows
    [first, ..rest] ->
      list.append([first, cell.Constant("\n")], join_rows(rest))
  }
}
