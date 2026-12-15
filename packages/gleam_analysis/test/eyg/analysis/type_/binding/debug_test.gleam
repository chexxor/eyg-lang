import birdie
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/isomorphic as t
import gleeunit/should

fn snapshot(type_, width: Int, title: String) -> Nil {
  debug.render(type_, width)
  |> birdie.snap(title: title)
}

pub fn primitive_types_match_legacy_rendering_test() {
  t.Integer
  |> debug.render(80)
  |> should.equal("Integer")

  t.Binary
  |> debug.render(80)
  |> should.equal("Binary")

  t.String
  |> debug.render(80)
  |> should.equal("String")

  t.Never
  |> debug.render(80)
  |> should.equal("Never")
}

pub fn small_list_test() {
  t.List(t.String)
  |> debug.render(80)
  |> should.equal("List(String)")
}

pub fn small_record_test() {
  t.record([#("name", t.String), #("age", t.Integer)])
  |> debug.render(80)
  |> should.equal("{name: String, age: Integer}")
}

pub fn small_union_test() {
  t.option(t.Integer)
  |> debug.render(80)
  |> should.equal("[Some: Integer | None: {}]")
}

pub fn small_promise_test() {
  t.Promise(t.String)
  |> debug.render(80)
  |> should.equal("Promise(String)")
}

pub fn pure_function_test() {
  t.Fun(t.Integer, t.Empty, t.String)
  |> debug.mono()
  |> should.equal("(Integer) -> String")
}

pub fn multiple_argument_function_test() {
  t.Fun(t.Integer, t.Empty, t.Fun(t.Integer, t.Empty, t.String))
  |> debug.mono()
  |> should.equal("(Integer, Integer) -> String")
}

pub fn open_function_test() {
  t.Fun(t.Integer, t.Var(1), t.String)
  |> debug.mono()
  |> should.equal("(Integer <?>) -> String")
}

// The inference's own view keeps the numbers, which is what a test comparing
// two types by their variables needs. A report never shows them.
pub fn open_function_inference_view_test() {
  t.Fun(t.Integer, t.Var(1), t.String)
  |> debug.inspect(80)
  |> should.equal("(Integer <..1>) -> String")
}

pub fn closed_effectful_function_test() {
  t.Fun(
    t.Integer,
    t.EffectExtend(
      "Abort",
      #(t.String, t.unit),
      t.EffectExtend("Count", #(t.unit, t.Integer), t.Empty),
    ),
    t.String,
  )
  |> debug.mono()
  |> should.equal(
    "(Integer <Abort(↑String ↓{}), Count(↑{} ↓Integer)>) -> String",
  )
}

pub fn open_effectful_function_test() {
  t.Fun(
    t.Integer,
    t.EffectExtend("Abort", #(t.String, t.unit), t.Var(2)),
    t.String,
  )
  |> debug.mono()
  |> should.equal("(Integer <Abort(↑String ↓{}), ?>) -> String")
}

pub fn polymorphic_effect_test() {
  let f = t.Fun(t.String, t.Var(0), t.String)
  t.Fun(f, t.Empty, t.Fun(t.Integer, t.Var(0), t.String))
  |> debug.inspect(80)
  |> should.equal("((String <..0>) -> String, Integer <..0>) -> String")
}

pub fn long_record_breaks_test() {
  t.record([
    #("name", t.String),
    #("content", t.Binary),
    #("attempts", t.Integer),
    #("result", t.result(t.String, t.record([#("message", t.String)]))),
  ])
  |> snapshot(28, "large type record breaks across lines")
}

pub fn long_effectful_function_breaks_test() {
  t.Fun(
    t.record([#("path", t.String), #("bytes", t.Binary)]),
    t.EffectExtend(
      "ReadFile",
      #(t.String, t.result(t.Binary, t.String)),
      t.EffectExtend(
        "DecodeJSON",
        // this is a confusing example because the DecodeJSON effect doesn't return an AST.
        // But it does make a long example
        #(t.Binary, t.result(t.ast(), t.String)),
        t.Var(7),
      ),
    ),
    t.Promise(t.List(t.record([#("key", t.String), #("value", t.ast())]))),
  )
  |> snapshot(40, "large effectful function breaks across lines")
}

/// The class dictionary selection pass reports its failures as these reasons, so
/// they render and hint like every other diagnostic does.
pub fn class_dictionary_reasons_test() {
  error.MissingDictionary(class: "monoid", head: "int")
  |> debug.reason
  |> should.equal("missing dictionary 'monoid_int'")

  error.MissingDictionary(class: "monoid", head: "int")
  |> debug.hint
  |> should.equal(
    "define 'monoid_int' in scope, or 'monoid_any' for one that fits every type",
  )

  error.AmbiguousDictionary(class: "monoid", head: "int", ids: [
    "monoid_any",
    "monoid_int",
  ])
  |> debug.reason
  |> should.equal(
    "more than one dictionary for class 'monoid' at 'int': monoid_any, monoid_int",
  )

  error.AmbiguousDictionary(class: "monoid", head: "int", ids: [
    "monoid_any",
    "monoid_int",
  ])
  |> debug.hint
  |> should.equal(
    "only one of monoid_any, monoid_int can be in scope at this use site: keep one and rename or delete the others, noting that a nearer binding only stands aside a farther one of the same name",
  )

  error.UndeterminedDictionary(class: "monoid")
  |> debug.reason
  |> should.equal("the dictionary for class 'monoid' cannot be chosen yet")

  error.UndeterminedDictionary(class: "monoid")
  |> debug.hint
  |> should.equal(
    "the value type the class is used at is not known at this use site, so no dictionary can be picked here",
  )

  error.DictionaryMismatch(class: "monoid", reason: error.MissingRow("empty"))
  |> debug.reason
  |> should.equal(
    "class 'monoid' is used at a type that is not of the class' shape: missing row 'empty'",
  )

  error.DictionaryMismatch(class: "monoid", reason: error.MissingRow("empty"))
  |> debug.hint
  |> should.equal(
    "the value a class names must be used as a record with the class' fields",
  )

  error.DictionaryNotAMember(
    class: "monoid",
    instance: "monoid_int",
    reason: error.MissingRow("empty"),
  )
  |> debug.reason
  |> should.equal(
    "'monoid_int' is not a value of class 'monoid': missing row 'empty'",
  )

  error.DictionaryNotAMember(
    class: "monoid",
    instance: "monoid_int",
    reason: error.MissingRow("empty"),
  )
  |> debug.hint
  |> should.equal(
    "an instance must be a record with the class' fields, all at one value type",
  )

  error.IllFormedClass(
    class: "monoid",
    problem: "its parameter index is also used as a row tail",
  )
  |> debug.reason
  |> should.equal(
    "class 'monoid' is not usable as declared: its parameter index is also used as a row tail",
  )

  error.IllFormedClass(class: "", problem: "")
  |> debug.hint
  |> should.equal(
    "a class row must be a record row that mentions its parameter, and that parameter index must not be used as a row tail",
  )

  error.AnnotatedTreeMismatch
  |> debug.reason
  |> should.equal(
    "a node of the program has no inference annotation to go with it",
  )

  error.AnnotatedTreeMismatch
  |> debug.hint
  |> should.equal(
    "inference annotates every node of the program it returns; report this to the tool's maintainers",
  )
}
