//// The document model's operations, on hand-built IR terms.
////
//// Every test here is also a legality witness: the result of each operation
//// is compared against another hand-built legal term, so an operation that
//// could leave the language is a compile error here before it is a runtime
//// surprise. The corpus-level kill signal (every intermediate state over the
//// benchmark corpus, classified by the checker) lives in `corpus_test`.

import eyg/ir/tree as ir
import gleeunit
import gleeunit/should
import holes/document

pub fn main() {
  gleeunit.main()
}

fn builtin(name: String) -> ir.Node(Nil) {
  #(ir.Builtin(name), Nil)
}

// let x = 5 in x
fn arithmetic() -> ir.Node(Nil) {
  ir.let_("x", ir.integer(5), ir.variable("x"))
}

// --- navigation ---------------------------------------------------------------

pub fn root_is_the_empty_path_test() {
  let doc = arithmetic()
  document.node_at(doc, []) |> should.equal(Ok(doc))
}

pub fn child_paths_name_children_test() {
  let doc = arithmetic()
  document.node_at(doc, [0]) |> should.equal(Ok(ir.integer(5)))
  document.node_at(doc, [1]) |> should.equal(Ok(ir.variable("x")))
}

pub fn paths_through_leaves_are_no_node_test() {
  // The definition is an Integer - a leaf, no children.
  document.node_at(arithmetic(), [0, 0]) |> should.equal(Error(document.NoNode))
}

pub fn all_paths_is_root_first_pre_order_test() {
  let doc = arithmetic()
  document.all_paths(doc) |> should.equal([[], [0], [1]])
}

// --- fill ---------------------------------------------------------------------

pub fn fill_puts_a_term_in_a_hole_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  let assert Ok(filled) = document.fill(doc, [0], ir.integer(5))
  filled |> should.equal(ir.let_("x", ir.integer(5), ir.variable("x")))
  document.count_holes(filled) |> should.equal(0)
}

pub fn fill_refuses_a_position_that_is_not_a_hole_test() {
  document.fill(arithmetic(), [0], ir.integer(6))
  |> should.equal(Error(document.NotAHole))
}

pub fn fill_refuses_an_unknown_path_test() {
  document.fill(arithmetic(), [9], ir.integer(6))
  |> should.equal(Error(document.NoNode))
}

// --- abstract -----------------------------------------------------------------

pub fn abstract_hands_the_term_back_as_a_snippet_test() {
  let doc = arithmetic()
  let assert Ok(#(abstracted, snippet)) = document.abstract(doc, [0])
  abstracted |> should.equal(ir.let_("x", ir.vacant(), ir.variable("x")))
  snippet |> should.equal(ir.integer(5))
  document.count_holes(abstracted) |> should.equal(1)
}

pub fn abstract_then_fill_restores_the_document_test() {
  let doc = arithmetic()
  let assert Ok(#(abstracted, snippet)) = document.abstract(doc, [0])
  let assert Ok(restored) = document.fill(abstracted, [0], snippet)
  restored |> should.equal(doc)
}

pub fn abstract_refuses_a_position_that_is_already_a_hole_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  document.abstract(doc, [0]) |> should.equal(Error(document.AlreadyAHole))
}

// --- split --------------------------------------------------------------------

// let y = !int_add(x, 3) in y, as the IR curries it
fn int_add_call() -> ir.Node(Nil) {
  let call =
    ir.apply(ir.apply(builtin("int_add"), ir.variable("x")), ir.integer(3))
  ir.let_("y", call, ir.variable("y"))
}

pub fn split_hollows_the_children_of_a_structural_term_test() {
  let doc = int_add_call()
  let assert Ok(#(split_doc, snippet)) = document.split(doc, [0])
  // The constructor stays; both children of the outer Apply are holes.
  split_doc
  |> should.equal(ir.let_(
    "y",
    ir.apply(ir.vacant(), ir.vacant()),
    ir.variable("y"),
  ))
  document.count_holes(split_doc) |> should.equal(2)
  snippet
  |> should.equal(ir.apply(
    ir.apply(builtin("int_add"), ir.variable("x")),
    ir.integer(3),
  ))
}

pub fn split_then_fill_each_hole_restores_the_document_test() {
  let doc = int_add_call()
  let assert Ok(#(split_doc, snippet)) = document.split(doc, [0])
  let pieces = document.children(snippet)
  let assert Ok(filled) = document.fill(split_doc, [0, 0], list_at(pieces, 0))
  let assert Ok(filled) = document.fill(filled, [0, 1], list_at(pieces, 1))
  filled |> should.equal(doc)
}

pub fn split_refuses_a_leaf_test() {
  // The definition of `let x = 5` is an Integer: nothing to split.
  document.split(arithmetic(), [0])
  |> should.equal(Error(document.NotStructural))
}

pub fn split_hollows_a_let_definition_and_body_test() {
  let inner = ir.let_("y", ir.variable("x"), ir.variable("y"))
  let doc = ir.let_("x", ir.integer(5), inner)
  let assert Ok(#(split_doc, snippet)) = document.split(doc, [1])
  split_doc
  |> should.equal(ir.let_(
    "x",
    ir.integer(5),
    ir.let_("y", ir.vacant(), ir.vacant()),
  ))
  let assert Ok(filled) =
    document.fill(split_doc, [1, 0], list_at(document.children(snippet), 0))
  let assert Ok(filled) =
    document.fill(filled, [1, 1], list_at(document.children(snippet), 1))
  filled |> should.equal(doc)
}

pub fn split_hollows_a_lambda_body_test() {
  let doc = ir.let_("f", ir.lambda("x", ir.variable("x")), ir.variable("f"))
  let assert Ok(#(split_doc, snippet)) = document.split(doc, [0])
  split_doc
  |> should.equal(ir.let_("f", ir.lambda("x", ir.vacant()), ir.variable("f")))
  let assert Ok(restored) =
    document.fill(split_doc, [0, 0], list_at(document.children(snippet), 0))
  restored |> should.equal(doc)
}

// --- the declared-hole form ----------------------------------------------------

pub fn fill_by_name_fills_a_declared_hole_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  let filled = document.fill_by_name(doc, "x", ir.integer(5))
  filled |> should.equal(ir.let_("x", ir.integer(5), ir.variable("x")))
}

pub fn fill_by_name_leaves_an_unanswered_hole_alone_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  document.fill_by_name(doc, "y", ir.integer(5)) |> should.equal(doc)
}

// --- helpers -------------------------------------------------------------------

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
