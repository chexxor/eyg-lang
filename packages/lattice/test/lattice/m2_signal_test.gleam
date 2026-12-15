import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should
import lattice/app
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/document
import lattice/layout
import lattice/model.{
  CommitEdit, SelectProgram, StartEdit, SwitchView, UndoEdit, UpdateEditField,
  empty,
}
import lattice/notation
import lattice/notations

// L2.4 the M2 signal + demo (docs/plan/structured-editors/lattice.md). The
// signal: *does a notation switch preserve selection and undo correctly?*
//
// - Selection is an IR child-index path (the EditTarget/lens path); a switch
//   cannot move it because it never leaves the IR. Two properties pin that:
//   the lens sets of the three views are EQUAL over the whole corpus (every
//   view exposes the same editable leaves), and the app-driven switch keeps
//   the open editor untouched while the selected leaf stays editable.
// - Undo: the switch never touches the document or the undo history - a
//   notation is a view of the document, not an edit of it. The app-driven
//   test edits, switches, and undoes: the history is the history.
// - The demo: one corpus program (05_list_pop - a list AND a case) shown in
//   all three notations, the switch driven through the app's ONE update.

fn lens_signature(tree: cell.Cell) -> List(#(List(Int), String)) {
  list.map(cell.lenses(tree), fn(lens) { #(lens.path, lens.current) })
}

pub fn lens_sets_are_equal_across_views_test() {
  // Selection preservation at the property level: every view exposes the
  // same editable leaves - same IR paths, same current text - over the whole
  // corpus. A selected leaf stays editable when the notation switches.
  let views = [
    notations.text_view(),
    notations.table_view(),
    notations.diagram_view(),
  ]
  let assert Ok(first_view) = list.first(views)
  let assert Ok(rest_views) = list.rest(views)
  list.each(programs, fn(entry) {
    let #(id, document_text) = entry
    let assert Ok(doc) = document.open(document_text)
    let baseline = lens_signature(notation.render(first_view, [], doc))
    // Vacuity: the baseline is not empty, or the equality proves nothing.
    should.not_equal(list.length(baseline), 0)
    list.each(rest_views, fn(view) {
      lens_signature(notation.render(view, [], doc))
      |> should.equal(baseline)
    })
    io.println("ok: " <> id)
  })
}

pub fn switch_preserves_selection_through_the_app_test() {
  // The M2 signal, driven through the app's ONE update: select a program,
  // open a leaf editor (the selection), switch the notation through every
  // view, and the selection survives - same path, same text - the document
  // is untouched, and the selected leaf is still editable in the new view.
  let #(model, _) = app.update(empty(), SelectProgram("small/01_arith"))
  let assert Some(node) = model.node
  let assert Ok(first_lens) =
    list.first(cell.lenses(notation.render(notations.text_view(), [], node)))

  let #(model, _) =
    app.update(
      model,
      StartEdit(first_lens.path, first_lens.kind, first_lens.current),
    )
  list.each(["table", "diagram", "text"], fn(view) {
    let #(model, _) = app.update(model, SwitchView(view))
    // The selection survived, unchanged...
    case model.editing {
      Some(target) -> {
        target.path |> should.equal(first_lens.path)
        target.current |> should.equal(first_lens.current)
      }
      None ->
        should.equal("Some", "expected the selection to survive the switch")
    }
    // ...the document is untouched...
    model.node |> should.equal(Some(node))
    // ...and the selected leaf is still editable in the new view.
    let new_view = layout.registry(model.layout)
    let paths =
      list.map(cell.lenses(notation.render(new_view, [], node)), fn(lens) {
        lens.path
      })
    should.be_true(list.any(paths, fn(path) { path == first_lens.path }))
  })
}

pub fn switch_preserves_undo_test() {
  // The undo half of the signal: edit, switch the notation, undo. The switch
  // never touches the history - one edit is still one entry, and undo still
  // restores the previous tree exactly.
  let #(model, _) = app.update(empty(), SelectProgram("small/01_arith"))
  let assert Some(node) = model.node
  let assert Ok(first_lens) =
    list.first(cell.lenses(notation.render(notations.text_view(), [], node)))
  let #(model, _) =
    app.update(
      model,
      StartEdit(first_lens.path, first_lens.kind, first_lens.current),
    )
  let #(model, _) = app.update(model, UpdateEditField("9"))
  let #(model, _) = app.update(model, CommitEdit)
  let #(model, _) = app.update(model, SwitchView("table"))
  // The switch changed neither the undo stack nor the document.
  list.length(model.undo) |> should.equal(1)
  let assert Some(edited) = model.node
  should.be_false(edited == node)
  // Undo restores the tree the edit replaced, exactly.
  let #(model, _) = app.update(model, UndoEdit)
  let assert Some(restored) = model.node
  restored |> should.equal(node)
  list.length(model.undo) |> should.equal(0)
}

pub fn m2_demo_one_program_in_three_notations_test() {
  // The demo: 05_list_pop (`let items = [1, 2, 3]; match !list_pop(items)
  // { Ok ... Error ... }`) shown in all three notations - the benchmark
  // corpus, as the M1 demo. The renderings are the registry's projections of
  // the SAME document - one tree, many projections (principle 1). The app's
  // SwitchView message path (the switch through the ONE update) is pinned by
  // the selection/undo tests above; this demo shows the notations themselves.
  let found =
    list.find(programs, fn(entry) {
      let #(id, _) = entry
      id == "small/05_list_pop"
    })
  let assert Ok(#(_, document_text)) = found
  let assert Ok(node) = document.open(document_text)

  // text: the source-like sugar - the list inline, the match inline.
  let text_render =
    cell.to_text(notation.render(notations.text_view(), [], node))
  io.println("=== M2 DEMO text ===\n" <> text_render)
  should.be_true(string.contains(text_render, "[1, 2, 3]"))
  should.be_true(string.contains(text_render, "match "))

  // table: the list as rows - nested in the let block, so this is the
  // per-node dispatch (the registry-aware child renderer) on display.
  let table_render =
    cell.to_text(notation.render(notations.table_view(), [], node))
  io.println("=== M2 DEMO table ===\n" <> table_render)
  should.be_true(string.contains(table_render, "[\n  1\n  2\n  3\n]"))

  // diagram: the case as a tree - the match is the block tail, so again the
  // per-node dispatch puts the diagram on the nested case.
  let diagram_render =
    cell.to_text(notation.render(notations.diagram_view(), [], node))
  io.println("=== M2 DEMO diagram ===\n" <> diagram_render)
  should.be_true(string.contains(diagram_render, "match "))
  should.be_true(string.contains(diagram_render, "\n  Ok -> "))
  should.be_true(string.contains(diagram_render, "\n  Error -> "))
}
