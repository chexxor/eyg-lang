// Host-declared foreign functions, read by the reference runtime.
//
// A builtin is a capability entry (ADR-003). The checker refuses a name that
// is not in the grant; the runtime refuses one that the host never registered.
// Both are static in their own half: the checker before the program runs, the
// registry before the program is built into an environment.
//
// The host registers a module and the declarations it exports. Values cross in
// the JSON grammar `spec/evaluation/` uses, so the runtime and the shared suite
// describe the same value the same way.

import eyg/interpreter/break
import eyg/interpreter/state
import eyg/interpreter/value as v
import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/result

pub type Declaration {
  Declaration(name: String, export: String, arity: Int, module: String)
}

// The BEAM target has no host modules to load - they are JavaScript - so
// `eyg_ffi.erl` answers with an empty registry and a named refusal. The two
// targets never share an implementation; the stub is the package's own.
@external(erlang, "eyg_ffi", "register_module")
@external(javascript, "./ffi_ffi.mjs", "registerFfi")
fn register_module(module: String, declarations: String) -> Int

@external(erlang, "eyg_ffi", "read_module")
@external(javascript, "./ffi_ffi.mjs", "readFfi")
fn read_module(module: String) -> String

@external(erlang, "eyg_ffi", "exports_module")
@external(javascript, "./ffi_ffi.mjs", "exportsOf")
fn exports_module(module: String) -> String

@external(erlang, "eyg_ffi", "registry_json")
@external(javascript, "./ffi_ffi.mjs", "ffiRegistry")
fn registry_json() -> String

@external(erlang, "eyg_ffi", "call_module")
@external(javascript, "./ffi_ffi.mjs", "callFfi")
fn call_module(module: String, export: String, args: String) -> String

