import eyg/ir/dag_json as codec
import eyg/ir/helpers
import eyg/ir/integer
import eyg/ir/tree
import gleam/bit_array
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/io
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should
import multiformats/cid/v1
import simplifile

type Fixture {
  Fixture(name: String, source: Dynamic, cid: String)
}

fn suite_decoder() {
  decode.list({
    use name <- decode.field("name", decode.string)

    use source <- decode.field(
      "source",
      decode.new_primitive_decoder("raw", Ok),
    )
    use cid <- decode.field("cid", decode.string)
    decode.success(Fixture(name, source, cid))
  })
}

pub fn ir_suite_test() {
  let tests =
    simplifile.read_bits("../../spec/ir_suite.json")
    |> should.be_ok
    |> json.parse_bits(suite_decoder())
    |> should.be_ok

  list.map(tests, fn(fixture) {
    let Fixture(name, raw, expected) = fixture
    let source =
      decode.run(raw, codec.decoder(Nil))
      |> should.be_ok

    let calculated =
      helpers.cid_from_tree(source)
      |> v1.to_string

    case calculated == expected {
      True -> Nil
      False -> {
        io.println(calculated)
        panic as { "test failed for " <> name }
      }
    }
  })
}

// Decoding an integer succeeds exactly when the target can represent it. On
// JavaScript the native JSON parser rounds a value outside the safe range, so
// it is rejected; on Erlang the same input is an exact bignum and decodes
// fine. Asserting against `integer.is_safe` keeps the test correct on both
// targets (it can't be a shared spec fixture for that reason).
pub fn decode_out_of_safe_range_integer_test() {
  json.parse("{\"0\":\"i\",\"v\":999999999999999000000}", codec.decoder(Nil))
  |> result.is_ok
  |> should.equal(integer.is_safe(999_999_999_999_999 * 1_000_000))
}

pub fn decode_in_range_integer_test() {
  json.parse("{\"0\":\"i\",\"v\":5}", codec.decoder(Nil))
  |> should.be_ok
}

pub fn reference_round_trip_test() {
  let cid = codec.vacant_cid
  let references = [
    tree.reference(cid),
    tree.package("standard"),
    tree.version("standard", 3),
    tree.release("standard", 3, cid),
    tree.relative("./module.eyg"),
  ]

  references
  |> list.each(fn(reference) {
    reference
    |> codec.to_string
    |> json.parse(codec.decoder(Nil))
    |> should.equal(Ok(reference))
  })
}

pub fn reject_pinned_reference_without_version_test() {
  let source =
    "{\"0\":\"@\",\"p\":\"standard\",\"l\":{\"/\":\""
    <> v1.to_string(codec.vacant_cid)
    <> "\"}}"

  source
  |> json.parse(codec.decoder(Nil))
  |> result.is_error
  |> should.be_true
}

// The spanned read: a document read as text, each node given the bytes it was
// written with. The wire is unchanged - these tests are about a tool that has the
// text in hand and has to say where the node it blames sits in it.

/// The documents the error corpus keeps as IR, read exactly as they are written.
fn corpus_documents() -> List(#(String, String)) {
  [
    #("D1", "../../spec/error_corpus/fixtures/D1.bad_effect.eyg.json"),
    #("D2", "../../spec/error_corpus/fixtures/D2.bad_builtin_arg.eyg.json"),
    #("D3", "../../spec/error_corpus/fixtures/D3.missing_import.eyg.json"),
  ]
  |> list.map(fn(where) {
    let #(name, path) = where
    #(name, read_document(path))
  })
}

/// Every document these tests read: the corpus as written, and every shape the
/// envelope holds written the way this codec writes it.
fn all_documents() -> List(#(String, String)) {
  list.append(corpus_documents(), suite_documents())
}

/// A tree for every shape the envelope holds, written the way this codec writes.
fn suite_documents() -> List(#(String, String)) {
  simplifile.read_bits("../../spec/ir_suite.json")
  |> should.be_ok
  |> json.parse_bits(suite_decoder())
  |> should.be_ok
  |> list.map(fn(fixture) {
    let Fixture(name, raw, _cid) = fixture
    let source = decode.run(raw, codec.decoder(Nil)) |> should.be_ok
    #(name, codec.to_string(source))
  })
}

