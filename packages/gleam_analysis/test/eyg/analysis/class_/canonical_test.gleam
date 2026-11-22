//// Spike tests: canonical selection and `via` override for class-as-record
//// dictionaries. See notes/classes-as-records.md for the design these follow.

import eyg/analysis/class_/canonical
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import gleam/dict
import gleeunit/should

fn monoid_class() -> canonical.Class {
  canonical.Class(
    label: "Monoid",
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

/// A dictionary over Integer: add/0 or multiply/1. The type system cannot tell
/// these apart, which is why laws are a separate tier.
fn monoid_add_int(canonical_flag: Bool) -> canonical.Instance {
  canonical.Instance(
    id: "monoid_add_int",
    class: "Monoid",
    head: canonical.IntegerHead,
    key: t.Integer,
    canonical: canonical_flag,
    dictionary: t.record([
      #("empty", t.Integer),
      #(
        "append",
        t.Fun(t.Integer, t.Empty, t.Fun(t.Integer, t.Empty, t.Integer)),
      ),
    ]),
  )
}

fn monoid_mul_int(canonical_flag: Bool) -> canonical.Instance {
  canonical.Instance(
    id: "monoid_mul_int",
    class: "Monoid",
    head: canonical.IntegerHead,
    key: t.Integer,
    canonical: canonical_flag,
    dictionary: t.record([
      #("empty", t.Integer),
      #(
        "append",
        t.Fun(t.Integer, t.Empty, t.Fun(t.Integer, t.Empty, t.Integer)),
      ),
    ]),
  )
}

pub fn canonical_dictionary_is_selected_at_a_call_site_test() {
  let bindings = dict.new()
  // The value argument's type is still a variable; inference pins it to Integer.
  let #(n, bindings) = binding.mono(1, bindings)
  let assert Ok(bindings) = unify.unify_with_bindings(n, t.Integer, 1, bindings)
  // The implicit dictionary parameter position at this call site.
  let #(param, bindings) = binding.mono(1, bindings)
  let #(expected, bindings) =
    canonical.expected_dictionary(monoid_class(), n, 1, bindings)
  let assert Ok(bindings) =
    unify.unify_with_bindings(param, expected, 1, bindings)

  let assert Ok(selection) =
    canonical.resolve(
      monoid_class(),
      n,
      [],
      [monoid_add_int(True)],
      1,
      bindings,
    )
  should.equal(selection.id, "monoid_add_int")

  // The selected value is accepted where the class was expected.
  let assert Ok(_bindings) =
    unify.unify_with_bindings(
      param,
      selection.dictionary,
      1,
      selection.bindings,
    )
}

pub fn two_canonical_instances_for_one_type_are_ambiguous_test() {
  let bindings = dict.new()
  let assert Error(canonical.Ambiguous(class: class, ids: ids, ..)) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [],
      [monoid_add_int(True), monoid_mul_int(True)],
      1,
      bindings,
    )
  should.equal(class, "Monoid")
  should.equal(ids, ["monoid_add_int", "monoid_mul_int"])
}

pub fn via_dictionary_overrides_locally_and_does_not_leak_test() {
  let bindings = dict.new()
  let table = [monoid_add_int(True), monoid_mul_int(False)]

  // A non-canonical instance made visible at this call site wins.
  let assert Ok(selection) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [monoid_mul_int(False)],
      table,
      1,
      bindings,
    )
  should.equal(selection.id, "monoid_mul_int")

  // The next call site sees the canonical one: the override was an argument, not
  // a global change.
  let assert Ok(selection) =
    canonical.resolve(monoid_class(), t.Integer, [], table, 1, bindings)
  should.equal(selection.id, "monoid_add_int")
}

pub fn dictionary_of_the_wrong_shape_is_rejected_test() {
  let bindings = dict.new()
  let broken =
    canonical.Instance(
      id: "monoid_broken",
      class: "Monoid",
      head: canonical.IntegerHead,
      key: t.Integer,
      canonical: True,
      dictionary: t.record([
        #("empty", t.Integer),
        #(
          "append",
          t.Fun(t.String, t.Empty, t.Fun(t.String, t.Empty, t.Integer)),
        ),
      ]),
    )
  let assert Error(canonical.NotAMember(id: id, ..)) =
    canonical.resolve(monoid_class(), t.Integer, [], [broken], 1, bindings)
  should.equal(id, "monoid_broken")
}

