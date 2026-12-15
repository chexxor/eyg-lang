// The contract every runtime must keep, and the drift it must not have.
//
// spec/builtins.json is the builtin set as data: name, declared type, arity,
// totality. This test reads it and compares it against the two tables this
// package can see - the type checker's declared builtins, and the definitions
// the JavaScript backend emits. A builtin that the checker declares but the
// backend does not emit compiles to a run-time break, which is how `never` and
// `fixed` diverged: the interpreter implements them, the backend did not.
//
// Run with the package's own suite: gleam test --target javascript.

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/isomorphic as t
import eyg/compiler
import eyg/ir/tree as ir
import gleam/dict
import gleam/dynamic/decode
import gleam/io
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should
import plinth/browser/window
import simplifile

type Entry {
  Entry(
    name: String,
    arity: Int,
    total: Bool,
    kind: String,
    callbacks: List(String),
  )
}

type Contract {
  Contract(
    declared: List(Entry),
    internal: List(Entry),
    helpers: List(String),
    types: dict.Dict(String, t.Type(#(Bool, Int))),
  )
}

// `callbacks` is either the string "all" or a list of labels. "all" decodes to
// the sentinel ["*"].
fn callbacks_decoder() -> decode.Decoder(List(String)) {
  decode.one_of(
    decode.map(decode.string, fn(all) {
      case all {
        "all" -> ["*"]
        _ -> []
      }
    }),
    [decode.list(decode.string)],
  )
}

fn contract() -> Contract {
  let assert Ok(text) = simplifile.read("../../spec/builtins.json")
  let assert Ok(parsed) =
    json.parse(text, {
      use declared <- decode.field("builtins", decode.list(entry_decoder()))
      use internal <- decode.field("internal", decode.list(internal_decoder()))
      use helpers <- decode.field(
        "backend_helpers",
        decode.list(name_decoder()),
      )
      use types <- decode.field(
        "builtins",
        decode.list({
          use name <- decode.field("name", decode.string)
          use type_ <- decode.field("type", type_decoder())
          decode.success(#(name, type_))
        }),
      )
      decode.success(Contract(
        declared: declared,
        internal: internal,
        helpers: helpers,
        types: dict.from_list(types),
      ))
    })
  parsed
}

fn entry_decoder() {
  use name <- decode.field("name", decode.string)
  use arity <- decode.field("arity", decode.int)
  use total <- decode.field("total", decode.bool)
  use kind <- decode.field("kind", decode.string)
  use callbacks <- decode.field("callbacks", callbacks_decoder())
  decode.success(Entry(
    name: name,
    arity: arity,
    total: total,
    kind: kind,
    callbacks: callbacks,
  ))
}

fn internal_decoder() {
  use name <- decode.field("name", decode.string)
  use kind <- decode.field("kind", decode.string)
  use callbacks <- decode.field("callbacks", callbacks_decoder())
  decode.success(Entry(
    name: name,
    arity: 0,
    total: True,
    kind: kind,
    callbacks: callbacks,
  ))
}

fn name_decoder() {
  use name <- decode.field("name", decode.string)
  decode.success(name)
}

fn type_decoder() -> decode.Decoder(t.Type(#(Bool, Int))) {
  use <- decode.recursive
  use tag <- decode.field("t", decode.string)
  case tag {
    "var" -> {
      use key <- decode.field("key", decode.int)
      decode.success(t.Var(#(True, key)))
    }
    "fun" -> {
      use arg <- decode.field("arg", type_decoder())
      use effect <- decode.field("effect", type_decoder())
      use ret <- decode.field("ret", type_decoder())
      decode.success(t.Fun(arg, effect, ret))
    }
    "integer" -> decode.success(t.Integer)
    "string" -> decode.success(t.String)
    "binary" -> decode.success(t.Binary)
    "empty" -> decode.success(t.Empty)
    "never" -> decode.success(t.Never)
    "promise" -> {
      use inner <- decode.field("of", type_decoder())
      decode.success(t.Promise(inner))
    }
    "list" -> {
      use inner <- decode.field("of", type_decoder())
      decode.success(t.List(inner))
    }
    "record" -> {
      use rows <- decode.field("rows", decode.list(row_decoder()))
      decode.success(t.record(rows))
    }
    "union" -> {
      use rows <- decode.field("rows", decode.list(row_decoder()))
      decode.success(t.union(rows))
    }
    _ -> decode.failure(t.Empty, "builtin type shape")
  }
}

fn row_decoder() {
  use label <- decode.field("label", decode.string)
  use type_ <- decode.field("type", type_decoder())
  decode.success(#(label, type_))
}

pub fn contract_is_wellformed_test() {
  let contract = contract()
  let names = list.map(contract.declared, fn(entry) { entry.name })
  should.equal(list.length(names), list.length(list.unique(names)))
  list.each(contract.declared, fn(entry) { should.not_equal("", entry.name) })
  list.each(names, fn(name) {
    let internal_names = list.map(contract.internal, fn(entry) { entry.name })
    should.be_false(list.contains(internal_names, name))
    should.be_false(list.contains(contract.helpers, name))
  })
}

// The set of names the checker knows is exactly the contract's declared set.
pub fn declared_names_match_the_checker_test() {
  let contract = contract()
  let declared =
    contract.declared
    |> list.map(fn(entry) { entry.name })
    |> list.sort(by: string.compare)
  let checker =
    infer.builtins()
    |> list.map(fn(pair) { pair.0 })
    |> list.sort(by: string.compare)
  should.equal(declared, checker)
}

// A declared type in the contract is the type the checker actually gives the
// name. This is the assertion that would otherwise need a human to notice.
pub fn declared_types_match_the_checker_test() {
  let contract = contract()
  let failures =
    list.filter_map(contract.declared, fn(entry) {
      case list.key_find(infer.builtins(), entry.name) {
        Ok(type_) ->
          case
            result.unwrap(dict.get(contract.types, entry.name), t.Empty)
            == type_
          {
            True -> Error(Nil)
            False ->
              Ok(
                "#!"
                <> entry.name
                <> ": contract says "
                <> string.inspect(result.unwrap(
                  dict.get(contract.types, entry.name),
                  t.Empty,
                ))
                <> ", checker says "
                <> string.inspect(type_),
              )
          }
        Error(Nil) ->
          Ok(
            "#!"
            <> entry.name
            <> " is declared but the checker has no type for it",
          )
      }
    })
  list.each(failures, fn(failure) { io.println(failure) })
  should.equal([], failures)
}

// Every declared builtin has a definition in the emitted JavaScript. Before
// this test existed, `never` and `fixed` were declared or implemented in one
// table and missing from the backend, which silently compiled to a break.
pub fn every_declared_builtin_emits_a_definition_test() {
  let missing =
    list.filter_map(contract().declared, fn(entry) {
      let emitted =
        compiler.to_js(#(ir.Builtin(entry.name), Nil), dict.new(), "$effect")
      case string.contains(emitted, "let " <> entry.name <> " =") {
        True -> Error(Nil)
        False -> Ok(entry.name)
      }
    })
  should.equal([], missing)
}

// The effect plumbing the backend injects is not part of the language.
pub fn backend_helpers_are_not_builtins_test() {
  let contract = contract()
  let declared = list.map(contract.declared, fn(entry) { entry.name })
  list.each(contract.helpers, fn(helper) {
    should.be_false(list.contains(declared, helper))
    let emitted =
      compiler.to_js(#(ir.Handle(helper), Nil), dict.new(), "$effect")
    should.be_true(string.contains(emitted, "handle ("))
  })
}

// Nothing else can reach the host: an undeclared name is a break at run time,
// and the type checker refuses it before anything runs.
pub fn undeclared_builtin_still_breaks_test() {
  let emitted =
    compiler.to_js(
      #(ir.Builtin("not_a_real_builtin"), Nil),
      dict.new(),
      "$effect",
    )
  should.be_true(string.contains(emitted, "UndefinedBuiltin"))
}

// The emitted JavaScript is evaluated, not just inspected: `!never` applied to
// a term must break the run the same way the reference interpreter does.
pub fn never_breaks_in_compiled_javascript_test() {
  let program = #(
    ir.Apply(#(ir.Builtin("never"), Nil), #(ir.Integer(3), Nil)),
    Nil,
  )
  let code = compiler.to_js(program, dict.new(), "$effect")
  let script = "(() => {
  try { return {value: eval(" <> { code |> json.string |> json.to_string } <> ")};
  } catch (error) {
    if (!error || !error.eygBreak) throw error;
    return {break: error.eygBreak};
  }
})()"
  let assert Ok(actual) = window.eval(script)
  let expected =
    json.object([
      #(
        "break",
        json.object([
          #(
            "IncorrectTerm",
            json.object([
              #("expected", json.string("Never")),
              #("got", json.int(3)),
            ]),
          ),
        ]),
      ),
    ])
    |> json.to_string
    |> json.parse(decode.dynamic)
    |> should.be_ok
  should.equal(expected, actual)
}

// A label the host has no entry for is a break with the value the program
// lifted, not a JavaScript TypeError. Before this, the emitted runtime raised
// "undefined is not a function" and the reference runtime raised a named break,
// so the shared suite had no shape to pin for an unhandled effect.
pub fn unhandled_effect_is_a_named_break_test() {
  let program = #(
    ir.Apply(#(ir.Perform("NothingAtAll"), Nil), #(ir.Integer(7), Nil)),
    Nil,
  )
  let code = compiler.to_js(program, dict.new(), "$effect")
  let script = "(() => {
  const $effect = {};
  try { return {value: eval(" <> { code |> json.string |> json.to_string } <> ")};
  } catch (error) {
    if (!error || !error.eygBreak) throw error;
    return {break: error.eygBreak};
  }
})()"
  let assert Ok(actual) = window.eval(script)
  let expected =
    json.object([
      #(
        "break",
        json.object([
          #(
            "UnhandledEffect",
            json.object([
              #("label", json.string("NothingAtAll")),
              #("value", json.int(7)),
            ]),
          ),
        ]),
      ),
    ])
    |> json.to_string
    |> json.parse(decode.dynamic)
    |> should.be_ok
  should.equal(expected, actual)
}

// Totality is a claim about the program, not a comment: exactly one builtin can
// run forever, and spec/README.md says a program without `fix` terminates.
pub fn only_fix_is_declared_non_total_test() {
  let non_total = list.filter(contract().declared, fn(entry) { !entry.total })
  should.equal(["fix"], list.map(non_total, fn(entry) { entry.name }))
}

// Re-entrancy is declared, not assumed. The entries that call back into the
// machine are the ones the backend needs the effect runtime for: a callback is
// resumed with an effect row, so a reentrant builtin can only be compiled if
// `bind`/`handle` are emitted. The backend's own set is checked against the
// contract here, which is where the two could drift.
pub fn reentrant_entries_are_the_ones_needing_the_effect_runtime_test() {
  let contract = contract()
  let reentrant =
    list.filter(contract.declared, fn(entry) { entry.kind == "reentrant" })
    |> list.map(fn(entry) { entry.name })
    |> list.sort(by: string.compare)
  should.equal(["binary_fold", "fix", "list_fold"], reentrant)
  let internal =
    list.filter(contract.internal, fn(entry) { entry.kind == "reentrant" })
    |> list.map(fn(entry) { entry.name })
  should.equal(["fixed"], internal)
  list.each(reentrant, fn(name) {
    let emitted =
      compiler.to_js(#(ir.Builtin(name), Nil), dict.new(), "$effect")
    should.be_true(string.contains(emitted, "let extrinsic ="))
    should.be_true(string.contains(emitted, "let bind ="))
  })
  let pure =
    list.filter(contract.declared, fn(entry) { entry.kind == "pure" })
    |> list.filter_map(fn(entry) {
      let emitted =
        compiler.to_js(#(ir.Builtin(entry.name), Nil), dict.new(), "$effect")
      case string.contains(emitted, "let extrinsic =") {
        True ->
          Ok(
            "#!"
            <> entry.name
            <> " is declared pure but needs the effect runtime",
          )
        False -> Error(Nil)
      }
    })
  list.each(pure, io.println)
  should.equal([], pure)
}
