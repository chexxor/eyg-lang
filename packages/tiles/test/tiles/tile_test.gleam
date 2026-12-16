//// The tile scan's semantics, on hand-built text.
////
//// Every scan result here is also checked against `check_partition`: the
//// partition invariants are the tile layer's contract, and the corpus sweep
//// in `corpus_test` holds them over the benchmark programs.

import gleam/list
import gleeunit
import gleeunit/should
import tiles/tile.{
  Brace, Document, Paren, Square, Tile, check_partition, content_text, flatten,
  scan, tile_text,
}

pub fn main() {
  gleeunit.main()
}

pub fn a_paren_group_is_one_tile_test() {
  let doc = scan("f(a)")
  check_partition(doc) |> should.equal([])
  doc.openers |> should.equal([])
  doc.mismatched |> should.equal([])
  case doc.tiles {
    [only] -> {
      only.kind |> should.equal(Paren)
      only.span |> should.equal(#(1, 4))
      only.content |> should.equal(#(2, 3))
      only.children |> should.equal([])
      content_text(doc, only) |> should.equal("a")
      tile_text(doc, only) |> should.equal("(a)")
    }
    _ -> should.fail()
  }
}

pub fn nested_groups_nest_test() {
  let doc = scan("f((a))")
  check_partition(doc) |> should.equal([])
  case doc.tiles {
    [outer] -> {
      list.length(outer.children) |> should.equal(1)
      case outer.children {
        [inner] -> {
          inner.span |> should.equal(#(2, 5))
          inner.content |> should.equal(#(3, 4))
          content_text(doc, inner) |> should.equal("a")
        }
        _ -> should.fail()
      }
    }
    _ -> should.fail()
  }
}

pub fn mixed_delimiters_nest_by_containment_test() {
  let doc = scan("(a [b] {c})")
  check_partition(doc) |> should.equal([])
  case doc.tiles {
    [outer] -> {
      outer.kind |> should.equal(Paren)
      list.length(outer.children) |> should.equal(2)
      case outer.children {
        [square, brace] -> {
          square.kind |> should.equal(Square)
          brace.kind |> should.equal(Brace)
        }
        _ -> should.fail()
      }
    }
    _ -> should.fail()
  }
}

pub fn an_empty_group_has_an_empty_shard_test() {
  let doc = scan("()")
  check_partition(doc) |> should.equal([])
  case doc.tiles {
    [only] -> {
      only.content |> should.equal(#(1, 1))
      content_text(doc, only) |> should.equal("")
    }
    _ -> should.fail()
  }
}

pub fn delimiters_inside_strings_and_comments_are_not_tiles_test() {
  // The lexer decodes a string to one token and a comment to one token, so
  // the bytes inside them are never scanned as delimiters.
  let doc = scan("let s = \" ( \" // f(")
  check_partition(doc) |> should.equal([])
  doc.tiles |> should.equal([])
  doc.openers |> should.equal([])
}

pub fn an_unclosed_group_is_an_opener_not_a_tile_test() {
  // The tile paradigm's incomplete state: the partition cannot close, and
  // the reader sees exactly where the opener is.
  let doc = scan("f(a")
  check_partition(doc) |> should.equal([])
  doc.tiles |> should.equal([])
  case doc.openers {
    [only] -> {
      only.kind |> should.equal(Paren)
      only.at |> should.equal(#(1, 2))
    }
    _ -> should.fail()
  }
}

pub fn a_stray_closer_is_a_mismatch_test() {
  let doc = scan("a)")
  check_partition(doc) |> should.equal([])
  doc.tiles |> should.equal([])
  case doc.mismatched {
    [only] -> {
      only.kind |> should.equal(Paren)
      only.at |> should.equal(#(1, 2))
    }
    _ -> should.fail()
  }
}

pub fn a_mismatched_kind_is_a_mismatch_test() {
  let doc = scan("(a}")
  check_partition(doc) |> should.equal([])
  doc.tiles |> should.equal([])
  doc.openers |> should.equal([])
  list.length(doc.mismatched) |> should.equal(1)
}

pub fn flatten_is_pre_order_test() {
  let doc = scan("(a (b) [c])")
  let tiles = flatten(doc)
  list.length(tiles) |> should.equal(3)
  case tiles {
    [outer, inner, square] -> {
      outer.kind |> should.equal(Paren)
      inner.kind |> should.equal(Paren)
      square.kind |> should.equal(Square)
    }
    _ -> should.fail()
  }
}

pub fn check_partition_catches_an_overlap_test() {
  // The checker is only as good as a violation it can see: a hand-built
  // document whose tiles overlap is reported.
  let broken =
    Document(
      text: "((a))",
      tiles: [
        Tile(kind: Paren, span: #(0, 5), content: #(1, 4), children: []),
        Tile(kind: Paren, span: #(1, 4), content: #(2, 3), children: []),
      ],
      openers: [],
      mismatched: [],
    )
  should.be_true(!list.is_empty(check_partition(broken)))
}
