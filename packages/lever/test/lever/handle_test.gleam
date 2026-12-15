import gleam/list
import gleam/string
import gleeunit/should
import lever/handle
import lever/provenance
import lever/run
import lever/value

// L1.2/L1.3 handle model: the editable widget tree rebuilt from a traced
// value. Pure programs yield editable leaves at the tracer's paths; computed
// regions (lambda applications, closures) degrade to Frozen with a reason.

fn traced_of(src: String) -> provenance.Traced {
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  traced
}

pub fn record_fields_become_editable_leaves_test() {
  let assert handle.Record(fields:) =
    handle.from_traced(traced_of(
      "let person = {name: \"Alice\", age: 30}\nperson",
    ))
  fields |> list.length |> should.equal(2)
  fields |> list.map(fn(field) { field.0 }) |> should.equal(["age", "name"])
  fields
  |> list.all(fn(field) {
    case field.1 {
      handle.Leaf(..) -> True
      _ -> False
    }
  })
  |> should.equal(True)
}

pub fn list_elements_become_editable_leaves_test() {
  let assert handle.Items(items:) =
    handle.from_traced(traced_of("let xs = [1, 2, 3]\nxs"))
  items |> list.length |> should.equal(3)
  items
  |> list.all(fn(item) {
    case item {
      handle.Leaf(..) -> True
      _ -> False
    }
  })
  |> should.equal(True)
}

pub fn a_leaf_carries_its_literal_and_current_text_test() {
  let assert handle.Leaf(display, _, kind, current) =
    handle.from_traced(traced_of("let x = 42\nx"))
  // The editor prefill is the current literal, and the display is the M0
  // Number widget for it.
  current |> should.equal("42")
  kind |> should.equal(handle.IntKind)
  display |> should.equal(value.Number(42))
}

pub fn a_closure_is_frozen_with_a_reason_test() {
  let assert handle.Frozen(_, reason) =
    handle.from_traced(traced_of("let f = (x) -> { x }\nf"))
  string.is_empty(reason) |> should.equal(False)
}

pub fn a_computed_field_mixes_frozen_and_leaf_in_one_record_test() {
  // `v` comes from applying a lambda (Computed origin); `w` is a literal.
  let src = "let id = (x) -> { x }\nlet r = {v: id(5), w: 6}\nr"
  let assert handle.Record(fields:) = handle.from_traced(traced_of(src))
  let assert Ok(v_editable) = list.key_find(fields, "v")
  let assert handle.Frozen(..) = v_editable
  let assert Ok(w_editable) = list.key_find(fields, "w")
  let assert handle.Leaf(..) = w_editable
}

pub fn to_text_renders_the_editable_tree_test() {
  handle.from_traced(traced_of(
    "let person = {name: \"Alice\", age: 30}\nperson",
  ))
  |> handle.to_text
  |> should.equal("{age: 30, name: \"Alice\"}")
}

pub fn a_pure_program_offers_editing_test() {
  handle.from_traced(traced_of("let x = 42\nx"))
  |> handle.has_editable_leaves
  |> should.equal(True)
}

pub fn a_closure_program_offers_no_editing_test() {
  handle.from_traced(traced_of("let f = (x) -> { x }\nf"))
  |> handle.has_editable_leaves
  |> should.equal(False)
}
