//// Tests for the class-as-record dictionary selection elaboration pass.
////
//// The design these pin down is in notes/classes-as-records.md; the pass itself is
//// `eyg/analysis/class_/elaborate`. Programs are written in surface EYG so the
//// holes are exactly what a program author would type: an unbound identifier named
//// after a class, in the position where a dictionary belongs.

import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate as e
import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import eyg/parser
import gleam/dict
import gleam/list
import gleam/string
import gleeunit/should

/// `class monoid(a) { empty: a  append: (a, a) -> a }` as the analysis sees it: a
/// row over one parameter, quantified at index 1, with an open tail at index 2 so a
/// dictionary may carry extra fields.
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

/// `class appendable(a) { append: (a, a) -> a }`: one field of the same row, so a
/// monoid dictionary fits it.
fn appendable_class() -> canonical.Class {
  canonical.Class(
    label: "appendable",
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
}

fn showable_class() -> canonical.Class {
  canonical.Class(
    label: "showable",
    parameter: 1,
    dictionary: t.Record(canonical.open_rows(
      [#("show", t.Fun(t.Var(#(True, 1)), t.Empty, t.String))],
      2,
    )),
  )
}

const int_dictionary: String =
  "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {empty: 0, append: append_int}\n"

const call: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

fn elaborate_with(source: String, classes: List(canonical.Class)) {
  let assert Ok(node) = parser.all_from_string(source)
  e.elaborate(node, classes, j.pure(), dict.new())
}

fn selections(
  outcome: Result(
    #(ir.Node(#(Int, Int)), List(e.Selection)),
    List(e.Failure(#(Int, Int))),
  ),
) -> List(String) {
  let assert Ok(#(_tree, picked)) = outcome
  list.map(picked, fn(s) { s.class <> " " <> s.instance <> " " <> s.head })
}

fn failures(
  outcome: Result(
    #(ir.Node(#(Int, Int)), List(e.Selection)),
    List(e.Failure(#(Int, Int))),
  ),
) -> List(String) {
  let assert Error(reasons) = outcome
  list.map(reasons, render_failure)
}

fn render_failure(failure: e.Failure(a)) -> String {
  case failure {
    e.Missing(class: class, head: head) -> "Missing " <> class <> " " <> head
    e.Ambiguous(class: class, head: head, ids: ids) ->
      "Ambiguous "
      <> class
      <> " "
      <> head
      <> " ["
      <> string.join(ids, " ")
      <> "]"
    e.Undetermined(class: class) -> "Undetermined " <> class
    e.ClassMismatch(class: class, reason: reason) ->
      "ClassMismatch " <> class <> " " <> debug.render_reason(reason)
    e.NotAMember(class: class, instance: name, reason: reason) ->
      "NotAMember "
      <> class
      <> " "
      <> name
      <> " "
      <> debug.render_reason(reason)
    e.Unresolved(errors: errors) ->
      "Unresolved "
      <> string.join(
        list.map(errors, fn(pair) { debug.render_reason(pair.1) }),
        " | ",
      )
    e.Malformed -> "Malformed"
  }
}

/// Pre-order skeleton: node kind, plus binder labels and builtin names. Variable
/// labels are left out so a rewrite is invisible, but every other node is visible.
fn skeleton(node: ir.Node(a)) -> List(String) {
  let #(expression, _meta) = node
  let children = case expression {
    ir.Lambda(_label, body) -> [body]
    ir.Apply(function, argument) -> [function, argument]
    ir.Let(_label, definition, body) -> [definition, body]
    _ -> []
  }
  let here = case expression {
    ir.Variable(_label) -> "Variable"
    ir.Apply(_, _) -> "Apply"
    ir.Lambda(label, _) -> "Lambda " <> label
    ir.Let(label, _, _) -> "Let " <> label
    ir.Builtin(name) -> "Builtin " <> name
    ir.Integer(_) -> "Integer"
    ir.String(_) -> "String"
    ir.Binary(_) -> "Binary"
    ir.Tail -> "Tail"
    ir.Cons -> "Cons"
    ir.Vacant -> "Vacant"
    ir.Empty -> "Empty"
    ir.Extend(label) -> "Extend " <> label
    ir.Select(label) -> "Select " <> label
    ir.Overwrite(label) -> "Overwrite " <> label
    ir.Tag(label) -> "Tag " <> label
    ir.Case(label) -> "Case " <> label
    ir.NoCases -> "NoCases"
    ir.Perform(label) -> "Perform " <> label
    ir.Handle(label) -> "Handle " <> label
    ir.Reference(_) -> "Reference"
  }
  [here, ..list.flat_map(children, skeleton)]
}

/// Every name a tree mentions: binders and variables.
fn names(node: ir.Node(a)) -> List(String) {
  let #(expression, _meta) = node
  let children = case expression {
    ir.Lambda(_label, body) -> [body]
    ir.Apply(function, argument) -> [function, argument]
    ir.Let(_label, definition, body) -> [definition, body]
    _ -> []
  }
  let here = case expression {
    ir.Variable(label) -> [label]
    ir.Lambda(label, _) -> [label]
    ir.Let(label, _, _) -> [label]
    _ -> []
  }
  list.append(here, list.flat_map(children, names))
}

fn assert_ok(
  outcome: Result(
    #(ir.Node(#(Int, Int)), List(e.Selection)),
    List(e.Failure(#(Int, Int))),
  ),
) -> ir.Node(#(Int, Int)) {
  let assert Ok(#(tree, _)) = outcome
  tree
}

pub fn selects_the_instance_test() {
  let outcome = elaborate_with(int_dictionary <> call, [monoid_class()])
  should.equal(selections(outcome), ["monoid monoid_int int"])
  // the program is still an ordinary program: the hole is now a plain variable
  let tree = assert_ok(outcome)
  should.equal(list.any(names(tree), fn(n) { n == "monoid" }), False)
  should.equal(list.count(names(tree), fn(n) { n == "monoid_int" }), 2)
}

pub fn missing_test() {
  // no `monoid_int` anywhere in scope
  should.equal(failures(elaborate_with(call, [monoid_class()])), [
    "Missing monoid int",
  ])
}

pub fn ambiguous_test() {
  let source =
    int_dictionary
    <> "let monoid_any = {empty: 0, append: append_int}\n"
    <> call
  should.equal(failures(elaborate_with(source, [monoid_class()])), [
    "Ambiguous monoid int [monoid_any monoid_int]",
  ])
}

pub fn not_a_member_test() {
  // `empty` is a String while `append` works on Integers: no single value type makes
  // this record a monoid, and the check against the class row is what says so.
  let source =
    "let first = (a, b) -> { a }\nlet monoid_int = {empty: \"zero\", append: first}\n"
    <> call
  case failures(elaborate_with(source, [monoid_class()])) {
    [only] ->
      should.equal(
        only,
        "NotAMember monoid monoid_int type mismatch given: String expected: Integer",
      )
    other -> should.equal(other, [])
  }
}

pub fn class_mismatch_test() {
  // the type at the hole is an Integer, not a record at all, so the class does not
  // even have the right shape - a different report from a bad instance
  let source = "let plus_one = (x) -> { !int_add(x, 1) }\nplus_one(monoid)"
  case failures(elaborate_with(source, [monoid_class()])) {
    [only] ->
      should.equal(
        string.starts_with(only, "ClassMismatch monoid ")
          && string.contains(only, "type mismatch"),
        True,
      )
    other -> should.equal(other, [])
  }
}

pub fn wider_dictionary_test() {
  let source =
    "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {empty: 0, append: append_int, extra: 7}\n"
    <> call
  should.equal(selections(elaborate_with(source, [monoid_class()])), [
    "monoid monoid_int int",
  ])
}

pub fn missing_field_test() {
  // a dictionary that is not a value of the class row: the row check rejects it,
  // and the reason is an ordinary row error naming the field the record lacks
  let source =
    "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {append: append_int}\n"
    <> call
  case failures(elaborate_with(source, [monoid_class()])) {
    [only] ->
      should.equal(only, "NotAMember monoid monoid_int missing row 'empty'")
    other -> should.equal(other, [])
  }

  let lacking_append =
    "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {empty: 0}\n"
    <> call
  case failures(elaborate_with(lacking_append, [monoid_class()])) {
    [only] ->
      should.equal(only, "NotAMember monoid monoid_int missing row 'append'")
    other -> should.equal(other, [])
  }
}

pub fn undetermined_test() {
  // the dictionary is passed to a function that never looks inside it, so the value
  // type the class is used at is never determined
  let source = "let use_dict = (d, x) -> { x }\nuse_dict(monoid, 1)"
  should.equal(failures(elaborate_with(source, [monoid_class()])), [
    "Undetermined monoid",
  ])
}

pub fn explicit_dictionary_test() {
  let source =
    int_dictionary
    <> "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid_int, 1, 2)"
  should.equal(selections(elaborate_with(source, [monoid_class()])), [])
}

pub fn bound_class_name_test() {
  // a parameter named after the class is an explicit dictionary: nothing to select
  let source =
    "let run = (monoid, x, y) -> { monoid.append(x, y) }\nrun({append: (a, b) -> { !int_add(a, b) }}, 1, 2)"
  should.equal(selections(elaborate_with(source, [monoid_class()])), [])
}

pub fn preserves_shape_test() {
  let assert Ok(before) = parser.all_from_string(int_dictionary <> call)
  let after =
    assert_ok(elaborate_with(int_dictionary <> call, [monoid_class()]))
  should.equal(skeleton(after), skeleton(before))
}

pub fn no_new_names_test() {
  let assert Ok(before) = parser.all_from_string(int_dictionary <> call)
  let after =
    assert_ok(elaborate_with(int_dictionary <> call, [monoid_class()]))
  // every name in the rewritten program was already in the program as written, so
  // the pass cannot capture anything
  list.each(names(after), fn(name) {
    should.equal(list.any(names(before), fn(n) { n == name }), True)
  })
  // and every binder is still there, in the same order
  let after_binders = binders(after)
  let before_binders = binders(before)
  should.equal(after_binders, before_binders)
}

fn binders(node: ir.Node(a)) -> List(String) {
  skeleton(node)
  |> list.filter(fn(entry) {
    string.starts_with(entry, "Lambda ") || string.starts_with(entry, "Let ")
  })
}

pub fn deterministic_test() {
  let source = int_dictionary <> call
  let first = elaborate_with(source, [monoid_class()])
  let second = elaborate_with(source, [monoid_class()])
  should.equal(selections(second), selections(first))
  let assert Ok(#(left, _)) = first
  let assert Ok(#(right, _)) = second
  should.equal(names(right), names(left))
}

pub fn two_holes_test() {
  let source =
    int_dictionary
    <> "let pair_sum = (d, x, y) -> { d.append(x, y) }\npair_sum(monoid, pair_sum(monoid, 1, 2), 3)"
  should.equal(selections(elaborate_with(source, [monoid_class()])), [
    "monoid monoid_int int",
    "monoid monoid_int int",
  ])
}

pub fn table_order_test() {
  let source = int_dictionary <> call
  let classes = [showable_class(), monoid_class(), appendable_class()]
  should.equal(selections(elaborate_with(source, classes)), [
    "monoid monoid_int int",
  ])
}

pub fn head_naming_test() {
  should.equal(e.instance_name("monoid", canonical.IntegerHead), "monoid_int")
  should.equal(e.instance_name("monoid", canonical.StringHead), "monoid_string")
  should.equal(e.instance_name("monoid", canonical.ListHead), "monoid_list")
  should.equal(e.instance_name("monoid", canonical.OpenHead), "monoid_any")
  should.equal(
    e.instance_name("monoid", canonical.RecordHead(["age", "name"])),
    "monoid_record_age_name",
  )
  should.equal(
    e.instance_name("monoid", canonical.UnionHead(["a"])),
    "monoid_union_a",
  )
}

/// Generated programs: the head of the value type decides which name is looked for.
pub fn generated_test() {
  let forms = [
    #(
      "{empty: 0, append: (a, b) -> { !int_add(a, b) }}",
      "1, 2",
      "monoid_int",
      "int",
    ),
    #(
      "{empty: \"\", append: (a, b) -> { !string_append(a, b) }}",
      "\"a\", \"b\"",
      "monoid_string",
      "string",
    ),
    #(
      "{empty: [], append: (a, b) -> { !list_fold(a, b, (x, acc) -> { [x, ..acc] }) }}",
      "[1], [2]",
      "monoid_list",
      "list",
    ),
  ]
  list.each(forms, fn(form) {
    let source =
      "let "
      <> form.2
      <> " = "
      <> form.0
      <> "\nlet sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, "
      <> form.1
      <> ")"
    let once = elaborate_with(source, [monoid_class()])
    let twice = elaborate_with(source, [monoid_class()])
    // the head of the value type picks the name the convention predicts, and the
    // same program elaborates the same way every time
    should.equal(selections(twice), selections(once))
    should.equal(selections(once), ["monoid " <> form.2 <> " " <> form.3])
  })
}

/// Every failure the pass reports has an ordinary analysis reason with a message and
/// a hint, so a caller that prints type errors prints these too and points the
/// program author at the binding the convention asks for.
pub fn dictionary_reasons_test() {
  let missing = call
  let ambiguous =
    int_dictionary
    <> "let monoid_any = {empty: 0, append: append_int}\n"
    <> call
  let undetermined = "let use_dict = (d, x) -> { x }\nuse_dict(monoid, 1)"
  let not_member =
    "let first = (a, b) -> { a }\nlet monoid_int = {empty: \"zero\", append: first}\n"
    <> call
  let expected = [
    #(
      missing,
      "missing dictionary 'monoid_int'",
      "define 'monoid_int' in scope, or 'monoid_any' for one that fits every type",
    ),
    #(
      ambiguous,
      "more than one dictionary for class 'monoid' at 'int': monoid_any, monoid_int",
      "keep one dictionary per class and value type in scope; a nearer binding shadows a farther one",
    ),
    #(
      undetermined,
      "the dictionary for class 'monoid' cannot be chosen yet",
      "the value type the class is used at is not known at this use site, so no dictionary can be picked here",
    ),
    #(
      not_member,
      "'monoid_int' is not a value of class 'monoid': type mismatch given: String expected: Integer",
      "an instance must be a record with the class' fields, all at one value type",
    ),
  ]
  list.each(expected, fn(row) {
    let outcome = elaborate_with(row.0, [monoid_class()])
    let assert Error([failure]) = outcome
    case e.to_reason(failure) {
      [reason] -> {
        should.equal(debug.render_reason(reason), row.1)
        should.equal(debug.hint(reason), row.2)
      }
      _ -> should.equal(False, True)
    }
  })
}
