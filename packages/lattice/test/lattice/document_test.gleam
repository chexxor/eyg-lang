import eyg/ir/tree as ir
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import gleeunit/should
import lattice/cell
import lattice/corpus_ir_snapshot.{programs}
import lattice/coverage
import lattice/document

// L0.3 (docs/plan/structured-editors/lattice.md): IR-only storage. The
// document IS the IR; `open` decodes it, `document.update` is the ONE edit
// channel, and `cell.editor` re-renders. Every test here is pure.

// --- open --------------------------------------------------------------------

pub fn open_decodes_a_corpus_program_test() {
  // The storage module's open is the same dag_json path the coverage probe
  // proved: a corpus document decodes to an IR tree.
  let assert Ok(#(_, text)) = list.first(programs)
  case document.open(text) {
    Ok(_) -> should.be_true(True)
    Error(Nil) -> should.equal("Ok", "expected the corpus document to decode")
  }
}

// --- update: the single edit channel ----------------------------------------

pub fn update_replaces_an_integer_leaf_test() {
  // let x = 5
  // x
  // The definition is child 0, so the lens for `5` sits at [0]. Editing it to
  // 9 re-renders as `let x = 9`.
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let lens = cell.Lens(path: [0], kind: cell.IntKind, current: "5")
  let assert Ok(updated) = document.update(node, lens, "9")
  cell.to_text(cell.editor(updated)) |> should.equal("let x = 9\nx")
}

pub fn update_replaces_a_variable_leaf_test() {
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let lens = cell.Lens(path: [1], kind: cell.VarKind, current: "x")
  let assert Ok(updated) = document.update(node, lens, "y")
  cell.to_text(cell.editor(updated)) |> should.equal("let x = 5\ny")
}

pub fn update_replaces_a_string_leaf_at_the_root_test() {
  // An empty path replaces the node itself.
  let node = ir.string("hello")
  let lens = cell.Lens(path: [], kind: cell.StrKind, current: "hello")
  let assert Ok(updated) = document.update(node, lens, "world")
  cell.to_text(cell.editor(updated)) |> should.equal("world")
}

pub fn update_refuses_a_non_integer_test() {
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let lens = cell.Lens(path: [0], kind: cell.IntKind, current: "5")
  case document.update(node, lens, "abc") {
    Error(document.InvalidValue(_)) -> Nil
    _ -> should.equal("InvalidValue", "expected an InvalidValue refusal")
  }
}

pub fn update_refuses_an_empty_variable_name_test() {
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let lens = cell.Lens(path: [1], kind: cell.VarKind, current: "x")
  case document.update(node, lens, "") {
    Error(document.InvalidValue(_)) -> Nil
    _ -> should.equal("InvalidValue", "expected an InvalidValue refusal")
  }
}

pub fn replace_at_an_empty_path_replaces_the_root_test() {
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let assert Ok(replaced) = document.replace_at(node, [], ir.integer(0))
  case replaced {
    #(ir.Integer(n), _) -> n |> should.equal(0)
    _ -> should.equal("Integer", "expected the root to be replaced")
  }
}

pub fn update_leaves_siblings_untouched_test() {
  // Editing the definition [0] must not touch the body [1]: the result is
  // exactly Let("x", 9, x).
  let node = ir.let_("x", ir.integer(5), ir.variable("x"))
  let lens = cell.Lens(path: [0], kind: cell.IntKind, current: "5")
  let assert Ok(updated) = document.update(node, lens, "9")
  case updated {
    #(ir.Let("x", #(ir.Integer(n), _), #(ir.Variable(v), _)), _) -> {
      n |> should.equal(9)
      v |> should.equal("x")
      Nil
    }
    _ -> should.equal("Let(x, 9, x)", "expected the edit to land at [0] only")
  }
}

// --- a concrete corpus edit --------------------------------------------------

