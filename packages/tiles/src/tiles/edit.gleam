//// Edits on the tile layer, and the regroup after them.
////
//// The editing unit is the tile: `replace_content` swaps a tile's shard for
//// new text, and `regroup` rescans the whole document. The kill signal of
//// P0.4 is what the regroup must then satisfy - `check_partition` empty over
//// the whole (edited) document, and the tiles the edit did not touch still
//// there, at their shifted positions (`locality`).
////
//// An edit shifts every byte after it by the length difference. A tile whose
//// span does not intersect the edited region is preserved exactly: tiles
//// before the region keep their span, tiles after it sit at `span + delta`.
//// Tiles inside or across the edited region are the affected ones, and the
//// regroup is free to re-partition them.

import gleam/bit_array
import gleam/int
import gleam/list
import tiles/tile.{type Document, type Span, type Tile, flatten}

/// Replace the bytes at `span` with `replacement`; the new text. Spans come
/// from the same document, so a span is always in bounds - a span from
/// another document is a caller fault and panics, the way `cst.render` does.
pub fn replace_span(doc: Document, span: Span, replacement: String) -> String {
  let bits = bit_array.from_string(doc.text)
  let len = bit_array.byte_size(bits)
  let #(start, end) = span
  case bit_array.slice(bits, 0, start), bit_array.slice(bits, end, len - end) {
    Ok(head), Ok(tail) -> {
      let joined =
        bit_array.append(
          bit_array.append(head, bit_array.from_string(replacement)),
          tail,
        )
      let assert Ok(text) = bit_array.to_string(joined)
      text
    }
    Error(Nil), _ -> panic as "tiles: span out of bounds"
    _, Error(Nil) -> panic as "tiles: span out of bounds"
  }
}

/// The edit of a tile: its shard becomes `replacement`. The delimiters stay;
/// the regroup re-partitions what is inside.
pub fn replace_content(
  doc: Document,
  tile: Tile,
  replacement: String,
) -> String {
  replace_span(doc, tile.content, replacement)
}

/// Regroup after an edit: rescan the new text into its tile partition.
pub fn regroup(text: String) -> Document {
  tile.scan(text)
}

/// The locality of a regroup: every tile of `old` whose span does not
/// intersect the edited region must still be there in `new` - at its own
/// span if it sits before the region, at `span + delta` if it sits after -
/// with the same kind. The violations, as reader-facing strings; an empty
/// list is a locality-preserving regroup.
pub fn locality(old: Document, new: Document, edited: Span) -> List(String) {
  let delta = byte_length(new.text) - byte_length(old.text)
  // The preserved tiles with the span each must still have, in source
  // order; then one forward walk over the new tiles answers them all.
  walk_expected(preserved(old, edited, delta), flatten(new))
}

/// The tiles of `old` that do not intersect the edited region, each paired
/// with the span it must still have in `new`: its own span if it sits
/// before the region, `span + delta` if it sits after.
///
/// The expected spans come out in non-decreasing order for any delta: a
/// tile after the region expected-starts at `edited.1 + delta`, which is
/// `edited.0 + len(replacement)` or later - at or past the end of every
/// tile before it, whose spans end at or before `edited.0`. The region
/// shrinking can never reorder the two groups against each other. That is
/// what lets the walk below move one way only.
pub fn preserved(
  old: Document,
  edited: Span,
  delta: Int,
) -> List(#(Tile, Span)) {
  list.flat_map(flatten(old), fn(tile) {
    case intersects(tile.span, edited) {
      True -> []
      False -> {
        let shift = case tile.span.0 >= edited.1 {
          True -> delta
          False -> 0
        }
        [#(tile, #(tile.span.0 + shift, tile.span.1 + shift))]
      }
    }
  })
}

/// One forward cursor over the new tiles: a candidate that starts before
/// the expected span is passed over, a candidate at or past it either
/// matches - same span, same kind - or the tile is gone. Candidates never
/// move back, so the whole check is linear.
fn walk_expected(
  expected: List(#(Tile, Span)),
  new_tiles: List(Tile),
) -> List(String) {
  case expected {
    [] -> []
    [entry, ..rest] -> {
      let #(tile, want) = entry
      case new_tiles {
        [] -> [missing(tile, want)]
        [candidate, ..more] ->
          case candidate.span.0 < want.0 {
            True -> walk_expected([entry, ..rest], more)
            False ->
              case candidate.span == want && candidate.kind == tile.kind {
                True -> walk_expected(rest, more)
                False -> [
                  missing(tile, want),
                  ..walk_expected([entry, ..rest], more)
                ]
              }
          }
      }
    }
  }
}

fn missing(tile: Tile, want: Span) -> String {
  "tile at "
  <> int.to_string(tile.span.0)
  <> "-"
  <> int.to_string(tile.span.1)
  <> " not preserved at "
  <> int.to_string(want.0)
  <> "-"
  <> int.to_string(want.1)
}

fn intersects(span: Span, region: Span) -> Bool {
  span.0 < region.1 && region.0 < span.1
}

fn byte_length(text: String) -> Int {
  bit_array.byte_size(bit_array.from_string(text))
}