/// The certificate a host module declares, as written.
///
/// A foreign function is not a name the program makes up: it is a name the host
/// wrote down, next to the code that implements it. `read_certificate` loads the
/// module and hands back the list it exports as `__eygFfi`, exactly as written. The
/// caller reads the names, arities and types from it to build the grant, and
/// `register` takes the same text to make the names callable. Neither half trusts
/// the other, and both read the same words.
///
/// A module that cannot be loaded, or that exports no certificate, is an error the
/// caller reports rather than a silent empty list: a flag naming a module that
/// declares nothing is a mistake, not a no-op.
pub fn read_certificate(module: String) -> Result(String, String) {
  case json.parse(read_module(module), certificate_decoder()) {
    Ok(#(True, declarations)) -> Ok(declarations)
    Ok(#(False, reason)) -> Error(reason)
    Error(_) -> Error("the certificate is not readable JSON")
  }
}

fn certificate_decoder() -> decode.Decoder(#(Bool, String)) {
  use ok <- decode.field("ok", decode.bool)
  use payload <- decode.field("payload", decode.string)
  decode.success(#(ok, payload))
}

/// The names a module exports.
///
/// A certificate can live anywhere, which is the point - the host does not have to
/// edit a module it did not write. The cost is that the declaration and the code can
/// disagree, so the host reads the export list before granting the name.
pub fn exports(module: String) -> Result(List(String), String) {
  case json.parse(exports_module(module), certificate_decoder()) {
    Ok(#(True, payload)) ->
      json.parse(payload, decode.list(decode.string))
      |> result.map_error(fn(_) { "the module's export list is not readable" })
    Ok(#(False, reason)) -> Error(reason)
    Error(_) -> Error("the module's export list is not readable JSON")
  }
}

/// Declare a module's functions to this runtime, from the certificate text the
/// caller read. Returns how many are declared.
pub fn register(module: String, certificate: String) -> Int {
  register_module(module, certificate)
}

pub fn registry() -> List(Declaration) {
  json.parse(
    registry_json(),
    decode.list({
      use name <- decode.field("name", decode.string)
      use export <- decode.field("export", decode.string)
      use arity <- decode.field("arity", decode.int)
      use module <- decode.field("module", decode.string)
      decode.success(Declaration(name:, export:, arity:, module:))
    }),
  )
  |> result.unwrap([])
}

// The value grammar of spec/evaluation: integer, string, binary, list, record,
// tagged. Anything else is not a value a foreign function is declared to take.
// Binary is the same base64 envelope the shared suite uses, so a fixture and a
// foreign call describe the same value in the same way.
fn binary_decoder() -> decode.Decoder(BitArray) {
  use envelope <- decode.field("/", decode.dict(decode.string, decode.string))
  case dict.get(envelope, "bytes") {
    Ok(encoded) ->
      case bit_array.base64_decode(encoded) {
        Ok(bytes) -> decode.success(bytes)
        Error(_) -> decode.failure(<<>>, expected: "base64 binary")
      }
    Error(_) -> decode.failure(<<>>, expected: "a base64 binary")
  }
}

fn binary_json(bytes: BitArray) -> json.Json {
  let encoded = bit_array.base64_encode(bytes, False)
  json.object([#("/", json.object([#("bytes", json.string(encoded))]))])
}

fn value_decoder() -> decode.Decoder(v.Value(m, c)) {
  use <- decode.recursive
  use fields <- decode.then(decode.dict(decode.string, decode.dynamic))
  case dict.keys(fields) {
    ["integer"] -> {
      use inner <- decode.field("integer", decode.int)
      decode.success(v.Integer(inner))
    }
    ["string"] -> {
      use inner <- decode.field("string", decode.string)
      decode.success(v.String(inner))
    }
    ["binary"] -> {
      use bytes <- decode.field("binary", binary_decoder())
      decode.success(v.Binary(bytes))
    }
    ["list"] -> {
      use items <- decode.field("list", decode.list(value_decoder()))
      decode.success(v.LinkedList(items))
    }
    ["record"] -> {
      use inner <- decode.field(
        "record",
        decode.dict(decode.string, value_decoder()),
      )
      decode.success(v.Record(inner))
    }
    ["tagged"] -> {
      use pair <- decode.field("tagged", tagged_decoder())
      decode.success(v.Tagged(pair.0, pair.1))
    }
    _ ->
      decode.failure(
        v.unit(),
        expected: "a value the foreign boundary can carry",
      )
  }
}

fn tagged_decoder() -> decode.Decoder(#(String, v.Value(m, c))) {
  use label <- decode.field("label", decode.string)
  use inner <- decode.field("value", value_decoder())
  decode.success(#(label, inner))
}

pub fn encode(value: v.Value(m, c)) -> json.Json {
  case value {
    v.Integer(inner) -> json.object([#("integer", json.int(inner))])
    v.String(inner) -> json.object([#("string", json.string(inner))])
    v.Binary(bytes) -> json.object([#("binary", binary_json(bytes))])
    v.LinkedList(items) -> json.object([#("list", json.array(items, encode))])
    v.Record(fields) ->
      json.object([
        #(
          "record",
          json.object(
            dict.to_list(fields)
            |> list.map(fn(pair) { #(pair.0, encode(pair.1)) }),
          ),
        ),
      ])
    v.Tagged(label, inner) ->
      json.object([
        #(
          "tagged",
          json.object([
            #("label", json.string(label)),
            #("value", encode(inner)),
          ]),
        ),
      ])
    _ ->
      json.object([
        #("never", json.string("a value a foreign function cannot take")),
      ])
  }
}

/// The builtins the host declared. Merged into every environment the runtime
/// builds, which is what makes a granted name callable.
pub fn host() -> Dict(String, state.Builtin(m)) {
  dict.from_list(
    list.map(registry(), fn(declaration) {
      #(declaration.name, builtin(declaration))
    }),
  )
}

fn builtin(declaration: Declaration) -> state.Builtin(m) {
  case declaration.arity {
    1 ->
      state.Arity1(fn(first, _meta, env, k) {
        invoke(declaration, [first], env, k)
      })
    2 ->
      state.Arity2(fn(first, second, _meta, env, k) {
        invoke(declaration, [first, second], env, k)
      })
    3 ->
      state.Arity3(fn(first, second, third, _meta, env, k) {
        invoke(declaration, [first, second, third], env, k)
      })
    4 ->
      state.Arity4(fn(first, second, third, fourth, _meta, env, k) {
        invoke(declaration, [first, second, third, fourth], env, k)
      })
    _ ->
      state.Arity1(fn(first, _meta, env, k) {
        invoke(declaration, [first], env, k)
      })
  }
}

fn invoke(
  declaration: Declaration,
  args: List(v.Value(m, c)),
  env: state.Env(m),
  k: state.Stack(m),
) {
  let input = json.to_string(json.array(args, encode))
  let answer =
    json.parse(call_module(declaration.module, declaration.export, input), {
      use ok <- decode.field("ok", decode.bool)
      case ok {
        True -> {
          use value <- decode.field("value", value_decoder())
          decode.success(Ok(value))
        }
        False -> {
          use message <- decode.field("error", decode.string)
          decode.success(Error(message))
        }
      }
    })
  case answer {
    Ok(Ok(value)) -> Ok(#(state.V(value), env, k))
    Ok(Error(message)) ->
      Error(break.IncorrectTerm(
        expected: "foreign '" <> declaration.name <> "': " <> message,
        got: v.Record(dict.new()),
      ))
    Error(_) ->
      Error(break.Unrepresentable(builtin: declaration.name, args: args))
  }
}
