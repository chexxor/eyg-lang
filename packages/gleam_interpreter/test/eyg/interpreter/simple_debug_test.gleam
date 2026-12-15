import birdie
import eyg/interpreter/break
import eyg/interpreter/simple_debug
import eyg/interpreter/state
import eyg/interpreter/value as v
import eyg/ir/tree as ir
import gleam/dict
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string

fn record(fields: List(#(String, v.Value(m, ctx)))) -> v.Value(m, ctx) {
  v.Record(dict.from_list(fields))
}

fn snapshot(value: v.Value(m, ctx), width: Int, title: String) -> Nil {
  simple_debug.render(value, width)
  |> birdie.snap(title: title)
}

pub fn integer_test() {
  snapshot(v.Integer(42), 80, "integer")
}

pub fn string_test() {
  snapshot(v.String("hello"), 80, "string")
}

pub fn string_with_escapes_test() {
  snapshot(v.String("line one\nline two\twith\ttab"), 80, "string with escapes")
}

pub fn empty_list_test() {
  snapshot(v.LinkedList([]), 80, "empty list")
}

pub fn empty_record_test() {
  snapshot(record([]), 80, "empty record")
}

pub fn small_list_fits_one_line_test() {
  snapshot(
    v.LinkedList([v.Integer(1), v.Integer(2), v.Integer(3)]),
    80,
    "small list fits on one line",
  )
}

pub fn small_record_fits_one_line_test() {
  snapshot(
    record([#("a", v.Integer(1)), #("b", v.Integer(2))]),
    80,
    "small record fits on one line",
  )
}

pub fn long_list_breaks_test() {
  let items =
    [1, 2, 3, 4, 5, 6, 7, 8]
    |> list.map(v.Integer)
  snapshot(v.LinkedList(items), 20, "long list breaks across lines")
}

pub fn long_record_breaks_test() {
  let fields =
    [1, 2, 3, 4, 5]
    |> list.map(fn(i) {
      #("field_" <> int.to_string(i), v.String("value " <> int.to_string(i)))
    })
  snapshot(record(fields), 20, "long record breaks across lines")
}

pub fn nested_record_in_list_test() {
  let items = [
    record([#("name", v.String("alice")), #("age", v.Integer(30))]),
    record([#("name", v.String("bob")), #("age", v.Integer(25))]),
  ]
  snapshot(
    v.LinkedList(items),
    40,
    "list of records breaks while inner records may fit",
  )
}

pub fn deeply_nested_test() {
  let inner = record([#("x", v.Integer(1)), #("y", v.Integer(2))])
  let middle = record([#("point", inner), #("label", v.String("origin"))])
  let outer = v.LinkedList([middle, middle])
  snapshot(outer, 30, "deeply nested structures break and indent")
}

pub fn tagged_value_test() {
  snapshot(v.Tagged("Ok", v.Integer(7)), 80, "tagged value with simple payload")
}

pub fn tagged_record_test() {
  snapshot(
    v.Tagged(
      "Person",
      record([#("name", v.String("alice")), #("age", v.Integer(30))]),
    ),
    80,
    "tagged value wrapping a record",
  )
}

pub fn tagged_partial_test() {
  snapshot(v.tag("Ok"), 80, "tag function with no value")
}

pub fn closure_test() {
  let body = ir.variable("x")
  snapshot(
    v.Closure("x", body, []),
    80,
    "closure shows parameter and ellipsis body",
  )
}

pub fn narrow_width_forces_breaks_test() {
  snapshot(
    v.LinkedList([v.Integer(1), v.Integer(2)]),
    4,
    "very narrow width forces a list to break",
  )
}

// A partial application reads as the operation the author would write, never
// as the value that carries it: these are the renderings inside messages.

pub fn builtin_partial_without_arguments_test() {
  snapshot(
    v.Partial(v.Builtin("int_add"), []),
    80,
    "builtin partial without arguments",
  )
}

pub fn builtin_partial_with_arguments_test() {
  snapshot(
    v.Partial(v.Builtin("int_add"), [v.Integer(1)]),
    80,
    "builtin partial with arguments",
  )
}

pub fn tag_partial_with_arguments_test() {
  snapshot(
    v.Partial(v.Tag("Some"), [v.Integer(1)]),
    80,
    "tag partial with arguments",
  )
}

pub fn field_selection_partial_test() {
  snapshot(v.Partial(v.Select("name"), []), 80, "field selection partial")
}

pub fn record_extension_partial_test() {
  snapshot(v.Partial(v.Extend("name"), []), 80, "record extension partial")
}

pub fn record_update_partial_test() {
  snapshot(v.Partial(v.Overwrite("name"), []), 80, "record update partial")
}

pub fn match_case_partial_test() {
  snapshot(v.Partial(v.Match("Ok"), []), 80, "match case partial")
}

pub fn list_cons_partial_test() {
  snapshot(v.Partial(v.Cons, []), 80, "list cons partial")
}

pub fn empty_match_partial_test() {
  snapshot(v.Partial(v.NoCases, []), 80, "empty match partial")
}

pub fn empty_match_applied_to_its_subject_test() {
  snapshot(
    v.Partial(v.NoCases, [v.Integer(5)]),
    80,
    "empty match applied to its subject",
  )
}

pub fn perform_partial_test() {
  snapshot(v.Partial(v.Perform("Log"), []), 80, "perform partial")
}

pub fn handle_partial_test() {
  snapshot(v.Partial(v.Handle("Log"), []), 80, "handle partial")
}

pub fn resume_partial_test() {
  // Resume carries the runtime context; the rendering names the operation,
  // never the context it would resume with.
  let env = state.Env(scope: [], builtins: dict.new())
  let context = #([#(state.Arg(ir.variable("x"), env), Nil)], env)
  snapshot(v.Partial(v.Resume(context), []), 80, "resume partial")
}

pub fn deep_values_elide_at_the_cap_test() {
  // Nested past the depth cap the renderer elides with an ellipsis instead
  // of dumping the structure.
  let deep =
    list.fold(
      [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
      v.Integer(0),
      fn(acc, _item) { v.LinkedList([v.Integer(1), acc]) },
    )
  snapshot(deep, 80, "deep values elide at the cap")
}

// The abort channel's cause layer: a loader failure is translated into the
// author's vocabulary, with a `caused by` cause and a hint matched to it. An
// abort the author performed is quoted as written, with no cause - unless its
// text starts with a loader prefix, which the tool cannot tell apart from a
// genuine loader failure (the channel is overloaded; the guide says so).

fn abort(text: String) -> break.Reason(Nil, Nil) {
  break.UnhandledEffect("Abort", v.String(text))
}

pub fn loader_read_abort_is_translated_test() {
  let reason = abort(simple_debug.abort_read_prefix <> "./missing.eyg")
  assert simple_debug.describe(reason)
    == "the program could not load a module it depends on"
  assert simple_debug.cause(reason) == Some("./missing.eyg could not be read")
  assert simple_debug.hint(reason)
    == "check that the module exists and the import path is correct"
}

pub fn loader_parse_abort_is_translated_test() {
  let reason =
    abort(
      simple_debug.abort_parse_prefix
      <> "./bad.eyg"
      <> " "
      <> "unexpected `)` at position 9",
    )
  assert simple_debug.describe(reason)
    == "the program could not load a module it depends on"
  assert simple_debug.cause(reason) == Some("./bad.eyg could not be parsed")
  assert simple_debug.hint(reason)
    == "check the syntax of the module the program imports"
}

pub fn loader_package_abort_is_translated_test() {
  let reason = abort(simple_debug.abort_package_prefix <> "some_package")
  assert simple_debug.describe(reason)
    == "the program could not load a package module it depends on"
  assert simple_debug.cause(reason)
    == Some("no module is published for @some_package")
  assert simple_debug.hint(reason)
    == "check the package name and that it publishes a module"
}

pub fn loader_fetch_abort_is_translated_test() {
  let reason =
    abort(
      simple_debug.abort_fetch_prefix
      <> "bafyabc"
      <> " (the module itself or one of its dependencies could not be fetched from $EYG_ORIGIN)",
    )
  assert simple_debug.describe(reason)
    == "the program could not load a module it depends on"
  assert simple_debug.cause(reason)
    == Some(
      "the module #bafyabc or one of its dependencies could not be fetched",
    )
  assert simple_debug.hint(reason)
    == "check that the module is published and can be reached"
}

pub fn author_abort_is_quoted_without_a_cause_test() {
  let reason = abort("boom")
  assert simple_debug.describe(reason) == "Aborted with reason: \"boom\""
  assert simple_debug.cause(reason) == None
  assert simple_debug.hint(reason)
    == "handle the abort effect or avoid performing it in this runtime"
}

/// The overload, pinned: an author-written reason that starts with a loader
/// prefix is indistinguishable from a genuine loader failure, so it is
/// translated too. The guide says so; a future fix that separates the two
/// channels must change this test with it.
pub fn author_abort_with_a_loader_prefix_is_translated_test() {
  let reason = abort(simple_debug.abort_fetch_prefix <> "bafyabc")
  assert simple_debug.describe(reason)
    == "the program could not load a module it depends on"
  assert simple_debug.cause(reason)
    == Some(
      "the module #bafyabc or one of its dependencies could not be fetched",
    )
  assert simple_debug.hint(reason)
    == "check that the module is published and can be reached"
}

// Causal focus: the report names the record that broke, not only the field
// that is missing, so the reader can see what the record holds.

pub fn missing_field_names_the_record_it_came_from_test() {
  let reason = break.MissingField("age", record([#("name", v.String("x"))]))
  assert simple_debug.describe(reason)
    == "record {name: \"x\"} has no field: age"
}

pub fn missing_field_names_an_empty_record_test() {
  let reason = break.MissingField("nope", record([]))
  assert simple_debug.describe(reason) == "record {} has no field: nope"
}

pub fn incorrect_term_names_the_value_that_broke_test() {
  let reason = break.IncorrectTerm("Integer", v.String("x"))
  assert simple_debug.describe(reason)
    == "unexpected term, expected: Integer got: \"x\""
}

// A `resume` holds the machine's continuation frames, not a value the program
// can see. Rendering it with Gleam's `string.inspect` prints every frame and
// every source location in them, which is what made a runtime break print
// gigabytes. It must render as a name.
pub fn resume_head_is_named_not_dumped_test() {
  let frames =
    list.repeat(v.Record(dict.from_list([#("frame", v.Integer(1))])), 5000)
  let resumed = v.Partial(v.Resume(frames), [])
  let rendered = simple_debug.inspect(resumed)
  assert rendered == "resume"
  snapshot(resumed, 80, "resume head is named, not dumped")
}

// The head of any partial is closed-form: none of the switch branches may
// print their captured state.
pub fn every_partial_head_is_closed_form_test() {
  let heads = [
    v.Cons,
    v.Extend("a"),
    v.Overwrite("a"),
    v.Select("a"),
    v.Tag("a"),
    v.Match("a"),
    v.NoCases,
    v.Perform("a"),
    v.Handle("a"),
    v.Builtin("string_length"),
  ]
  let widest =
    heads
    |> list.map(fn(head) {
      simple_debug.inspect(v.Partial(head, [v.Integer(1), v.Integer(2)]))
      |> string.length
    })
    |> list.fold(0, int.max)
  assert widest < 60
}
