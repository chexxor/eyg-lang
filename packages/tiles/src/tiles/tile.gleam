//// The tile layer: the document is text, partitioned into delimiter groups.
//// (tylr paradigm, P0.4 - docs/plan/structured-editors/prototypes.md)
////
//// A tile is one delimiter group - a parenthesised, braced or bracketed
//// region - with its shard (the bytes between the delimiters) and the tiles
//// nested inside it. The editing unit is the tile, not the node: an edit
//// replaces text, and regrouping rescans the whole document into tiles.
////
//// The scan is total. It runs over the lexer's token stream - the same
//// stream the lossless CST (weave M0, `eyg/parser/cst`) partitions by span,
//// and it never fails: text with unmatched delimiters is not rejected, its
//// openers are recorded as `Opener`s and its stray closers as `mismatched`
//// entries. That is the tile paradigm's incomplete state - the analogue of
//// the typed-holes prototype's `Todo`: the partition cannot close, and the
//// reader sees exactly where. The corpus programs are also CST-parseable
//// (the corpus test asserts it), so the tile layer sits on text weave can
//// represent - but it does not need the CST to do its work, and an edited
//// document need not parse for the tile layer to say something true about
//// it.
////
//// Spans are byte offsets, the same contract the CST leaves carry. The
//// partition invariants live in `check_partition`: top-level tiles in bounds,
//// ordered and disjoint; every tile's children inside its shard, ordered and
//// disjoint. An empty list of violations is a valid partition of the whole
//// document.

import eyg/parser/lexer
import eyg/parser/token as t
import gleam/bit_array
import gleam/int
import gleam/list

pub type Span =
  #(Int, Int)

pub type Kind {
  Paren
  Brace
  Square
}

/// One delimiter group. `span` covers the whole group including the
/// delimiters; `content` is the shard inside - the bytes between the opener
/// and the closer; `children` are the tiles nested inside the shard, in
/// source order.
pub type Tile {
  Tile(kind: Kind, span: Span, content: Span, children: List(Tile))
}

/// An opener with no closer: the delimiter group the scan entered and never
/// left. The document is text the partition cannot close; `at` is where the
/// reader should look.
pub type Opener {
  Opener(kind: Kind, at: Span)
}

/// A closer whose kind does not match the innermost open group.
pub type Mismatch {
  Mismatch(kind: Kind, at: Span)
}

pub type Document {
  Document(
    text: String,
    tiles: List(Tile),
    openers: List(Opener),
    mismatched: List(Mismatch),
  )
}

/// An innermost-open group waiting for its closer: kind, opener span, the
/// tiles completed inside it so far.
type Entry =
  #(Kind, Span, List(Tile))

/// The scan accumulator: completed top-level tiles, the open-group stack,
/// the stray closers seen so far.
type Acc =
  #(List(Tile), List(Entry), List(Mismatch))

/// Regroup: scan text into its tile partition. Total - any text, parsed or
/// not, yields a document; the invariants live in `check_partition`.
pub fn scan(text: String) -> Document {
  let stream = lexer.lex(text)
  let #(tiles, stack, mismatched) =
    list.fold(stream, #([], [], []), fn(acc, item) {
      let #(token, at) = item
      case token {
        t.LeftParen -> open(Paren, at, acc)
        t.LeftBrace -> open(Brace, at, acc)
        t.LeftSquare -> open(Square, at, acc)
        t.RightParen -> close(Paren, at, acc)
        t.RightBrace -> close(Brace, at, acc)
        t.RightSquare -> close(Square, at, acc)
        _ -> acc
      }
    })
  let openers =
    stack
    |> list.reverse
    |> list.map(fn(entry) {
      let #(kind, open_at, _children) = entry
      Opener(kind:, at: open_at)
    })
  Document(text:, tiles:, openers:, mismatched:)
}

fn open(kind: Kind, at: Span, acc: Acc) -> Acc {
  let #(tiles, stack, mismatched) = acc
  #(tiles, [#(kind, at, []), ..stack], mismatched)
}

