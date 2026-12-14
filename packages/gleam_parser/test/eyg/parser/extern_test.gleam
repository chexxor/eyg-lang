import eyg/ir/dag_json
import eyg/parser
import eyg/parser/parser.{Declaration} as _
import gleam/list
import gleam/option.{Some}
import gleeunit/should

pub fn extern_desugars_to_vacant_binding_test() {
  let assert Ok(#(gathered, declarations, left)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit) -> String\n{http}",
    )
  should.equal(left, [])
  should.equal(declarations, [
    Declaration(name: "http", type_: "(Unit) -> String", span: #(0, 6)),
  ])
  // The declaration desugars to a Vacant binding: the gathered assignments
  // carry the name bound to Vacant, the body follows as the tail.
  let #(assignments, tail) = gathered
  should.equal(list.length(assignments), 1)
  let assert Ok(#("http", vacant, span)) = list.first(assignments)
  should.equal(dag_json.to_string(vacant), "{\"0\":\"z\"}")
  should.equal(vacant.1, #(7, 11))
  should.equal(span, #(0, 37))
  let assert Some(body) = tail
  should.equal(body.1, #(31, 37))
  // `{http}` is the record extension of the Vacant-bound name.
  should.equal(
    dag_json.to_string(body),
    "{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"http\"},\"f\":{\"0\":\"e\",\"l\":\"http\"}}}",
  )
}

pub fn declaration_table_is_ir_data_test() {
  let assert Ok(#(_, declarations, left)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit) -> String\nextern clock : (Unit) -> Int\n{}",
    )
  should.equal(left, [])
  should.equal(declarations, [
    Declaration(name: "http", type_: "(Unit) -> String", span: #(0, 6)),
    Declaration(name: "clock", type_: "(Unit) -> Int", span: #(31, 37)),
  ])
  // The table is a list of `{name, type}` records in source order, as IR data.
  should.equal(
    dag_json.to_string(parser.declaration_table(declarations)),
    "{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"ta\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"s\",\"v\":\"(Unit) -> Int\"},\"f\":{\"0\":\"e\",\"l\":\"type\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"s\",\"v\":\"clock\"},\"f\":{\"0\":\"e\",\"l\":\"name\"}}},\"f\":{\"0\":\"c\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"s\",\"v\":\"(Unit) -> String\"},\"f\":{\"0\":\"e\",\"l\":\"type\"}}},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"s\",\"v\":\"http\"},\"f\":{\"0\":\"e\",\"l\":\"name\"}}},\"f\":{\"0\":\"c\"}}}",
  )
}