/// Every node of a tree, in the order a reader meets them: the node, then its
/// children in the order the term has them.
fn walked(node: tree.Node(#(Int, Int))) -> List(tree.Node(#(Int, Int))) {
  let #(expression, _span) = node
  case expression {
    tree.Lambda(_, body) -> [node, ..walked(body)]
    tree.Apply(function, argument) -> [
      node,
      ..list.append(walked(function), walked(argument))
    ]
    tree.Let(_, value, then) -> [
      node,
      ..list.append(walked(value), walked(then))
    ]
    _ -> [node]
  }
}

fn read_document(path: String) -> String {
  simplifile.read(path) |> should.be_ok
}

/// The bytes a span covers, cut out of the document.
fn covered(document: String, span: #(Int, Int)) -> String {
  let #(from, to) = span
  document
  |> bit_array.from_string
  |> bit_array.slice(at: from, take: to - from)
  |> result.try(bit_array.to_string)
  |> result.unwrap("")
}

/// A document read with the span of each node made visible.
fn spanned(document: String) -> tree.Node(#(Int, Int)) {
  codec.decode_spanned(document, fn(span) { span }) |> should.be_ok
}

/// The span of each node, in the order a reader meets them.
fn spans(document: String) -> List(#(Int, Int)) {
  document
  |> spanned
  |> walked
  |> list.map(fn(node) { node.1 })
}

pub fn spanned_read_agrees_with_read_test() {
  // Giving a node its span must not change what it reads to: the spans are read
  // alongside the term, never instead of it.
  list.each(all_documents(), fn(document) {
    let #(name, text) = document
    let plain =
      json.parse(text, codec.decoder(Nil))
      |> result.map_error(fn(_decode_error) { Nil })
    should.equal(#(name, codec.decode_spanned(text, fn(_span) { Nil })), #(
      name,
      plain,
    ))
  })
}

pub fn spanned_nodes_are_their_own_bytes_test() {
  // Each node's bytes are that node and nothing else: cut them out of the document
  // and the same node reads back.
  list.each(all_documents(), fn(document) {
    let #(name, text) = document
    spanned(text)
    |> walked
    |> list.each(fn(node) {
      let read_back =
        covered(text, node.1)
        |> json.parse(codec.decoder(Nil))
        |> result.map(tree.clear_annotation)
      should.equal(#(name, read_back), #(name, Ok(tree.clear_annotation(node))))
    })
  })
}

pub fn spanned_d1_node_spans_test() {
  let text =
    read_document("../../spec/error_corpus/fixtures/D1.bad_effect.eyg.json")
  let func = "{\"0\":\"p\",\"l\":\"Log\"}"
  let argument = "{\"0\":\"s\",\"v\":\"x\"}"
  // The document this pins, byte for byte: the effect applied to a string.
  should.equal(
    text,
    "{\"0\":\"a\",\"f\":" <> func <> ",\"a\":" <> argument <> "}",
  )

  let func_at = string.byte_size("{\"0\":\"a\",\"f\":")
  let argument_at =
    func_at + string.byte_size(func) + string.byte_size(",\"a\":")

  should.equal(spans(text), [
    #(0, string.byte_size(text)),
    #(func_at, func_at + string.byte_size(func)),
    #(argument_at, argument_at + string.byte_size(argument)),
  ])
}

pub fn spanned_d2_node_spans_test() {
  let text =
    read_document(
      "../../spec/error_corpus/fixtures/D2.bad_builtin_arg.eyg.json",
    )
  let func = "{\"0\":\"p\",\"l\":\"Log\"}"
  let inner =
    "{\"0\":\"a\",\"f\":{\"0\":\"b\",\"l\":\"int_add\"},\"a\":{\"0\":\"i\",\"v\":1}}"
  let inner_func = "{\"0\":\"b\",\"l\":\"int_add\"}"
  let inner_argument = "{\"0\":\"i\",\"v\":1}"
  should.equal(text, "{\"0\":\"a\",\"f\":" <> func <> ",\"a\":" <> inner <> "}")

  let func_at = string.byte_size("{\"0\":\"a\",\"f\":")
  let inner_at = func_at + string.byte_size(func) + string.byte_size(",\"a\":")
  let inner_func_at = inner_at + string.byte_size("{\"0\":\"a\",\"f\":")
  let inner_argument_at =
    inner_func_at + string.byte_size(inner_func) + string.byte_size(",\"a\":")

  should.equal(spans(text), [
    #(0, string.byte_size(text)),
    #(func_at, func_at + string.byte_size(func)),
    #(inner_at, inner_at + string.byte_size(inner)),
    #(inner_func_at, inner_func_at + string.byte_size(inner_func)),
    #(inner_argument_at, inner_argument_at + string.byte_size(inner_argument)),
  ])
}

pub fn a_document_that_is_not_the_term_claims_no_positions_test() {
  // A member the decoder does not read: the term is the same term, but these are
  // not the bytes of it, so no position is claimed and the reader stays where it
  // was - a document with no position at all.
  let extra = "{\"0\":\"u\",\"zzz\":1}"
  json.parse(extra, codec.decoder(Nil)) |> should.be_ok
  should.be_error(codec.decode_spanned(extra, fn(span) { span }))

  // The same member written twice: which node is which is not knowable.
  let duplicate = "{\"0\":\"u\",\"0\":\"c\"}"
  json.parse(duplicate, codec.decoder(Nil)) |> should.be_ok
  should.be_error(codec.decode_spanned(duplicate, fn(span) { span }))

  // A tag this grammar does not have.
  should.be_error(
    codec.decode_spanned("{\"0\":\"not a node\"}", fn(span) { span }),
  )

  // Not a document.
  should.be_error(
    codec.decode_spanned("{\"0\":\"u\"} trailing", fn(span) { span }),
  )
  should.be_error(codec.decode_spanned("", fn(span) { span }))
}
