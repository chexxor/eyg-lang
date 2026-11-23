import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate
import eyg/analysis/type_/isomorphic as t
import eyg/cli/internal/class_table
import eyg/ir/tree as ir
import gleam/json
import gleam/string
import gleeunit/should
import multiformats/cid/v1
import multiformats/hashes

/// The monoid class of `guides/class-dictionaries.md`, spelled with the `fields`
/// and `tail` sugar.
const monoid_json: String = "[" <> monoid_entry <> "]"

const monoid_entry: String =
  "{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": ["
  <> "[\"empty\", [\"var\", 1]],"
  <> "[\"append\", [\"fun\", [\"var\", 1], \"empty\", [\"fun\", [\"var\", 1], \"empty\", [\"var\", 1]]]]"
  <> "]}"

fn monoid_class() -> canonical.Class {
  canonical.Class(
    label: "monoid",
    parameter: 1,
    dictionary: t.Record(canonical.open_rows(
      [
        #("empty", t.Var(#(True, 1))),
        #(
          "append",
          t.Fun(
            t.Var(#(True, 1)),
            t.Empty,
            t.Fun(t.Var(#(True, 1)), t.Empty, t.Var(#(True, 1))),
          ),
        ),
      ],
      2,
    )),
  )
}

pub fn the_fields_sugar_builds_an_open_record_row_test() {
  let assert Ok(classes) = class_table.decode_table(monoid_json)
  should.equal(classes, [monoid_class()])
}

pub fn an_explicit_dictionary_is_read_as_written_test() {
  let json =
    "[{\"label\": \"monoid\", \"parameter\": 1, \"dictionary\": "
    <> "[\"record\", [\"extend\", \"empty\", [\"var\", 1], "
    <> "[\"extend\", \"append\", [\"fun\", [\"var\", 1], \"empty\", "
    <> "[\"fun\", [\"var\", 1], \"empty\", [\"var\", 1]]], [\"var\", 2]]]]}]"
  let assert Ok(classes) = class_table.decode_table(json)
  should.equal(classes, [monoid_class()])
}

/// `encode_table` is only useful if it round-trips, so every entry the decoder
/// accepts comes back as the same value through the encoder.
pub fn every_entry_round_trips_through_the_encoder_test() {
  let classes = [
    monoid_class(),
    canonical.Class(
      label: "showable",
      parameter: 1,
      dictionary: t.Record(canonical.open_rows(
        [#("show", t.Fun(t.Var(#(True, 1)), t.Empty, t.String))],
        2,
      )),
    ),
    canonical.Class(
      label: "packed",
      parameter: 3,
      dictionary: t.Record(canonical.open_rows(
        [
          #("one", t.List(t.Var(#(True, 3)))),
          #("two", t.Promise(t.Var(#(False, 0)))),
          #("three", t.Union(t.RowExtend("a", t.Var(#(True, 3)), t.Empty))),
        ],
        4,
      )),
    ),
  ]
  let encoded = class_table.encode_table(classes) |> json.to_string
  let assert Ok(decoded) = class_table.decode_table(encoded)
  should.equal(decoded, classes)
}

pub fn an_empty_table_is_accepted_test() {
  should.equal(class_table.decode_table("[]"), Ok([]))
}

pub fn a_table_that_is_not_json_is_rejected_test() {
  let assert Error(message) = class_table.decode_table("not json")
  assert string.contains(message, "not valid JSON")
}

pub fn a_table_that_is_not_an_array_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table("{\"label\": \"monoid\"}")
  assert string.contains(
    message,
    "must be an array of class or instance objects",
  )
}

pub fn an_entry_that_is_not_an_object_is_rejected_test() {
  let assert Error(message) = class_table.decode_table("[\"monoid\"]")
  assert string.contains(message, "entry 0 must be an object")
}

pub fn a_missing_field_is_named_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"parameter\": 1, \"tail\": 2, \"fields\": []}]",
    )
  assert string.contains(message, "entry 0 needs a `label`")
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"tail\": 2, \"fields\": []}]",
    )
  assert string.contains(message, "entry 0 needs a `parameter`")
  let assert Error(message) =
    class_table.decode_table("[{\"label\": \"monoid\", \"parameter\": 1}]")
  assert string.contains(message, "needs `fields` or `dictionary`")
}

