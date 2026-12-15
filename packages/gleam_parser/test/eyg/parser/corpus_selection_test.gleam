//// The W1.4 gate (weave M1): the structural selection algebra over the
//// benchmark corpus. From docs/plan/structured-editors/weave.md W1.4:
//// "Gate: property tests on the corpus - select-to-root then shrink back is
//// the identity; no dead ends."
////
//// What "identity" means on this tree is a finding of its own. The IR spans
//// are synthesized: a node's first child often starts at the same byte as
//// the parent, and sibling spans can overlap (the M0 finding: synthesized
//// nodes reuse spans, trailing-let orphans hoist). So "select at the node's
//// own first byte returns that node" cannot hold for every node - the
//// position is genuinely ambiguous where spans nest or overlap. The test
//// asserts the properties that DO hold, in the trunk's terms
//// (navigation-spec.md), and measures the reachability loss:
////
//// - I2's path round trip becomes the **anchored round trip**: for every
////   offset o, `select_at(o)` lands on a node r whose span covers o;
////   expanding r to the root and shrinking back from the root at the same
////   anchor returns r - the position-defined selection is a fixed point of
////   up-then-down. (The per-node identity is measured separately: a node is
////   own-start-reachable when `select_at(p.span.0) == p`.)
//// - the total commands with fixed points at the ends (I6 shape): `expand`
////   is the strict prefix drop with the root as its fixed point, `shrink`
////   is a fixed point at the leaf it lands on, `select_at` is `None`
////   exactly outside the document, and the whole-document range always
////   encloses.
////
//// The corpus snapshot is the live `editors/corpus` at generation time.

import eyg/parser/corpus_snapshot
import eyg/parser/cst
import eyg/parser/selection
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should

/// The depth cap for the iterated-shrink agreement check: a chain from the
/// root costs O(depth) shrink calls, each O(depth) - bounded so the large
/// tier stays inside the test budget. Anchors deeper than the cap are
/// counted as skipped, not silently dropped.
const chain_cap = 64

pub fn corpus_selection_properties_test() {
  let total = list.length(corpus_snapshot.corpus)
  let results = list.map(corpus_snapshot.corpus, check_program)

  let failures = list.flatten(list.map(results, fn(result) { result.0 }))
  let nodes = list.fold(results, 0, fn(acc, result) { int.add(acc, result.1) })
  let empty_spans =
    list.fold(results, 0, fn(acc, result) { int.add(acc, result.2) })
  let reachable =
    list.fold(results, 0, fn(acc, result) { int.add(acc, result.3) })
  let chain_skipped =
    list.fold(results, 0, fn(acc, result) { int.add(acc, result.4) })
  let full_reach =
    list.fold(results, 0, fn(acc, result) { int.add(acc, result.5) })
  let strict_programs =
    results
    |> list.filter(fn(result) { result.0 == [] })
    |> list.length

  // Evidence: the anchored round trip and the no-dead-ends properties over
  // the whole corpus, plus the reachability measurement that quantifies the
  // M0 nesting-degradation finding for selection.
  io.println(
    "weave W1.4 selection: "
    <> int.to_string(strict_programs)
    <> "/"
    <> int.to_string(total)
    <> " programs hold every property, "
    <> int.to_string(nodes)
    <> " nodes, "
    <> int.to_string(empty_spans)
    <> " empty-span (unselectable), "
    <> int.to_string(reachable)
    <> " of "
    <> int.to_string(nodes)
    <> " nodes own-start-reachable, "
    <> int.to_string(full_reach)
    <> " reachable from some byte, "
    <> int.to_string(chain_skipped)
    <> " chain checks over the depth cap",
  )
  // The counterexamples, if any, by name - a failure here is a finding to
  // record in weave.md, not something to work around silently.
  list.take(failures, 10)
  |> list.each(io.println)

  failures |> should.equal([])
  total |> should.equal(30)
}

