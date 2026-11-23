//// Class tables as data, so a caller can hand the elaboration pass the classes a
//// program uses without any surface syntax for declaring a class.
////
//// There is no wire format for a type in this repository: a published module's
//// type is re-derived by checking the source it was published from, and `dag_json`
//// carries terms, not types. So this is the format: JSON that mirrors the
//// constructors of `eyg/analysis/type_/isomorphic`, one entry per class.
////
//// A class entry is an object with `label`, `parameter` and either `fields` or
//// `dictionary`.
////
//// - `fields` is the shape a class actually has in this design: a record row with
////   an open tail. It desugars to `Record(RowExtend(f1, t1, ... RowExtend(fn, tn,
////   Var(tail))))`, which is what `canonical.open_rows` builds; the open tail is
////   what lets a wider dictionary fit.
//// - `dictionary` is the same row spelled as a type, for a caller that has one.
////
//// A table may also list canonical instances that live in other modules, as objects
////
//// A type is a string for a constant, or an array whose first element is the tag:
////
//// - `"int"`, `"string"`, `"binary"`, `"empty"`, `"never"`
//// - `["var", 1]` a quantified variable, `["meta", 1]` an inference meta
//// - `["fun", argument, effect, return]`
//// - `["list", inner]`, `["promise", inner]`
//// - `["record", row]`, `["union", row]`
//// - a row is `"empty"`, `["var", 1]` (an open tail), `["extend", label, field,
////   rest]` or `["effect", label, lift, lower, rest]`
////
//// So the monoid class of the guide, `class monoid(a) { empty: a  append: (a, a)
//// -> a }`, is:
////
//// ```json
//// [{
////   "label": "monoid",
////   "parameter": 1,
////   "tail": 2,
////   "fields": [
////     ["empty", ["var", 1]],
////     ["append", ["fun", ["var", 1], "empty", ["fun", ["var", 1], "empty", ["var", 1]]]]
////   ]
//// }]
//// ```
////
//// Entry well-formedness is checked here rather than left to the pass: an entry
//// whose parameter does not occur in its row, or that uses it as a row tail, cannot
//// mean what it was written for, and a caller that supplied it wants to hear that
//// before its program is elaborated.

/// with `name` and `content`; `decode_instances` reads those and `decode_table` the
/// classes. The split is by key, so a table that lists only classes - every table
/// written before instances existed - reads the same as it did.
import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate
import eyg/analysis/type_/binding
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import gleam/dict.{type Dict}
import gleam/dynamic
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import multiformats/cid/v1