pub fn fields_without_a_tail_are_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"fields\": [[\"empty\", [\"var\", 1]]]}]",
    )
  assert string.contains(message, "with `fields` needs a `tail` integer")
}

pub fn both_spellings_at_once_are_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [], \"dictionary\": \"int\"}]",
    )
  assert string.contains(message, "has both `fields` and `dictionary`")
}

pub fn a_field_that_is_not_a_label_type_pair_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [\"empty\"]}]",
    )
  assert string.contains(message, "pairs of a label and a type")
}

pub fn an_unknown_type_name_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", \"intenger\"]]}]",
    )
  assert string.contains(message, "unknown type `intenger`")
}

pub fn an_unknown_type_tag_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"maybe\", \"int\"]]]}]",
    )
  assert string.contains(message, "unknown type tag `maybe`")
}

pub fn a_wrong_arity_for_a_tag_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"fun\", \"int\"]]]}]",
    )
  assert string.contains(
    message,
    "`fun` takes an argument, an effect and a return",
  )
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"var\", \"one\"]]]}]",
    )
  assert string.contains(message, "an index must be an integer, found a string")
}

pub fn a_label_that_cannot_be_a_label_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"mon oid\", \"parameter\": 1, \"tail\": 2, \"fields\": []}]",
    )
  assert string.contains(message, "the label `mon oid`")
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"\", \"parameter\": 1, \"tail\": 2, \"fields\": []}]",
    )
  assert string.contains(message, "which is empty or contains whitespace")
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"a b\", \"int\"]]}]",
    )
  assert string.contains(message, "the label `a b`")
}

/// The decoder refuses what the pass would refuse, in the pass' own words, so a
/// caller cannot see two different messages for one problem.
pub fn an_unusable_entry_is_rejected_with_the_pass_wording_test() {
  let unused =
    "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"var\", 2]]]}]"
  let assert Error(message) = class_table.decode_table(unused)
  assert string.contains(
    message,
    "entry 0 'monoid' is unusable: its parameter does not occur in the row",
  )
  let tail =
    "[{\"label\": \"monoid\", \"parameter\": 1, \"tail\": 1, \"fields\": [[\"empty\", \"int\"]]}]"
  let assert Error(message) = class_table.decode_table(tail)
  assert string.contains(
    message,
    "entry 0 'monoid' is unusable: its parameter index is also used as a row tail",
  )
  let not_a_row =
    "[{\"label\": \"monoid\", \"parameter\": 1, \"dictionary\": \"int\"}]"
  let assert Error(message) = class_table.decode_table(not_a_row)
  assert string.contains(
    message,
    "entry 0 'monoid' is unusable: its dictionary type is not a record row",
  )
}

/// Two entries with one class label contradict each other and no rule in the pass can
/// pick between them: `hole` looks a label up with `list.find`, so measured before this
/// rule the entry nearer the front won and the other was silently ignored - a table of
/// the plain `monoid` and a `monoid` with an extra `extra` field, used at `int`, selected
/// `monoid_int` with the plain one first and failed with `missing row 'extra'` with the
/// other first. A caller cannot see that in its JSON, so the table is refused here and
/// both entries are named.
pub fn a_class_label_declared_twice_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_table("[" <> monoid_entry <> "," <> monoid_entry <> "]")
  assert string.contains(
    message,
    "class entry 1 'monoid' repeats class 'monoid' declared at entry 0",
  )
}

/// The message names the entry that repeats AND the one that first declared the label,
/// with the positions as written in the array, so a caller can delete the right one.
pub fn the_repeated_label_names_both_entries_test() {
  let showable =
    "{\"label\": \"showable\", \"parameter\": 1, \"tail\": 2, \"fields\": "
    <> "[[\"show\", [\"fun\", [\"var\", 1], \"empty\", \"string\"]]]}"
  let assert Error(message) =
    class_table.decode_table(
      "[" <> monoid_entry <> "," <> showable <> "," <> monoid_entry <> "]",
    )
  assert string.contains(message, "class entry 2 'monoid'")
  assert string.contains(message, "declared at entry 0")
}

