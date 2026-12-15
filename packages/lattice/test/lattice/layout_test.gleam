import eyg/ir/tree as ir
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}
import gleeunit/should
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/document
import lattice/layout
import lattice/notation
import lattice/notations
import lattice/sugar

// L2.3 the layout sidecar (docs/plan/structured-editors/lattice.md):
// disposable but versioned, and NEVER load-bearing. What these tests pin:
// the encode/decode round trip, the version gate, the defaults, and the
// pitfall-5 property - a program opens with its defaults when the sidecar is
// absent, garbage, or of the wrong version, and the document is untouched.

fn program_node(id: String) -> ir.Node(Nil) {
  let found =
    list.find(programs, fn(entry) {
      let #(program_id, _) = entry
      program_id == id
    })
  let assert Ok(#(_, doc_text)) = found
  let assert Ok(node) = document.open(doc_text)
  node
}

fn find_first(
  node: ir.Node(Nil),
  pred: fn(ir.Node(Nil)) -> Bool,
) -> Option(ir.Node(Nil)) {
  case pred(node) {
    True -> Some(node)
    False -> search_children(ir.children(node), pred)
  }
}

fn search_children(
  children: List(ir.Node(Nil)),
  pred: fn(ir.Node(Nil)) -> Bool,
) -> Option(ir.Node(Nil)) {
  case children {
    [] -> None
    [child, ..rest] -> {
      case find_first(child, pred) {
        Some(found) -> Some(found)
        None -> search_children(rest, pred)
      }
    }
  }
}

fn is_record(node: ir.Node(Nil)) -> Bool {
  case sugar.record_chain([], node) {
    Ok(_) -> True
    Error(Nil) -> False
  }
}

fn is_case(node: ir.Node(Nil)) -> Bool {
  case sugar.case_chain([], node) {
    Ok(_) -> True
    Error(Nil) -> False
  }
}

pub fn default_layout_is_the_text_view_test() {
  let d = layout.default()
  d.version |> should.equal(layout.sidecar_version)
  d.view |> should.equal("text")
  d.collapsed |> should.equal([])
}

pub fn encode_decode_round_trip_test() {
  let layout =
    layout.Layout(version: layout.sidecar_version, view: "table", collapsed: [
      [0],
      [1, 0, 2],
    ])
  layout |> layout.encode |> layout.decode |> should.equal(Ok(layout))
}

pub fn load_absent_or_garbage_sidecar_is_the_defaults_test() {
  // The never-load-bearing rule: no sidecar, empty, or garbage -> defaults.
  layout.load("") |> should.equal(layout.default())
  layout.load("not json") |> should.equal(layout.default())
  layout.load("{") |> should.equal(layout.default())
  layout.load("{\"version\": 1}") |> should.equal(layout.default())
}

pub fn load_wrong_version_is_the_defaults_test() {
  // A sidecar of another version is dropped, never misread (the version
  // gate): the shape may have changed, and guessing would be worse.
  let stale = "{\"version\": 999, \"view\": \"table\", \"collapsed\": []}"
  layout.load(stale) |> should.equal(layout.default())
}

pub fn registry_selects_the_chosen_view_test() {
  // The sidecar's choice selects the registry: a record node meets the table
  // notation in the table view, a case node the diagram notation in the
  // diagram view, and an unknown id falls back to the text view.
  let record_node = program_node("small/04_record") |> find_first(is_record)
  let assert Some(record) = record_node
  let case_node = program_node("small/12_tag_match") |> find_first(is_case)
  let assert Some(case_node_value) = case_node

  let table =
    layout.Layout(version: layout.sidecar_version, view: "table", collapsed: [])
  layout.registry(table)
  |> notation.lookup(record)
  |> fn(n) { n.id }
  |> should.equal("table")

  let diagram =
    layout.Layout(
      version: layout.sidecar_version,
      view: "diagram",
      collapsed: [],
    )
  layout.registry(diagram)
  |> notation.lookup(case_node_value)
  |> fn(n) { n.id }
  |> should.equal("diagram")

  let unknown =
    layout.Layout(
      version: layout.sidecar_version,
      view: "something-else",
      collapsed: [],
    )
  layout.registry(unknown)
  |> notation.lookup(record)
  |> fn(n) { n.id }
  |> should.equal("text")
}

pub fn sidecar_is_never_load_bearing_test() {
  // The pitfall-5 property over the whole corpus: a program renders with a
  // sidecar that is absent, garbage, or wrong-version exactly as it does
  // with the text view - the document never depends on the display layer.
  let broken = ["", "not json", "{\"version\": 999}"]
  list.each(programs, fn(entry) {
    let #(id, document_text) = entry
    let assert Ok(node) = document.open(document_text)
    let baseline =
      cell.to_text(notation.render(notations.text_view(), [], node))
    list.each(broken, fn(sidecar) {
      let rendered =
        cell.to_text(notation.render(
          layout.registry(layout.load(sidecar)),
          [],
          node,
        ))
      rendered |> should.equal(baseline)
    })
    io.println("ok: " <> id)
  })
}
