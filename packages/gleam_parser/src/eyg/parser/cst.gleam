//// A lossless concrete syntax tree for `.eyg` (weave M0,
//// docs/plan/structured-editors/weave.md).
////
//// Two commitments make it lossless:
////
//// 1. **Structure from the existing grammar.** One `Branch` per IR node,
////    built with `ir.children`, so there is no second grammar to drift from
////    `parser.block`. Trivia (whitespace, comments) has a home: it is a
////    `Leaf` attached to a branch.
////
//// 2. **Rendering slices the original bytes.** The lexer decodes string
////    escapes into token payloads, so a token's payload is not its source
////    text (W0.1, `roundtrip_test`). Every leaf carries the exact byte span
////    it occupies, and `render` slices the original text by those spans -
////    never `token.to_string`.
////
//// Every token gets exactly one home. The stream is partitioned top-down:
//// each branch hands the tokens inside each child's span to that child, in
//// source order, and keeps the rest. A token inside two sibling spans (IR
//// spans can overlap - synthesized nodes reuse spans) goes to the first
//// sibling, so no token is ever claimed twice. `render` then sorts the leaves
//// by byte span and concatenates their slices: `render(parse(text)) == text`
//// is the M0 kill-gate property.

import eyg/ir/tree as ir
import eyg/parser/lexer
import eyg/parser/parser
import eyg/parser/token as t
import gleam/bit_array
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order, Eq}
import gleam/result

pub type Span =
  #(Int, Int)

pub type Node {
  /// One token of the stream - grammar or trivia - at its exact byte span.
  Leaf(span: Span, token: t.Token)
  /// One IR node mirrored, with its surface children in source order.
  Branch(node: ir.Node(Span), children: List(Node))
}

pub type Cst {
  Cst(text: String, nodes: List(Node))
}

