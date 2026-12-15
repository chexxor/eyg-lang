//// Tests for the class-as-record dictionary selection elaboration pass.
////
//// The design these pin down is in notes/classes-as-records.md; the pass itself is
//// `eyg/analysis/class_/elaborate`. Programs are written in surface EYG so the
//// holes are exactly what a program author would type: an unbound identifier named
//// after a class, in the position where a dictionary belongs.

import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate as e
import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import eyg/parser
import gleam/dict.{type Dict}
import gleam/list
import gleam/string
import gleeunit/should
import multiformats/cid/v1
import multiformats/hashes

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

const sum_pair_definition: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }"

const call: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

fn elaborate_with(source: String, classes: List(canonical.Class)) {
  let assert Ok(node) = parser.all_from_string(source)
  e.elaborate(node, classes, j.pure(), dict.new(), [])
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

/// `failures` above asserts the pass refused; most generated programs are
/// accepted, so this is the variant that reports nothing for a successful pass.
fn rejected(
  outcome: Result(
    #(ir.Node(#(Int, Int)), List(e.Selection)),
    List(e.Failure(#(Int, Int))),
  ),
) -> List(String) {
  case outcome {
    Ok(_) -> []
    Error(reasons) -> list.map(reasons, render_failure)
  }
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
    e.ClassIllFormed(class: class, problem: problem) ->
      "ClassIllFormed " <> class <> " " <> ill_formed(problem)
    e.Unresolved(errors: errors) ->
      "Unresolved "
      <> string.join(
        list.map(errors, fn(pair) { debug.render_reason(pair.1) }),
        " | ",
      )
    e.Malformed -> "Malformed"
  }
}

/// The entry problem as it reads in a diagnostic, kept next to `render_failure`
/// here so the test names the shape rule rather than an opaque tag.
fn ill_formed(problem: e.IllFormedProblem) -> String {
  case problem {
    e.NotARecordRow -> "not_a_record_row"
    e.UnusedParameter -> "unused_parameter"
    e.ParameterIsRowTail -> "parameter_is_row_tail"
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

/// The exact entry hides the blanket one: the hole used at `int` takes
/// `monoid_int`, and the ill-typed blanket next to it is never consulted.
pub fn an_exact_instance_hides_the_blanket_one_test() {
  let source =
    int_dictionary
    <> "let monoid_any = {empty: \"zero\", append: (a, b) -> { a }}\n"
    <> call
  should.equal(selections(elaborate_with(source, [monoid_class()])), [
    "monoid monoid_int int",
  ])
}

/// Specificity is not "try both until one fits": the exact entry *is* the candidate,
/// so a broken `monoid_int` is reported even with a working blanket entry in scope.
pub fn a_broken_exact_instance_is_not_rescued_by_the_blanket_test() {
  let source =
    "let first = (a, b) -> { a }\n"
    <> "let monoid_int = {empty: \"zero\", append: first}\n"
    <> "let monoid_any = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
    <> call
  let assert [only] = rejected(elaborate_with(source, [monoid_class()]))
  should.equal(
    only,
    "NotAMember monoid monoid_int type mismatch: Integer required, String supplied",
  )
}

pub fn not_a_member_test() {
  // `empty` is a String while `append` works on Integers: no single value type makes
  // this record a monoid, and the check against the class row is what says so.
  let source =
    "let first = (a, b) -> { a }\nlet monoid_int = {empty: \"zero\", append: first}\n"
    <> call
  let assert [only] = rejected(elaborate_with(source, [monoid_class()]))
  should.equal(
    only,
    "NotAMember monoid monoid_int type mismatch: Integer required, String supplied",
  )
}

pub fn class_mismatch_test() {
  // the type at the hole is an Integer, not a record at all, so the class does not
  // even have the right shape - a different report from a bad instance
  let source = "let plus_one = (x) -> { !int_add(x, 1) }\nplus_one(monoid)"
  let assert [only] = rejected(elaborate_with(source, [monoid_class()]))
  should.equal(
    string.starts_with(only, "ClassMismatch monoid ")
      && string.contains(only, "type mismatch"),
    True,
  )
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
  let assert [only] = rejected(elaborate_with(source, [monoid_class()]))
  should.equal(only, "NotAMember monoid monoid_int missing row 'empty'")

  let lacking_append =
    "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {empty: 0}\n"
    <> call
  let assert [only] = rejected(elaborate_with(lacking_append, [monoid_class()]))
  should.equal(only, "NotAMember monoid monoid_int missing row 'append'")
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
  should.equal(e.instance_name("monoid", canonical.BinaryHead), "monoid_binary")
  should.equal(e.instance_name("monoid", canonical.ListHead), "monoid_list")
  should.equal(e.instance_name("monoid", canonical.FunHead), "monoid_fun")
  should.equal(
    e.instance_name("monoid", canonical.PromiseHead),
    "monoid_promise",
  )
  should.equal(e.instance_name("monoid", canonical.OpenHead), "monoid_any")
  // an empty record or union row has no labels to join, so the kind alone names it,
  // which is the same name `OpenHead` does not get: `t.Empty` indexes as `any`
  should.equal(
    e.instance_name("monoid", canonical.RecordHead([])),
    "monoid_record",
  )
  should.equal(
    e.instance_name("monoid", canonical.UnionHead([])),
    "monoid_union",
  )
  // labels are sorted before joining, so field order never changes the name
  should.equal(
    e.instance_name("monoid", canonical.RecordHead(["age", "name"])),
    "monoid_record_age_name",
  )
  should.equal(
    e.instance_name("monoid", canonical.RecordHead(["name", "age"])),
    "monoid_record_age_name",
  )
  // the name is an index, so two different shapes can share it: a two-variant union
  // `[a | b]` and a one-variant union `[a_b]` both name `union_a_b`. Eligibility is
  // re-decided by unification, which is what `a_colliding_instance_name_is_refused_by_the_row_check_test`
  // pins at the record side.
  should.equal(
    e.instance_name("monoid", canonical.UnionHead(["a", "b"])),
    e.instance_name("monoid", canonical.UnionHead(["a_b"])),
  )
}

/// Generative tests. Programs, dictionaries and scope tables are built by cross
/// product from the pools below rather than from a random seed, so a failing case
/// reproduces exactly; the pools are the interesting shapes, and every property is
/// asserted for each of them.
/// Dictionaries over one value type, the instance name the convention predicts for it,
/// and the arguments that pin the class parameter to that value type at the hole.
fn value_forms() -> List(#(String, String, String)) {
  [
    #("monoid_int", "{empty: 0, append: (a, b) -> { !int_add(a, b) }}", "1, 2"),
    #(
      "monoid_string",
      "{empty: \"\", append: (a, b) -> { !string_append(a, b) }}",
      "\"a\", \"b\"",
    ),
    #(
      "monoid_list",
      "{empty: [], append: (a, b) -> { !list_fold(a, b, (x, acc) -> { [x, ..acc] }) }}",
      "[1], [2]",
    ),
    #(
      "monoid_fun",
      "{empty: (x) -> { x }, append: (a, b) -> { a }}",
      "(x) -> { x }",
    ),
    #(
      "monoid_record_x_y",
      "{empty: {x: 0, y: \"u\"}, append: (a, b) -> { a }}",
      "{x: 0, y: \"u\"}, {x: 1, y: \"v\"}",
    ),
  ]
}

