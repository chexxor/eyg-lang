import dag_json
import eyg/compiler
import eyg/compiler/js
import eyg/ir/cid
import eyg/ir/dag_json as codec
import eyg/ir/tree as ir
import gleam/crypto
import gleam/dict
import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should
import midas/continuation
import multiformats/cid/v1
import plinth/browser/window
import simplifile

@external(javascript, "./js_ffi.mjs", "registerHost")
fn register_host(module: String) -> String

type Value {
  Integer(Int)
  String(String)
  Binary(BitArray)
  LinkedList(List(Value))
  Record(dict.Dict(String, Value))
  Tagged(String, Value)
}

type Fixture {
  Fixture(
    name: String,
    source: ir.Node(Nil),
    effects: List(Effect),
    // Host modules this fixture declares, installed in the registry the emitted
    // FFI helper reads before the compiled program is evaluated.
    ffi: List(String),
    final: Result(Value, List(#(String, json.Json))),
    // What the emitted JavaScript must and must not contain. Only this suite
    // reads it - the reference interpreter has no emitted form - and it is what
    // lets a discharged guard be pinned rather than inferred from a result that
    // looks the same either way.
    emitted: Shape,
  )
}

// A shape assertion on the emitted program.
type Shape {
  Shape(contains: List(String), excludes: List(String))
}

type Effect {
  Effect(label: String, lift: Value, reply: Value)
}

// The same fixture schema as gleam_interpreter's evaluation suite.
fn value_decoder() {
  use <- decode.recursive
  use fields <- decode.then(decode.dict(decode.string, decode.dynamic))
  case dict.keys(fields) {
    ["binary"] -> {
      use bytes <- decode.field("binary", dag_json.decode_bytes())
      decode.success(Binary(bytes))
    }
    ["integer"] -> {
      use value <- decode.field("integer", decode.int)
      decode.success(Integer(value))
    }
    ["string"] -> {
      use value <- decode.field("string", decode.string)
      decode.success(String(value))
    }
    ["list"] -> {
      use items <- decode.field("list", decode.list(value_decoder()))
      decode.success(LinkedList(items))
    }
    ["record"] -> {
      use fields <- decode.field(
        "record",
        decode.dict(decode.string, value_decoder()),
      )
      decode.success(Record(fields))
    }
    ["tagged"] -> {
      use tagged <- decode.field("tagged", {
        use label <- decode.field("label", decode.string)
        use value <- decode.field("value", value_decoder())
        decode.success(Tagged(label, value))
      })
      decode.success(tagged)
    }
    _ -> decode.failure(Integer(0), "spec value")
  }
}

fn effect_decoder() {
  use label <- decode.field("label", decode.string)
  use lift <- decode.field("lift", value_decoder())
  use reply <- decode.field("reply", value_decoder())
  decode.success(Effect(label, lift, reply))
}

// A break that carries a value is written as an object:
//   {"break": {"Unrepresentable": {"builtin": "int_multiply", "args": [...]}}}
// A break that carries only a name stays flat:
//   {"break": {"UndefinedVariable": "acc"}}
fn expectation_decoder() {
  decode.one_of(
    {
      use value <- decode.field("value", value_decoder())
      decode.success(Ok(value))
    },
    [
      {
        use reason <- decode.field("break", break_decoder())
        decode.success(Error(reason))
      },
    ],
  )
}

// A break that carries only a name stays flat; a break whose payload is the
// assertion is written as an object in the same value grammar as a result.
fn break_decoder() -> decode.Decoder(List(#(String, json.Json))) {
  decode.one_of(
    {
      use name <- decode.field("UndefinedVariable", decode.string)
      decode.success([#("UndefinedVariable", json.string(name))])
    },
    [
      {
        use name <- decode.field("UndefinedBuiltin", decode.string)
        decode.success([#("UndefinedBuiltin", json.string(name))])
      },
      {
        use _ <- decode.field("NotImplemented", decode.string)
        decode.success([#("NotImplemented", json.string(""))])
      },
      {
        use payload <- decode.field("Unrepresentable", {
          use builtin <- decode.field("builtin", decode.string)
          use args <- decode.field("args", decode.list(value_decoder()))
          decode.success(#(builtin, args))
        })
        let #(builtin, args) = payload
        decode.success([
          #(
            "Unrepresentable",
            json.object([
              #("builtin", json.string(builtin)),
              #("args", json.array(args, value_json)),
            ]),
          ),
        ])
      },
      {
        use payload <- decode.field("IncorrectTerm", {
          use expected <- decode.field("expected", decode.string)
          use got <- decode.field("got", value_decoder())
          decode.success(#(expected, got))
        })
        let #(expected, got) = payload
        decode.success([
          #(
            "IncorrectTerm",
            json.object([
              #("expected", json.string(expected)),
              #("got", value_json(got)),
            ]),
          ),
        ])
      },
      {
        use payload <- decode.field("UnhandledEffect", {
          use label <- decode.field("label", decode.string)
          use lift <- decode.field("value", value_decoder())
          decode.success(#(label, lift))
        })
        let #(label, lift) = payload
        decode.success([
          #(
            "UnhandledEffect",
            json.object([
              #("label", json.string(label)),
              #("value", value_json(lift)),
            ]),
          ),
        ])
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
    use shape <- decode.optional_field("emitted", Shape([], []), {
      use contains <- decode.optional_field(
        "contains",
        [],
        decode.list(decode.string),
      )
      use excludes <- decode.optional_field(
        "excludes",
        [],
        decode.list(decode.string),
      )
      decode.success(Shape(contains: contains, excludes: excludes))
    })
    use expected <- decode.map(expectation_decoder())
    Fixture(name, source, effects, hosts, expected, shape)
  })
}

fn bytes_list(bytes) {
  case bytes {
    <<byte:8, rest:bits>> -> [byte, ..bytes_list(rest)]
    _ -> []
  }
}

// The compiler uses linked arrays for lists and Uint8Array for binaries.
// The eval wrapper serializes binaries with an explicit marker so they cannot
// accidentally compare equal to lists or records.
fn value_json(value: Value) -> json.Json {
  case value {
    Integer(i) -> json.int(i)
    String(s) -> json.string(s)
    Binary(bytes) ->
      json.object([#("$binary", json.array(bytes_list(bytes), json.int))])
    LinkedList(items) ->
      list.fold_right(items, json.preprocessed_array([]), fn(tail, item) {
        json.preprocessed_array([value_json(item), tail])
      })
    Record(fields) -> json.dict(fields, fn(k) { k }, value_json)
    Tagged(label, inner) ->
      json.object([#("$T", json.string(label)), #("$V", value_json(inner))])
  }
}

fn as_dynamic(value) {
  value |> json.to_string |> json.parse(decode.dynamic) |> should.be_ok
}

// The grant a host module carries. The fixture names the module; the arity and
// the export come from the module's own declaration, so neither side of the
// parity check is told them by the test.
fn host_declarations(module: String) -> List(js.Foreign) {
  let assert Ok(payload) =
    register_host(module)
    |> json.parse({
      use payload <- decode.field("payload", decode.string)
      decode.success(payload)
    })
  payload
  |> json.parse(
    decode.list({
      use name <- decode.field("name", decode.string)
      use exported <- decode.field("export", decode.string)
      use arity <- decode.field("arity", decode.int)
      decode.success(js.Foreign(name:, export: exported, module:, arity:))
    }),
  )
  |> result.unwrap([])
}

fn check_shape(compiled: String, shape: Shape) -> Result(Nil, String) {
  let missing =
    list.filter(shape.contains, fn(s) { !string.contains(compiled, s) })
  let present =
    list.filter(shape.excludes, fn(s) { string.contains(compiled, s) })
  case missing, present {
    [], [] -> Ok(Nil)
    _, _ ->
      Error(
        "emitted shape wrong: missing "
        <> string.inspect(missing)
        <> ", unexpectedly present "
        <> string.inspect(present),
      )
  }
}

fn check_fixture(fixture) -> Result(Nil, String) {
  let Fixture(_, source, effects, hosts, expected, shape) = fixture
  let foreign = list.map(hosts, host_declarations) |> list.flatten
  let compiled = compiler.to_js_with(source, dict.new(), "$effect", foreign)
  use _ <- result.try(check_shape(compiled, shape))
  let replies =
    json.array(effects, fn(e) {
      json.object([
        #("label", json.string(e.label)),
        #("reply", value_json(e.reply)),
      ])
    })
    |> json.to_string
  // Keep the host boundary small: record every effect, supply fixture replies,
  // and catch only structured language breaks. Unexpected JS errors fail eval.
  // The handler is a map of the labels this fixture answers, because the emitted
  // runtime asks the host whether a label has an entry. A label with no entry is
  // the UnhandledEffect break - the same one the reference machine raises.
  let script = "(() => {
  const effects = [];
  const replies = JSON.parse(" <> { replies |> json.string |> json.to_string } <> ", (_, v) => v && Object.hasOwn(v, '$binary') ? new Uint8Array(v.$binary) : v);
  const queues = {};
  for (const entry of replies) {
    if (!queues[entry.label]) queues[entry.label] = [];
    queues[entry.label].push(entry.reply);
  }
  const $effect = {};
  for (const label of Object.keys(queues)) {
    const queue = queues[label];
    $effect[label] = (value) => {
      effects.push({label, value});
      if (queue.length === 0) throw {eygBreak: {UnhandledEffect: {label, value}}};
      return queue.shift();
    };
  }
  let outcome;
  try { outcome = {value: eval(" <> {
      compiled |> json.string |> json.to_string
    } <> ")}; }
  catch (error) {
    if (!error || !error.eygBreak) throw error;
    outcome = {break: error.eygBreak};
  }
  return JSON.parse(JSON.stringify({...outcome, effects}, (_, v) => v instanceof Uint8Array ? {$binary: Array.from(v)} : v));
})()"
  use actual <- result.try(window.eval(script))
  let expected =
    json.object([
      case expected {
        Ok(value) -> #("value", value_json(value))
        Error(reason) -> #("break", json.object(reason))
      },
      #(
        "effects",
        json.array(effects, fn(e) {
          json.object([
            #("label", json.string(e.label)),
            #("value", value_json(e.lift)),
          ])
        }),
      ),
    ])
    |> as_dynamic
  case actual == expected {
    True -> Ok(Nil)
    False -> {
      Error(
        "expected "
        <> string.inspect(expected)
        <> ", got "
        <> string.inspect(actual),
      )
    }
  }
}

fn check_ir_suite(path) {
  let fixtures =
    simplifile.read(path)
    |> should.be_ok
    |> json.parse(
      decode.list({
        use name <- decode.field("name", decode.string)
        use source <- decode.field("source", codec.decoder(Nil))
        use expected <- decode.field("cid", decode.string)
        decode.success(#(name, source, expected))
      }),
    )
    |> should.be_ok
  list.is_empty(fixtures) |> should.be_false
  let failures =
    list.filter_map(fixtures, fn(fixture) {
      let #(name, source, expected) = fixture
      let calculated =
        cid.from_tree(source, fn(bytes) {
          continuation.return(crypto.hash(crypto.Sha256, bytes))
        })(v1.to_string)
      let roundtrip =
        source |> codec.to_string |> json.parse(codec.decoder(Nil))
      case calculated == expected && roundtrip == Ok(source) {
        True -> Error(Nil)
        False -> Ok(path <> ": " <> name <> ": CID or roundtrip mismatch")
      }
    })
  #(list.length(fixtures), failures)
}

pub fn all_spec_suites_test() {
  let files =
    simplifile.get_files("../../spec")
    |> should.be_ok
    |> list.filter(string.ends_with(_, "_suite.json"))
    |> list.sort(string.compare)
  list.is_empty(files) |> should.be_false
  let #(count, failures) =
    list.fold(files, #(0, []), fn(acc, path) {
      let #(count, failures) = case string.ends_with(path, "/ir_suite.json") {
        True -> check_ir_suite(path)
        False -> {
          let fixtures =
            simplifile.read(path)
            |> should.be_ok
            |> json.parse(suite_decoder())
            |> should.be_ok
          list.is_empty(fixtures) |> should.be_false
          let failures =
            list.filter_map(fixtures, fn(fixture) {
              case check_fixture(fixture) {
                Ok(Nil) -> Error(Nil)
                Error(message) ->
                  Ok(path <> ": " <> fixture.name <> ": " <> message)
              }
            })
          #(list.length(fixtures), failures)
        }
      }
      #(acc.0 + count, list.append(acc.1, failures))
    })
  io.println(
    "Spec: "
    <> int.to_string(count - list.length(failures))
    <> "/"
    <> int.to_string(count)
    <> " fixtures passed across "
    <> int.to_string(list.length(files))
    <> " suites",
  )
  list.each(failures, io.println)
  list.is_empty(failures) |> should.be_true
}