/// A class table written as JSON. `Error` names what is wrong and which entry.
///
/// A table is one array of objects, and an object is either a class (`label`,
/// `parameter`, and `fields` or `dictionary`) or a canonical instance the program does
/// not have in scope (`name`, `content`). This function reads the classes and steps over
/// the instances; `decode_instances` reads the other half of the same file.
pub fn decode_table(source: String) -> Result(List(canonical.Class), String) {
  case decode_entries(source) {
    Error(message) -> Error(message)
    Ok(entries) ->
      entries
      |> list.index_map(fn(entry, at) { #(entry, at) })
      |> class_entries
      |> unique_labels
  }
}

/// The class entries, each with the position in the array it was read from, so a
/// message can name the entry a caller has to fix. `decode_instances` reads the
/// other half of the same file.
fn class_entries(entries: List(#(Entry, Int))) -> List(#(canonical.Class, Int)) {
  entries
  |> list.filter_map(fn(pair) {
    case pair {
      #(ClassEntry(class), at) -> Ok(#(class, at))
      #(InstanceEntry(_instance, _at), _) -> Error(Nil)
    }
  })
}

/// A table declares a set of classes, so a label declared twice has no meaning the
/// pass can honour: `hole` looks a hole's label up with `list.find`, so today the
/// entry nearer the front wins and the other is never read. Measured, for a `monoid`
/// class with and without an extra field, against a use site at `int`: the plain one
/// first selects `monoid_int` and the entry with the extra field has no effect, and
/// with the extra field first the same program fails with `missing row 'extra'`. So
/// the array position decides which rows a use site is checked against, which is
/// exactly the thing a caller cannot see in its JSON. Entry well-formedness is
/// checked here rather than left to the pass, so a repeated label is reported here
/// too, naming both entries.
fn unique_labels(
  classes: List(#(canonical.Class, Int)),
) -> Result(List(canonical.Class), String) {
  check_unique([], classes, [])
}

/// Front to back, accepting an entry whose label has not been declared yet and
/// stopping at the first repeat, so one bad entry is one message.
fn check_unique(
  accepted: List(#(canonical.Class, Int)),
  rest: List(#(canonical.Class, Int)),
  declared: List(#(String, Int)),
) -> Result(List(canonical.Class), String) {
  case rest {
    [] -> Ok(accepted |> list.reverse |> list.map(fn(pair) { pair.0 }))
    [class_at, ..later] -> {
      let #(class, at) = class_at
      case list.find(declared, fn(found) { found.0 == class.label }) {
        Ok(#(label, first)) ->
          Error(
            "class "
            <> at_label(at, label)
            <> " repeats class '"
            <> label
            <> "' declared at "
            <> entry_at(first),
          )
        Error(Nil) ->
          check_unique(
            [class_at, ..accepted],
            later,
            [#(class.label, at), ..declared],
          )
      }
    }
  }
}

/// The canonical instances named by the same file: the name the naming convention asks
/// for, and the published module whose entry value is that dictionary.
///
/// ```json
/// [{"name": "monoid_int", "content": "bafybeigdyrzt5sfp7udm7hu76uh7y26nf3efuylqabf3oclgtq756fz4ze"}]
/// ```
///
/// An instance is named by content id, not by `@package`: the pass rewrites the hole to
/// the reference it was given, and inference types a reference from the table it is
/// handed, which is keyed by content id. A name the hub could resolve but the table
/// cannot would be a rewrite inference is not able to type.
pub fn decode_instances(
  source: String,
) -> Result(List(elaborate.External), String) {
  case decode_entries(source) {
    Error(message) -> Error(message)
    Ok(entries) ->
      Ok(
        entries
        |> list.filter_map(fn(entry) {
          case entry {
            InstanceEntry(instance, _at) -> Ok(instance)
            ClassEntry(_class) -> Error(Nil)
          }
        }),
      )
  }
}

fn decode_entries(source: String) -> Result(List(Entry), String) {
  case json.parse(source, decode.dynamic) {
    Error(_) -> Error("the class table is not valid JSON")
    Ok(value) -> entries(to_data(value))
  }
}

/// One entry of a class table.
type Entry {
  ClassEntry(canonical.Class)
  InstanceEntry(elaborate.External, Int)
}

fn decode_entry(data: Data, at: Int) -> Result(Entry, String) {
  case data {
    Fields(object) ->
      case dict.get(object, "name"), dict.get(object, "label") {
        Ok(_), Ok(_) ->
          Error("class " <> entry_at(at) <> " has both `name` and `label`")
        Ok(_), Error(_) ->
          result.map(instance(object, at), fn(entry) {
            InstanceEntry(entry, at)
          })
        Error(_), Ok(_) ->
          result.map(entry(data, at), fn(class) { ClassEntry(class) })
        Error(_), Error(_) ->
          Error(
            "class "
            <> entry_at(at)
            <> " needs a `label` (a class) or a `name` (an instance)",
          )
      }
    _ -> Error("class " <> entry_at(at) <> " must be an object")
  }
}

/// An instance entry: the name the naming convention asks for, and the content id of
/// the module whose entry value is the dictionary.
fn instance(
  object: Dict(String, Data),
  at: Int,
) -> Result(elaborate.External, String) {
  use name <- result.try(string_field(object, "name", at))
  use name <- result.try(label_must_be_a_label(name, at))
  use content <- result.try(string_field(object, "content", at))
  case v1.from_string(content) {
    Ok(#(cid, _rest)) ->
      Ok(elaborate.External(name: name, reference: ir.Content(cid)))
    Error(_) ->
      Error(
        "class "
        <> entry_at(at)
        <> " `content` is not a content identifier: "
        <> content,
      )
  }
}

// JSON parsed into an untyped shape, so the errors below can say what was found
// rather than what a decoder expected. `gleam/dynamic` has no accessors in this
// stdlib version, only the decoder DSL, and that DSL cannot express "any value"
// in one place - so the whole tree is decoded once, generically, and walked here.
type Data {
  Text(String)
  Whole(Int)
  Items(List(Data))
  Fields(Dict(String, Data))
  Other(String)
}

fn data_decoder() -> decode.Decoder(Data) {
  decode.recursive(fn() {
    decode.one_of(decode.map(decode.string, Text), [
      decode.map(decode.int, Whole),
      decode.map(decode.list(data_decoder()), Items),
      decode.map(decode.dict(decode.string, data_decoder()), Fields),
    ])
  })
}

fn to_data(value: decode.Dynamic) -> Data {
  case decode.run(value, data_decoder()) {
    Ok(data) -> data
    Error(_) -> Other(dynamic.classify(value))
  }
}

fn entries(data: Data) -> Result(List(Entry), String) {
  case data {
    Items(list) ->
      list
      |> list.index_map(fn(entry, at) { #(entry, at) })
      |> list.try_map(fn(pair) { decode_entry(pair.0, pair.1) })
    _ -> Error("the class table must be an array of class or instance objects")
  }
}

fn entry(data: Data, at: Int) -> Result(canonical.Class, String) {
  case data {
    Fields(object) -> {
      use label <- result.try(string_field(object, "label", at))
      use label <- result.try(label_must_be_a_label(label, at))
      use parameter <- result.try(numeric_field(object, "parameter", at))
      use dictionary <- result.try(dictionary_field(object, at))
      let class =
        canonical.Class(
          label: label,
          parameter: parameter,
          dictionary: dictionary,
        )
      case elaborate.well_formed(class) {
        Ok(Nil) -> Ok(class)
        Error(problem) ->
          Error(
            "class "
            <> at_label(at, label)
            <> " is unusable: "
            <> elaborate.ill_formed_message(problem),
          )
      }
    }
    _ -> Error("class " <> entry_at(at) <> " must be an object")
  }
}

/// The `fields`/`tail` sugar, or an explicit `dictionary`.
fn dictionary_field(
  object: Dict(String, Data),
  at: Int,
) -> Result(binding.Poly, String) {
  let fields = dict.get(object, "fields")
  let dictionary = dict.get(object, "dictionary")
  let tail = dict.get(object, "tail")
  case fields, dictionary {
    Ok(f), Error(_) ->
      case tail {
        Ok(Whole(t)) -> field_rows(f, t, at)
        Ok(_) -> Error("class " <> entry_at(at) <> " `tail` must be an integer")
        Error(_) ->
          Error(
            "class " <> entry_at(at) <> " with `fields` needs a `tail` integer",
          )
      }
    Error(_), Ok(dictionary) -> type_of(dictionary, at)
    Error(_), Error(_) ->
      Error("class " <> entry_at(at) <> " needs `fields` or `dictionary`")
    Ok(_), Ok(_) ->
      Error("class " <> entry_at(at) <> " has both `fields` and `dictionary`")
  }
}

fn field_rows(data: Data, tail: Int, at: Int) -> Result(binding.Poly, String) {
  case data {
    Items(list) -> {
      use rows <- result.try(
        list.try_map(list, fn(item) { field_row(item, at) }),
      )
      Ok(t.Record(canonical.open_rows(rows, tail)))
    }
    _ -> Error("class " <> entry_at(at) <> " `fields` must be an array")
  }
}

fn field_row(data: Data, at: Int) -> Result(#(String, binding.Poly), String) {
  case data {
    Items([Text(label), type_]) -> {
      use label <- result.try(label_must_be_a_label(label, at))
      use type_ <- result.try(type_of(type_, at))
      Ok(#(label, type_))
    }
    _ ->
      Error(
        "class "
        <> entry_at(at)
        <> " fields are pairs of a label and a type, like [\"empty\", [\"var\", 1]]",
      )
  }
}

fn type_of(data: Data, at: Int) -> Result(binding.Poly, String) {
  case data {
    Text(name) -> constant(name, at)
    Items([Text(tag), ..rest]) -> tagged(tag, rest, at)
    _ ->
      Error(
        "class "
        <> entry_at(at)
        <> " has a type that is neither a name nor a tagged array",
      )
  }
}

fn constant(name: String, at: Int) -> Result(binding.Poly, String) {
  case name {
    "int" -> Ok(t.Integer)
    "string" -> Ok(t.String)
    "binary" -> Ok(t.Binary)
    "empty" -> Ok(t.Empty)
    "never" -> Ok(t.Never)
    _ ->
      Error("class " <> entry_at(at) <> " has an unknown type `" <> name <> "`")
  }
}

fn tagged(
  tag: String,
  rest: List(Data),
  at: Int,
) -> Result(binding.Poly, String) {
  case tag {
    "var" -> one_index(rest, fn(index) { t.Var(#(True, index)) }, at)
    "meta" -> one_index(rest, fn(index) { t.Var(#(False, index)) }, at)
    "list" -> one_type(rest, t.List, at)
    "promise" -> one_type(rest, t.Promise, at)
    "record" -> one_type(rest, t.Record, at)
    "union" -> one_type(rest, t.Union, at)
    "fun" ->
      case rest {
        [argument, effect, returns] -> {
          use argument <- result.try(type_of(argument, at))
          use effect <- result.try(type_of(effect, at))
          use returns <- result.try(type_of(returns, at))
          Ok(t.Fun(argument, effect, returns))
        }
        _ ->
          Error(
            "class "
            <> entry_at(at)
            <> " `fun` takes an argument, an effect and a return",
          )
      }
    "extend" ->
      case rest {
        [Text(label), field, rest] -> {
          use label <- result.try(label_must_be_a_label(label, at))
          use field <- result.try(type_of(field, at))
          use rest <- result.try(type_of(rest, at))
          Ok(t.RowExtend(label, field, rest))
        }
        _ ->
          Error(
            "class "
            <> entry_at(at)
            <> " `extend` takes a label, a field and a row",
          )
      }
    "effect" ->
      case rest {
        [Text(label), lift, lower, rest] -> {
          use label <- result.try(label_must_be_a_label(label, at))
          use lift <- result.try(type_of(lift, at))
          use lower <- result.try(type_of(lower, at))
          use rest <- result.try(type_of(rest, at))
          Ok(t.EffectExtend(label, #(lift, lower), rest))
        }
        _ ->
          Error(
            "class "
            <> entry_at(at)
            <> " `effect` takes a label, a lift, a lower and a row",
          )
      }
    _ ->
      Error(
        "class " <> entry_at(at) <> " has an unknown type tag `" <> tag <> "`",
      )
  }
}

fn one_type(
  rest: List(Data),
  build: fn(binding.Poly) -> binding.Poly,
  at: Int,
) -> Result(binding.Poly, String) {
  case rest {
    [inner] -> result.map(type_of(inner, at), build)
    _ -> Error("class " <> entry_at(at) <> " that tag takes exactly one type")
  }
}

fn one_index(
  rest: List(Data),
  build: fn(Int) -> binding.Poly,
  at: Int,
) -> Result(binding.Poly, String) {
  case rest {
    [Whole(index)] -> Ok(build(index))
    [other] ->
      Error(
        "class "
        <> entry_at(at)
        <> " an index must be an integer, found "
        <> found(other),
      )
    _ -> Error("class " <> entry_at(at) <> " an index takes a single integer")
  }
}

/// Labels share one namespace across variables, fields, variants and effects, and
/// the only rule the spec states is non-empty with no whitespace. The whitespace
/// test covers the four cuts a JSON string or a source file can carry; there is no
/// regexp dependency in this package to do better.
fn label_must_be_a_label(label: String, at: Int) -> Result(String, String) {
  case label == "" || has_whitespace(label) {
    True ->
      Error(
        "class "
        <> entry_at(at)
        <> " has the label `"
        <> label
        <> "`, which is empty or contains whitespace",
      )
    False -> Ok(label)
  }
}

fn has_whitespace(label: String) -> Bool {
  list.any([" ", "\t", "\n", "\r"], fn(cut) { string.contains(label, cut) })
}

fn string_field(
  object: Dict(String, Data),
  name: String,
  at: Int,
) -> Result(String, String) {
  case dict.get(object, name) {
    Ok(Text(value)) -> Ok(value)
    Ok(value) ->
      Error(
        "class "
        <> entry_at(at)
        <> " `"
        <> name
        <> "` must be a string, found "
        <> found(value),
      )
    Error(_) -> Error("class " <> entry_at(at) <> " needs a `" <> name <> "`")
  }
}

fn numeric_field(
  object: Dict(String, Data),
  name: String,
  at: Int,
) -> Result(Int, String) {
  case dict.get(object, name) {
    Ok(Whole(value)) -> Ok(value)
    Ok(value) ->
      Error(
        "class "
        <> entry_at(at)
        <> " `"
        <> name
        <> "` must be an integer, found "
        <> found(value),
      )
    Error(_) -> Error("class " <> entry_at(at) <> " needs a `" <> name <> "`")
  }
}

fn found(data: Data) -> String {
  case data {
    Text(_) -> "a string"
    Whole(_) -> "an integer"
    Items(_) -> "an array"
    Fields(_) -> "an object"
    Other(kind) -> "something (" <> kind <> ")"
  }
}

/// Which entry a message is about.
fn entry_at(at: Int) -> String {
  "entry " <> int.to_string(at)
}

fn at_label(at: Int, label: String) -> String {
  "entry " <> int.to_string(at) <> " '" <> label <> "'"
}

/// The class table as JSON, so a caller can echo what it asked for. It uses the
/// explicit `dictionary` form and round-trips through `decode_table` for every entry
/// this module accepts. Instances are not part of this: a caller that has them wrote
/// them, and echoing a resolved content id back is the caller's business.
pub fn encode_table(classes: List(canonical.Class)) -> json.Json {
  json.array(from: classes, of: encode_entry)
}

fn encode_entry(class: canonical.Class) -> json.Json {
  json.object([
    #("label", json.string(class.label)),
    #("parameter", json.int(class.parameter)),
    #("dictionary", encode_type(class.dictionary)),
  ])
}

fn encode_type(type_: binding.Poly) -> json.Json {
  case type_ {
    t.Var(#(True, index)) -> node([json.string("var"), json.int(index)], [])
    t.Var(#(False, index)) -> node([json.string("meta"), json.int(index)], [])
    t.Fun(argument, effect, returns) ->
      node([json.string("fun")], [
        argument,
        effect,
        returns,
      ])
    t.List(inner) -> node([json.string("list")], [inner])
    t.Promise(inner) -> node([json.string("promise")], [inner])
    t.Record(row) -> node([json.string("record")], [row])
    t.Union(row) -> node([json.string("union")], [row])
    t.RowExtend(label, field, rest) ->
      node([json.string("extend"), json.string(label)], [field, rest])
    t.EffectExtend(label, #(lift, lower), rest) ->
      node([json.string("effect"), json.string(label)], [lift, lower, rest])
    t.Integer -> json.string("int")
    t.String -> json.string("string")
    t.Binary -> json.string("binary")
    t.Empty -> json.string("empty")
    t.Never -> json.string("never")
  }
}

/// A tagged array: the leading JSON pieces are the tag and any string arguments,
/// the tail is the encoded types it takes.
fn node(head: List(json.Json), types: List(binding.Poly)) -> json.Json {
  json.array(
    from: list.append(head, list.map(types, encode_type)),
    of: fn(piece) { piece },
  )
}