pub fn corpus_edit_changes_the_projection_test() {
  // 01_arith begins `let x = 5`. Its first lens (pre-order) is the `5` at
  // [0]. Edit it to 9 and the projection must show `let x = 9`.
  let assert Ok(#(_, text)) =
    list.find(programs, fn(entry) { entry.0 == "small/01_arith" })
  let assert Ok(tree) = coverage.decode(text)
  let first = cell.lenses(cell.editor(tree)) |> list.first
  let assert Ok(lens) = first
  lens.path |> should.equal([0])
  lens.kind |> should.equal(cell.IntKind)
  lens.current |> should.equal("5")
  let assert Ok(updated) = document.update(tree, lens, "9")
  should.be_true(string.contains(
    cell.to_text(cell.editor(updated)),
    "let x = 9",
  ))
}

// --- the corpus property: a no-op edit is the identity ----------------------

pub fn noop_edit_is_the_identity_over_the_corpus_test() {
  // The strongest safe correctness property for the path surgery: for every
  // lens of every representable program, re-applying the lens's own current
  // text must succeed and leave the rendered projection unchanged. If a path
  // pointed anywhere but its own node, the projection would move.
  let failures =
    list.flat_map(programs, fn(entry) {
      let #(_, text) = entry
      case coverage.classify(text) {
        Ok(coverage.Representable) -> {
          let assert Ok(tree) = coverage.decode(text)
          let before = cell.to_text(cell.editor(tree))
          // list.filter_map keeps the Ok values: a failure is Ok(desc), a
          // success is Error(Nil) and is dropped.
          list.filter_map(cell.lenses(cell.editor(tree)), fn(lens) {
            case document.update(tree, lens, lens.current) {
              Ok(updated) ->
                case cell.to_text(cell.editor(updated)) == before {
                  True -> Error(Nil)
                  False -> Ok(entry.0 <> " @" <> path_to_string(lens.path))
                }
              Error(_) -> Ok(entry.0 <> " @" <> path_to_string(lens.path))
            }
          })
        }
        _ -> []
      }
    })
  failures |> should.equal([])
}

pub fn every_lens_path_resolves_after_an_edit_test() {
  // After a no-op edit, every lens path in the NEW tree must still resolve -
  // the surgery rebuilds ancestors without orphaning any projection path.
  let runs_off =
    list.flat_map(programs, fn(entry) {
      let #(_, text) = entry
      case coverage.classify(text) {
        Ok(coverage.Representable) -> {
          let assert Ok(tree) = coverage.decode(text)
          let lens_paths =
            cell.lenses(cell.editor(tree)) |> list.map(fn(lens) { lens.path })
          // Rebuild through the first lens, then re-check all paths.
          case list.first(lens_paths) {
            Ok(first_path) -> {
              let assert Ok(rebuilt) =
                document.replace_at(tree, first_path, node_at(tree, first_path))
              let new_paths =
                cell.lenses(cell.editor(rebuilt))
                |> list.map(fn(lens) { lens.path })
              list.filter(new_paths, fn(path) {
                negates(resolves(rebuilt, path))
              })
            }
            Error(Nil) -> []
          }
        }
        _ -> []
      }
    })
  runs_off |> should.equal([])
}

// --- helpers -----------------------------------------------------------------

// The child at `index`, or None - the same walk weave's selection.gleam uses.
fn child_at(children: List(ir.Node(Nil)), index: Int) -> Option(ir.Node(Nil)) {
  case children {
    [] -> None
    [child, ..rest] ->
      case index {
        0 -> Some(child)
        _ -> child_at(rest, index - 1)
      }
  }
}

fn resolves(node: ir.Node(Nil), path: List(Int)) -> Bool {
  case path {
    [] -> True
    [step, ..rest] ->
      case child_at(ir.children(node), step) {
        Some(child) -> resolves(child, rest)
        None -> False
      }
  }
}

// The node a path reaches (total: returns Vacant when it runs off).
fn node_at(node: ir.Node(Nil), path: List(Int)) -> ir.Node(Nil) {
  case path {
    [] -> node
    [step, ..rest] ->
      case child_at(ir.children(node), step) {
        Some(child) -> node_at(child, rest)
        None -> ir.vacant()
      }
  }
}

// Negation spelled with a case: `gleam format` splits a leading `not` onto its
// own line and the parser reads it as an unknown variable (L0.2 trap).
fn negates(value: Bool) -> Bool {
  case value {
    True -> False
    False -> True
  }
}

fn path_to_string(path: List(Int)) -> String {
  "[" <> string.join(list.map(path, int.to_string), ", ") <> "]"
}
