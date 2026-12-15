// The builtin grant the checker infers against.
//
// `spec/builtins.json` is the contract: the names a program may write with `!`,
// their types, their arity, whether they can run forever, and which effect
// labels a re-entrant builtin may resume into. Until this module the contract
// was a second copy of the truth that a test proved was not stale. The checker
// now reads it, so `infer.with_builtins(...)` at the same place
// `infer.with_effects(...)` already sits is fed the declared set rather than the
// literal table in `contextual.gleam`.
//
// Where the file comes from, in order:
//
// 1. the path given by `--contract <file>`;
// 2. the `EYG_BUILTINS` environment variable;
// 3. `spec/builtins.json` under the working directory;
// 4. the table the analysis package carries, which the contract tests in
//    `gleam_analysis`, `gleam_interpreter` and `gleam_compiler` keep equal to
//    the declared set.
//
// The fallback exists because a CLI binary is not the repository. A program
// checked with no contract reachable is still checked against the same names -
// it is just not checked against *this* repository's declaration of them.

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/isomorphic as t
import eyg/cli/internal/config
import eyg/interpreter/ffi
import gleam/dict
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import loam/system
import simplifile

pub type Entry {
  Entry(
    name: String,
    arity: Int,
    total: Bool,
    kind: String,
    callbacks: List(String),
    type_: ContractType,
  )
}

