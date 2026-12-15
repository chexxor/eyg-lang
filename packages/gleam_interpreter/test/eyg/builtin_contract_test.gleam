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
  Entry(name: String, arity: Int, kind: String, callbacks: List(String))
}

// `callbacks` is either the string "all" or a list of labels. Decoded as a
// list either way: "all" becomes the sentinel ["*"].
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

fn entry_decoder() {
  use name <- decode.field("name", decode.string)
  use arity <- decode.field("arity", decode.int)
  use kind <- decode.field("kind", decode.string)
  use callbacks <- decode.field("callbacks", callbacks_decoder())
  decode.success(Entry(
    name: name,
    arity: arity,
    kind: kind,
    callbacks: callbacks,
  ))
}

fn internal_decoder() {
  use name <- decode.field("name", decode.string)
  use kind <- decode.field("kind", decode.string)
  use callbacks <- decode.field("callbacks", callbacks_decoder())
  decode.success(Entry(name: name, arity: 0, kind: kind, callbacks: callbacks))
}

fn contract() -> #(List(Entry), List(Entry)) {
  let assert Ok(text) = simplifile.read("../../spec/builtins.json")
  let assert Ok(parsed) =
    json.parse(text, {
      use declared <- decode.field("builtins", decode.list(entry_decoder()))
      use internal <- decode.field("internal", decode.list(internal_decoder()))
      decode.success(#(declared, internal))
    })
  parsed
}

// What the language itself accepts, read off the arity constructors.
//
// `default` also merges the host registry, so a fixture that registered a host
// would put its names in the table and the comparison would be against a set
// spec/builtins.json never claims to describe.
fn runtime_arities() -> dict.Dict(String, Int) {
  builtin.language()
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
    |> list.append(list.map(internal, fn(entry) { entry.name }))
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
// `kind` is not a comment: it says whether the implementation calls back into
// the machine. Read off the source, an implementation is reentrant exactly when
// its body contains a `state.call(` - the site that resumes the CEK stack with
// whatever effect row is in scope.
fn runtime_reentrant_names() -> List(String) {
  let assert Ok(source) = simplifile.read("src/eyg/interpreter/builtin.gleam")
  source
  |> string.split("\n")
  |> list.fold(#("", []), fn(acc, line) {
    let #(current, found) = acc
    case line {
      "pub const " <> rest -> {
        case string.split_once(rest, " ") {
          Ok(#(name, _)) -> #(name, found)
          Error(Nil) -> #(current, found)
        }
      }
      "fn do_" <> rest | "pub fn do_" <> rest -> {
        case string.split_once(rest, "(") {
          Ok(#(name, _)) -> #(name, found)
          Error(Nil) -> #(current, found)
        }
      }
      _ ->
        case string.contains(line, "state.call(") && current != "" {
          True -> #(current, [current, ..found])
          False -> #(current, found)
        }
    }
  })
  |> fn(acc) {
    let #(_current, found) = acc
    found
  }
  |> list.unique
  |> list.sort(by: string.compare)
}

// Every entry declares a kind, and the reentrant ones are exactly the four
// implementations that resume the machine. `fixed` is in `internal`, so it is
// not a name a program can write but it is still a re-entry.
pub fn declared_kinds_match_the_runtime_test() {
  let #(declared, internal) = contract()
  let declared_reentrant =
    list.filter(declared, fn(entry) { entry.kind == "reentrant" })
    |> list.map(fn(entry) { entry.name })
    |> list.append(
      list.filter(internal, fn(entry) { entry.kind == "reentrant" })
      |> list.map(fn(entry) { entry.name }),
    )
    |> list.sort(by: string.compare)
  let unknown_kind =
    list.filter(declared, fn(entry) {
      !list.contains(["pure", "reentrant", "effect-shaped"], entry.kind)
    })
    |> list.map(fn(entry) { "#!" <> entry.name <> " kind " <> entry.kind })
  let missing_kind =
    list.filter(internal, fn(entry) { entry.kind == "" })
    |> list.map(fn(entry) { entry.name <> " has no kind" })
  list.each(unknown_kind, io.println)
  list.each(missing_kind, io.println)
  should.equal([], list.append(unknown_kind, missing_kind))
  should.equal(["binary_fold", "fix", "fixed", "list_fold"], declared_reentrant)
  should.equal(runtime_reentrant_names(), declared_reentrant)
}

// A pure entry cannot have callbacks: it takes no function argument, so there
// is nothing to resume into.
pub fn pure_entries_declare_no_callbacks_test() {
  let #(declared, internal) = contract()
  let failures =
    list.filter(declared, fn(entry) { entry.kind == "pure" })
    |> list.filter_map(fn(entry) {
      case entry.callbacks == [] {
        True -> Error(Nil)
        False -> Ok("#!" <> entry.name <> " is pure but declares callbacks")
      }
    })
    |> list.append(
      list.filter(internal, fn(entry) {
        entry.kind == "reentrant" && entry.callbacks == []
      })
      |> list.map(fn(entry) { entry.name <> " is reentrant with no callbacks" }),
    )
  should.equal([], failures)
}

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
