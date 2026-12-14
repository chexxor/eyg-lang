import eyg/ir/dag_json
import eyg/parser
import eyg/parser/parser.{Declaration, Expected, InvalidExternDeclaration} as _
import eyg/parser/token.{Extern}
import gleam/json
import gleam/list
import gleam/option.{Some}
import gleeunit/should

// The declaration `extern <name> : <type>` desugars to a Vacant binding
// (PROPOSAL.md §2): the name is in scope for the rest of the block, and the
// ascription is recorded in the declaration table instead of the binding.

pub fn extern_desugars_to_vacant_binding_test() {
  let assert Ok(#(gathered, declarations, left)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit) -> String\n{http}",
    )
  should.equal(left, [])
  should.equal(declarations, [
    Declaration(name: "http", type_: "(Unit) -> String", span: #(0, 6)),
  ])
  // The gathered assignments carry the name bound to Vacant, the body
  // follows as the tail.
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

pub fn extern_works_in_expression_position_test() {
  // `eval`/`run` read through the expression parser; extern desugars there
  // exactly as it does at the head of a block.
  let assert Ok(source) =
    parser.all_from_string("extern http : (Unit) -> String\n{http}")
  should.equal(
    dag_json.to_string(source),
    "{\"0\":\"l\",\"l\":\"http\",\"t\":{\"0\":\"a\",\"a\":{\"0\":\"u\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"http\"},\"f\":{\"0\":\"e\",\"l\":\"http\"}}},\"v\":{\"0\":\"z\"}}",
  )
}

pub fn extern_chains_with_let_test() {
  let assert Ok(#(gathered, declarations, left)) =
    parser.block_with_declarations_from_string(
      "let x = 1\nextern y : Int\n{x, y}",
    )
  should.equal(left, [])
  should.equal(declarations, [
    Declaration(name: "y", type_: "Int", span: #(10, 16)),
  ])
  let #(assignments, tail) = gathered
  // Both bindings are gathered, the body is the tail.
  should.equal(list.length(assignments), 2)
  let assert Some(_) = tail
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

pub fn declaration_table_round_trips_through_dag_json_test() {
  // The table is readable data: it survives the content-addressed encoding
  // the hub and the loader use.
  let assert Ok(#(_, declarations, _)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit) -> String\nextern clock : (Unit) -> Int\n{}",
    )
  let table = parser.declaration_table(declarations)
  let assert Ok(decoded) =
    json.parse_bits(dag_json.to_block(table), dag_json.decoder(Nil))
  should.equal(decoded, table)
}

pub fn ascription_whitespace_is_normalised_test() {
  // Two spellings of one ascription share one identity: the text is recorded
  // with the arrows kept and the spacing normalised.
  let assert Ok(#(_, tight, _)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit)->String\n{}",
    )
  let assert Ok(#(_, spaced, _)) =
    parser.block_with_declarations_from_string(
      "extern http : (Unit) -> String\n{}",
    )
  should.equal(tight, spaced)
  should.equal(tight, [
    Declaration(name: "http", type_: "(Unit) -> String", span: #(0, 6)),
  ])
}

pub fn nested_ascription_keeps_its_parens_test() {
  let assert Ok(#(_, declarations, _)) =
    parser.block_with_declarations_from_string(
      "extern apply : ((Unit) -> String) -> Int\n{}",
    )
  should.equal(declarations, [
    Declaration(name: "apply", type_: "((Unit) -> String) -> Int", span: #(0, 6)),
  ])
}

pub fn extern_is_a_reserved_keyword_test() {
  // `extern` is a keyword: it cannot be a binding name, and a name one edit
  // away is blamed with the keyword offered.
  should.equal(
    parser.all_from_string("let extern = 1"),
    Error(
      Expected(expected: "a name or `{` to destructure", found: Extern, span: #(
        4,
        10,
      )),
    ),
  )
}

pub fn malformed_extern_without_a_name_test() {
  // The keyword must be followed by a name: the `:` where the name belongs
  // is what the error points at.
  should.equal(
    parser.all_from_string("extern : Int"),
    Error(InvalidExternDeclaration(span: #(7, 8))),
  )
}

pub fn malformed_extern_without_a_colon_test() {
  let assert Error(Expected(expected, _, _)) =
    parser.all_from_string("extern http Int")
  should.equal(expected, "a `:` after the extern name")
}

pub fn malformed_extern_without_a_type_test() {
  // `extern http :` with nothing after the colon: the body's `{` is not an
  // ascription, and the error points at it.
  should.equal(
    parser.all_from_string("extern http :\n{}"),
    Error(InvalidExternDeclaration(span: #(14, 15))),
  )
}

pub fn malformed_extern_with_a_non_name_test() {
  should.equal(
    parser.all_from_string("extern 5 : Int"),
    Error(InvalidExternDeclaration(span: #(7, 8))),
  )
}

pub fn malformed_extern_with_a_dangling_arrow_test() {
  // An arrow must be followed by a type: the body's `{` is not one.
  should.equal(
    parser.all_from_string("extern http : Int ->\n{}"),
    Error(InvalidExternDeclaration(span: #(21, 22))),
  )
}

pub fn malformed_extern_with_an_unclosed_ascription_test() {
  // The `(` never closes: the body's `{` is where the ascription breaks.
  should.equal(
    parser.all_from_string("extern http : (Unit -> String\n{}"),
    Error(InvalidExternDeclaration(span: #(30, 31))),
  )
}