/// Parse `.eyg` text into a lossless CST. The grammar is the existing
/// `parser.block` run on the trivia-dropped stream; the trivia is then
/// re-attached by span containment. Parse failure (any `parser.Reason`)
/// means no CST: malformed input is a diagnostic concern (M1), not a
/// round-trip input.
pub fn parse(text: String) -> Result(Cst, parser.Reason) {
  let stream = lexer.lex(text)
  let grammar =
    stream
    |> t.drop_whitespace()
    |> t.drop_comments()
  use #(parsed, remaining) <- result.try(parser.block(grammar, []))
  // `block` can succeed with tokens left over; those tokens would have no
  // home in the tree, so the CST refuses them the way `all_from_string` does.
  use _ <- result.try(case remaining {
    [] -> Ok(Nil)
    [#(token, at), ..] -> Error(parser.TrailingTokens(token, at))
  })
  // The whole stream is the root's input. Whatever no branch claims - the
  // root's own surface tokens and any leading/trailing trivia outside the
  // program's region - becomes a leaf of the root, so nothing is dropped.
  let tree = build(stream, parsed)
  Ok(Cst(text:, nodes: [tree]))
}

/// Render a CST back to its source text, byte for byte: collect every leaf
/// span, sort by byte position, slice the original text. The leaves tile the
/// input by construction, so equality with the input proves the tiling: no
/// byte lost (gaps), none duplicated (overlaps), none re-encoded from a
/// decoded payload (the W0.1 escape hole).
pub fn render(cst: Cst) -> String {
  let bits = bit_array.from_string(cst.text)
  let sorted =
    cst.nodes
    |> collect_leaves([])
    |> list.sort(span_order)
  let joined =
    list.fold(sorted, <<>>, fn(acc, leaf_span) {
      let #(start, end) = leaf_span
      case bit_array.slice(bits, start, end - start) {
        Ok(piece) -> bit_array.append(acc, piece)
        Error(Nil) -> panic as "weave cst: leaf span out of bounds"
      }
    })
  case bit_array.to_string(joined) {
    Ok(text) -> text
    // Spans come from the lexer's byte boundaries, so a slice can only cut
    // a grapheme if the stream tiling itself broke - the W0.1 invariant.
    Error(Nil) -> panic as "weave cst: leaf span cut a utf8 grapheme"
  }
}

/// The IR this CST was parsed from: the root branch's node, which carries the
/// whole expression tree (children are nested in it). The `cst -> ir`
/// direction; the `ir -> cst` direction is the surgical-edit path (it must
/// preserve the original trivia, which bare IR cannot), so it lands with M1.
pub fn to_ir(cst: Cst) -> Option(ir.Node(Span)) {
  case cst.nodes {
    [Branch(node:, children: _)] -> Some(node)
    _ -> None
  }
}

fn span_order(a: Span, b: Span) -> Order {
  case int.compare(a.0, b.0) {
    Eq -> int.compare(a.1, b.1)
    other -> other
  }
}

fn collect_leaves(nodes: List(Node), acc: List(Span)) -> List(Span) {
  case nodes {
    [] -> acc
    [Leaf(span:, token: _), ..rest] -> collect_leaves(rest, [span, ..acc])
    [Branch(node: _, children: children), ..rest] ->
      collect_leaves(list.append(children, rest), acc)
  }
}

/// Build the branch for one IR node from the stream tokens that belong to its
/// region. Each child takes the tokens inside its span (first sibling wins, so
/// overlapping spans never double-claim); the tokens no child takes are this
/// branch's own leaves. At the root those leftovers include any trivia outside
/// the program's region, which is why nothing is ever dropped.
fn build(stream: List(#(t.Token, Span)), node: ir.Node(Span)) -> Node {
  let children = ir.children(node)
  let #(branches, remaining) =
    list.fold(children, #([], stream), fn(acc, child) {
      let #(nodes, rest) = acc
      let #(_, child_span) = child
      let #(substream, rest) = claim(rest, child_span)
      #([build(substream, child), ..nodes], rest)
    })
  let mine = list.map(remaining, leaf)
  Branch(node:, children: order(list.append(mine, branches)))
}

/// Partition `stream` into the items contained in `span` and the rest, in one
/// pass. Both lists keep stream order, so the partition is exactly the one the
/// pair of filters it replaces produced (weave W1.3: those two full passes per
/// child were the per-keystroke bottleneck on the large corpus tier). Token
/// starts are non-decreasing, so once a token starts after the span ends no
/// later token can be inside it either: the untouched tail is all unclaimed
/// and the scan stops there.
fn claim(
  stream: List(#(t.Token, Span)),
  span: Span,
) -> #(List(#(t.Token, Span)), List(#(t.Token, Span))) {
  let #(_, span_end) = span
  case stream {
    [] -> #([], [])
    [item, ..tail] -> {
      let #(_, at) = item
      case at.0 > span_end {
        True -> #([], [item, ..tail])
        False ->
          case contains(at, span) {
            True -> {
              let #(yes, no) = claim(tail, span)
              #([item, ..yes], no)
            }
            False -> {
              let #(yes, no) = claim(tail, span)
              #(yes, [item, ..no])
            }
          }
      }
    }
  }
}

fn leaf(item: #(t.Token, Span)) -> Node {
  let #(token, at) = item
  Leaf(span: at, token:)
}

fn order(nodes: List(Node)) -> List(Node) {
  list.sort(nodes, fn(a, b) {
    case int.compare(node_span(a).0, node_span(b).0) {
      Eq -> int.compare(node_span(a).1, node_span(b).1)
      other -> other
    }
  })
}

fn node_span(node: Node) -> Span {
  case node {
    Leaf(span:, token: _) -> span
    Branch(node: #(_, span), children: _) -> span
  }
}

fn contains(inner: Span, outer: Span) -> Bool {
  let #(i_start, i_end) = inner
  let #(o_start, o_end) = outer
  o_start <= i_start && i_end <= o_end
}
