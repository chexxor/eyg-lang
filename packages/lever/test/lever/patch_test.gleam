import eyg/interpreter/expression
import eyg/ir/tree as ir
import gleam/list
import gleeunit/should
import lever/patch
import lever/provenance
import lever/run

// L1.2 constant lens: the provenance path a traced leaf carries must walk
// back down the IR and patch the literal, and the patched tree must
// re-evaluate to the edited value. Unit cases check the walker on hand-built
// trees; the integration cases drive a real program through
// parse -> trace -> patch -> re-evaluate, which is what proves the tracer's
// paths and this module's descent agree.

fn m() -> #(Int, Int) {
  #(0, 0)
}

pub fn replace_let_definition_test() {
  let root = #(
    ir.Let(label: "x", definition: #(ir.Integer(42), m()), body: #(
      ir.Variable("x"),
      m(),
    )),
    m(),
  )
  let assert Ok(patched) =
    patch.replace_at(root, [provenance.LetDef], #(ir.Integer(43), m()))
  patched
  |> should.equal(#(
    ir.Let(label: "x", definition: #(ir.Integer(43), m()), body: #(
      ir.Variable("x"),
      m(),
    )),
    m(),
  ))
}

pub fn replace_apply_argument_test() {
  let root = #(
    ir.Apply(func: #(ir.Variable("f"), m()), argument: #(ir.Integer(1), m())),
    m(),
  )
  let assert Ok(patched) =
    patch.replace_at(root, [provenance.ApplyArg], #(ir.Integer(2), m()))
  patched
  |> should.equal(#(
    ir.Apply(func: #(ir.Variable("f"), m()), argument: #(ir.Integer(2), m())),
    m(),
  ))
}

pub fn empty_path_replaces_the_node_test() {
  let assert Ok(patched) =
    patch.replace_at(#(ir.Integer(1), m()), [], #(ir.Integer(2), m()))
  patched |> should.equal(#(ir.Integer(2), m()))
}

pub fn path_that_runs_off_the_tree_is_an_error_test() {
  // A LetDef step into an integer leaf: there is no child to descend into.
  let result =
    patch.replace_at(#(ir.Integer(1), m()), [provenance.LetDef], #(
      ir.Integer(2),
      m(),
    ))
  let is_error = case result {
    Ok(_) -> False
    Error(_) -> True
  }
  is_error |> should.equal(True)
}

pub fn edit_keeps_before_and_after_test() {
  let root = #(ir.Integer(1), m())
  let assert Ok(edit) = patch.edit(root, [], #(ir.Integer(2), m()))
  edit
  |> should.equal(
    patch.Edit(before: #(ir.Integer(1), m()), after: #(ir.Integer(2), m())),
  )
}

pub fn patching_a_let_constant_changes_the_result_test() {
  let src = "let x = 42\nx"
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  let assert provenance.At(leaf) = traced.origin
  let assert Ok(patched) = patch.replace_at(node, leaf, #(ir.Integer(43), m()))
  let assert Ok(result) = expression.execute(patched, [])
  provenance.show(result) |> should.equal("43")
}

pub fn patching_a_record_field_changes_the_selected_value_test() {
  let src = "let person = {name: \"Alice\", age: 30}\nperson.name"
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  let assert provenance.At(leaf) = traced.origin
  let assert Ok(patched) =
    patch.replace_at(node, leaf, #(ir.String("Bob"), m()))
  let assert Ok(result) = expression.execute(patched, [])
  provenance.show(result) |> should.equal("\"Bob\"")
}

pub fn patching_one_field_leaves_the_other_test() {
  let src = "let person = {name: \"Alice\", age: 30}\nperson"
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  let assert provenance.RecordFields(fields) = traced.origin
  let assert Ok(provenance.At(name_leaf)) = list.key_find(fields, "name")
  let assert Ok(patched) =
    patch.replace_at(node, name_leaf, #(ir.String("Bob"), m()))
  let assert Ok(result) = expression.execute(patched, [])
  provenance.show(result) |> should.equal("{age: 30, name: \"Bob\"}")
}