// `binding.Poly`, spelled here so this module does not import the binding type
// just to name it.
pub type ContractType =
  t.Type(#(Bool, Int))

pub type Contract {
  Contract(path: String, entries: List(Entry))
}

pub const contract_file = "spec/builtins.json"

/// The largest number of arguments a host declaration may promise.
///
/// The reference interpreter marshals a host call through `state.Arity1..Arity4`
/// (`packages/gleam_interpreter/src/eyg/interpreter/ffi.gleam:211-234`); a
/// declaration above that is accepted by the checker and truncated by the machine,
/// while the emitted JavaScript gathers arguments to whatever the declaration says.
/// One number, checked where the declaration is read, is what keeps the two runtimes
/// agreeing. Changing the ceiling means changing the ladder, which is roadmap item 10.
pub const max_host_arity = 4

// `callbacks` is either the string "all" or a closed list of labels. A closed
// list is kept as a list; "all" becomes the sentinel ["*"] which the analysis
// reads as "the row in scope at the call site".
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

fn entry_decoder() {
  use name <- decode.field("name", decode.string)
  use arity <- decode.field("arity", decode.int)
  use total <- decode.field("total", decode.bool)
  use kind <- decode.field("kind", decode.string)
  use callbacks <- decode.field("callbacks", callbacks_decoder())
  use type_ <- decode.field("type", type_decoder())
  decode.success(Entry(
    name: name,
    arity: arity,
    total: total,
    kind: kind,
    callbacks: callbacks,
    type_: type_,
  ))
}

/// The contract's `internal` section is not decoded here. A program cannot name an
/// internal entry, so granting it would be a hole in the boundary: the checker would
/// let you write `!fixed` and the runtime would have nothing to call.
pub fn decode_contract(text: String) -> Result(Contract, String) {
  case json.parse(text, contract_decoder()) {
    Ok(entries) -> Ok(Contract(path: "", entries: entries))
    Error(_error) -> Error("the contract is not shaped like spec/builtins.json")
  }
}

fn contract_decoder() -> decode.Decoder(List(Entry)) {
  decode.field("builtins", decode.list(entry_decoder()), decode.success)
}

/// The grant for one file. `None` when the file cannot be read or is not shaped
/// like the contract.
///
/// The contract and the certificates are read from the host's own filesystem, not
/// through the program's effect surface. They are the host's declaration, made
/// before the program runs, and a program must not be able to edit the rules it is
/// checked against.
pub fn read(path: String) -> system.Effect(Option(Contract)) {
  case simplifile.read(path) {
    Ok(text) ->
      case decode_contract(text) {
        Ok(contract) -> system.Done(Some(Contract(..contract, path: path)))
        Error(_reason) -> system.Done(None)
      }
    Error(_) -> system.Done(None)
  }
}

/// The grant the checker infers against: the contract if one is reachable,
/// otherwise the table the analysis package carries.
pub fn grant(
  cwd: String,
  override: Option(String),
) -> system.Effect(List(#(String, infer.Grant))) {
  use from_env <- system.then(system.env("EYG_BUILTINS"))
  let paths =
    list.append(
      case override {
        Some(path) -> [path]
        None -> []
      },
      list.append(
        case from_env {
          Some(path) -> [path]
          None -> []
        },
        [cwd <> "/" <> contract_file, contract_file],
      ),
    )
  first_grant(paths)
}

fn first_grant(
  paths: List(String),
) -> system.Effect(List(#(String, infer.Grant))) {
  case paths {
    [] -> system.Done(infer.default_grant() |> dict.to_list)
    [path, ..rest] -> {
      use contract <- system.then(read(path))
      case contract {
        Some(contract) -> system.Done(grant_of(contract))
        None -> first_grant(rest)
      }
    }
  }
}

pub fn grant_of(contract: Contract) -> List(#(String, infer.Grant)) {
  list.map(contract.entries, fn(entry) {
    #(
      entry.name,
      infer.Grant(
        type_: entry.type_,
        kind: entry.kind,
        callbacks: entry.callbacks,
      ),
    )
  })
}

/// A function the host declared. The certificate is the declaration; the registry
/// entry is the implementation. Both come from the same file, and a name is callable
/// only when the grant says it is and the runtime has it.
pub type Foreign {
  Foreign(
    name: String,
    export: String,
    module: String,
    arity: Int,
    kind: String,
    callbacks: List(String),
    type_: ContractType,
  )
}

fn foreign_decoder(module: String) -> decode.Decoder(Foreign) {
  use name <- decode.field("name", decode.string)
  use export <- decode.optional_field("export", name, decode.string)
  use arity <- decode.optional_field("arity", 1, decode.int)
  use kind <- decode.optional_field("kind", "pure", decode.string)
  use callbacks <- decode.optional_field("callbacks", [], callbacks_decoder())
  use type_ <- decode.field("type", type_decoder())
  decode.success(Foreign(
    name: name,
    export: export,
    module: module,
    arity: arity,
    kind: kind,
    callbacks: callbacks,
    type_: type_,
  ))
}

/// A host the run is willing to call: the module, and where its declaration came from.
///
/// `where` is `None` when the declaration is the module's own export. The certificate
/// does not have to be in the module - a module the host did not write cannot be
/// edited - but it has to exist somewhere, because a name is grantable only when
/// someone wrote down what it takes and returns.
pub type Host {
  Host(module: String, where: Option(String))
}

/// The boundary for this run.
///
/// One function builds both halves on purpose: the grant the checker infers against
/// and the registry the runtime will consult. A name granted but never registered, or
/// registered but never granted, is the drift this whole mechanism is meant to make
/// impossible.
///
/// A host that declares nothing, declares a name the contract already claims, or
/// names an export the module does not have, is reported as an error rather than
/// quietly ignored: a declaration that does not match the code is a mistake the
/// caller should hear about before the program runs.
pub fn declare(
  config: config.Config,
) -> system.Effect(
  Result(#(List(#(String, infer.Grant)), List(Foreign)), String),
) {
  use cwd <- system.then(system.cwd())
  use cwd <- system.try(cwd)
  use base <- system.then(grant(cwd, config.opt_in.contract))
  use hosts <- system.then(attach(config.opt_in.ffi, config.opt_in.certificates))
  case hosts {
    Error(reason) -> system.Done(Error(reason))
    Ok(hosts) -> collect(hosts, base, [])
  }
}

/// Pair each certificate file with the module it declares.
///
/// A file that names its own module is self-contained, so it needs no `--ffi`. One
/// that is only a list of functions belongs to the first `--ffi` module still looking
/// for a declaration. A certificate with nothing to attach to is an error, not a
/// silently ignored flag.
fn attach(
  modules: List(String),
  certificates: List(String),
) -> system.Effect(Result(List(Host), String)) {
  let starting =
    list.map(modules, fn(module) { Host(module: module, where: None) })
  pair_certificates(certificates, starting)
}

fn pair_certificates(
  paths: List(String),
  hosts: List(Host),
) -> system.Effect(Result(List(Host), String)) {
  case paths {
    [] -> system.Done(Ok(hosts))
    [path, ..rest] -> {
      case simplifile.read(path) {
        Error(_) ->
          system.Done(Error("--certificate " <> path <> ": cannot be read"))
        Ok(text) ->
          case named_module(text) {
            Error(reason) ->
              system.Done(Error("--certificate " <> path <> ": " <> reason))
            Ok(Some(module)) ->
              pair_certificates(
                rest,
                case list.any(hosts, fn(host) { host.module == module }) {
                  True ->
                    list.map(hosts, fn(host) {
                      case host.module == module {
                        True -> Host(..host, where: Some(path))
                        False -> host
                      }
                    })
                  False ->
                    list.append(hosts, [Host(module: module, where: Some(path))])
                },
              )
            Ok(None) -> pair_one(rest, hosts, path)
          }
      }
    }
  }
}

fn pair_one(
  rest: List(String),
  hosts: List(Host),
  path: String,
) -> system.Effect(Result(List(Host), String)) {
  case list.filter(hosts, fn(host) { host.where == None }) {
    [first, ..] ->
      pair_certificates(
        rest,
        list.map(hosts, fn(host) {
          case host == first {
            True -> Host(..host, where: Some(path))
            False -> host
          }
        }),
      )
    [] ->
      system.Done(Error(
        "--certificate "
        <> path
        <> " names no module; give it a \"module\" field or pair it with --ffi <module.mjs>",
      ))
  }
}

// The module a certificate file names, if it names one. A file may be a bare list of
// declarations or an object with a module and its functions.
fn named_module(text: String) -> Result(Option(String), String) {
  case
    json.parse(
      text,
      decode.one_of(
        {
          use module <- decode.field("module", decode.string)
          decode.success(Some(module))
        },
        [decode.success(None)],
      ),
    )
  {
    Ok(module) -> Ok(module)
    Error(_) -> Error("the certificate is not readable JSON")
  }
}

fn collect(
  hosts: List(Host),
  grant: List(#(String, infer.Grant)),
  foreign: List(Foreign),
) -> system.Effect(
  Result(#(List(#(String, infer.Grant)), List(Foreign)), String),
) {
  case hosts {
    [] -> system.Done(Ok(#(grant, foreign)))
    [host, ..rest] -> {
      case declarations(host) {
        Error(reason) -> system.Done(Error(reason))
        Ok(declared) -> {
          let clash =
            list.filter(declared, fn(function) {
              list.any(grant, fn(pair) { pair.0 == function.name })
            })
          case clash {
            [name, ..] ->
              system.Done(Error(
                name.name
                <> " is already a builtin in the contract; a host function cannot replace one",
              ))
            [] -> {
              // The declaration and the code have to agree before the name is granted.
              case ffi.exports(host.module) {
                Error(reason) ->
                  system.Done(Error("--ffi " <> host.module <> ": " <> reason))
                Ok(exports) ->
                  case
                    list.filter(declared, fn(function) {
                      !list.any(exports, fn(name) { name == function.export })
                    })
                  {
                    [] -> {
                      ffi.register(
                        host.module,
                        json.to_string(json.array(declared, declaration_json)),
                      )
                      collect(
                        rest,
                        list.append(
                          grant,
                          list.map(declared, fn(function) {
                            #(
                              function.name,
                              infer.Grant(
                                type_: function.type_,
                                kind: function.kind,
                                callbacks: function.callbacks,
                              ),
                            )
                          }),
                        ),
                        list.append(foreign, declared),
                      )
                    }
                    missing ->
                      system.Done(
                        Error(missing_export_error(host, missing, exports)),
                      )
                  }
              }
            }
          }
        }
      }
    }
  }
}

fn declaration_json(function: Foreign) -> json.Json {
  json.object([
    #("name", json.string(function.name)),
    #("export", json.string(function.export)),
    #("arity", json.int(function.arity)),
  ])
}

/// What a host declares, from wherever the declaration lives.
///
/// Order: the file named by `--certificate`, the file beside the module named
/// `<module>.eygffi.json`, then the module's own `__eygFfi` export. A host with none
/// of those is an error.
fn declarations(host: Host) -> Result(List(Foreign), String) {
  case host.where {
    Some(path) ->
      case simplifile.read(path) {
        Error(_) -> Error("--certificate " <> path <> ": cannot be read")
        Ok(text) -> decode_entries(text, host.module, path)
      }
    None -> {
      let sibling = sibling_certificate(host.module)
      case simplifile.read(sibling) {
        Ok(text) -> decode_entries(text, host.module, sibling)
        Error(_) ->
          case ffi.read_certificate(host.module) {
            Ok(certificate) ->
              decode_entries(certificate, host.module, host.module)
            Error(reason) ->
              Error(
                "--ffi "
                <> host.module
                <> ": no declaration found. Write "
                <> sibling
                <> ", pass --certificate <file>, or export __eygFfi from the module. ("
                <> reason
                <> ")",
              )
          }
      }
    }
  }
}

// Every declaration that names an export the module does not have, in one message:
// the module, where the declaration came from, each name and the export it expects,
// and what the module actually exports. Listing them all means a caller fixes the
// certificate in one pass instead of one error per run.
fn missing_export_error(
  host: Host,
  missing: List(Foreign),
  exports: List(String),
) -> String {
  let declared_in = case host.where {
    None -> "the module's own `__eygFfi` export"
    Some(path) -> path
  }

  let each =
    missing
    |> list.map(fn(function) {
      "  !" <> function.name <> " expects export " <> function.export
    })
    |> string.join("\n")

  let found = case exports {
    [] -> "exports nothing"
    [name] -> "exports 1 name: " <> name
    many ->
      "exports "
      <> int.to_string(list.length(many))
      <> " names: "
      <> string.join(many, ", ")
  }

  let count = list.length(missing)
  let plural = case count {
    1 -> ""
    _ -> "s"
  }
  let verb = case count {
    1 -> "names"
    _ -> "name"
  }

  "error: --ffi "
  <> host.module
  <> ": "
  <> int.to_string(count)
  <> " declaration"
  <> plural
  <> " "
  <> verb
  <> " an export the module does not export"
  <> "\nhint: "
  <> host.module
  <> " "
  <> found
  <> "; the declaration is in "
  <> declared_in
  <> "\n"
  <> each
}

// `<name>.mjs` beside the module, same stem, different extension.
fn sibling_certificate(module: String) -> String {
  case string.split(module, ".") {
    [] -> module <> ".eygffi.json"
    parts ->
      list.take(parts, list.length(parts) - 1)
      |> string.join(".")
      <> ".eygffi.json"
  }
}

fn decode_entries(
  text: String,
  module: String,
  origin: String,
) -> Result(List(Foreign), String) {
  case json.parse(text, certificate_body_decoder()) {
    Ok([]) -> Error(origin <> ": the certificate declares no function")
    Ok(entries) -> {
      let entries =
        list.map(entries, fn(entry) { Foreign(..entry, module: module) })
      case out_of_range(entries) {
        [] -> Ok(entries)
        bad -> Error(arity_error(bad, origin))
      }
    }
    Error(_) ->
      Error(origin <> ": the certificate is not shaped like a declaration list")
  }
}

// A declaration whose arity the runtime cannot build. Reported in certificate order,
// so the first one named is the first one the reader sees in the file.
fn out_of_range(entries: List(Foreign)) -> List(Foreign) {
  list.filter(entries, fn(entry) {
    entry.arity < 1 || entry.arity > max_host_arity
  })
}

// Every bad entry at once. A caller fixing one declaration should not have to run the
// command again to discover the second.
fn arity_error(bad: List(Foreign), origin: String) -> String {
  let named =
    bad
    |> list.map(fn(entry) {
      "!" <> entry.name <> " declares arity " <> int.to_string(entry.arity)
    })
    |> string.join(" and ")

  "error: "
  <> named
  <> "; a host function declares between 1 and "
  <> int.to_string(max_host_arity)
  <> " arguments"
  <> "\nhint: the reference runtime builds a marshalling ladder for 1.."
  <> int.to_string(max_host_arity)
  <> ", so a declaration outside it is checked against one type and called with another; fix the "
  <> "declaration in "
  <> origin
}

// Either a bare list of declarations, or an object whose "functions" field holds them.
fn certificate_body_decoder() -> decode.Decoder(List(Foreign)) {
  let entries = decode.list(foreign_decoder(""))
  decode.one_of(decode.field("functions", entries, decode.success), [entries])
}
