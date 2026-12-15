//// Naive-edit ambiguity measurement (lever.md L2.3; source §lever M2
//// signal: "How often is the naive edit ambiguous? Log a rate").
////
//// A gesture is: the user clicks an editable leaf (a `handle.Leaf`) showing
//// a value and replaces it with a different constant. At prototype depth the
//// system's edit space is single-node replacement at a traced path
//// (`patch.replace_at`). This module counts, per program, the rates that
//// answer "how often is the naive edit ambiguous":
////
//// - `multi_edit_ambiguous` (R1, the plan's wording): the gesture is
////   satisfied by two or more distinct traced paths. Tested empirically, not
////   argued: every candidate path is applied, the edited program is
////   re-traced, and the gesture's structural route is walked to its leaf -
////   the candidate satisfies only when that leaf shows the replacement.
//// - `pinned`: the gesture is satisfied by exactly one path - provenance
////   picks the edit. `pinned + multi_edit_ambiguous == gestures` is the
////   measurement's invariant (every gesture's own path always satisfies).
//// - `scope_ambiguous` (R2): the gesture's path is shared by two or more
////   positions - a let-bound value used more than once. The naive edit is
////   the only satisfying edit, but its visible scope is wider than the
////   clicked position: one patch, every occurrence. This is the phenomenon
////   this tracer's provenance actually produces (a variable inherits its
////   definition's origin), and the M3 chooser's "apply to all occurrences"
////   question.
//// - `duplicated` (R3): a value shows at two or more distinct paths.
////   Per-position gestures are unambiguous, but a value-based reading
////   ("change the 5") multiplies - also the M3 surface.
////
//// Pure: no interpreter, no effects, no UI. The rate is the finding; the
//// chooser is M3 and is not here.

import eyg/ir/tree as ir
import gleam/dict
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lever/handle
import lever/patch
import lever/provenance

/// A structural route from the canvas root to a rendered position: which
/// field of a record, which element of a list, which tag payload. Routes are
/// how the measurement finds "the same position" in a re-traced edit.
pub type RouteStep {
  Field(label: String)
  Item(index: Int)
  Payload
}

/// One rendered position the canvas offers: the route to it, the IR path an
/// edit patches, the literal kind, and the value as text.
pub type Position {
  Position(
    route: List(RouteStep),
    path: provenance.IrPath,
    kind: handle.Kind,
    current: String,
  )
}

/// The measured rates for one program. `gestures` is one per editable leaf;
/// `pinned + multi_edit_ambiguous == gestures` always holds.
pub type Report {
  Report(
    gestures: Int,
    pinned: Int,
    multi_edit_ambiguous: Int,
    scope_ambiguous: Int,
    duplicated: Int,
  )
}

/// Every editable position, in canvas order.
pub fn positions(editable: handle.Editable) -> List(Position) {
  walk_positions(editable, [])
}

fn walk_positions(
  editable: handle.Editable,
  route: List(RouteStep),
) -> List(Position) {
  case editable {
    handle.Leaf(path:, kind:, current:, ..) -> [
      Position(route:, path:, kind:, current:),
    ]
    handle.Record(fields:) ->
      list.flat_map(fields, fn(field) {
        walk_positions(field.1, list.append(route, [Field(label: field.0)]))
      })
    handle.Items(items:) -> walk_items(items, route, 0)
    handle.Tagged(payload: payload, ..) ->
      walk_positions(payload, list.append(route, [Payload]))
    handle.Frozen(..) -> []
  }
}

fn walk_items(
  items: List(handle.Editable),
  route: List(RouteStep),
  index: Int,
) -> List(Position) {
  case items {
    [] -> []
    [item, ..rest] ->
      list.append(
        walk_positions(item, list.append(route, [Item(index: index)])),
        walk_items(rest, route, index + 1),
      )
  }
}

/// The value shown at a route in an editable tree, or None when the route
/// does not reach a leaf (the edit changed the shape under the position).
fn walk_route(
  editable: handle.Editable,
  route: List(RouteStep),
) -> Option(String) {
  case route {
    [] ->
      case editable {
        handle.Leaf(current: current, ..) -> Some(current)
        _ -> None
      }
    [Field(label: label), ..rest] ->
      case editable {
        handle.Record(fields:) ->
          case list.key_find(fields, label) {
            Ok(field) -> walk_route(field, rest)
            Error(Nil) -> None
          }
        _ -> None
      }
    [Item(index: index), ..rest] ->
      case editable {
        handle.Items(items:) ->
          case item_at(items, index) {
            Some(item) -> walk_route(item, rest)
            None -> None
          }
        _ -> None
      }
    [Payload, ..rest] ->
      case editable {
        handle.Tagged(payload: inner, ..) -> walk_route(inner, rest)
        _ -> None
      }
  }
}