fn program(form: #(String, String, String)) -> String {
  "let "
  <> form.0
  <> " = "
  <> form.1
  <> "\n"
  <> sum_pair_definition
  <> "\nsum_pair(monoid, "
  <> form.2
  <> ")"
}

/// The head constructor of the value type each pool dictionary is written for.
fn head_of(instance: String) -> String {
  case instance {
    "monoid_int" -> "int"
    "monoid_string" -> "string"
    "monoid_list" -> "list"
    "monoid_fun" -> "fun"
    "monoid_record_x_y" -> "record_x_y"
    _ -> ""
  }
}

/// A dictionary accepted by inference but with fewer fields than the class asks for,
/// or whose fields cannot agree with each other, is refused for every shape.
fn bad_dictionaries() -> List(String) {
  [
    "{empty: 0}",
    "{append: (a, b) -> { !int_add(a, b) }}",
    "{empty: \"zero\", append: (a, b) -> { a }}",
    "{empty: 0, append: (a, b) -> { !string_append(a, b) }}",
    "{empty: 0, append: 1}",
  ]
}

/// Extra fields the class does not ask for, of every head the naming convention knows.
fn extra_fields() -> List(String) {
  [
    "extra: 7",
    "extra: \"s\"",
    "extra: [1]",
    "extra: (x) -> { x }",
    "extra: {x: 0, y: \"u\"}",
  ]
}

/// The rewritten program is an ordinary program: the final inference pass accepts it
/// with no errors at all, so the pass never manufactures an ill-typed term.
pub fn accepted_programs_still_type_check_test() {
  list.each(value_forms(), fn(form) {
    let tree = assert_ok(elaborate_with(program(form), [monoid_class()]))
    let analysis = j.check_with_references(j.pure(), dict.new(), tree)
    should.equal(j.all_errors(analysis), [])
    should.equal(selections(elaborate_with(program(form), [monoid_class()])), [
      "monoid " <> form.0 <> " " <> head_of(form.0),
    ])
  })
}

