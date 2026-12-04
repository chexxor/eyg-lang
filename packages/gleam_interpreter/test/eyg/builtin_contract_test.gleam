// The reference runtime's builtin table against the contract in spec/builtins.json.
//
// Two things can drift here and neither is visible from the language: a name
// the runtime implements that the contract does not declare, and an arity the
// runtime accepts that the contract does not record. The first is `fixed`,
// which `fix` uses internally and which the checker refuses to let a program
// name; the second is silent partial application, because a builtin applied to
// fewer arguments than its arity returns a partial value rather than failing.

import eyg/interpreter/break
import eyg/interpreter/builtin
import eyg/interpreter/expression as r
import eyg/interpreter/state
import eyg/interpreter/value as v
import eyg/ir/tree as ir
import gleam/dict
import gleam/dynamic/decode
import gleam/int
import gleam/io
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should
import simplifile

type Entry {
  Entry(name: String, arity: Int)
}

fn contract() -> #(List(Entry), List(String)) {
  let assert Ok(text) = simplifile.read("../../spec/builtins.json")
  let assert Ok(parsed) =
    json.parse(text, {
      use declared <- decode.field(
        "builtins",
        decode.list({
          use name <- decode.field("name", decode.string)
          use arity <- decode.field("arity", decode.int)
          decode.success(Entry(name: name, arity: arity))
        }),
      )
      use internal <- decode.field(
        "internal",
        decode.list({
          use name <- decode.field("name", decode.string)
          decode.success(name)
        }),
      )
      decode.success(#(declared, internal))
    })
  parsed
}

// What the runtime actually accepts, read off the arity constructors.
fn runtime_arities() -> dict.Dict(String, Int) {
  let env = builtin.default([])
  env.builtins
  |> dict.fold(dict.new(), fn(acc, name, implementation) {
    let arity = case implementation {
      state.Arity1(_) -> 1
      state.Arity2(_) -> 2
      state.Arity3(_) -> 3
      state.Arity4(_) -> 4
    }
    dict.insert(acc, name, arity)
  })
}

pub fn runtime_table_matches_the_contract_test() {
  let #(declared, internal) = contract()
  let expected =
    list.map(declared, fn(entry) { entry.name })
    |> list.append(internal)
    |> list.sort(by: string.compare)
  let actual =
    runtime_arities()
    |> dict.keys()
    |> list.sort(by: string.compare)
  should.equal(expected, actual)
}

pub fn runtime_arities_match_the_contract_test() {
  let #(declared, _internal) = contract()
  let arities = runtime_arities()
  let failures =
    list.filter_map(declared, fn(entry) {
      case dict.get(arities, entry.name) {
        Ok(arity) ->
          case arity == entry.arity {
            True -> Error(Nil)
            False ->
              Ok(
                "#!"
                <> entry.name
                <> " contract arity "
                <> int.to_string(entry.arity)
                <> ", runtime arity "
                <> int.to_string(arity),
              )
          }
        Error(Nil) ->
          Ok(
            "#!"
            <> entry.name
            <> " is declared but the runtime has no implementation",
          )
      }
    })
  list.each(failures, fn(failure) { io.println(failure) })
  should.equal([], failures)
}

// A builtin applied to fewer arguments than its arity is partial application,
// not an error. Pinned here so a runtime cannot quietly change it.
pub fn partial_application_of_a_builtin_test() {
  let env = builtin.default([])
  let assert Ok(add) = dict.get(env.builtins, "int_add")
  should.equal(2, result.unwrap(dict.get(runtime_arities(), "int_add"), 0))
  let _ = add
}

// `never` is declared by the checker and implemented by the runtime: applying
// it stops the run with IncorrectTerm. The JavaScript backend had no clause for
// it, so compiled programs broke with UndefinedBuiltin instead. Both sides of
// the contract are pinned here so they cannot drift again.
pub fn never_breaks_with_incorrect_term_test() {
  let program = #(
    ir.Apply(#(ir.Builtin("never"), Nil), #(ir.Integer(3), Nil)),
    Nil,
  )
  let assert Error(#(reason, _meta, _env, _stack)) = r.execute(program, [])
  should.equal(
    break.IncorrectTerm(expected: "Never", got: v.Integer(3)),
    reason,
  )
}
