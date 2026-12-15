//// Unit tests for the structural selection algebra (weave M1 W1.4). The
//// corpus-level properties - select-to-root then shrink back is the
//// identity, no dead ends - are the gate in `corpus_selection_test.gleam`;
//// these pin the algebra's behaviour on controlled programs.

import eyg/parser/cst
import eyg/parser/selection
import gleam/list
import gleam/option.{None, Some}
import gleam/string

const program = "let x = 5\nx"

fn parsed_program() -> cst.Cst {
  let assert Ok(parsed) = cst.parse(program)
  parsed
}

pub fn root_is_the_empty_path_test() {
  let parsed = parsed_program()
  let paths = selection.all_paths(parsed)
  assert paths != []
  assert list.contains(paths, [])
  // Pre-order: the root is the first path.
  assert list.first(paths) == Ok([])
}

pub fn every_enumerated_path_reaches_a_node_test() {
  let parsed = parsed_program()
  let missing =
    selection.all_paths(parsed)
    |> list.filter(fn(path) { selection.node_at(parsed, path) == None })
  assert missing == []
  let spanless =
    selection.all_paths(parsed)
    |> list.filter(fn(path) { selection.span_at(parsed, path) == None })
  assert spanless == []
}

pub fn bogus_paths_are_none_test() {
  let parsed = parsed_program()
  assert selection.node_at(parsed, [99]) == None
  assert selection.node_at(parsed, [0, 99]) == None
  assert selection.span_at(parsed, [99]) == None
}

pub fn expand_drops_one_index_and_is_total_test() {
  let parsed = parsed_program()
  // expand([]) is the root fixed point ...
  assert selection.expand([]) == []
  // ... and for every path, expand is the path minus its last index: the
  // strict-prefix drop that makes expand total with no dead end.
  let bad =
    selection.all_paths(parsed)
    |> list.filter(fn(path) {
      case path {
        [] -> selection.expand([]) != []
        _ -> selection.expand(path) != list.take(path, list.length(path) - 1)
      }
    })
  assert bad == []
}

pub fn shrink_is_a_leaf_fixed_point_test() {
  let parsed = parsed_program()
  // Every leaf: shrinking at an offset inside the leaf keeps the leaf.
  let moved =
    selection.all_paths(parsed)
    |> list.filter(fn(path) {
      case selection.node_at(parsed, path) {
        Some(cst.Leaf(span: #(start, _), token: _)) ->
          selection.shrink(parsed, path, start) != path
        _ -> False
      }
    })
  assert moved == []
}

pub fn select_at_finds_the_leaf_under_the_cursor_test() {
  let parsed = parsed_program()
  // The `5` in `let x = 5` is a leaf; selecting its first byte lands on
  // that leaf. The slice `5` may match more than one node - a synthesized
  // IR node can reuse the leaf's span - so filter to leaves.
  let paths_with_leaf_5 =
    selection.all_paths(parsed)
    |> list.filter(fn(path) {
      case selection.node_at(parsed, path) {
        Some(cst.Leaf(span: #(start, end), token: _)) ->
          string.slice(program, start, end - start) == "5"
        _ -> False
      }
    })
  assert list.length(paths_with_leaf_5) == 1
  let leaf_path = result_or_fail(list.first(paths_with_leaf_5))
  let assert Some(#(five_start, _)) = selection.span_at(parsed, leaf_path)
  assert selection.select_at(parsed, five_start) == Some(leaf_path)
}

pub fn select_at_is_none_outside_the_document_test() {
  let parsed = parsed_program()
  assert selection.select_at(parsed, -1) == None
  assert selection.select_at(parsed, string.byte_size(program)) == None
}

pub fn enclosing_whole_document_is_a_covering_node_test() {
  let parsed = parsed_program()
  let last = string.byte_size(program) - 1
  // The whole-document range always encloses: the answer is the deepest
  // node whose span holds the whole range - the root, or a synthesized
  // child that reuses the root's span. It is never nothing.
  let assert Some(enclosed) = selection.enclosing(parsed, 0, last)
  let assert Some(#(start, end)) = selection.span_at(parsed, enclosed)
  assert start <= 0
  assert last <= end
}

pub fn enclosing_a_leaf_range_is_the_leaf_test() {
  let parsed = parsed_program()
  // A one-byte range around a leaf's own bytes stays at or below the leaf:
  // the enclosed node's span must contain the whole range.
  let leaf_paths =
    selection.all_paths(parsed)
    |> list.filter(fn(path) {
      case selection.node_at(parsed, path) {
        Some(cst.Leaf(span: _, token: _)) -> True
        _ -> False
      }
    })
  assert leaf_paths != []
  let bad =
    list.filter(leaf_paths, fn(path) {
      leaf_range_enclosed(parsed, path) == False
    })
  assert bad == []
}

fn leaf_range_enclosed(parsed: cst.Cst, path: selection.Path) -> Bool {
  case selection.span_at(parsed, path) {
    Some(#(start, end)) ->
      case start < end {
        // An empty leaf holds no byte: nothing to enclose, nothing to fail.
        False -> True
        True ->
          case selection.enclosing(parsed, start, end - 1) {
            Some(enclosed) ->
              case selection.span_at(parsed, enclosed) {
                Some(#(enclosed_start, enclosed_end)) ->
                  enclosed_start <= start && end - 1 <= enclosed_end
                None -> False
              }
            None -> False
          }
      }
    None -> False
  }
}

fn result_or_fail(value: Result(a, Nil)) -> a {
  let assert Ok(inner) = value
  inner
}