/// Every failure the pass reports has an ordinary analysis reason with a message and
/// a hint, so a caller that prints type errors prints these too and points the
/// program author at the binding the convention asks for.
pub fn dictionary_reasons_test() {
  let missing = call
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
      undetermined,
      "the dictionary for class 'monoid' cannot be chosen yet",
      "the value type the class is used at is not known at this use site, so no dictionary can be picked here",
    ),
    #(
      not_member,
      "'monoid_int' is not a value of class 'monoid': type mismatch: Integer required, String supplied",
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

  // `Ambiguous` is the report for two visible entries with no rule between them.
  // An exact entry hides a blanket one, and a class has one entry name per head, so
  // no single program's scope reaches it - it is kept for class tables that come from
  // separate modules. Its reason is therefore checked on the value itself.
  case
    e.to_reason(
      e.Ambiguous(class: "monoid", head: "int", ids: [
        "monoid_any",
        "monoid_int",
      ]),
    )
  {
    [reason] -> {
      should.equal(
        debug.render_reason(reason),
        "more than one dictionary for class 'monoid' at 'int': monoid_any, monoid_int",
      )
      should.equal(
        debug.hint(reason),
        "only one of monoid_any, monoid_int can be in scope at this use site: keep one and rename or delete the others, noting that a nearer binding only stands aside a farther one of the same name",
      )
    }
    _ -> should.equal(False, True)
  }
}

