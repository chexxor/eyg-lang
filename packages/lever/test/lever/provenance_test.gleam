import gleeunit/should
import lever/provenance
import lever/run

// L1.1 divergence control (lever.md): for every pure program the shadow
// tracer's value must equal the real interpreter's value, so the canvas can
// show the traced value without drifting from M0.
//
// Only pure IR-subset programs are cross-checked here. Builtins and effects
// are refused by the tracer (`Unsupported`) and fall through to the freshness
// gate (L1.5); the real interpreter renders them but editing is not offered,
// so there is nothing to cross-check for them.
//
// Each program is a trailing expression, matching how `parser.all_from_string`
// (via `run.source_to_node`) parses a whole `let` chain into one node.

fn agrees(src: String) {
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  let assert Ok(real) = run.evaluate(src)
  provenance.show(traced.value) |> should.equal(provenance.show(real))
}

pub fn integer_literal_test() {
  agrees("42")
}

pub fn let_and_variable_test() {
  agrees("let x = 42\nx")
}

pub fn record_field_select_test() {
  agrees("let person = {name: \"Alice\", age: 30}\nperson.name")
}

pub fn record_whole_test() {
  agrees("let person = {name: \"Alice\", age: 30}\nperson")
}

pub fn list_literal_test() {
  agrees("let xs = [1, 2, 3]\nxs")
}

pub fn lambda_application_test() {
  agrees("let f = (x) -> { x }\nf(4)")
}

pub fn destructuring_test() {
  agrees("let person = {name: \"Bob\", age: 25}\nlet {name} = person\n{name}")
}

pub fn record_field_origin_traces_to_a_leaf_test() {
  // Provenance flows through `let` and select: the value of `person.name`
  // carries the origin of the literal that produced it, not a Computed
  // fallback. This is what makes the field an editable handle at M1.
  let assert Ok(node) =
    run.source_to_node("let person = {name: \"Alice\", age: 30}\nperson.name")
  let assert Ok(traced) = provenance.trace_program(node)
  let is_leaf = case traced.origin {
    provenance.At(_) -> True
    _ -> False
  }
  is_leaf |> should.equal(True)
}
