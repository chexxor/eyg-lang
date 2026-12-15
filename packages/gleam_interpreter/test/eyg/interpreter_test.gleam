import dag_json
import eyg/interpreter/break
import eyg/interpreter/expression as r
import eyg/interpreter/ffi
import eyg/interpreter/state
import eyg/interpreter/value as v
import eyg/ir/dag_json as codec
import eyg/ir/tree as ir
import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json
import gleam/list
import gleam/string
import gleeunit/should
import simplifile

type Value =
  state.Value(Nil)

type Fixture {
  Fixture(
    name: String,
    source: ir.Node(Nil),
    effects: List(Effect),
    // Host modules this fixture declares. Registering them is what makes the
    // foreign names in `source` callable at all.
    ffi: List(String),
    final: Result(Value, state.Reason(Nil)),
  )
}

type Effect {
  Effect(label: String, lift: Value, reply: Value)
}

fn value_decoder() {
  use <- decode.recursive
  decode.one_of(
    {
      use bytes <- decode.field("binary", dag_json.decode_bytes())
      decode.success(v.Binary(bytes))
    },
    [
      {
        use integer <- decode.field("integer", decode.int)
        decode.success(v.Integer(integer))
      },
      {
        use string <- decode.field("string", decode.string)
        decode.success(v.String(string))
      },
      {
        use items <- decode.field("list", decode.list(value_decoder()))
        decode.success(v.LinkedList(items))
      },
      {
        use items <- decode.field(
          "record",
          decode.dict(decode.string, value_decoder()),
        )
        decode.success(v.Record(items))
      },
      {
        use tagged <- decode.field("tagged", {
          use label <- decode.field("label", decode.string)
          use value <- decode.field(
            "value",
            decode.one_of(
              {
                // This should be a recursive call to value_decoder,
                // however that crashes with a stack overflow.
                use integer <- decode.field("integer", decode.int)
                decode.success(v.Integer(integer))
              },
              [
                {
                  use items <- decode.field(
                    "record",
                    decode.dict(decode.string, value_decoder()),
                  )
                  decode.success(v.Record(items))
                },
                {
                  use string <- decode.field("string", decode.string)
                  decode.success(v.String(string))
                },
                {
                  use items <- decode.field(
                    "list",
                    decode.list(value_decoder()),
                  )
                  decode.success(v.LinkedList(items))
                },
              ],
            ),
          )
          decode.success(v.Tagged(label, value))
        })
        decode.success(tagged)
      },
    ],
  )
}

fn effect_decoder() {
  use label <- decode.field("label", decode.string)
  use lift <- decode.field("lift", value_decoder())
  use reply <- decode.field("reply", value_decoder())

  decode.success(Effect(label, lift, reply))
}

// A break can carry a value. The flat form (`{"UndefinedVariable": "acc"}`)
// is kept for the breaks that carry only a name; the structured form
// (`{"Unrepresentable": {"builtin": ..., "args": [...]}}`) is for the breaks
// whose payload is what the assertion is about.
fn unrepresentable_decoder() {
  use builtin <- decode.field("builtin", decode.string)
  use args <- decode.field("args", decode.list(value_decoder()))
  decode.success(break.Unrepresentable(builtin, args))
}

fn incorrect_term_decoder() {
  use expected <- decode.field("expected", decode.string)
  use got <- decode.field("got", value_decoder())
  decode.success(break.IncorrectTerm(expected, got))
}

// A perform with no handler in the machine's stack raises this break, carrying
// the value the program lifted. The payload is the assertion: the label alone is
// not enough to pin what the program actually raised.
fn unhandled_effect_decoder() {
  use label <- decode.field("label", decode.string)
  use lift <- decode.field("value", value_decoder())
  decode.success(break.UnhandledEffect(label, lift))
}

