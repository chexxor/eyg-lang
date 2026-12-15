import gleam/int
import gleam/io
import gleam/list
import gleam/string
import gleeunit/should
import lattice/buffer
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/document
import lattice/navigate
import lattice/sugar

// L1.4 (docs/plan/structured-editors/lattice.md): signal + demo. The M1
// stack - sugar editors over the Editable projection, screen-order navigation,
// the workbench buffer with the analysis rule - driven headlessly over the
// L0.1-covered corpus (all 32 representable programs). The run's stdout is the
// recorded evidence: one line per program (leaves seen, lens count, analysis
// errors after check), and the M1 verdict is recorded in lattice.md's Review.

fn edited_text(kind) -> String {
  case kind {
    cell.IntKind -> "42"
    cell.StrKind -> "demo-edited"
    cell.VarKind -> "demo_edited"
  }
}

pub fn m1_cycle_over_the_corpus_test() {
  list.each(programs, fn(entry) {
    let #(id, text) = entry
    let assert Ok(doc) = document.open(text)

    // 1. The sugar layer renders the whole document: total, gathered.
    let tree = sugar.editor(doc, [])
    let rendered = cell.to_text(tree)
    should.be_true(string.is_empty(rendered) |> negates)

    // 2. The screen-order walk closes on the program (no dead ends, no cap).
    let #(positions, capped) =
      navigate.walk_leaves(navigate.projection_source(doc), 5000)
    should.be_false(capped)

    // 3. The buffer: open, check (real analysis), one edit, undo restores.
    let buf = buffer.check(buffer.open(doc))
    should.be_true(buffer.is_checked(buf))
    let errors_after_check = buffer.error_count(buf)
    let assert Ok(lens) = list.first(cell.lenses(tree))
    let assert Ok(edited) = document.update(doc, lens, edited_text(lens.kind))
    should.be_true(edited != doc)
    let buf2 = buffer.edit(buf, edited)
    should.be_false(buffer.is_checked(buf2))
    let assert Ok(restored) = buffer.undo(buf2)
    should.equal(restored.doc, doc)

    io.println(
      "M1 DEMO "
      <> id
      <> " positions="
      <> int.to_string(list.length(positions))
      <> " lenses="
      <> int.to_string(list.length(cell.lenses(tree)))
      <> " errors="
      <> int.to_string(errors_after_check),
    )
    Nil
  })
}

fn negates(value: Bool) -> Bool {
  case value {
    True -> False
    False -> True
  }
}
