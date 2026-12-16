//// The kill signal, over the benchmark corpus (P0.4).
////
//// "After one edit, does regrouping restore the tile partition of the whole
//// document (round-trip property over the corpus)?"
////
//// Three sweeps answer it, over every program of the corpus snapshot and
//// every tile of every program:
////
//// 1. `every_corpus_program_has_a_clean_valid_partition_test` - the scan of
////    each program is a valid partition (no violations) and clean (no
////    openers, no mismatches), and each program is CST-representable: the
////    tile layer sits on text weave's lossless CST can render byte for byte.
//// 2. `no_op_edit_preserves_the_partition_over_every_tile_test` - editing a
////    tile's shard to the bytes it already holds leaves the document
////    untouched: the edit plumbing and the regroup are exact.
//// 3. `length_change_edit_regroups_with_locality_over_every_tile_test` -
////    editing a tile's shard by one byte regroups into a valid partition of
////    the new text, and every tile the edit did not touch is still there at
////    its shifted span.
////
//// The snapshot is `corpus_text_snapshot.gleam`, generated from the manifest
//// by `generate/corpus_text_snapshot.sh`.

import eyg/parser/cst
import gleam/int
import gleam/io
import gleam/list
import gleeunit
import gleeunit/should
import tiles/corpus_text_snapshot.{programs}
import tiles/edit.{locality, regroup, replace_content, replace_span}
import tiles/tile.{
  type Document, Brace, Paren, Square, check_partition, content_text, flatten,
  scan, tile_text,
}

pub fn main() {
  gleeunit.main()
}

// --- the sweeps -----------------------------------------------------------------

pub fn every_corpus_program_has_a_clean_valid_partition_test() {
  let clean =
    list.fold(programs, 0, fn(acc, entry) {
      let #(_name, text) = entry
      let doc = scan(text)
      // The partition is valid over the whole document.
      check_partition(doc) |> should.equal([])
      // The corpus is well-formed: no openers, no mismatches.
      doc.openers |> should.equal([])
      doc.mismatched |> should.equal([])
      // The text is representable by the lossless CST (weave M0).
      let assert Ok(_) = cst.parse(text)
      acc + 1
    })
  clean |> should.equal(list.length(programs))
  io.println(
    "tiles partition: "
    <> int.to_string(clean)
    <> " corpus programs, valid partition, clean (no openers, no mismatches),"
    <> " CST-representable",
  )
}

pub fn no_op_edit_preserves_the_partition_over_every_tile_test() {
  let walked =
    list.fold(programs, 0, fn(acc, entry) {
      let #(_name, text) = entry
      let doc = scan(text)
      let walked_here =
        list.fold(flatten(doc), 0, fn(inner_acc, tile) {
          let edited = replace_content(doc, tile, content_text(doc, tile))
          edited |> should.equal(text)
          regroup(edited) |> should.equal(doc)
          inner_acc + 1
        })
      acc + walked_here
    })
  io.println(
    "tiles no-op edit: "
    <> int.to_string(walked)
    <> " tile edits over the corpus, every regroup exact",
  )
  should.be_true(walked > 0)
}

pub fn length_change_edit_regroups_with_locality_over_every_tile_test() {
  let walked =
    list.fold(programs, 0, fn(acc, entry) {
      let #(_name, text) = entry
      let doc = scan(text)
      let walked_here =
        list.fold(flatten(doc), 0, fn(inner_acc, tile) {
          let edited =
            replace_content(doc, tile, content_text(doc, tile) <> " ")
          let regrouped = regroup(edited)
          check_partition(regrouped) |> should.equal([])
          locality(doc, regrouped, tile.content) |> should.equal([])
          inner_acc + 1
        })
      acc + walked_here
    })
  io.println(
    "tiles length-change edit: "
    <> int.to_string(walked)
    <> " tile edits, every regroup a valid partition with locality preserved",
  )
  should.be_true(walked > 0)
}

// --- the demos: an edit, and the incomplete state -------------------------------

pub fn record_edit_demo_test() {
  // small/04_record's record literal is a Brace tile; editing its shard is
  // the tile-layer edit, and the regroup re-partitions the new text.
  let #(_name, text) = find("small/04_record")
  let doc = scan(text)
  io.println("--- demo tile edit: small/04_record ---")
  let record =
    list.find(flatten(doc), fn(tile) {
      case tile.kind {
        Brace -> True
        _ -> False
      }
    })
  let assert Ok(tile) = record
  io.println("before: " <> tile_text(doc, tile))
  let edited = replace_content(doc, tile, "name: \"Bob\", age: 31")
  let regrouped = regroup(edited)
  check_partition(regrouped) |> should.equal([])
  let assert Ok(after) =
    list.find(flatten(regrouped), fn(tile) {
      case tile.kind {
        Brace -> True
        _ -> False
      }
    })
  io.println("after:  " <> tile_text(regrouped, after))
  io.println(regrouped.text)
}

pub fn unmatched_delimiter_demo_test() {
  // Delete one closer from small/01_arith's first call: the partition cannot
  // close, and the openers say exactly where - the tile paradigm's
  // incomplete state, the analogue of the typed holes' `Todo`.
  let #(_name, text) = find("small/01_arith")
  let doc = scan(text)
  io.println(
    "--- demo incomplete state: small/01_arith, one closer deleted ---",
  )
  let assert Ok(tile) = list.first(doc.tiles)
  let closer = #(tile.span.1 - 1, tile.span.1)
  let broken = replace_span(doc, closer, "")
  let regrouped = regroup(broken)
  io.println("text: " <> broken)
  io.println("openers: " <> opener_report(regrouped))
  io.println("mismatched: " <> int.to_string(list.length(regrouped.mismatched)))
  should.be_true(!list.is_empty(regrouped.openers))
  check_partition(regrouped) |> should.equal([])
}

fn opener_report(doc: Document) -> String {
  list.fold(doc.openers, "", fn(acc, opener) {
    acc
    <> "Opener("
    <> kind_name(opener.kind)
    <> " at "
    <> int.to_string(opener.at.0)
    <> ") "
  })
}

fn kind_name(kind) -> String {
  case kind {
    Paren -> "Paren"
    Brace -> "Brace"
    Square -> "Square"
  }
}

// --- helpers -------------------------------------------------------------------

fn find(name: String) -> #(String, String) {
  let assert Ok(found) = list.find(programs, fn(entry) { entry.0 == name })
  found
}