fn expectation_decoder() {
  decode.one_of(
    {
      use expected <- decode.field("value", value_decoder())
      decode.success(Ok(expected))
    },
    [
      {
        use expected <- decode.field(
          "break",
          decode.one_of(
            {
              use var <- decode.field("UndefinedVariable", decode.string)
              decode.success(Error(break.UndefinedVariable(var)))
            },
            [
              {
                use identifer <- decode.field("UndefinedBuiltin", decode.string)
                decode.success(Error(break.UndefinedBuiltin(identifer)))
              },
              {
                use _ <- decode.field("NotImplemented", decode.string)
                decode.success(Error(break.Vacant))
              },
              {
                use reason <- decode.field(
                  "Unrepresentable",
                  unrepresentable_decoder(),
                )
                decode.success(Error(reason))
              },
              {
                use reason <- decode.field(
                  "IncorrectTerm",
                  incorrect_term_decoder(),
                )
                decode.success(Error(reason))
              },
              {
                use reason <- decode.field(
                  "UnhandledEffect",
                  unhandled_effect_decoder(),
                )
                decode.success(Error(reason))
              },
            ],
          ),
        )
        decode.success(expected)
      },
    ],
  )
}

fn suite_decoder() {
  decode.list({
    use name <- decode.field("name", decode.string)
    use source <- decode.field("source", codec.decoder(Nil))
    use effects <- decode.optional_field(
      "effects",
      [],
      decode.list(effect_decoder()),
    )
    use hosts <- decode.optional_field("ffi", [], decode.list(decode.string))
    use expected <- decode.map(expectation_decoder())
    Fixture(name, source, effects, hosts, expected)
  })
}

fn check_evaluated(name, got, expected) {
  case got, expected {
    Ok(got), Ok(expected) -> should.equal(got, expected)
    Error(#(got, _, _, _)), Error(expected) -> should.equal(got, expected)

    Error(#(reason, _, _, _)), Ok(_) -> {
      panic as { name <> " failed because " <> string.inspect(reason) }
    }
    _, _ -> {
      let _ = echo got
      panic as { name <> " failed" }
    }
  }
}

pub fn evaluation_suite_test() {
  let dir = "../../spec/evaluation/"
  let tests =
    [
      "core_suite.json",
      "builtins_suite.json",
      "effects_suite.json",
      "ffi_suite.json",
    ]
    |> list.map(fn(file) {
      simplifile.read_bits(dir <> file)
      |> should.be_ok
      |> json.parse_bits(suite_decoder())
      |> should.be_ok
    })
    |> list.flatten

  io.println(
    "Reference runtime: "
    <> int.to_string(list.length(tests))
    <> " fixtures from spec/evaluation/",
  )

  list.map(tests, fn(fixture) {
    let Fixture(name, source, effects, hosts, expected) = fixture
    list.each(hosts, fn(module) {
      case ffi.read_certificate(module) {
        Ok(declarations) -> ffi.register(module, declarations)
        Error(reason) -> panic as { name <> " cannot load host: " <> reason }
      }
    })
    let got = r.execute(source, [])
    let final =
      list.fold(effects, got, fn(return, expected) {
        let Effect(label, value, reply) = expected
        case return {
          Error(#(break.UnhandledEffect(l, v), _meta, env, k))
            if l == label && v == value
          -> r.resume(reply, env, k)
          _ ->
            panic as { "did not raise correct effect" <> string.inspect(return) }
        }
      })
    check_evaluated(name, final, expected)
  })
}

pub fn explicit_reference_breaks_test() {
  let cid = codec.vacant_cid
  let references = [
    ir.Content(cid),
    ir.Package("standard"),
    ir.Version("standard", 3),
    ir.Pinned(ir.Release("standard", 3, cid)),
    ir.Relative("./module.eyg"),
  ]

  references
  |> list.each(fn(reference) {
    let result = r.execute(#(ir.Reference(reference), Nil), [])
    let assert Error(#(reason, _, _, _)) = result
    assert break.UndefinedReference(reference) == reason
  })
}
