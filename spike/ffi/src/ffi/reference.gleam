// Run the spike's fixtures through the *shipped* reference interpreter.
//
// The point is structural: break.Unrepresentable carries the builtin name and the
// arguments that broke it, and the CLI throws that payload away when it renders the
// error (packages/gleam_interpreter/src/eyg/interpreter/simple_debug.gleam:53). To
// assert a fixture of the form Unrepresentable("int_multiply", [4503599627370496, 2])
// you have to read the break, not its string. That is why this driver imports the
// interpreter as a path dependency instead of calling `eyg eval`.
//
// Nothing in packages/ is modified; the dependency is a read-only path reference.

import eyg/interpreter/break as bk
import eyg/interpreter/expression as exec
import eyg/interpreter/state as st
import eyg/interpreter/value as v
import eyg/ir/dag_json as codec
import eyg/ir/tree as ir
import gleam/dict
import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import simplifile

// One canonical shape for both sides of the comparison: what the fixture expects and
// what the interpreter actually produced.
type Shape {
  Num(Int)
  Txt(String)
  Items(List(Shape))
  Fields(List(#(String, Shape)))
  Tag(String, Shape)
  Opaque(String)
}

type Fixture {
  Fixture(
    name: String,
    source: ir.Node(Nil),
    expectation: Result(Shape, Shape),
  )
}

fn sort_fields(fields: List(#(String, Shape))) -> List(#(String, Shape)) {
  list.sort(fields, fn(a, b) { string.compare(a.0, b.0) })
}

fn render(shape: Shape) -> String {
  case shape {
    Num(number) -> int.to_string(number)
    Txt(text) -> "\"" <> text <> "\""
    Items(items) -> "[" <> string.join(list.map(items, render), ", ") <> "]"
    Fields(fields) ->
      "{"
      <> string.join(
        list.map(sort_fields(fields), fn(pair) {
          pair.0 <> ": " <> render(pair.1)
        }),
        ", ",
      )
      <> "}"
    Tag(label, inner) -> label <> "(" <> render(inner) <> ")"
    Opaque(text) -> text
  }
}

fn shape_text(shape: Result(Shape, Shape)) -> String {
  case shape {
    Ok(inner) -> "value " <> render(inner)
    Error(inner) -> "break " <> render(inner)
  }
}

// An expectation nests at most three levels deep (expect -> break -> args -> integer),
// so the decoder is three bounded levels rather than a recursive one.
fn leaf_decoder() -> decode.Decoder(Shape) {
  decode.one_of(
    decode.map(decode.int, Num),
    [
      decode.map(decode.string, Txt),
      {
        use number <- decode.field("integer", decode.int)
        decode.success(Num(number))
      },
      {
        use text <- decode.field("string", decode.string)
        decode.success(Txt(text))
      },
      decode.dict(decode.string, decode.int)
      |> decode.map(fn(_empty) { Fields([]) }),
    ],
  )
}

fn mid_decoder() -> decode.Decoder(Shape) {
  decode.one_of(
    decode.map(decode.int, Num),
    [
      decode.map(decode.string, Txt),
      {
        use number <- decode.field("integer", decode.int)
        decode.success(Num(number))
      },
      {
        use items <- decode.field("list", decode.list(leaf_decoder()))
        decode.success(Items(items))
      },
      {
        use inner <- decode.field("record", decode.dict(decode.string, leaf_decoder()))
        decode.success(Fields(dict.to_list(inner)))
      },
      decode.list(leaf_decoder())
      |> decode.map(Items),
      decode.dict(decode.string, leaf_decoder())
      |> decode.map(fn(props) { Fields(dict.to_list(props)) }),
    ],
  )
}

fn shape_decoder() -> decode.Decoder(Shape) {
  decode.one_of(
    decode.map(decode.int, Num),
    [
      decode.map(decode.string, Txt),
      {
        use number <- decode.field("integer", decode.int)
        decode.success(Num(number))
      },
      {
        use items <- decode.field("list", decode.list(mid_decoder()))
        decode.success(Items(items))
      },
      {
        use inner <- decode.field("record", decode.dict(decode.string, mid_decoder()))
        decode.success(Fields(dict.to_list(inner)))
      },
      {
        use tagged <- decode.field("tagged", {
          use label <- decode.field("label", decode.string)
          use inner <- decode.field("value", mid_decoder())
          decode.success(Tag(label, inner))
        })
        decode.success(tagged)
      },
      decode.dict(decode.string, mid_decoder())
      |> decode.map(fn(props) { Fields(dict.to_list(props)) }),
    ],
  )
}

fn expectation_decoder() -> decode.Decoder(Result(Shape, Shape)) {
  decode.one_of(
    {
      use value <- decode.field("value", shape_decoder())
      decode.success(Ok(value))
    },
    [
      {
        use kinds <- decode.field("break", decode.dict(decode.string, shape_decoder()))
        case list.first(dict.to_list(kinds)) {
          Ok(#(kind_name, payload)) -> decode.success(Error(Tag(kind_name, payload)))
          Error(Nil) -> decode.failure(Error(Opaque("empty break")), "break payload")
        }
      },
    ],
  )
}

fn fixture_decoder() -> decode.Decoder(Fixture) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", codec.decoder(Nil))
  use expectation <- decode.field("expect", expectation_decoder())
  decode.success(Fixture(name, source, expectation))
}

fn from_value(value: st.Value(Nil)) -> Shape {
  case value {
    v.Integer(number) -> Num(number)
    v.String(text) -> Txt(text)
    v.Binary(_bytes) -> Opaque("binary")
    v.LinkedList(items) -> Items(list.map(items, from_value))
    v.Record(fields) ->
      Fields(
        list.map(dict.to_list(fields), fn(pair) {
          #(pair.0, from_value(pair.1))
        }),
      )
    v.Tagged(label, inner) -> Tag(label, from_value(inner))
    _ -> Opaque("not a value")
  }
}

fn break_shape(reason: st.Reason(Nil)) -> Shape {
  case reason {
    bk.UndefinedBuiltin(identifier) -> Tag("UndefinedBuiltin", Txt(identifier))
    bk.UndefinedVariable(variable) -> Tag("UndefinedVariable", Txt(variable))
    bk.Unrepresentable(builtin, args) ->
      Tag(
        "Unrepresentable",
        Fields([
          #("args", Items(list.map(args, from_value))),
          #("builtin", Txt(builtin)),
        ]),
      )
    bk.IncorrectTerm(expected, got) ->
      Tag(
        "IncorrectTerm",
        Fields([#("expected", Txt(expected)), #("got", from_value(got))]),
      )
    bk.NoMatch(term) -> Tag("NoMatch", Fields([#("term", from_value(term))]))
    bk.MissingField(label) -> Tag("MissingField", Txt(label))
    bk.UnhandledEffect(label, lift) ->
      Tag("UnhandledEffect", Fields([#("label", Txt(label)), #("value", from_value(lift))]))
    bk.Vacant -> Tag("Vacant", Fields([]))
    _ -> Opaque("some other break")
  }
}

fn check(fixture: Fixture) -> Bool {
  let got = exec.execute(fixture.source, [])
  let actual = case got {
    Ok(value) -> Ok(from_value(value))
    Error(#(reason, _meta, _env, _k)) -> Error(break_shape(reason))
  }
  io.println("  fixture   : " <> fixture.name)
  io.println("  reference : " <> shape_text(actual))
  io.println("  expected  : " <> shape_text(fixture.expectation))
  case actual, fixture.expectation {
    Ok(a), Ok(e) -> a == e
    Error(a), Error(e) -> a == e
    _, _ -> False
  }
}

pub fn main() {
  io.println("reference interpreter, the break read structurally")
  io.println("(gleam run --module ffi/reference --target javascript --runtime node)")
  io.println("")

  let json_text = simplifile.read("fixtures/breaks.json") |> result.unwrap("[]")
  let parsed = json.parse(from: json_text, using: decode.list(fixture_decoder()))
  let fixtures = result.unwrap(parsed, [])

  case fixtures {
    [] -> io.println("could not decode fixtures/breaks.json: " <> string.inspect(parsed))
    _ -> Nil
  }

  let results = list.map(fixtures, check)
  let passed = list.count(results, fn(ok) { ok })
  let total = list.length(fixtures)

  io.println("")
  io.println(
    "fixtures " <> int.to_string(total) <> "  passed " <> int.to_string(passed)
      <> "  failed " <> int.to_string(total - passed),
  )
  io.println("")
  io.println(
    "The payload the CLI drops is visible here: the break names the builtin and the exact",
  )
  io.println("arguments that produced the unrepresentable result.")
  case passed == total {
    True -> Nil
    False -> io.println("FAILED: the fixture asserts a payload the interpreter did not produce")
  }
}