/// One corpus program: #(failure labels, nodes, empty spans, own-start
/// reachable nodes, chain checks over the cap, nodes reachable from some
/// byte).
fn check_program(
  entry: corpus_snapshot.Entry,
) -> #(List(String), Int, Int, Int, Int, Int) {
  case cst.parse(entry.text) {
    Error(_) -> {
      #([entry.path <> ": parse failure"], 0, 0, 0, 0, 0)
    }
    Ok(parsed) -> {
      let paths = selection.all_paths(parsed)
      let nodes = list.length(paths)

      // P1 - every enumerated path reaches a node: enumeration and the
      // walk agree (a dangling path would mean the two disagree).
      let dangling =
        list.filter(paths, fn(path) { selection.node_at(parsed, path) == None })
        |> list.map(fn(path) { entry.path <> " " <> path_label(path) })

      // P2 - no dead ends up: expand is total, the root is its own parent,
      // and every other path grows down by exactly one index. Iterating
      // expand therefore reaches the root in depth(p) steps, never stuck.
      let stuck_up =
        list.filter(paths, fn(path) {
          case path {
            [] -> selection.expand([]) != []
            _ ->
              selection.expand(path) != list.take(path, list.length(path) - 1)
          }
        })
        |> list.map(fn(path) { entry.path <> " " <> path_label(path) })

      // The anchors: every node that holds a byte. Empty-span nodes (the
      // synthesized trailing-let nodes of the M0 finding) hold no byte, so
      // no position can select them; they are counted, excluded, recorded.
      let nonempty =
        list.filter(paths, fn(path) {
          case selection.span_at(parsed, path) {
            Some(#(start, end)) -> start < end
            None -> False
          }
        })
      let empty_spans = nodes - list.length(nonempty)
      let anchors =
        list.filter_map(nonempty, fn(path) {
          case selection.span_at(parsed, path) {
            Some(#(start, _)) -> Ok(start)
            None -> Error(Nil)
          }
        })

      // P3 - the anchored round trip and the landing coverage: every anchor
      // lands on a node that covers it, and the landing is a fixed point of
      // shrink at the same anchor.
      let landing_failures =
        list.filter(anchors, fn(offset) {
          case selection.select_at(parsed, offset) {
            None -> True
            Some(reached) ->
              case selection.span_at(parsed, reached) {
                Some(#(start, end)) ->
                  start <= offset
                  && offset < end
                  && selection.shrink(parsed, reached, offset) != reached
                None -> True
              }
          }
        })
        |> list.map(fn(offset) {
          entry.path <> " anchor(" <> int.to_string(offset) <> ")"
        })

      // P4 - the two APIs agree: iterating shrink from the root at the
      // anchor re-runs the anchored round trip and returns the same landing.
      // Capped at chain_cap steps so the large tier stays bounded; anchors
      // whose landing is deeper than the cap are skipped, and the skips are
      // counted, not hidden.
      let chain_pairs =
        list.filter_map(anchors, fn(offset) {
          case selection.select_at(parsed, offset) {
            None -> Error(Nil)
            Some(reached) -> Ok(#(offset, reached))
          }
        })
      let chain_ends =
        list.filter_map(chain_pairs, fn(pair) {
          let #(offset, reached) = pair
          case list.length(reached) <= chain_cap {
            True ->
              Ok(#(
                offset,
                reached,
                shrink_chain(parsed, [], offset, chain_cap + 1),
              ))
            False -> Error(Nil)
          }
        })
      let chain_failures =
        list.filter(chain_ends, fn(triple) {
          case triple {
            #(_offset, reached, end) -> end != reached
          }
        })
        |> list.map(fn(triple) {
          case triple {
            #(offset, reached, end) ->
              entry.path
              <> " anchor("
              <> int.to_string(offset)
              <> ") chain->"
              <> path_label(end)
              <> " want "
              <> path_label(reached)
          }
        })
      let chain_skipped = list.length(anchors) - list.length(chain_ends)

      // The reachability measurement: a node is own-start-reachable when
      // selecting at its own first byte lands on it. The loss against the
      // node count is the M0 nesting-degradation finding, quantified.
      let reachable =
        list.length(
          list.filter(nonempty, fn(path) {
            case selection.span_at(parsed, path) {
              Some(#(start, _)) ->
                selection.select_at(parsed, start) == Some(path)
              None -> False
            }
          }),
        )

      // P5 - the position domain: out-of-range offsets select nothing, the
      // whole-document range always encloses (the root, at worst).
      let text_length = string.byte_size(entry.text)
      let range_failures = {
        case
          selection.select_at(parsed, -1) == None,
          selection.select_at(parsed, text_length) == None,
          selection.enclosing(parsed, 0, text_length - 1)
        {
          True, True, Some(_) -> []
          True, True, None -> [entry.path <> ": enclosing found nothing"]
          True, False, _ -> [entry.path <> ": select_at accepted len"]
          False, _, _ -> [entry.path <> ": select_at accepted -1"]
        }
      }

      // The full reachability sweep: which nodes does some byte of the
      // document land on? The own-start measurement is the lower bound; the
      // sweep is the whole reachable set under the anchored descent. Every
      // byte is an anchor, so this is the costliest property here - bounded
      // by the corpus size (65 KB total at generation time).
      let full_reach =
        int.range(from: 0, to: text_length, with: [], run: fn(acc, offset) {
          case selection.select_at(parsed, offset) {
            Some(path) -> list.prepend(acc, path)
            None -> acc
          }
        })
        |> list.unique
        |> list.length

      let failures =
        list.append(dangling, stuck_up)
        |> list.append(landing_failures)
        |> list.append(chain_failures)
        |> list.append(range_failures)
      #(failures, nodes, empty_spans, reachable, chain_skipped, full_reach)
    }
  }
}

/// Iterate `shrink` from the root at the anchor, up to `cap` steps. The
/// chain stops when shrink is a fixed point; the cap keeps the deep tier
/// bounded, and a chain that hits the cap is a skip, not a failure.
fn shrink_chain(
  parsed: cst.Cst,
  path: selection.Path,
  offset: Int,
  cap: Int,
) -> selection.Path {
  case cap {
    0 -> path
    _ -> {
      let next = selection.shrink(parsed, path, offset)
      case next == path {
        True -> path
        False -> shrink_chain(parsed, next, offset, cap - 1)
      }
    }
  }
}

fn path_label(path: selection.Path) -> String {
  case path {
    [] -> "root"
    _ -> "[" <> string.join(list.map(path, int.to_string), with: "->") <> "]"
  }
}
