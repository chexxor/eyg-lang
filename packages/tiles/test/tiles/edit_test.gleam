//// Edits on the tile layer: replace, regroup, and the locality a regroup
//// must preserve. The corpus-level kill signal (regrouping restores the
//// partition over every program and every tile) is `corpus_test`.

import gleam/list
import gleeunit
import gleeunit/should
import tiles/edit.{locality, regroup, replace_content, replace_span}
import tiles/tile.{
  type Document, type Tile, Document, check_partition, content_text, flatten,
  scan, tile_text,
}

pub fn main() {
  gleeunit.main()
}

pub fn replace_span_swaps_the_bytes_test() {
  let doc = scan("let x = 5")
  // No tiles in that text; the span edit works on any bytes.
  let edited = replace_span(doc, #(8, 9), "6")
  edited |> should.equal("let x = 6")
}

pub fn replace_content_swaps_a_tile_shard_test() {
  let doc = scan("!int_add(x, 3)")
  case doc.tiles {
    [only] -> {
      let edited = replace_content(doc, only, "x, 4")
      edited |> should.equal("!int_add(x, 4)")
      let regrouped = regroup(edited)
      check_partition(regrouped) |> should.equal([])
      case regrouped.tiles {
        [tile] -> tile_text(regrouped, tile) |> should.equal("(x, 4)")
        _ -> should.fail()
      }
    }
    _ -> should.fail()
  }
}

pub fn a_no_op_edit_leaves_the_document_alone_test() {
  let doc = scan("f(a) + g([b])")
  list.each(flatten(doc), fn(tile) {
    let edited = replace_content(doc, tile, content_text(doc, tile))
    edited |> should.equal(doc.text)
    regroup(edited) |> should.equal(doc)
  })
}

pub fn a_length_change_shifts_the_following_tiles_test() {
  // Editing the first tile's shard by one byte shifts the second tile by
  // one byte, and the regroup preserves it there.
  let doc = scan("f(a) + g(b)")
  let first = first_tile(doc)
  first.span |> should.equal(#(1, 4))
  let edited = replace_content(doc, first, "aa")
  let regrouped = regroup(edited)
  check_partition(regrouped) |> should.equal([])
  locality(doc, regrouped, first.content) |> should.equal([])
  // The second tile is now at +1.
  let second = second_tile(regrouped)
  second.span |> should.equal(#(9, 12))
  tile_text(regrouped, second) |> should.equal("(b)")
}

pub fn locality_reports_a_tile_that_vanished_test() {
  // The locality check is only as good as a violation it can see: a regroup
  // that lost an untouched tile is reported.
  let old = scan("f(a)")
  let lost = Document(text: "f()", tiles: [], openers: [], mismatched: [])
  should.be_true(!list.is_empty(locality(old, lost, #(0, 1))))
}

// --- helpers -------------------------------------------------------------------

fn first_tile(doc: Document) -> Tile {
  let assert Ok(tile) = list.first(flatten(doc))
  tile
}

fn second_tile(doc: Document) -> Tile {
  case list.drop(flatten(doc), 1) {
    [second, ..] -> second
    [] -> panic as "expected at least two tiles"
  }
}
