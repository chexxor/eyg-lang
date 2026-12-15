import eyg/ir/tree as ir
import gleam/list
import gleam/string
import gleeunit/should
import lattice/buffer
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/document

// L1.3 (docs/plan/structured-editors/lattice.md): the workbench buffer.
// The rule under test is source principle 4: NAVIGATION PRESERVES ANALYSIS;
// ONLY EDITS INVALIDATE IT. Undo/redo restore documents exactly (the IR
// history, unlike a projection history, does not rename destructured bases -
// finding F1, pinned by undo_restores_the_document_exactly_test), and the
// analysis is the real thing: gleam_analysis over the document, through
// morph's public analysis module.

fn program(id: String) -> String {
  let assert Ok(#(_, text)) =
    list.find(programs, fn(entry) {
      let #(entry_id, _) = entry
      entry_id == id
    })
  text
}

// One edit through the ONE update channel: the first editable leaf, re-parsed
// as the lens's kind.
fn edit_first_leaf(doc: ir.Node(Nil), new_text: String) -> ir.Node(Nil) {
  let tree = cell.editor(doc)
  let assert Ok(lens) = list.first(cell.lenses(tree))
  let assert Ok(updated) = document.update(doc, lens, new_text)
  updated
}

pub fn open_starts_unchecked_test() {
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let buf = buffer.open(doc)
  should.equal(buf.doc, doc)
  should.equal(buf.undo, [])
  should.equal(buf.redo, [])
  should.be_false(buffer.is_checked(buf))
  // An unchecked buffer has no diagnostics (the trunk buffer's rule).
  should.equal(buffer.error_count(buf), 0)
}

pub fn navigation_preserves_analysis_test() {
  // Source principle 4, the whole rule: moving the position keeps the
  // analysis; only edits (and undo/redo) drop it.
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let buf = buffer.check(buffer.open(doc))
  should.be_true(buffer.is_checked(buf))
  let moved = buffer.next(buf)
  should.be_true(buffer.is_checked(moved))
  should.be_true(moved.position != buf.position)
  let back = buffer.previous(moved)
  should.be_true(buffer.is_checked(back))
  should.equal(back.position, buf.position)
  // A free move preserves it too.
  let elsewhere = buffer.move(buf, buffer.next(buf).position)
  should.be_true(buffer.is_checked(elsewhere))
}

pub fn edit_invalidates_analysis_test() {
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let buf = buffer.check(buffer.open(doc))
  should.be_true(buffer.is_checked(buf))
  let edited = buffer.edit(buf, edit_first_leaf(doc, "9"))
  should.be_false(buffer.is_checked(edited))
  should.equal(buffer.error_count(edited), 0)
  // One edit = one undo entry.
  should.equal(list.length(edited.undo), 1)
  should.equal(list.first(edited.undo), Ok(doc))
  // A new edit clears the redo stack.
  let edited2 = buffer.edit(edited, edit_first_leaf(edited.doc, "8"))
  should.equal(edited2.redo, [])
}

pub fn undo_invalidates_analysis_test() {
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let buf = buffer.check(buffer.open(doc))
  let edited = buffer.edit(buf, edit_first_leaf(doc, "9"))
  let assert Ok(undone) = buffer.undo(edited)
  should.be_false(buffer.is_checked(undone))
  should.equal(undone.doc, doc)
}

pub fn undo_redo_round_trip_test() {
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let e1 = edit_first_leaf(doc, "9")
  let e2 = edit_first_leaf(e1, "8")
  let buf = buffer.open(doc) |> buffer.edit(e1) |> buffer.edit(e2)
  // Undo back to the start.
  let assert Ok(back1) = buffer.undo(buf)
  let assert Ok(back0) = buffer.undo(back1)
  should.equal(back0.doc, doc)
  // Redo is most-recent-first: e1 was pushed last.
  should.equal(back0.redo, [e1, e2])
  // Redo forward again.
  let assert Ok(fwd1) = buffer.redo(back0)
  should.equal(fwd1.doc, e1)
  let assert Ok(fwd2) = buffer.redo(fwd1)
  should.equal(fwd2.doc, e2)
  // Nothing left to redo.
  should.equal(buffer.redo(fwd2), Error(Nil))
  // And nothing left to undo from the start.
  should.equal(buffer.undo(back0), Error(Nil))
}

pub fn undo_restores_the_document_exactly_test() {
  // The justification for IR history over morph.Buffer's projection history:
  // small/04_record carries a DESTRUCTURED base (derived by morph's
  // gather_destructure). A projection history would round trip the document
  // through to_annotated and rename the base to `$` (finding F1); the IR
  // history restores it byte-for-byte.
  let assert Ok(doc) = document.open(program("small/04_record"))
  let e1 = edit_first_leaf(doc, "Bob")
  let e2 = edit_first_leaf(e1, "Carol")
  let buf = buffer.open(doc) |> buffer.edit(e1) |> buffer.edit(e2)
  let assert Ok(back1) = buffer.undo(buf)
  should.equal(back1.doc, e1)
  let assert Ok(back0) = buffer.undo(back1)
  should.equal(back0.doc, doc)
  // The base binder survived: the document is still `person`, not `$`.
  let #(exp, _meta) = back0.doc
  case exp {
    ir.Let("person", _, _) -> should.be_true(True)
    other -> should.equal(string.inspect(other), "Let(person, ...) restored")
  }
}

pub fn check_runs_the_real_analysis_test() {
  // A clean pure program checks with no errors.
  let assert Ok(doc) = document.open(program("small/01_arith"))
  let buf = buffer.check(buffer.open(doc))
  should.be_true(buffer.is_checked(buf))
  should.equal(buffer.error_count(buf), 0)
  // A type error is reported: int_add applied to a string.
  let broken =
    ir.let_(
      "result",
      ir.apply(
        ir.apply(ir.builtin("int_add"), ir.integer(1)),
        ir.string("oops"),
      ),
      ir.variable("result"),
    )
  let broken_buf = buffer.check(buffer.open(broken))
  should.be_true(buffer.is_checked(broken_buf))
  should.be_true(buffer.error_count(broken_buf) > 0)
}

pub fn check_is_total_over_the_corpus_test() {
  // Analysis runs on every corpus program without a panic. Programs that
  // import another module report unresolved-reference errors (recorded
  // boundary: the context is empty); the assertion here is totality.
  list.each(programs, fn(entry) {
    let #(_, text) = entry
    let assert Ok(doc) = document.open(text)
    let buf = buffer.check(buffer.open(doc))
    should.be_true(buffer.is_checked(buf))
  })
}