fn close(kind: Kind, at: Span, acc: Acc) -> Acc {
  let #(tiles, stack, mismatched) = acc
  case stack {
    [] -> #(tiles, stack, [Mismatch(kind:, at:), ..mismatched])
    [entry, ..rest] -> {
      let #(open_kind, open_at, children) = entry
      case open_kind == kind {
        // A closer whose kind does not match the innermost open group
        // consumes that group: it is not a valid tile, and leaving the
        // opener behind would report a phantom unclosed group the reader
        // can see is closed. The mismatch names the closer and where.
        False -> #(tiles, rest, [Mismatch(kind:, at:), ..mismatched])
        True -> {
          let tile =
            Tile(
              kind: open_kind,
              span: #(open_at.0, at.1),
              content: #(open_at.1, at.0),
              children: children,
            )
          case rest {
            [] -> #(list.append(tiles, [tile]), rest, mismatched)
            // The parent is consumed from `rest`: it stays open, now with
            // this tile among its children. Keeping `..rest` would re-add
            // the parent and duplicate it on the stack.
            [parent, ..grandparents] -> #(
              tiles,
              [grow(parent, tile), ..grandparents],
              mismatched,
            )
          }
        }
      }
    }
  }
}

fn grow(entry: Entry, tile: Tile) -> Entry {
  let #(kind, at, children) = entry
  #(kind, at, list.append(children, [tile]))
}

/// Every tile in the document, pre-order.
pub fn flatten(doc: Document) -> List(Tile) {
  list.flat_map(doc.tiles, go_flat)
}

fn go_flat(tile: Tile) -> List(Tile) {
  [tile, ..list.flat_map(tile.children, go_flat)]
}

/// The shard's text: the bytes between the delimiters.
pub fn content_text(doc: Document, tile: Tile) -> String {
  slice(doc.text, tile.content)
}

/// The whole tile's text: the bytes including the delimiters.
pub fn tile_text(doc: Document, tile: Tile) -> String {
  slice(doc.text, tile.span)
}

fn slice(text: String, span: Span) -> String {
  let bits = bit_array.from_string(text)
  let #(start, end) = span
  case bit_array.slice(bits, start, end - start) {
    Ok(piece) -> {
      let assert Ok(text) = bit_array.to_string(piece)
      text
    }
    // Tile spans come from the scan over this text, so a slice can only be
    // out of bounds if the caller hands a span from another document.
    Error(Nil) -> panic as "tiles: span out of bounds"
  }
}

/// The partition's violations, as reader-facing strings. An empty list is a
/// valid partition of the whole document: every tile in bounds, top-level
/// tiles ordered and disjoint, every tile's children inside its shard,
/// ordered and disjoint.
pub fn check_partition(doc: Document) -> List(String) {
  let len = byte_length(doc.text)
  let top = check_row(doc.tiles, #(0, len), len)
  let nested =
    flatten(doc)
    |> list.flat_map(fn(tile) {
      let violations = check_row(tile.children, tile.content, len)
      list.map(violations, fn(v) {
        "tile at " <> int.to_string(tile.span.0) <> ": " <> v
      })
    })
  list.append(top, nested)
}

fn check_row(tiles: List(Tile), region: Span, len: Int) -> List(String) {
  case tiles {
    [] -> []
    [tile] -> in_bounds(tile, region, len)
    [tile, ..rest] ->
      list.append(
        in_bounds(tile, region, len),
        list.append(
          disjoint(tile, first_tile(rest)),
          check_row(rest, region, len),
        ),
      )
  }
}

fn in_bounds(tile: Tile, region: Span, len: Int) -> List(String) {
  let #(start, end) = tile.span
  let #(region_start, region_end) = region
  case start < region_start || end > region_end || start > end || end > len {
    True -> [
      "tile span "
      <> int.to_string(start)
      <> "-"
      <> int.to_string(end)
      <> " outside region "
      <> int.to_string(region_start)
      <> "-"
      <> int.to_string(region_end),
    ]
    False -> []
  }
}

fn disjoint(tile: Tile, next: Tile) -> List(String) {
  case next.span.0 < tile.span.1 {
    True -> [
      "tiles overlap at "
      <> int.to_string(tile.span.0)
      <> "-"
      <> int.to_string(tile.span.1),
    ]
    False -> []
  }
}

fn first_tile(tiles: List(Tile)) -> Tile {
  let assert Ok(tile) = list.first(tiles)
  tile
}

fn byte_length(text: String) -> Int {
  bit_array.byte_size(bit_array.from_string(text))
}