/// The pass is a function of the program: the same source elaborates the same way
/// every time, and adding a class that the program never mentions changes nothing.
pub fn elaboration_is_deterministic_for_generated_programs_test() {
  list.each(value_forms(), fn(form) {
    let source = program(form)
    let once = elaborate_with(source, [monoid_class()])
    let twice = elaborate_with(source, [monoid_class()])
    let other_table =
      elaborate_with(source, [
        showable_class(),
        monoid_class(),
        appendable_class(),
      ])
    should.equal(selections(twice), selections(once))
    should.equal(selections(other_table), selections(once))
    let assert Ok(#(left, _)) = once
    let assert Ok(#(right, _)) = twice
    should.equal(names(right), names(left))
  })
}

/// A dictionary may carry fields the class does not ask for: eligibility is "is a
/// value of this record row", not "has exactly the class' fields".
pub fn wider_dictionaries_are_accepted_test() {
  list.each(extra_fields(), fn(extra) {
    list.each(value_forms(), fn(form) {
      let dictionary = "{" <> extra <> ", " <> string.drop_start(form.1, 1)
      let source = program(#(form.0, dictionary, form.2))
      should.equal(selections(elaborate_with(source, [monoid_class()])), [
        "monoid " <> form.0 <> " " <> head_of(form.0),
      ])
    })
  })
}

/// A record that is not a value of the class row is refused whichever way it fails:
/// a missing field, a field of the wrong shape, or fields that cannot agree with
/// each other all end in `NotAMember`, never in a silent selection.
pub fn instances_that_are_not_values_of_the_class_are_rejected_test() {
  list.each(bad_dictionaries(), fn(dictionary) {
    let source = program(#("monoid_int", dictionary, "1, 2"))
    let assert [only] = failures(elaborate_with(source, [monoid_class()]))
    should.equal(
      string.starts_with(only, "NotAMember monoid monoid_int "),
      True,
    )
  })
}

/// Which binding is in scope decides the outcome: none, an exact one, a blanket one,
/// or both - and when both are in scope the exact one fills the hole.
pub fn scope_shape_decides_missing_and_selection_test() {
  let exact =
    "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let blanket =
    "let monoid_any = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let body = sum_pair_definition <> "\nsum_pair(monoid, 1, 2)"

  let assert [only] = failures(elaborate_with(body, [monoid_class()]))
  should.equal(only, "Missing monoid int")

  should.equal(selections(elaborate_with(exact <> body, [monoid_class()])), [
    "monoid monoid_int int",
  ])
  should.equal(selections(elaborate_with(blanket <> body, [monoid_class()])), [
    "monoid monoid_any int",
  ])
  should.equal(
    selections(elaborate_with(exact <> blanket <> body, [monoid_class()])),
    ["monoid monoid_int int"],
  )
}

/// The name looked for is resolved by ordinary shadowing, which is also how the
/// instance is checked: a later definition of the instance name wins, so the good
/// dictionary is chosen and the bad one is what a report is about.
pub fn a_later_definition_of_the_instance_name_wins_test() {
  let bad = "{empty: \"zero\", append: (a, b) -> { a }}\n"
  let good = "{empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let body = sum_pair_definition <> "\nsum_pair(monoid, 1, 2)"

  should.equal(
    rejected(
      elaborate_with(
        "let monoid_int = " <> bad <> "let monoid_int = " <> good <> body,
        [monoid_class()],
      ),
    ),
    [],
  )
  should.equal(
    rejected(
      elaborate_with(
        "let monoid_int = " <> good <> "let monoid_int = " <> bad <> body,
        [monoid_class()],
      ),
    ),
    [
      "NotAMember monoid monoid_int type mismatch: Integer required, String supplied",
    ],
  )
}

/// Nothing is invented for any generated program: the rewritten tree has the same
/// skeleton and the same binders, so every name it mentions was already in the
/// program as written and no generated label can capture anything.
pub fn nothing_is_invented_for_generated_programs_test() {
  list.each(value_forms(), fn(form) {
    let source = program(form)
    let assert Ok(before) = parser.all_from_string(source)
    let after = assert_ok(elaborate_with(source, [monoid_class()]))
    should.equal(skeleton(after), skeleton(before))
    should.equal(binders(after), binders(before))
    list.each(names(after), fn(name) {
      should.equal(list.any(names(before), fn(n) { n == name }), True)
    })
    // and the class name is gone: the hole now refers to a binding the program has
    should.equal(list.count(names(after), fn(n) { n == "monoid" }), 0)
  })
}

/// A constraint inside a generic function is reported, not deferred: the caller,
/// not the body, decides the value type, so this pass has no head to index by.
pub fn a_constraint_inside_a_generic_function_is_undetermined_test() {
  let source =
    "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
    <> sum_pair_definition
    <> "\nlet use_it = (x, y) -> { sum_pair(monoid, x, y) }\nuse_it(1, 2)"
  let assert [only] = failures(elaborate_with(source, [monoid_class()]))
  should.equal(only, "Undetermined monoid")
}

/// The instance name is an index, not a proof: `record_x_y` names both the type
/// `{x: Int, y: Int}` and the type `{x_y: Int}`, since labels are joined with the same
/// separator the naming convention uses. A dictionary under the colliding name is
/// still refused, because eligibility is re-decided by unifying the class row at the
/// real type rather than by matching the name.
pub fn a_colliding_instance_name_is_refused_by_the_row_check_test() {
  let source =
    "let monoid_record_x_y = {empty: {x: 0, y: 1}, append: (a, b) -> { a }}\n"
    <> sum_pair_definition
    <> "\nsum_pair(monoid, {x_y: 0}, {x_y: 1})"
  let assert [only] = failures(elaborate_with(source, [monoid_class()]))
  should.equal(
    string.starts_with(only, "NotAMember monoid monoid_record_x_y "),
    True,
  )
}

/// Shadowing is innermost first, the same order inference keeps its environment in
/// (`Lambda`/`Let` prepend, `key_find` takes the head), so a binding of the
/// instance name nearer to the hole is the one selected and checked - whichever
/// way the nesting goes. `class_/canonical.resolve` uses that same order.
pub fn a_nearer_binding_of_the_instance_name_wins_test() {
  let bad = "{empty: \"zero\", append: (a, b) -> { a }}\n"
  let good = "{empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let use_hole = sum_pair_definition <> "\nsum_pair(monoid, 1, 2)"

  // the inner definition shadows the outer one: the good dictionary is checked
  let outer_bad =
    "let monoid_int = "
    <> bad
    <> "let run = (x) -> {\nlet monoid_int = "
    <> good
    <> use_hole
    <> "}\nrun(0)"
  should.equal(selections(elaborate_with(outer_bad, [monoid_class()])), [
    "monoid monoid_int int",
  ])

  // and the other way round: the inner one is what the report is about
  let inner_bad =
    "let monoid_int = "
    <> good
    <> "let run = (x) -> {\nlet monoid_int = "
    <> bad
    <> use_hole
    <> "}\nrun(0)"
  should.equal(rejected(elaborate_with(inner_bad, [monoid_class()])), [
    "NotAMember monoid monoid_int type mismatch: Integer required, String supplied",
  ])
}

/// An exact and a blanket instance resolve to the exact one whichever of the two is
/// nearer, and at any depth. Shadowing only stands aside a binding of the *same*
/// name, so a nearer blanket entry does not hide a more distant exact one - see the
/// coherence argument in `notes/metatheory-class-dictionaries.md`.
pub fn an_exact_instance_wins_whichever_is_nearer_test() {
  let exact =
    "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let blanket =
    "let monoid_any = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  let use_hole = sum_pair_definition <> "\nsum_pair(monoid, 1, 2)"

  // both at one level
  should.equal(
    selections(elaborate_with(exact <> blanket <> use_hole, [monoid_class()])),
    ["monoid monoid_int int"],
  )

  // a specific instance nested inside a function, a blanket one outside it
  should.equal(
    selections(
      elaborate_with(
        blanket <> "let run = (x) -> {\n" <> exact <> use_hole <> "}\nrun(0)",
        [monoid_class()],
      ),
    ),
    ["monoid monoid_int int"],
  )

  // and the other way round: the nearer entry is the blanket one, the exact still wins
  should.equal(
    selections(
      elaborate_with(
        exact <> "let run = (x) -> {\n" <> blanket <> use_hole <> "}\nrun(0)",
        [monoid_class()],
      ),
    ),
    ["monoid monoid_int int"],
  )
}

/// A class table entry this pass cannot instantiate gets its own diagnostic
/// instead of a wrong selection or a vague `Undetermined`: the pass substitutes
/// `parameter` with the type found at the hole, so an index that does not occur in
/// the row, or that is already a row tail, makes the entry mean something else.
pub fn an_ill_formed_class_entry_is_reported_test() {
  let source =
    int_dictionary <> sum_pair_definition <> "\nsum_pair(monoid, 1, 2)"

  // the parameter index appears nowhere in the row
  let unused =
    canonical.Class(
      label: "monoid",
      parameter: 5,
      dictionary: monoid_class().dictionary,
    )
  let assert [only] = failures(elaborate_with(source, [unused]))
  should.equal(only, "ClassIllFormed monoid unused_parameter")

  // the parameter index is the class' own row tail
  let row_tail =
    canonical.Class(
      label: "monoid",
      parameter: 2,
      dictionary: monoid_class().dictionary,
    )
  let assert [only] = failures(elaborate_with(source, [row_tail]))
  should.equal(only, "ClassIllFormed monoid parameter_is_row_tail")

  // the class' type is not a record row at all
  let not_a_row =
    canonical.Class(label: "monoid", parameter: 1, dictionary: t.Integer)
  let assert [only] = failures(elaborate_with(source, [not_a_row]))
  should.equal(only, "ClassIllFormed monoid not_a_record_row")

  // an entry the program never mentions cannot break an unrelated program
  should.equal(
    rejected(elaborate_with("let show = (x) -> { x }\nshow(1)", [not_a_row])),
    [],
  )
}

/// The pass reports the errors of the *second* inference pass, so an unrelated
/// type error in the program is still reported after a selection succeeds. This is
/// the only test that produces `Unresolved`, which every other program in this
/// file avoids.
pub fn an_unrelated_type_error_is_still_reported_test() {
  let source =
    "let bad = !int_add(\"a\", 1)\n"
    <> int_dictionary
    <> sum_pair_definition
    <> "\nsum_pair(monoid, 1, 2)"
  let outcome = elaborate_with(source, [monoid_class()])
  let assert Error([failure]) = outcome
  let assert e.Unresolved(errors: errors) = failure
  let assert [only_error] = errors
  should.equal(
    string.contains(debug.render_reason(only_error.1), "type mismatch"),
    True,
  )
  // the reason is the ordinary one, unchanged: the pass does not invent a tag for
  // it and does not report "code incomplete"
  should.equal(e.to_reason(failure), [only_error.1])
}

/// The class pass's own shape failure has an honest message. `Malformed` cannot
/// happen while `contextual` preserves shapes (it already asserts that with
/// `strict_zip`), so it must not read "code incomplete", which is what an
/// unfinished program says.
pub fn the_class_pass_reasons_are_honest_test() {
  case e.to_reason(e.Malformed) {
    [error.AnnotatedTreeMismatch] ->
      should.equal(
        debug.render_reason(error.AnnotatedTreeMismatch),
        "a node of the program has no inference annotation to go with it",
      )
    _ -> should.equal([], [1])
  }
  case
    e.to_reason(e.ClassIllFormed(class: "monoid", problem: e.UnusedParameter))
  {
    [
      error.IllFormedClass(
        class: "monoid",
        problem: "its parameter does not occur in the row",
      ),
    ] ->
      should.equal(
        debug.hint(error.IllFormedClass(class: "", problem: "")),
        "a class row must be a record row that mentions its parameter, and that parameter index must not be used as a row tail",
      )
    _ -> should.equal([], [1])
  }
}

/// The reference table and the caller's context are carried through both
/// inference passes: a reference entry the program never mentions changes nothing,
/// and a context that already admits effects still picks the same instance.
pub fn references_and_effects_do_not_change_selection_test() {
  let source = int_dictionary <> call
  let plain = elaborate_with(source, [monoid_class()])
  let with_context =
    e.elaborate(parsed(source), [monoid_class()], j.unpure(), refs(), [])
  should.equal(selections(with_context), selections(plain))
  should.equal(selections(with_context), ["monoid monoid_int int"])
}

/// Several unsolvable holes give several reports, in the order the pass walks the
/// tree, not the first one only. The holes here fail at different types on purpose:
/// the list reads as the program's problems in the order a reader meets them, and no
/// report can be mistaken for a duplicate of another.
pub fn every_unsolvable_hole_is_reported_test() {
  let source =
    "let pair_sum = (d, x, y) -> { d.append(x, y) }\n"
    <> "let _ = pair_sum(monoid, 1, 2)\n"
    <> "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
    <> "let _ = pair_sum(monoid, \"a\", \"b\")\n"
    <> "pair_sum(monoid, { x: 1 }, { x: 2 })"
  should.equal(failures(elaborate_with(source, [monoid_class()])), [
    "Missing monoid int",
    "Missing monoid string",
    "Missing monoid record_x",
  ])
}

/// Every hole gets exactly one outcome, a selection or a report, never both and
/// never neither: three holes with a good dictionary give three selections, and the
/// same three holes with nothing in scope give three reports.
pub fn one_outcome_per_hole_test() {
  let nested =
    sum_pair_definition
    <> "\nsum_pair(monoid, sum_pair(monoid, sum_pair(monoid, 1, 2), 3), 4)"
  should.equal(
    selections(elaborate_with(int_dictionary <> nested, [monoid_class()])),
    [
      "monoid monoid_int int",
      "monoid monoid_int int",
      "monoid monoid_int int",
    ],
  )
  let assert [first, second, third] =
    failures(elaborate_with(nested, [monoid_class()]))
  should.equal([first, second, third], [
    "Missing monoid int",
    "Missing monoid int",
    "Missing monoid int",
  ])
}

/// A failed attempt leaves the inference store as it was: the hole that cannot be
/// solved reports its own problem, and the hole after it is untouched - it still
/// selects its dictionary, so it adds no report of its own. The elaboration as a
/// whole still fails, because the pass rewrites only when no hole failed.
pub fn a_failing_hole_leaves_the_others_alone_test() {
  let dictionaries =
    "let monoid_int = {empty: \"zero\", append: (a, b) -> { a }}\n"
    <> "let appendable_int = {append: (a, b) -> { !int_add(a, b) }}\n"
  let pair_sum = "let pair_sum = (d, x, y) -> { d.append(x, y) }\n"
  let solvable = "pair_sum(appendable, 3, 4)"
  let classes = [monoid_class(), appendable_class()]
  // on its own the `appendable` hole is solved
  should.equal(
    selections(elaborate_with(dictionaries <> pair_sum <> solvable, classes)),
    ["appendable appendable_int int"],
  )
  // with a failing monoid hole in front of it that hole still adds no report, and
  // the monoid report reads exactly as `not_a_member_test` reports it
  let source =
    dictionaries <> pair_sum <> "let _ = pair_sum(monoid, 1, 2)\n" <> solvable
  let assert [only] = failures(elaborate_with(source, classes))
  should.equal(string.starts_with(only, "NotAMember monoid monoid_int "), True)
}

fn parsed(source: String) -> ir.Node(#(Int, Int)) {
  let assert Ok(node) = parser.all_from_string(source)
  node
}

/// A content identifier for a module the program never references, so the table
/// only has to survive the pass unchanged.
fn refs() -> Dict(v1.Cid, binding.Poly) {
  dict.insert(dict.new(), an_id(), t.Integer)
}

fn an_id() -> v1.Cid {
  v1.Cid(
    content_type: 297,
    content: hashes.Multihash(algorithm: hashes.Sha256, digest: <<0, 0, 0, 0>>),
  )
}

/// A second content identifier, for a table with two modules in it.
fn another_id() -> v1.Cid {
  v1.Cid(
    content_type: 297,
    content: hashes.Multihash(algorithm: hashes.Sha256, digest: <<0, 0, 0, 1>>),
  )
}

/// The hole versions of the two programs in `guides/class_dictionaries.md`. The guide
/// is the user-facing document for this functionality and `eyg elaborate` runs these
/// same sources, so the selections it claims are pinned here as well as printed there.
pub fn the_guide_programs_select_as_documented_test() {
  should.equal(
    selections(elaborate_effects(example_1_source(), [monoid_class()])),
    [
      "monoid monoid_int int",
      "monoid monoid_string string",
      "monoid monoid_record_text record_text",
    ],
  )
  should.equal(
    selections(elaborate_effects(example_2_source(), [showable_class()])),
    [
      "showable showable_int int",
      // the nearer definition of `showable_int` is the one used and checked, so both
      // use sites still name the instance label and the program is accepted; which
      // definition it is follows from `a_nearer_binding_of_the_instance_name_wins_test`
      "showable showable_int int",
    ],
  )
}

/// Example 1 as written with class holes: one call-site shape, three value types.
fn example_1_source() -> String {
  "let monoid_int = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
  <> "let monoid_string = {empty: \"\", append: (a, b) -> { !string_append(a, b) }}\n"
  <> "let monoid_record_text = {empty: {text: \"\"}, append: (a, b) -> { {text: !string_append(a.text, b.text)} }}\n"
  <> "let combine = (d, x, y) -> { d.append(x, y) }\n"
  <> "let n = combine(monoid, 3, 4)\n"
  <> "let title = combine(monoid, \"sum: \", \"total\")\n"
  <> "let doc = combine(monoid, {text: \"<p>\"}, {text: \"</p>\"})\n"
  <> "perform StandardOut(!string_append(!int_to_string(n), !string_append(title, doc.text)))"
}

/// Example 2 as written with class holes: the mock is a nearer definition of the
/// instance name, so no call site changes.
fn example_2_source() -> String {
  "let showable_int = {show: (x) -> { !int_to_string(x) }}\n"
  <> "let showable_string = {show: (x) -> { x }}\n"
  <> "let report = (d, x) -> { d.show(x) }\n"
  <> "let _ = perform StandardOut(report(showable, 42))\n"
  <> "let showable_int = {show: (x) -> { \"N/A\" }}\n"
  <> "perform StandardOut(report(showable, 42))"
}

/// The guide's programs print, so the caller's context must admit the effect.
fn elaborate_effects(
  source: String,
  classes: List(canonical.Class),
) -> Result(
  #(ir.Node(#(Int, Int)), List(e.Selection)),
  List(e.Failure(#(Int, Int))),
) {
  e.elaborate(parsed(source), classes, j.unpure(), dict.new(), [])
}

/// A program, the classes it uses, and the canonical instances that live in other
/// modules. `references` is the table inference resolves references with, so the
/// published type the pass checks is the type the second pass will use.
fn elaborate_published(
  source: String,
  classes: List(canonical.Class),
  references: Dict(v1.Cid, binding.Poly),
  externals: List(e.External),
) {
  e.elaborate(parsed(source), classes, j.pure(), references, externals)
}

/// The type a published module would have, derived the way the CLI derives it: check
/// the module's source and read its generalised type. `monoid` at `int`.
fn published_monoid() -> binding.Poly {
  let assert Ok(module) =
    parser.all_from_string("{empty: 0, append: (a, b) -> { !int_add(a, b) }}")
  j.poly_type(j.check_with_references(j.pure(), dict.new(), module))
}

/// The same for a class with one field, generic in the value type, which is what a
/// blanket entry has to be.
fn published_any() -> binding.Poly {
  let assert Ok(module) = parser.all_from_string("{append: (a, b) -> { a }}")
  j.poly_type(j.check_with_references(j.pure(), dict.new(), module))
}

/// A hole with nothing in scope is filled by an instance published by another module,
/// and the rewrite is an ordinary `Reference` node: the program never named the
/// instance, and the second inference pass types the node from the same table the pass
/// checked it against.
pub fn a_published_instance_fills_a_hole_test() {
  let outcome =
    elaborate_published(
      call,
      [monoid_class()],
      dict.insert(dict.new(), an_id(), published_monoid()),
      [e.External("monoid_int", ir.Content(an_id()))],
    )
  should.equal(selections(outcome), ["monoid monoid_int int"])
  let tree = assert_ok(outcome)
  should.equal(list.any(names(tree), fn(n) { n == "monoid" }), False)
  should.equal(ir.list_references(tree), [ir.Content(an_id())])
}

/// A published entry does not hide a binding the program has under the same name, and
/// the local one is still what gets checked: a broken local instance is reported even
/// with a published entry of the same name beside it.
pub fn a_published_entry_does_not_hide_a_local_one_test() {
  let source =
    "let first = (a, b) -> { a }\n"
    <> "let monoid_int = {empty: \"zero\", append: first}\n"
    <> call
  let outcome =
    elaborate_published(
      source,
      [monoid_class()],
      dict.insert(dict.new(), an_id(), published_monoid()),
      [e.External("monoid_int", ir.Content(an_id()))],
    )
  let assert [only] = failures(outcome)
  should.equal(
    only,
    "NotAMember monoid monoid_int type mismatch: Integer required, String supplied",
  )
}

/// A blanket entry can be published too: it is chosen when no exact entry is visible,
/// and is checked against the class row like any other candidate.
pub fn a_published_blanket_entry_fills_a_hole_test() {
  let source =
    "let use_it = (d, x, y) -> { d.append(x, y) }\nuse_it(appendable, 1, 2)"
  let outcome =
    elaborate_published(
      source,
      [appendable_class()],
      dict.insert(dict.new(), an_id(), published_any()),
      [e.External("appendable_any", ir.Content(an_id()))],
    )
  should.equal(selections(outcome), ["appendable appendable_any int"])
  should.equal(ir.list_references(assert_ok(outcome)), [ir.Content(an_id())])
}

/// Specificity holds inside a published table as well: an exact entry hides the
/// blanket entry of a module the program never mentions.
pub fn a_published_exact_entry_hides_a_published_blanket_test() {
  let source =
    "let use_it = (d, x, y) -> { d.append(x, y) }\nuse_it(appendable, 1, 2)"
  let references =
    dict.insert(
      dict.insert(dict.new(), an_id(), published_any()),
      another_id(),
      published_any(),
    )
  let outcome =
    elaborate_published(source, [appendable_class()], references, [
      e.External("appendable_any", ir.Content(another_id())),
      e.External("appendable_int", ir.Content(an_id())),
    ])
  should.equal(selections(outcome), ["appendable appendable_int int"])
  should.equal(ir.list_references(assert_ok(outcome)), [ir.Content(an_id())])
}

/// The one way two candidates for a hole can still be named: the caller's table has two
/// published entries under one name, and nothing here decides which module owns a
/// (class, head) pair. Both are named, with the reference each came from.
pub fn two_published_entries_under_one_name_are_ambiguous_test() {
  let source =
    "let use_it = (d, x, y) -> { d.append(x, y) }\nuse_it(appendable, 1, 2)"
  let references =
    dict.insert(
      dict.insert(dict.new(), an_id(), published_any()),
      another_id(),
      published_any(),
    )
  let outcome =
    elaborate_published(source, [appendable_class()], references, [
      e.External("appendable_int", ir.Content(an_id())),
      e.External("appendable_int", ir.Content(another_id())),
    ])
  let assert [only] = failures(outcome)
  should.equal(
    only,
    "Ambiguous appendable int ["
      <> "appendable_int@"
      <> v1.to_string(an_id())
      <> " appendable_int@"
      <> v1.to_string(another_id())
      <> "]",
  )
}

/// Which instance names a table may offer is the naming convention's business, not the
/// decoder's: `candidates` only ever asks for `class_head` and `class_any`, so an entry
/// under any other name is inert. Measured through `eyg elaborate` before this test
/// existed: a table offering only `appendable_extra`, resolvable in the reference table
/// handed to inference, still failed with `error: missing dictionary 'monoid_int'`
/// (that table's class used `int`) and exit 1, so the report names the dictionary the
/// convention asks for rather than the entry that was offered. Pinned here rather than
/// refused in the decoder, which stays independent of how a head is spelled.
pub fn an_instance_entry_no_head_can_reach_is_never_consulted_test() {
  let source =
    "let use_it = (d, x, y) -> { d.append(x, y) }\nuse_it(appendable, 1, 2)"
  let references = dict.insert(dict.new(), an_id(), published_any())
  let outcome =
    elaborate_published(source, [appendable_class()], references, [
      e.External("appendable_extra", ir.Content(an_id())),
    ])
  should.equal(rejected(outcome), ["Missing appendable int"])
}

/// The same inertness on the accepting side: an entry under a name the convention
/// cannot reach does not join the candidate list, so it cannot make a hole that one
/// good dictionary fills ambiguous.
pub fn an_unreachable_instance_name_does_not_make_a_hole_ambiguous_test() {
  let outcome =
    elaborate_published(
      int_dictionary <> call,
      [monoid_class()],
      dict.insert(dict.new(), an_id(), published_monoid()),
      [e.External("monoid_extra", ir.Content(an_id()))],
    )
  should.equal(selections(outcome), ["monoid monoid_int int"])
}

/// A published entry whose reference the caller resolved for neither the pass nor
/// inference is a report about that entry, not a silent fallback to another candidate
/// and not a rewrite inference cannot type.
pub fn an_unresolved_published_entry_is_reported_test() {
  let source =
    "let use_it = (d, x, y) -> { d.append(x, y) }\nuse_it(appendable, 1, 2)"
  let outcome =
    elaborate_published(source, [appendable_class()], dict.new(), [
      e.External("appendable_int", ir.Relative("./appendable.eyg")),
    ])
  let assert [only] = failures(outcome)
  should.equal(
    only,
    "NotAMember appendable appendable_int missing reference ./appendable.eyg",
  )
}
