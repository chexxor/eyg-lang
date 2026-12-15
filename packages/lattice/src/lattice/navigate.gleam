//// Navigation over the Editable projection (lattice.md L1.2).
////
//// Navigation runs over the morph.Editable projection of the IR, never over
//// the IR itself (source principle 3: screen order is the navigation truth;
//// tree order is the semantics). The IR is the document; `from_annotated`
//// projects it to the Editable tree this module navigates, and morph's
//// navigation commands are re-exported here so the app and the property tests
//// share one surface.
////
//// Representability precondition: `editable.from_annotated` panics on a bare
//// Cons/Extend/Overwrite node. L0.1's coverage probe proved all 32 benchmark
//// corpus programs are representable, so opening a corpus program is safe;
//// a non-representable IR is a toolchain change to investigate, not data to
//// drop (the plan's rule for L0.1 panics, carried forward).
////
//// Walk closure (trunk finding, O2): the trunk's screen-order walk dedupes by
//// full-projection equality, which is O(n^2) and does not close within 500
//// steps on the large tier. `walk_leaves` below dedupes by `projection.path`
//// (a List(Int), hashed through a String key) instead, which is O(1) per step
//// and, as the L1.2 property suite shows, closes on every corpus program
//// including the large tier. This is the editor-layer answer to the trunk's
//// walk-closure flag: morph is NOT changed, so O2 does not fire.

import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import morph/editable
import morph/navigation
import morph/projection.{type Projection}

/// Project an IR node to the Editable tree navigation runs over. Total for
/// representable programs (the whole corpus); panics on a bare
/// Cons/Extend/Overwrite node, which is not representable.
pub fn projection_source(node: ir.Node(Nil)) -> editable.Expression {
  editable.open_all(editable.from_annotated(node))
}

/// The starting position: descend to the leftmost/deepest leaf in screen order.
pub fn initial(exp: editable.Expression) -> Projection {
  navigation.first(exp)
}

// The navigation commands. `next`/`previous` are total (a position always has a
// neighbour - there are no dead ends); `move_up`/`move_down` return `Result`
// (Error at a boundary); `move_left`/`move_right` never panic (finding F1).

pub fn next(proj: Projection) -> Projection {
  navigation.next(proj)
}

pub fn previous(proj: Projection) -> Projection {
  navigation.previous(proj)
}

pub fn move_up(proj: Projection) -> Result(Projection, Nil) {
  navigation.move_up(proj)
}

pub fn move_down(proj: Projection) -> Result(Projection, Nil) {
  navigation.move_down(proj)
}

pub fn move_left(proj: Projection) -> Result(Projection, Nil) {
  navigation.move_left(proj)
}

pub fn move_right(proj: Projection) -> Result(Projection, Nil) {
  navigation.move_right(proj)
}

/// Encode a path as a dict key. Integers are digits only, so the "." separator
/// makes the encoding injective: distinct paths never share a key.
fn path_key(path: List(Int)) -> String {
  case path {
    [] -> ""
    [i, ..rest] -> int.to_string(i) <> "." <> path_key(rest)
  }
}

/// Walk the screen-order positions from `first`, deduping by path. Returns
/// `#(positions, capped?)`: `capped` is True when the budget ran out before the
/// walk revisited a seen position (i.e. it did not close on its own). The
/// property suite asserts `capped` is False for every corpus program.
pub fn walk_leaves(
  exp: editable.Expression,
  budget: Int,
) -> #(List(Projection), Bool) {
  do_walk(navigation.first(exp), [], dict.new(), budget)
}

fn do_walk(
  current: Projection,
  seen: List(Projection),
  visited: Dict(String, Nil),
  remaining: Int,
) -> #(List(Projection), Bool) {
  let key = path_key(projection.path(current))
  case remaining, dict.has_key(visited, key) {
    0, _ -> #(list.reverse(seen), True)
    _, True -> #(list.reverse(seen), False)
    _, False ->
      do_walk(
        navigation.next(current),
        [current, ..seen],
        dict.insert(visited, key, Nil),
        remaining - 1,
      )
  }
}