pub fn wider_dictionary_is_accepted_for_a_parent_class_test() {
  let bindings = dict.new()
  // Appendable asks for one field; a Monoid dictionary carries it plus `empty`.
  let appendable =
    canonical.Class(
      label: "Appendable",
      parameter: 1,
      dictionary: t.Record(canonical.open_rows(
        [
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
  let assert Ok(selection) =
    canonical.resolve(
      appendable,
      t.Integer,
      [],
      [monoid_add_int(True)],
      1,
      bindings,
    )
  should.equal(selection.id, "monoid_add_int")
}

pub fn dictionary_missing_a_required_field_is_rejected_test() {
  let bindings = dict.new()
  let appendable =
    canonical.Class(
      label: "Appendable",
      parameter: 1,
      dictionary: t.Record(canonical.open_rows(
        [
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
  let no_append =
    canonical.Instance(
      id: "only_empty",
      class: "Appendable",
      head: canonical.IntegerHead,
      key: t.Integer,
      canonical: True,
      dictionary: t.record([#("empty", t.Integer)]),
    )
  let assert Error(canonical.NotAMember(id: id, ..)) =
    canonical.resolve(appendable, t.Integer, [], [no_append], 1, bindings)
  should.equal(id, "only_empty")
}

pub fn row_pattern_instance_matches_a_wider_record_test() {
  let bindings = dict.new()
  let has_name =
    canonical.Class(
      label: "HasName",
      parameter: 1,
      dictionary: t.Record(canonical.open_rows(
        [#("name_of", t.Fun(t.Var(#(True, 1)), t.Empty, t.String))],
        2,
      )),
    )
  // The instance is for "any record with a name", but its dictionary is written
  // for one concrete shape - see the module's list of spike limitations.
  let for_name_and_age =
    canonical.Instance(
      id: "name_of_person",
      class: "HasName",
      head: canonical.OpenHead,
      key: t.Record(canonical.open_rows([#("name", t.String)], 7)),
      canonical: True,
      dictionary: t.record([
        #(
          "name_of",
          t.Fun(
            t.record([#("name", t.String), #("age", t.Integer)]),
            t.Empty,
            t.String,
          ),
        ),
      ]),
    )
  let wider = t.record([#("name", t.String), #("age", t.Integer)])
  let assert Ok(selection) =
    canonical.resolve(has_name, wider, [], [for_name_and_age], 1, bindings)
  should.equal(selection.id, "name_of_person")

  // A different width matches the key but not the dictionary: row-polymorphic
  // instances need the key and dictionary instantiated as one scheme.
  let narrower = t.record([#("name", t.String)])
  let assert Error(canonical.NotAMember(id: id, ..)) =
    canonical.resolve(has_name, narrower, [], [for_name_and_age], 1, bindings)
  should.equal(id, "name_of_person")
}

pub fn type_with_no_instance_reports_missing_test() {
  let bindings = dict.new()
  let assert Error(canonical.Missing(class: class, head: head)) =
    canonical.resolve(
      monoid_class(),
      t.String,
      [],
      [monoid_add_int(True)],
      1,
      bindings,
    )
  should.equal(class, "Monoid")
  should.equal(head, canonical.StringHead)
}

pub fn blanket_instance_is_found_by_unification_test() {
  let bindings = dict.new()
  let monoid_string =
    canonical.Instance(
      id: "monoid_concat_string",
      class: "Monoid",
      head: canonical.OpenHead,
      key: t.String,
      canonical: True,
      dictionary: t.record([
        #("empty", t.String),
        #(
          "append",
          t.Fun(t.String, t.Empty, t.Fun(t.String, t.Empty, t.String)),
        ),
      ]),
    )
  let assert Ok(selection) =
    canonical.resolve(
      monoid_class(),
      t.String,
      [],
      [monoid_string],
      1,
      bindings,
    )
  should.equal(selection.id, "monoid_concat_string")

  // The same entry is not usable for Integer: the key check, not the head index,
  // is what decides.
  let assert Error(canonical.NotForKey(id: id, ..)) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [],
      [monoid_string],
      1,
      bindings,
    )
  should.equal(id, "monoid_concat_string")
}

/// A dictionary the program has in scope but which is not a value of the class
/// row, made available as a local (a `via`, a test double).
fn broken_local() -> canonical.Instance {
  canonical.Instance(
    id: "broken_local",
    class: "Monoid",
    head: canonical.IntegerHead,
    key: t.Integer,
    canonical: False,
    dictionary: t.record([
      #("empty", t.Integer),
      #("append", t.Fun(t.String, t.Empty, t.Fun(t.String, t.Empty, t.Integer))),
    ]),
  )
}

/// The scope list is innermost first, the order inference keeps its environment
/// in (`Lambda` and `Let` prepend a binding, `key_find` takes the head), so the
/// nearest binding is the head of the list. `class_/elaborate` resolves with the
/// same order; the two must not disagree about which end is near.
pub fn the_nearest_local_dictionary_is_the_one_tried_test() {
  // the good dictionary is nearer than the broken one: it is the one selected
  let assert Ok(selection) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [monoid_add_int(False), broken_local()],
      [],
      1,
      dict.new(),
    )
  should.equal(selection.id, "monoid_add_int")

  // the broken one is nearer: it is what gets tried, and what the report names
  let assert Error(canonical.NotAMember(id: id, ..)) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [broken_local(), monoid_add_int(False)],
      [],
      1,
      dict.new(),
    )
  should.equal(id, "broken_local")
}

/// A local that is named but does not fit is fatal: the canonical table is not
/// consulted behind it. A fallback would report a dictionary the program never
/// asked for, so the nearest binding decides the outcome on its own.
pub fn a_broken_local_does_not_fall_back_to_the_table_test() {
  let assert Error(canonical.NotAMember(id: id, ..)) =
    canonical.resolve(
      monoid_class(),
      t.Integer,
      [broken_local()],
      [monoid_add_int(True)],
      1,
      dict.new(),
    )
  should.equal(id, "broken_local")
}
