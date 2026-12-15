import eyg/ir/tree as ir
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import gleeunit/should
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/document
import lattice/notation
import lattice/notations
import lattice/sugar

// L2.2 the three notations (docs/plan/structured-editors/lattice.md):
// text (source-like sugar), table (records/lists as rows), diagram (case
// trees). What these tests pin:
// - the text view renders EXACTLY the sugar layer (the threaded renderer is
//   equivalent to the self-recursive one) over the whole corpus;
// - the table view renders a record NESTED in a let block as rows - the
//   registry-aware child renderer (the L2.2 refinement) is what makes a
//   notation a view rather than a root-only renderer;
// - the table row order is `Record.fields` order - the canonical-inverse
//   rule (lattice.md);
// - a spread base does NOT meet the table notation (the recorded fallback
//   boundary) - it falls through to text and the M0 layer;
// - every lens of every view of every corpus program is a no-op edit that
//   leaves the document unchanged - the notations never invent a path.

fn program(id: String) -> ir.Node(Nil) {
  let found =
    list.find(programs, fn(entry) {
      let #(program_id, _) = entry
      program_id == id
    })
  let assert Ok(#(_, doc_text)) = found
  let assert Ok(node) = document.open(doc_text)
  node
}

fn is_plain_record(node: ir.Node(Nil)) -> Bool {
  case sugar.record_chain([], node) {
    Ok(_) -> True
    Error(Nil) -> False
  }
}

// First node (pre-order) for which `pred` holds, with its IR path.
fn find_first(
  node: ir.Node(Nil),
  path: List(Int),
  pred: fn(ir.Node(Nil)) -> Bool,
) -> Option(#(ir.Node(Nil), List(Int))) {
  case pred(node) {
    True -> Some(#(node, path))
    False -> go_children(ir.children(node), path, pred, 0)
  }
}

fn go_children(
  children: List(ir.Node(Nil)),
  path: List(Int),
  pred: fn(ir.Node(Nil)) -> Bool,
  index: Int,
) -> Option(#(ir.Node(Nil), List(Int))) {
  case children {
    [] -> None
    [child, ..rest] -> {
      case find_first(child, list.append(path, [index]), pred) {
        Some(found) -> Some(found)
        None -> go_children(rest, path, pred, index + 1)
      }
    }
  }
}

pub fn text_view_renders_like_the_sugar_layer_test() {
  // The text view IS the sugar layer, threaded: same text, same lens paths,
  // over all 32 corpus programs. This is the equivalence the L2.2 refinement
  // rests on (`editor` == `editor_with` with the self-recursive renderer).
  list.each(programs, fn(entry) {
    let #(id, document) = entry
    let assert Ok(node) = document.open(document)
    let via_view = notation.render(notations.text_view(), [], node)
    let via_sugar = sugar.editor(node, [])
    via_view |> cell.to_text |> should.equal(via_sugar |> cell.to_text)
    list.map(cell.lenses(via_view), fn(lens) { lens.path })
    |> should.equal(list.map(cell.lenses(via_sugar), fn(lens) { lens.path }))
    io.println("ok: " <> id)
  })
}

pub fn table_view_renders_a_nested_record_as_rows_test() {
  // 04_record: `let person = {name: "Alice", age: 30}; ...` - the record is
  // nested inside a let block. In the table view it must still meet the
  // notation (rows), which only the registry-aware child renderer achieves.
  let node = program("small/04_record")
  let rendered = notation.render(notations.table_view(), [], node)
  let text = cell.to_text(rendered)
  // Row layout present...
  text |> string.contains("{\n  name: Alice") |> should.be_true
  text |> string.contains("  age: 30") |> should.be_true
  text |> string.contains("\n}") |> should.be_true
  // ...and the inline gathered form is NOT what renders.
  text |> string.contains("{name: Alice") |> should.be_false
}

pub fn table_row_order_is_the_fields_order_test() {
  // The canonical-inverse rule (lattice.md): rows in `Record.fields` order
  // (source order). 04_record's record is {name: "Alice", age: 30} - the
  // rows must come out name-then-age, exactly, as one cell tree.
  let node = program("small/04_record")
  let assert Some(#(record, record_path)) =
    find_first(node, [], is_plain_record)
  let rendered = notation.render(notations.table_view(), record_path, record)
  cell.to_text(rendered)
  |> should.equal("{\n  name: Alice\n  age: 30\n}")
}

pub fn table_view_renders_a_list_as_rows_test() {
  // 05_list_pop: `let items = [1, 2, 3]` - the list is nested in a let block
  // and renders as one item per line.
  let node = program("small/05_list_pop")
  let rendered = notation.render(notations.table_view(), [], node)
  let text = cell.to_text(rendered)
  text |> string.contains("[\n  1\n  2\n  3\n]") |> should.be_true
  text |> string.contains("[1, 2, 3]") |> should.be_false
}

pub fn diagram_view_renders_a_case_as_a_tree_test() {
  // 12_tag_match: `match safe_divide(10, 2) { Ok(n) -> ...; Error(_) -> ... }`
  // renders as `match <scrutinee>` + one indented branch per line.
  let node = program("small/12_tag_match")
  let rendered = notation.render(notations.diagram_view(), [], node)
  let text = cell.to_text(rendered)
  text |> string.contains("match ") |> should.be_true
  text |> string.contains("\n  Ok -> ") |> should.be_true
  text |> string.contains("\n  Error -> ") |> should.be_true
}

pub fn diagram_lookup_picks_the_diagram_for_a_case_node_test() {
  // The registry dispatch itself: a case node in the diagram view resolves to
  // the diagram notation; a record node in the same view does not.
  let node = program("small/12_tag_match")
  let case_found =
    find_first(node, [], fn(each) {
      case sugar.case_chain([], each) {
        Ok(_) -> True
        Error(Nil) -> False
      }
    })
  let assert Some(#(case_node, _case_path)) = case_found
  notation.lookup(notations.diagram_view(), case_node).id
  |> should.equal("diagram")

  let record_node = program("small/04_record")
  let assert Some(#(record, _record_path)) =
    find_first(record_node, [], is_plain_record)
  notation.lookup(notations.diagram_view(), record).id
  |> should.equal("text")
}

pub fn spread_record_falls_through_to_text_test() {
  // The recorded fallback boundary: a record with a spread/overwrite base is
  // NOT a plain chain - the table notation does not apply (the lookup says
  // so), and the render falls through to text and the M0 layer. Never a
  // silent guess.
  let node =
    ir.apply(ir.apply(ir.overwrite("a"), ir.integer(1)), ir.variable("base"))
  notation.lookup(notations.table_view(), node).id
  |> should.equal("text")
  let rendered = notation.render(notations.table_view(), [], node)
  let text = cell.to_text(rendered)
  // The M0 structural form (Overwrite renders as a Constant), not rows.
  text |> string.contains("overwrite a") |> should.be_true
  text |> string.contains("  a: ") |> should.be_false
}

pub fn lens_noop_identity_in_every_view_test() {
  // The strongest L2.2 property, over the whole corpus and all three views:
  // every lens of every view is a no-op edit that leaves the document
  // unchanged - a notation never invents a path or a leaf value.
  let views = [
    notations.text_view(),
    notations.table_view(),
    notations.diagram_view(),
  ]
  let total =
    list.fold(views, 0, fn(view_acc, view) {
      list.fold(programs, view_acc, fn(acc, entry) {
        let #(_, document) = entry
        let assert Ok(doc) = document.open(document)
        let tree = notation.render(view, [], doc)
        let ls = cell.lenses(tree)
        list.each(ls, fn(lens) {
          let replacement = case lens.kind {
            cell.IntKind -> {
              let assert Ok(value) = int.parse(lens.current)
              ir.integer(value)
            }
            cell.StrKind -> ir.string(lens.current)
            cell.VarKind -> ir.variable(lens.current)
          }
          let assert Ok(reapplied) =
            document.replace_at(doc, lens.path, replacement)
          case reapplied == doc {
            True -> Nil
            False -> should.equal(doc, reapplied)
          }
        })
        acc + list.length(ls)
      })
    })
  // Vacuity guard: the property is not true because nothing was checked.
  should.be_true(total > 0)
}
