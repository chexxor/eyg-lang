import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should
import lattice/app
import lattice/cell
import lattice/corpus
import lattice/model.{
  CancelEdit, CommitEdit, SelectProgram, StartEdit, UndoEdit, UpdateEditField,
}

// L0.4 (docs/plan/structured-editors/lattice.md): the Lustre app shell, driven
// headlessly. `app.update` is pure (`update(model, msg) -> #(model, effect)`),
// so these tests ARE the demonstration on the corpus programs: open a program,
// navigate to a leaf, edit it, watch the projection re-render, undo. Mouse and
// key both arrive at the one `update` (source principle 6) - there is no
// separate path to test.

// --- init and program selection ---------------------------------------------

pub fn init_selects_the_first_program_test() {
  let #(model, _effect) = app.init()
  model.selected |> should.equal(Some("small/01_arith"))
  case model.node {
    Some(_) -> should.be_true(True)
    None -> should.equal("Some", "expected init to decode the first program")
  }
}

pub fn every_demo_program_opens_to_a_nonempty_projection_test() {
  // The demo surface: each embedded program opens, decodes, and projects to a
  // non-empty cell tree. This is the "demonstrate on the corpus programs" half
  // of the kill gate, over the programs that exercise the 3 core editors.
  list.each(corpus.programs, fn(program) {
    let #(model, _) = app.update(model.empty(), SelectProgram(program.id))
    case model.node {
      Some(node) ->
        should.be_true(
          string.is_empty(cell.to_text(cell.editor(node)))
          |> negates,
        )
      None -> should.equal("Some", "expected " <> program.id <> " to open")
    }
    Nil
  })
}

pub fn the_three_core_nodes_project_test() {
  // lambda, apply and let each appear in the projections, in the programs that
  // use them. Substring checks, not exact renders: the M0 structural notation
  // is not source syntax (gathering is M2).
  let projection = projection_of("small/03_identity")
  // lambda: (x) -> x ; apply: identity(42) ; let: let identity = ...
  should.be_true(string.contains(projection, "(x) ->"))
  should.be_true(string.contains(projection, "identity(42)"))
  should.be_true(string.contains(projection, "let identity ="))

  let arith = projection_of("small/01_arith")
  // let chain renders as a flat block.
  should.be_true(string.contains(arith, "let x = 5"))
  should.be_true(string.contains(arith, "let y ="))

  let block = projection_of("small/06_let_block")
  // a let inside a lambda body.
  should.be_true(string.contains(block, "(x) ->"))
  should.be_true(string.contains(block, "let y ="))
}

// --- the edit cycle: navigate, edit, re-render, undo ------------------------

pub fn edit_a_leaf_rerenders_and_undoes_test() {
  // 01_arith: the first leaf is the `5` at [0]. Open the editor, type 9, apply.
  let #(model, _) = app.update(model.empty(), SelectProgram("small/01_arith"))
  let assert Some(node) = model.node
  let before = cell.to_text(cell.editor(node))
  let assert Ok(lens) = list.first(cell.lenses(cell.editor(node)))
  lens.path |> should.equal([0])

  // Navigate: click the leaf (a StartEdit - mouse and key both reach update).
  let #(model, _) =
    app.update(model, StartEdit(lens.path, lens.kind, lens.current))
  case model.editing {
    Some(_) -> should.be_true(True)
    None -> should.equal("Some", "expected the editor to open")
  }

  // Type, then apply.
  let #(model, _) = app.update(model, UpdateEditField("9"))
  let #(model, _) = app.update(model, CommitEdit)
  let assert Some(updated) = model.node
  let after = cell.to_text(cell.editor(updated))
  should.be_true(string.contains(after, "let x = 9"))
  // The edit changed the projection and nothing else moved unexpectedly.
  should.be_true(negates(before == after))
  // One undo entry records the tree it replaces.
  list.length(model.undo) |> should.equal(1)

  // Undo restores the previous tree exactly.
  let #(model, _) = app.update(model, UndoEdit)
  let assert Some(restored) = model.node
  cell.to_text(cell.editor(restored)) |> should.equal(before)
  list.length(model.undo) |> should.equal(0)
}

pub fn edit_a_lambda_program_leaf_test() {
  // 03_identity: edit the `42` inside `identity(42)` - a leaf under a lambda
  // and an apply, the two other core editors.
  let #(model, _) =
    app.update(model.empty(), SelectProgram("small/03_identity"))
  let assert Some(node) = model.node
  let lens =
    cell.lenses(cell.editor(node))
    |> list.find(fn(lens) { lens.current == "42" })
  let assert Ok(lens) = lens
  let #(model, _) =
    app.update(model, StartEdit(lens.path, lens.kind, lens.current))
  let #(model, _) = app.update(model, UpdateEditField("7"))
  let #(model, _) = app.update(model, CommitEdit)
  let assert Some(updated) = model.node
  should.be_true(string.contains(
    cell.to_text(cell.editor(updated)),
    "identity(7)",
  ))
}

pub fn an_invalid_edit_is_refused_and_changes_nothing_test() {
  // A non-integer replacement is refused with a reason; the document is
  // untouched (the editor stays open, no undo entry).
  let #(model, _) = app.update(model.empty(), SelectProgram("small/01_arith"))
  let assert Some(node) = model.node
  let assert Ok(lens) = list.first(cell.lenses(cell.editor(node)))
  let #(model, _) =
    app.update(model, StartEdit(lens.path, lens.kind, lens.current))
  let #(model, _) = app.update(model, UpdateEditField("not a number"))
  let #(model, _) = app.update(model, CommitEdit)
  case model.failure {
    Some(failure) -> should.be_true(string.contains(failure, "edit refused"))
    None -> should.equal("Some", "expected the refusal to be reported")
  }
  // The node is unchanged.
  let assert Some(unchanged) = model.node
  should.equal(
    cell.to_text(cell.editor(unchanged)),
    cell.to_text(cell.editor(node)),
  )
  list.length(model.undo) |> should.equal(0)
}

pub fn cancel_closes_the_editor_without_editing_test() {
  let #(model, _) = app.update(model.empty(), SelectProgram("small/01_arith"))
  let assert Some(node) = model.node
  let assert Ok(lens) = list.first(cell.lenses(cell.editor(node)))
  let #(model, _) =
    app.update(model, StartEdit(lens.path, lens.kind, lens.current))
  let #(model, _) = app.update(model, UpdateEditField("9"))
  let #(model, _) = app.update(model, CancelEdit)
  case model.editing {
    None -> should.be_true(True)
    Some(_) -> should.equal("None", "expected cancel to close the editor")
  }
  let assert Some(unchanged) = model.node
  should.equal(
    cell.to_text(cell.editor(unchanged)),
    cell.to_text(cell.editor(node)),
  )
}

// --- helpers -----------------------------------------------------------------

fn projection_of(id: String) -> String {
  let #(model, _) = app.update(model.empty(), SelectProgram(id))
  let assert Some(node) = model.node
  cell.to_text(cell.editor(node))
}

// Negation spelled with a case: `gleam format` splits a leading `not` onto its
// own line and the parser reads it as an unknown variable (L0.2 trap).
fn negates(value: Bool) -> Bool {
  case value {
    True -> False
    False -> True
  }
}