fn item_at(
  items: List(handle.Editable),
  index: Int,
) -> Option(handle.Editable) {
  case items {
    [] -> None
    [item, ..rest] ->
      case index {
        0 -> Some(item)
        _ -> item_at(rest, index - 1)
      }
  }
}

/// The replacement a gesture applies: a constant of the same kind, different
/// from the current value (Int: +1; String: a trailing "!").
fn replacement_node(position: Position) -> Result(patch.Tree, Nil) {
  case position.kind {
    handle.IntKind ->
      case int.parse(position.current) {
        Ok(n) -> Ok(#(ir.Integer(value: n + 1), #(0, 0)))
        Error(Nil) -> Error(Nil)
      }
    handle.StrKind -> Ok(#(ir.String(value: position.current <> "!"), #(0, 0)))
  }
}

/// The text the replacement shows as a leaf, read back from the node itself
/// (one source of truth for "what the gesture expects").
fn node_text(node: patch.Tree) -> String {
  case node {
    #(ir.Integer(value: n), _) -> int.to_string(n)
    #(ir.String(value: s), _) -> s
    #(_, _) -> ""
  }
}

/// Does replacing the node at `candidate` with the gesture's replacement
/// leave the gesture's position showing the replacement? Empirical: apply,
/// re-trace, walk the route.
fn satisfies(
  tree: patch.Tree,
  position: Position,
  candidate: provenance.IrPath,
) -> Bool {
  case replacement_node(position) {
    Error(Nil) -> False
    Ok(replacement) ->
      case patch.replace_at(tree, candidate, replacement) {
        Error(_) -> False
        Ok(edited) ->
          case provenance.trace_program(edited) {
            Error(_) -> False
            Ok(traced) ->
              case walk_route(handle.from_traced(traced), position.route) {
                Some(value) -> value == node_text(replacement)
                None -> False
              }
          }
      }
  }
}

/// A stable string key for an IR path (paths are lists; dicts need strings).
fn path_key(path: provenance.IrPath) -> String {
  path |> list.map(patch.describe_step) |> string.join(",")
}

fn count_of(keys: List(String), key: String) -> Int {
  keys |> list.filter(fn(k) { k == key }) |> list.length
}

/// value -> the path keys showing it (duplicates kept; uniqueness is the
/// measurement's business).
fn value_path_map(
  positions: List(Position),
) -> dict.Dict(String, List(String)) {
  list.fold(positions, dict.new(), fn(acc, position) {
    let key = path_key(position.path)
    case dict.get(acc, position.current) {
      Ok(keys) -> dict.insert(acc, position.current, [key, ..keys])
      Error(Nil) -> dict.insert(acc, position.current, [key])
    }
  })
}

/// Measure the naive-edit ambiguity of one program: `tree` is the IR the
/// `editable` was built from. The candidate edit space is every traced leaf
/// path in the program - single-node replacements, the lens's whole edit
/// space at prototype depth.
pub fn measure(tree: patch.Tree, editable: handle.Editable) -> Report {
  let found = positions(editable)
  let candidates =
    found
    |> list.map(fn(position) { position.path })
    |> list.unique
  let path_keys = list.map(found, fn(position) { path_key(position.path) })
  let value_paths = value_path_map(found)

  let gesture_results =
    list.map(found, fn(position) {
      list.filter(candidates, fn(candidate) {
        satisfies(tree, position, candidate)
      })
      |> list.length
    })
  let pinned = list.length(list.filter(gesture_results, fn(n) { n == 1 }))
  let multi_edit_ambiguous =
    list.length(list.filter(gesture_results, fn(n) { n >= 2 }))
  let scope_ambiguous =
    list.length(
      list.filter(found, fn(position) {
        count_of(path_keys, path_key(position.path)) >= 2
      }),
    )
  let duplicated =
    list.length(
      list.filter(dict.to_list(value_paths), fn(pair) {
        pair.1 |> list.unique |> list.length >= 2
      }),
    )
  Report(
    gestures: list.length(found),
    pinned:,
    multi_edit_ambiguous:,
    scope_ambiguous:,
    duplicated:,
  )
}