/// The classes that are not repeated still read the same as they did: the rule only
/// refuses the label that appears twice, it does not re-order or drop the rest.
pub fn distinct_labels_are_unaffected_test() {
  let showable =
    "{\"label\": \"showable\", \"parameter\": 1, \"tail\": 2, \"fields\": "
    <> "[[\"show\", [\"fun\", [\"var\", 1], \"empty\", \"string\"]]]}"
  let assert Ok(classes) =
    class_table.decode_table("[" <> monoid_entry <> "," <> showable <> "]")
  should.equal(classes, [
    monoid_class(),
    canonical.Class(
      label: "showable",
      parameter: 1,
      dictionary: t.Record(canonical.open_rows(
        [#(
          "show",
          t.Fun(t.Var(#(True, 1)), t.Empty, t.String),
        )],
        2,
      )),
    ),
  ])
}

pub fn each_entry_is_numbered_for_the_message_test() {
  let assert Error(message) =
    class_table.decode_table(
      "[{\"label\": \"first\", \"parameter\": 1, \"tail\": 2, \"fields\": [[\"empty\", [\"var\", 1]]]},{\"label\": \"second\"}]",
    )
  assert string.contains(message, "entry 1 needs a `parameter`")
}

/// A table may also name canonical instances the program does not have in scope: the
/// name the convention asks for and the published module whose entry value is the
/// dictionary. The classes in the same file are read exactly as before.
pub fn a_table_can_name_an_instance_in_another_module_test() {
  let json = "[" <> monoid_entry <> "," <> instance_json(an_id_string()) <> "]"
  let assert Ok(classes) = class_table.decode_table(json)
  should.equal(classes, [monoid_class()])
  let assert Ok(instances) = class_table.decode_instances(json)
  should.equal(instances, [
    elaborate.External("monoid_int", ir.Content(an_id())),
  ])
}

/// A table of classes alone is still a table of classes alone: there is nothing to
/// resolve, so the command never asks the hub for anything.
pub fn a_table_of_classes_names_no_instances_test() {
  let assert Ok(instances) = class_table.decode_instances(monoid_json)
  should.equal(instances, [])
}

pub fn an_instance_without_a_content_id_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_instances("[{\"name\": \"monoid_int\"}]")
  assert string.contains(message, "entry 0 needs a `content`")
}

pub fn a_content_id_that_is_not_one_is_rejected_test() {
  let assert Error(message) =
    class_table.decode_instances(
      "[{\"name\": \"monoid_int\", \"content\": \"not-a-cid\"}]",
    )
  assert string.contains(message, "`content` is not a content identifier")
}

pub fn an_entry_that_is_neither_class_nor_instance_is_rejected_test() {
  let assert Error(message) = class_table.decode_table("[{}]")
  assert string.contains(
    message,
    "needs a `label` (a class) or a `name` (an instance)",
  )
}

pub fn an_entry_that_is_both_is_rejected_test() {
  let json =
    "[{\"label\": \"monoid\", \"name\": \"monoid_int\", \"parameter\": 1, \"tail\": 2, \"fields\": [], \"content\": \""
    <> an_id_string()
    <> "\"}]"
  let assert Error(message) = class_table.decode_table(json)
  assert string.contains(message, "has both `name` and `label`")
}

/// The instance name is the index the pass looks up, so it has to be a label like any
/// other.
pub fn an_instance_name_must_be_a_label_test() {
  let assert Error(message) =
    class_table.decode_instances(
      "[{\"name\": \"monoid int\", \"content\": \"" <> an_id_string() <> "\"}]",
    )
  assert string.contains(message, "which is empty or contains whitespace")
}

/// One content identifier, spelled the way a caller would write it and read back by the
/// decoder.
fn an_id() -> v1.Cid {
  v1.Cid(
    content_type: 297,
    content: hashes.Multihash(algorithm: hashes.Sha256, digest: <<0, 0, 0, 0>>),
  )
}

fn an_id_string() -> String {
  v1.to_string(an_id())
}

fn instance_json(content: String) -> String {
  "{\"name\": \"monoid_int\", \"content\": \"" <> content <> "\"}"
}
