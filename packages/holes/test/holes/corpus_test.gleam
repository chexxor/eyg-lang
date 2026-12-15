//// The kill signal, over the benchmark corpus (P0.3).
////
//// "Is every intermediate editing state a legal IR term, and does the
//// checker classify each one (complete vs incomplete) without a new pass?"
////
//// Two sweeps answer it, because the two halves cost different things:
////
//// 1. `legality_and_round_trips_over_every_position_test` - every program,
////    every position: abstracting a term and filling it back (or splitting
////    and refilling the scaffold) restores the document exactly, the hole
////    counts move by exactly what the operation means, and abstracting a
////    hole is refused. Every intermediate state is an `ir.Node`, which is
////    what "a legal IR term" means; no inference runs here, so every
////    position of every program is covered.
//// 2. `checker_classifies_every_intermediate_state_test` - the checker runs
////    over the intermediate states: exhaustively over every position of the
////    small and medium classes (the feature-complete set, hole program
////    included) and over every position of the realistic class (whose
////    imports stop inference with a `Lookup`, so the run is short), and at
////    a stride over the large class (deep chains of a few thousand
////    positions, where a full sweep is quadratic). The invariant wherever
////    the checker finishes: its `Todo` reports are exactly the document's
////    holes, and no error appears or disappears that the operation did not
////    put there.
////
//// The snapshot is `corpus_snapshot.gleam`, generated from the manifest by
//// `generate/corpus_snapshot.sh`.

import eyg/ir/dag_json
import eyg/ir/tree as ir
import eyg/parser
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import gleeunit
import gleeunit/should
import holes/classify
import holes/corpus_snapshot.{programs}
import holes/document
import holes/render

pub fn main() {
  gleeunit.main()
}

/// The stride of the classification sweep over the large class. The large
/// programs are deep chains (two to three thousand positions each); a full
/// classification sweep is quadratic in positions, and the exhaustive
/// coverage of the small and medium classes already carries the signal.
const large_stride = 32

// --- the sweeps -----------------------------------------------------------------

pub fn every_corpus_program_decodes_test() {
  let decoded =
    list.fold(programs, 0, fn(acc, entry) {
      let #(_name, json) = entry
      let assert Ok(_) = decode(json)
      acc + 1
    })
  decoded |> should.equal(list.length(programs))
}

pub fn legality_and_round_trips_over_every_position_test() {
  let #(abstracts, splits) =
    list.fold(programs, #(0, 0), fn(acc, entry) {
      let #(walked_abstracts, walked_splits) = walk_round_trips(entry)
      let #(total_abstracts, total_splits) = acc
      #(total_abstracts + walked_abstracts, total_splits + walked_splits)
    })
  io.println(
    "holes legality: "
    <> int.to_string(abstracts)
    <> " abstract/fill round trips, "
    <> int.to_string(splits)
    <> " split/refill round trips over every position of "
    <> int.to_string(list.length(programs))
    <> " corpus programs",
  )
  // The sweep ran: the corpus is not empty and every program has a root.
  should.be_true(abstracts > 0)
  should.be_true(splits > 0)
}

pub fn checker_classifies_every_intermediate_state_test() {
  let #(classified, boundaries) =
    list.fold(programs, #(0, 0), fn(acc, entry) {
      let #(walked, walked_boundaries) = walk_classification(entry)
      let #(total, total_boundaries) = acc
      #(total + walked, total_boundaries + walked_boundaries)
    })
  io.println(
    "holes classification: "
    <> int.to_string(classified)
    <> " intermediate states classified by the checker (Todo reports exactly"
    <> " the holes), "
    <> int.to_string(boundaries)
    <> " Lookup boundaries",
  )
  should.be_true(classified > 0)
}

pub fn realistic_programs_are_the_lookup_boundary_test() {
  let realistic =
    list.filter(programs, fn(entry) {
      string.starts_with(entry.0, "realistic/")
    })
  list.length(realistic) |> should.equal(3)
  list.each(realistic, fn(entry) {
    let #(_name, json) = entry
    let assert Ok(doc) = decode(json)
    // The pure context cannot resolve the import: the analysis stops with a
    // Lookup. Recorded as the boundary, not a failure.
    case classify.classify(doc) {
      Error(_) -> Nil
      Ok(_) -> should.fail()
    }
  })
  io.println(
    "realistic programs: "
    <> int.to_string(list.length(realistic))
    <> " Lookup boundaries (imports the pure context cannot resolve)",
  )
}

