//// Classification is reuse, not a new pass: every state below goes through
//// `eyg_analysis`'s checker - the same module `eyg check` and the LSP drive -
//// and the reports split into "code incomplete" (`Todo`, a hole still open)
//// and "something else is wrong".
////
//// The kill signal's two halves, at the hand-built level: a hole is classified
//// as incomplete, and filling it (or mis-filling it) changes exactly the
//// reports it should. The corpus-level sweep is `corpus_test`.

import eyg/ir/tree as ir
import gleam/list
import gleeunit
import gleeunit/should
import holes/classify
import holes/document

pub fn main() {
  gleeunit.main()
}

fn builtin(name: String) -> ir.Node(Nil) {
  #(ir.Builtin(name), Nil)
}

// let x = 5; let y = !int_add(x, 3); y  - the corpus's 01_arith shape.
fn arithmetic() -> ir.Node(Nil) {
  let int_add = builtin("int_add")
  ir.let_(
    "x",
    ir.integer(5),
    ir.let_(
      "y",
      ir.apply(ir.apply(int_add, ir.variable("x")), ir.integer(3)),
      ir.variable("y"),
    ),
  )
}

pub fn a_complete_document_classifies_with_no_reports_test() {
  let assert Ok(summary) = classify.classify(arithmetic())
  list.length(summary.holes) |> should.equal(0)
  list.length(summary.errors) |> should.equal(0)
}

pub fn a_hole_classifies_as_incomplete_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  let assert Ok(summary) = classify.classify(doc)
  list.length(summary.holes) |> should.equal(1)
  list.length(summary.errors) |> should.equal(0)
}

pub fn filling_a_hole_makes_the_document_complete_test() {
  let doc = ir.let_("x", ir.vacant(), ir.variable("x"))
  let assert Ok(filled) = document.fill(doc, [0], ir.integer(5))
  let assert Ok(summary) = classify.classify(filled)
  list.length(summary.holes) |> should.equal(0)
  list.length(summary.errors) |> should.equal(0)
}

pub fn abstracting_a_term_keeps_the_document_checkable_test() {
  // Abstract the argument of !int_add(x, 3): the hole takes a fresh type that
  // unifies with the builtin's parameter, so the state is incomplete but not
  // erroneous - the checker classifies it without the editor understanding it.
  let doc = arithmetic()
  let assert Ok(#(abstracted, _snippet)) = document.abstract(doc, [1, 0, 1])
  let assert Ok(summary) = classify.classify(abstracted)
  list.length(summary.holes) |> should.equal(1)
  list.length(summary.errors) |> should.equal(0)
}

pub fn a_misfilled_hole_is_an_error_not_a_hole_test() {
  // !int_add(todo, 3) with the hole filled by a string: the document is a
  // legal term (the edit succeeded) but ill-typed - the checker says so, and
  // the report is an error, not a Todo.
  let int_add = builtin("int_add")
  let doc =
    ir.let_(
      "y",
      ir.apply(ir.apply(int_add, ir.vacant()), ir.integer(3)),
      ir.variable("y"),
    )
  let assert Ok(filled) = document.fill(doc, [0, 0, 1], ir.string("x"))
  let assert Ok(summary) = classify.classify(filled)
  list.length(summary.holes) |> should.equal(0)
  list.length(summary.errors) |> should.equal(1)
}

pub fn a_split_scaffold_classifies_as_incomplete_test() {
  // Split the call: the shape stays, the contents are holes - incomplete, not
  // erroneous.
  let int_add = builtin("int_add")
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
  let assert Ok(#(split_doc, _snippet)) = document.split(doc, [1, 0])
  let assert Ok(summary) = classify.classify(split_doc)
  list.length(summary.holes) |> should.equal(2)
  list.length(summary.errors) |> should.equal(0)
}

pub fn report_counts_are_stable_under_refill_test() {
  // The round trip through classification: complete -> abstract (1 hole) ->
  // refill (complete again). The same checker, no new pass, every state.
  let doc = arithmetic()
  let assert Ok(#(abstracted, snippet)) = document.abstract(doc, [1, 0, 1])
  let assert Ok(middle) = classify.classify(abstracted)
  let assert Ok(restored) = document.fill(abstracted, [1, 0, 1], snippet)
  let assert Ok(end) = classify.classify(restored)
  list.length(middle.holes) |> should.equal(1)
  list.length(end.holes) |> should.equal(0)
  list.length(end.errors) |> should.equal(0)
}
