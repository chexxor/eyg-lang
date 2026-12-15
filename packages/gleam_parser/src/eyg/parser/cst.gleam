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
//// Every token gets exactly one home. IR spans can overlap - synthesized
//// nodes reuse existing spans (`Variable("$")` takes the field's span in a
//// destructuring let; a desugared record's `Extend` covers the braces) - so
//// a token is claimed by the first branch whose region contains it, in
//// source order, deepest first. `render` then sorts the leaves by byte span
//// and concatenates their slices: `render(parse(text)) == text` is the M0
//// kill-gate property.

import eyg/ir/tree as ir
import eyg/parser/lexer
import eyg/parser/parser
import eyg/parser/token as t
import gleam/bit_array
import gleam/int
import gleam/list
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
  let #(tree, _, claimed) = build(stream, parsed, [])
  // Bytes no branch claimed: trivia outside the program's region (leading
  // or trailing). They are still leaves, still tiled, still rendered.
  let residuals =
    stream
    |> list.filter(fn(item) {
      let #(_, at) = item
      !claimed_span(claimed, at)
    })
    |> list.map(leaf)
  Ok(Cst(text:, nodes: order(list.append(residuals, [tree]))))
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

/// Build the branch for one IR node. `claimed` is the set of token spans
/// already claimed elsewhere in the tree; children are built in source order
/// and thread it, so the first branch whose region contains a token claims
/// it and no other branch ever sees it again. Returns the node, its region,
/// and the claimed set after its subtree.
fn build(
  stream: List(#(t.Token, Span)),
  node: ir.Node(Span),
  claimed: List(Span),
) -> #(Node, Span, List(Span)) {
  let #(_, ir_span) = node
  let children = ir.children(node)
  let #(built, claimed) =
    list.fold(children, #([], claimed), fn(acc, child) {
      let #(nodes, claimed_so_far) = acc
      let #(child_node, child_span, claimed_after) =
        build(stream, child, claimed_so_far)
      #([#(child_node, child_span), ..nodes], claimed_after)
    })
  // The region this node actually covers: the union of its IR span with its
  // children's regions. The parser synthesizes an empty span for a trailing
  // `let`/`extern` whose body ran out (`do_block`, UnexpectEnd), losing the
  // region; the union recovers it from the subtree. Empty spans carry no
  // position, so they are excluded - a synthesized `(0, 0)` must not drag
  // the region down to byte 0.
  let span = repair(ir_span, list.map(built, fn(pair) { pair.1 }))
  // This node's own leaves: stream tokens inside its region that no branch
  // in its subtree claimed (the `let`/`=`/`,`/`{` residuals of the surface
  // form, and the trivia in the gaps).
  let mine_items =
    stream
    |> list.filter(fn(item) {
      let #(_, at) = item
      contains(at, span) && !claimed_span(claimed, at)
    })
  let mine = list.map(mine_items, leaf)
  let branches = list.map(built, fn(pair) { pair.0 })
  let mine_spans =
    list.map(mine_items, fn(item) {
      let #(_, at) = item
      at
    })
  #(
    Branch(node:, children: order(list.append(mine, branches))),
    span,
    list.append(mine_spans, claimed),
  )
}

fn repair(ir_span: Span, child_spans: List(Span)) -> Span {
  list.fold(
    list.filter(child_spans, fn(span) { span.0 != span.1 }),
    ir_span,
    fn(acc, child) {
      let #(start, end) = child
      #(int.min(acc.0, start), int.max(acc.1, end))
    },
  )
}

fn claimed_span(claimed: List(Span), span: Span) -> Bool {
  list.any(claimed, fn(at) { at == span })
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