// --- the demos: one program per operation --------------------------------------

pub fn corpus_hole_program_demo_test() {
  // small/09_hole is the corpus's own hole program: a vacant hole through a
  // lambda. Fill the hole with the lambda's parameter; the document goes from
  // incomplete to complete, and the checker says so.
  let #(_name, json) = find("small/09_hole")
  let doc = decode_assert(json)
  io.println("--- demo fill: small/09_hole ---")
  io.println(render.render(doc))
  let assert Ok(before) = classify.classify(doc)
  io.println(
    "before: holes="
    <> int.to_string(list.length(before.holes))
    <> " errors="
    <> int.to_string(list.length(before.errors)),
  )
  list.length(before.holes) |> should.equal(1)
  // The hole is the lambda body: Let(unfinished, Lambda(x, Vacant), ...).
  let assert Ok(filled) = document.fill(doc, [0, 0], ir.variable("x"))
  io.println(render.render(filled))
  let assert Ok(after) = classify.classify(filled)
  io.println(
    "after fill: holes="
    <> int.to_string(list.length(after.holes))
    <> " errors="
    <> int.to_string(list.length(after.errors)),
  )
  list.length(after.holes) |> should.equal(0)
  list.length(after.errors) |> should.equal(0)
}

pub fn abstract_demo_test() {
  // Abstract the argument of a call: the term leaves the position into a hole
  // and comes back as a snippet; the document is incomplete but not erroneous.
  let int_add = #(ir.Builtin("int_add"), Nil)
  let doc =
    ir.let_(
      "x",
      ir.integer(5),
      ir.let_(
        "y",
        ir.apply(ir.apply(int_add, ir.variable("x")), ir.integer(3)),
        ir.variable("y"),
      ),
    )
  io.println("--- demo abstract: the argument of !int_add(x, 3) ---")
  let assert Ok(#(abstracted, snippet)) = document.abstract(doc, [1, 0, 1])
  io.println(render.render(abstracted))
  let assert Ok(summary) = classify.classify(abstracted)
  io.println(
    "after abstract: holes="
    <> int.to_string(list.length(summary.holes))
    <> " errors="
    <> int.to_string(list.length(summary.errors)),
  )
  list.length(summary.holes) |> should.equal(1)
  list.length(summary.errors) |> should.equal(0)
  let assert Ok(restored) = document.fill(abstracted, [1, 0, 1], snippet)
  restored |> should.equal(doc)
}

pub fn split_demo_test() {
  // Split the call: the shape stays, the contents become holes - the scaffold
  // of the term. Filling each hole with the snippet's matching piece restores
  // the document.
  let int_add = #(ir.Builtin("int_add"), Nil)
  let doc =
    ir.let_(
      "x",
      ir.integer(5),
      ir.let_(
        "y",
        ir.apply(ir.apply(int_add, ir.variable("x")), ir.integer(3)),
        ir.variable("y"),
      ),
    )
  io.println("--- demo split: the call !int_add(x, 3) ---")
  let assert Ok(#(split_doc, snippet)) = document.split(doc, [1, 0])
  io.println(render.render(split_doc))
  let assert Ok(summary) = classify.classify(split_doc)
  io.println(
    "after split: holes="
    <> int.to_string(list.length(summary.holes))
    <> " errors="
    <> int.to_string(list.length(summary.errors)),
  )
  list.length(summary.holes) |> should.equal(2)
  list.length(summary.errors) |> should.equal(0)
  let pieces = document.children(snippet)
  let assert Ok(filled) =
    document.fill(split_doc, [1, 0, 0], list_at(pieces, 0))
  let assert Ok(filled) = document.fill(filled, [1, 0, 1], list_at(pieces, 1))
  filled |> should.equal(doc)
}

pub fn text_entry_and_declared_hole_demo_test() {
  // The editor's entry surface is text: parse -> IR -> edit -> classify. And
  // the declared-hole form: a `Vacant` bound to a name is filled by name -
  // the mechanism the checker's extern-declaration table names.
  let assert Ok(spanned) = parser.all_from_string("let x = todo\nx")
  let doc = ir.map_annotation(spanned, fn(_span) { Nil })
  io.println("--- demo declared hole: let x = todo ---")
  let assert Ok(before) = classify.classify(doc)
  io.println(
    "before: holes="
    <> int.to_string(list.length(before.holes))
    <> " errors="
    <> int.to_string(list.length(before.errors)),
  )
  list.length(before.holes) |> should.equal(1)
  let filled = document.fill_by_name(doc, "x", ir.integer(5))
  io.println(render.render(filled))
  let assert Ok(after) = classify.classify(filled)
  io.println(
    "after fill_by_name: holes="
    <> int.to_string(list.length(after.holes))
    <> " errors="
    <> int.to_string(list.length(after.errors)),
  )
  list.length(after.holes) |> should.equal(0)
  list.length(after.errors) |> should.equal(0)
}

// --- the walks ------------------------------------------------------------------

/// Walk one program with no inference: every position, both round trips, the
/// hole-count invariants. Returns the number of round trips of each kind.
fn walk_round_trips(entry: #(String, String)) -> #(Int, Int) {
  let #(_name, json) = entry
  let doc = decode_assert(json)
  let base_holes = document.count_holes(doc)

  let abstracts =
    list.fold(document.all_paths(doc), 0, fn(acc, path) {
      let assert Ok(at) = document.node_at(doc, path)
      case at {
        // Abstracting a hole is refused - the operation's contract, witnessed
        // at every hole position of the corpus.
        #(ir.Vacant, _) -> {
          document.abstract(doc, path)
          |> should.equal(Error(document.AlreadyAHole))
          acc
        }
        _ -> {
          let under = document.count_holes(at)
          let assert Ok(#(abstracted, snippet)) = document.abstract(doc, path)
          // The abstracted subtree's holes are replaced by the one new hole.
          document.count_holes(abstracted)
          |> should.equal(base_holes - under + 1)
          let assert Ok(restored) = document.fill(abstracted, path, snippet)
          restored |> should.equal(doc)
          acc + 1
        }
      }
    })

  let splits =
    list.fold(structural_paths(doc), 0, fn(acc, path) {
      let assert Ok(at) = document.node_at(doc, path)
      let under = document.count_holes(at)
      let assert Ok(#(split_doc, snippet)) = document.split(doc, path)
      let kids = document.children(snippet)
      // The subtree under the split is replaced by the constructor's scaffold.
      document.count_holes(split_doc)
      |> should.equal(base_holes - under + list.length(kids))
      let assert Ok(refilled) = refill(path, kids, 0, Ok(split_doc))
      refilled |> should.equal(doc)
      acc + 1
    })

  #(abstracts, splits)
}

/// Walk one program with the checker: at every position the sweep schedules,
/// classify the abstract state and the split state. The invariant wherever
/// the checker finishes: its `Todo` reports are exactly the document's holes.
/// For the pure classes, no error appears or disappears that the operation did
/// not put there. A `Lookup` (a realistic program's import) is a boundary,
/// not a violation. Returns #(classified states, Lookup boundaries).
fn walk_classification(entry: #(String, String)) -> #(Int, Int) {
  let #(name, json) = entry
  let doc = decode_assert(json)
  let base_holes = document.count_holes(doc)
  let base_class = classify.classify(doc)
  let pure = case base_class {
    Ok(_) -> True
    Error(_) -> False
  }
  let base_errors = case base_class {
    Ok(summary) -> list.length(summary.errors)
    Error(_) -> 0
  }
  // Baseline datum: the checker's hole reports are exactly the document's
  // holes - the classification needs no editor-side knowledge.
  case base_class {
    Ok(summary) -> list.length(summary.holes) |> should.equal(base_holes)
    Error(_) -> Nil
  }

  // The fold carries the pre-order position index, so the large class can be
  // swept at a stride without enumerating the paths twice.
  let #(classified, boundaries, _index) =
    list.fold(document.all_paths(doc), #(0, 0, 0), fn(acc, path) {
      let #(walked, walked_boundaries, index) = acc
      case is_scheduled(name, index) {
        False -> #(walked, walked_boundaries, index + 1)
        True -> {
          let assert Ok(at) = document.node_at(doc, path)
          case at {
            #(ir.Vacant, _) -> #(walked, walked_boundaries, index + 1)
            _ -> {
              let under = document.count_holes(at)
              // The abstract state.
              let assert Ok(#(abstracted, snippet)) =
                document.abstract(doc, path)
              let expected = base_holes - under + 1
              let #(c1, b1) =
                classified_counted(abstracted, expected, pure, base_errors)
              let assert Ok(restored) = document.fill(abstracted, path, snippet)
              restored |> should.equal(doc)
              // The split state, where the node is structural.
              case structural(at) {
                False -> #(walked + c1, walked_boundaries + b1, index + 1)
                True -> {
                  let assert Ok(#(split_doc, split_snippet)) =
                    document.split(doc, path)
                  let kids = document.children(split_snippet)
                  let expected_split = base_holes - under + list.length(kids)
                  let #(c2, b2) =
                    classified_counted(
                      split_doc,
                      expected_split,
                      pure,
                      base_errors,
                    )
                  let assert Ok(refilled) = refill(path, kids, 0, Ok(split_doc))
                  refilled |> should.equal(doc)
                  #(walked + c1 + c2, walked_boundaries + b1 + b2, index + 1)
                }
              }
            }
          }
        }
      }
    })

  #(classified, boundaries)
}

/// Where the classification sweep runs the checker: every position of the
/// small, medium and realistic classes (the realistic imports stop inference
/// early, so the run is short), a stride over the large class (deep chains).
fn is_scheduled(name: String, index: Int) -> Bool {
  let class = case string.split(name, "/") {
    [head, ..] -> head
    _ -> ""
  }
  case class {
    "small" -> True
    "medium" -> True
    "realistic" -> True
    _ -> index % large_stride == 0
  }
}

fn classified_counted(
  state: ir.Node(Nil),
  expected_holes: Int,
  pure: Bool,
  base_errors: Int,
) -> #(Int, Int) {
  case classify.classify(state) {
    Ok(summary) -> {
      // The checker's Todo reports are exactly the document's holes.
      list.length(summary.holes) |> should.equal(expected_holes)
      list.length(summary.holes) |> should.equal(document.count_holes(state))
      case pure {
        True -> list.length(summary.errors) |> should.equal(base_errors)
        False -> Nil
      }
      #(1, 0)
    }
    // A realistic program's import: the analysis stops, as `eyg check` stops.
    Error(_) -> #(0, 1)
  }
}

fn structural(node: ir.Node(Nil)) -> Bool {
  document.children(node) != []
}

/// Fill every hole an operation opened: each child position takes the matching
/// piece of the snippet.
fn refill(
  path: document.Path,
  kids: List(ir.Node(Nil)),
  index: Int,
  acc: Result(ir.Node(Nil), document.EditError),
) -> Result(ir.Node(Nil), document.EditError) {
  case kids {
    [] -> acc
    [kid, ..rest] -> {
      let acc =
        result.try(acc, fn(d) {
          document.fill(d, list.append(path, [index]), kid)
        })
      refill(path, rest, index + 1, acc)
    }
  }
}

fn structural_paths(doc: ir.Node(Nil)) -> List(document.Path) {
  list.filter(document.all_paths(doc), fn(path) {
    case document.node_at(doc, path) {
      Ok(node) -> structural(node)
      Error(_) -> False
    }
  })
}

// --- helpers -------------------------------------------------------------------

fn decode(json: String) -> Result(ir.Node(Nil), Nil) {
  dag_json.decode_spanned(json, fn(_span) { Nil })
}

fn decode_assert(json: String) -> ir.Node(Nil) {
  let assert Ok(doc) = decode(json)
  doc
}

fn find(name: String) -> #(String, String) {
  let assert Ok(found) = list.find(programs, fn(entry) { entry.0 == name })
  found
}

fn list_at(kids: List(ir.Node(Nil)), index: Int) {
  let assert Ok(kid) = kid_at(kids, index)
  kid
}

fn kid_at(kids: List(ir.Node(Nil)), index: Int) -> Result(ir.Node(Nil), Nil) {
  case kids {
    [] -> Error(Nil)
    [kid, ..rest] ->
      case index {
        0 -> Ok(kid)
        _ -> kid_at(rest, index - 1)
      }
  }
}
