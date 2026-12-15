import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import glam/doc.{type Document}
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import multiformats/cid/v1

const default_width: Int = 80

/// Which side of an application the node a report points at.
///
/// A failed unification is symmetric, so the reason alone cannot say whether
/// the reader's value was handed to a function or applied as one. `contextual`
/// knows, because it watched the application being built, and says so here.
pub type Role {
  /// The node's value was given to a function: its parameter demands the type.
  Argument
  /// The node was applied to arguments, and it is not a function.
  Callee
  /// Neither child can carry the failure, so the application itself does.
  Application
}

/// An unresolved type variable named by what owns it.
///
/// `owner` is the binding whose type the variable sits in (`h`, `a`, `!int_add`)
/// or the construct the checker was inferring when it allocated it. `via` is how
/// the walk reached it from that owner: `element`, `argument`, `return`,
/// `effect`, or a row label.
pub type Name {
  Name(owner: String, via: List(String))
}

/// What the report knows about the node it points at: which side of an
/// application it is, and what to call each unresolved variable of the types in
/// the reason. A variable with no name is `?`, never an inference index.
pub type Context {
  Context(role: Role, names: dict.Dict(Int, Name))
}

/// How a renderer prints an unresolved variable.
///
/// One renderer serves both audiences: a report names what owns the variable,
/// while the inference's own view labels each variable by the number it was
/// given. Nothing else differs between the two.
pub type Label {
  Label(var: fn(Int) -> String, row_var: fn(Int) -> String)
}

/// The reader's labels: a variable is named by its owner, or `?` when the
/// report has no name for it.
fn labels(context: Context) -> Label {
  Label(var: fn(i) { var_name(i, context.names) }, row_var: fn(i) {
    var_name(i, context.names)
  })
}

/// The inference's own labels, for tests and tooling that have to tell one
/// variable from another. A reader never sees these.
pub fn inference_labels() -> Label {
  Label(var: int.to_string, row_var: row_var_string)
}

fn row_var_string(i) {
  ".." <> int.to_string(i)
}

fn var_name(i: Int, names: dict.Dict(Int, Name)) -> String {
  case dict.get(names, i) {
    Ok(name) -> short_name(name)
    Error(Nil) -> "?"
  }
}

/// A reason seen with nothing known about its node. Renders every unresolved
/// variable as `?`.
pub fn no_context() -> Context {
  Context(role: Application, names: dict.new())
}

/// Name every unresolved variable of a type by where it sits in it.
///
/// Used on the type the blamed node itself has: the element type of `a`, the
/// return type of `f`. A variable already named keeps its first name, so one
/// variable never gets two names in one report.
pub fn name_vars(type_: binding.Mono, owner: String) -> dict.Dict(Int, Name) {
  walk_type(type_, owner, [], dict.new())
}

/// Names for the variables of a node's type and effect together.
pub fn name_vars_of(
  type_: binding.Mono,
  effect: binding.Mono,
  owner: String,
) -> dict.Dict(Int, Name) {
  name_vars(type_, owner)
  |> walk_rows(effect, owner, ["effect"], _)
}

fn walk_type(
  type_: binding.Mono,
  owner: String,
  via: List(String),
  acc: dict.Dict(Int, Name),
) -> dict.Dict(Int, Name) {
  case type_ {
    t.Var(i) ->
      case dict.has_key(acc, i) {
        True -> acc
        False -> dict.insert(acc, i, Name(owner: owner, via: via))
      }
    t.Fun(arg, eff, ret) ->
      acc
      |> walk_type(arg, owner, list.append(via, ["argument"]), _)
      |> walk_rows(eff, owner, list.append(via, ["effect"]), _)
      |> walk_type(ret, owner, list.append(via, ["return"]), _)
    t.List(el) -> walk_type(el, owner, list.append(via, ["element"]), acc)
    t.Promise(inner) ->
      walk_type(inner, owner, list.append(via, ["element"]), acc)
    t.Record(rows) -> walk_rows(rows, owner, via, acc)
    t.Union(rows) -> walk_rows(rows, owner, via, acc)
    t.RowExtend(label, field, rest) ->
      acc
      |> walk_type(field, owner, list.append(via, [label]), _)
      |> walk_rows(rest, owner, via, _)
    _ -> acc
  }
}

fn walk_rows(
  rows,
  owner: String,
  via: List(String),
  acc: dict.Dict(Int, Name),
) -> dict.Dict(Int, Name) {
  case rows {
    t.Var(i) ->
      case dict.has_key(acc, i) {
        True -> acc
        False -> dict.insert(acc, i, Name(owner: owner, via: via))
      }
    t.Empty -> acc
    t.RowExtend(label, field, rest) ->
      acc
      |> walk_type(field, owner, list.append(via, [label]), _)
      |> walk_rows(rest, owner, via, _)
    t.EffectExtend(_, #(lift, reply), rest) ->
      acc
      |> walk_type(lift, owner, list.append(via, ["argument"]), _)
      |> walk_type(reply, owner, list.append(via, ["return"]), _)
      |> walk_rows(rest, owner, via, _)
    _ -> acc
  }
}

/// How a named variable reads inside a type: `?a`, `?a.element`, `?f.return`.
fn short_name(name: Name) -> String {
  "?"
  <> name.owner
  <> case name.via {
    [] -> ""
    via -> "." <> string.join(via, ".")
  }
}

/// How a named variable reads on its own, in the words of a sentence.
fn long_name(name: Name) -> String {
  case name.via {
    [] -> "the type of `" <> name.owner <> "`"
    [step] -> "the " <> describe_step(step) <> " of `" <> name.owner <> "`"
    via ->
      "the "
      <> string.join(list.map(via, describe_step), " of ")
      <> " of `"
      <> name.owner
      <> "`"
  }
}

fn describe_step(step: String) -> String {
  case step {
    "element" -> "element type"
    "argument" -> "argument type"
    "return" -> "return type"
    "effect" -> "effect type"
    other -> other <> " field"
  }
}

pub fn mono(type_) {
  render_type(type_)
}

pub fn reason(r) {
  render_reason(r)
}

pub fn effect(e) {
  render_effects(e)
}

pub fn render(typ, width: Int) -> String {
  render_with(typ, labels(no_context()), width)
}

pub fn render_type(typ) {
  render(typ, default_width)
}

/// The inference's own view of a type, variables included. This is what a test
/// or a tool that has to tell one variable from another asks for; it is never
/// what a reader is shown.
pub fn inspect(typ, width: Int) -> String {
  render_with(typ, inference_labels(), width)
}

fn render_with(typ, label: Label, width: Int) -> String {
  to_doc(typ, label)
  |> doc.to_string(width)
}

fn to_doc(typ, label: Label) -> Document {
  case typ {
    t.Var(i) -> doc.from_string(label.var(i))
    t.Integer -> doc.from_string("Integer")
    t.Binary -> doc.from_string("Binary")
    t.String -> doc.from_string("String")
    t.Never -> doc.from_string("Never")
    t.List(el) -> wrap("List(", to_doc(el, label), ")")
    t.Fun(from, eff, to) -> function_doc(to, [#(from, eff)], label)
    t.Union(row) ->
      wrap(
        "[",
        row_docs(row, label) |> doc.join(with: doc.break(" | ", " |")),
        "]",
      )
    t.Record(row) -> separated(row_docs(row, label), "{", "}")
    // Rows can be rendered as any mismatch in errors
    t.EffectExtend(_, _, _) -> wrap("<", effects_doc(typ, label), ">")
    t.Promise(inner) -> wrap("Promise(", to_doc(inner, label), ")")
    row -> {
      wrap(
        "{",
        row_docs(row, label) |> doc.join(with: doc.from_string("")),
        "}",
      )
    }
  }
}

fn function_doc(to, acc, label: Label) -> Document {
  case to {
    t.Fun(from, eff, to) -> function_doc(to, [#(from, eff), ..acc], label)
    _ -> {
      let args = list.reverse(acc)
      let rendered = list.map(args, fn(arg) { argument_doc(arg, label) })
      separated(rendered, "(", ")")
      |> doc.append(doc.from_string(" -> "))
      |> doc.append(to_doc(to, label))
    }
  }
}

fn argument_doc(arg, label: Label) -> Document {
  let #(arg, eff) = arg
  case eff {
    // assumes resolved TODO remove and use the open close code
    // t.Var(_) -> arg
    t.Empty -> to_doc(arg, label)
    _ ->
      to_doc(arg, label)
      |> doc.append(doc.space)
      |> doc.append(wrap("<", effects_doc(eff, label), ">"))
  }
}

pub fn render_reason(reason) {
  render_reason_at(reason, no_context())
}

/// The words of a reason, with what the report knows about its node.
pub fn render_reason_at(reason, context: Context) -> String {
  case reason {
    error.Todo -> "code incomplete"
    error.MissingVariable(label:, candidates: _) ->
      "missing variable '" <> label <> "'"
    error.MissingBuiltin(label:, candidates: _) ->
      "missing variable '!" <> label <> "'"
    error.MissingReference(reference) ->
      "missing reference " <> render_reference(reference)
    error.MissingRow(label) -> "missing row '" <> label <> "'"
    error.MissingEffect(label:, candidates: _) ->
      "unhandled effect '" <> label <> "'"
    error.UnallowedCallback(builtin, label) ->
      "'!"
      <> builtin
      <> "' resumes with row '"
      <> label
      <> "', which its declaration does not allow"
    error.TypeMismatch(supplied: supplied, required: required) ->
      mismatch_words(supplied, required, context)
    error.Recursive -> "Recursive"
    error.SameTail(first: first, second: second) ->
      "the same row tail on both sides: "
      <> render_at(first, context)
      <> " and "
      <> render_at(second, context)
    error.MissingDictionary(class: class, head: head) ->
      "missing dictionary '" <> dictionary_name(class, head) <> "'"
    error.AmbiguousDictionary(class: class, head: head, ids: ids) ->
      "more than one dictionary for class '"
      <> class
      <> "' at '"
      <> head
      <> "': "
      <> string.join(ids, ", ")
    error.UndeterminedDictionary(class: class) ->
      "the dictionary for class '" <> class <> "' cannot be chosen yet"
    error.DictionaryMismatch(class: class, reason: inner) ->
      "class '"
      <> class
      <> "' is used at a type that is not of the class' shape: "
      <> render_reason(inner)
    error.DictionaryNotAMember(class: class, instance: instance, reason: inner) ->
      "'"
      <> instance
      <> "' is not a value of class '"
      <> class
      <> "': "
      <> render_reason(inner)
    error.IllFormedClass(class: class, problem: problem) ->
      "class '" <> class <> "' is not usable as declared: " <> problem
    error.AnnotatedTreeMismatch ->
      "a node of the program has no inference annotation to go with it"
  }
}

fn mismatch_words(supplied, required, context: Context) -> String {
  // Applying something that is not a function is not a disagreement between two
  // types: the required side is a function the checker built to ask the
  // question, so naming it would be a dump of a shape nobody wrote.
  case context.role, required {
    Callee, t.Fun(..) ->
      render_at(supplied, context)
      <> " is not a function, so it cannot be applied"
    _, _ ->
      "type mismatch: "
      <> render_at(required, context)
      <> " required, "
      <> render_at(supplied, context)
      <> " supplied"
  }
}

/// One side of a disagreement, in words. A side that is a single unresolved
/// variable is said in the words of a sentence rather than as a `?`.
pub fn side(type_, context: Context) -> String {
  render_at(type_, context)
}

/// What a frame for this reason says at the origin site. A mismatch names the
/// type the position needs; when the message was about a callee that is not a
/// function, the required side is a shape the checker built to ask the
/// question, so the frame names what the callee turned out to be instead.
pub fn frame_detail(supplied, required, context: Context) -> String {
  case context.role, required {
    Callee, t.Fun(..) -> side(supplied, context)
    _, _ -> "needs " <> side(required, context)
  }
}

fn render_at(type_, context: Context) -> String {
  case type_ {
    t.Var(i) ->
      case dict.get(context.names, i) {
        Ok(name) -> long_name(name)
        Error(Nil) -> "an unknown type"
      }
    _ -> to_doc(type_, labels(context)) |> doc.to_string(default_width)
  }
}

fn render_reference(reference: ir.Reference) -> String {
  case reference {
    ir.Content(cid:) -> "#" <> v1.to_string(cid)
    ir.Package(package:) -> "@" <> package
    ir.Version(package:, version:) ->
      "@" <> package <> ":" <> int.to_string(version)
    ir.Pinned(ir.Release(package:, version:, module:)) ->
      "@"
      <> package
      <> ":"
      <> int.to_string(version)
      <> ":"
      <> v1.to_string(module)
    ir.Relative(location:) -> location
  }
}

pub fn pretty_reason(reason) {
  render_reason(reason)
}

pub fn hint(reason) {
  hint_at(reason, no_context())
}

/// What to do about a reason, in the same words the message uses. Named
/// variables are glossed, because `?a.element` means nothing until the reader
/// knows it is the element type of `a`.
pub fn hint_at(reason, context: Context) -> String {
  case reason {
    error.Todo -> "this expression is not yet implemented"
    error.MissingVariable(label:, candidates:) ->
      case candidates {
        // Nothing in scope is close enough to be worth a guess: stay silent
        // about candidates rather than offer a wrong one.
        [] -> "check '" <> label <> "' is defined"
        [only] -> "did you mean '" <> only <> "'?"
        many -> did_you_mean(many)
      }
    error.MissingBuiltin(label:, candidates:) ->
      case candidates {
        [] -> "check the builtin '!" <> label <> "' exists"
        // The candidates are builtin names; the reader types them with the
        // `!` prefix, so that is the form the hint offers.
        [only] -> "did you mean '!" <> only <> "'?"
        many -> did_you_mean(list.map(many, fn(name) { "!" <> name }))
      }
    error.MissingReference(_) -> "the referenced module is not available"
    error.MissingRow(label) ->
      "the record or union is missing '" <> label <> "'"
    error.MissingEffect(label: _, candidates:) ->
      case candidates {
        // The same advice the runtime gives for the clash it hits at run
        // time, so the two stages agree on the vocabulary and on the fix.
        [] ->
          "handle this effect or run the program in a runtime that supports it"
        [only] -> "did you mean '" <> only <> "'?"
        many -> did_you_mean(many)
      }
    error.UnallowedCallback(builtin, _label) ->
      "a re-entrant builtin only resumes into the effect labels its declaration lists; check "
      <> "the callbacks field of '!"
      <> builtin
      <> "'"
    error.TypeMismatch(supplied: supplied, required: required) ->
      case context.role, required {
        Callee, t.Fun(..) ->
          "only a function can be applied to arguments; "
          <> render_at(supplied, context)
          <> " is not one"
        _, _ -> base_hint(supplied, required, context)
      }
    error.Recursive ->
      "this expression has a recursive type which is not supported"
    error.SameTail(first: _first, second: _second) ->
      "the row tails must be different"
    error.MissingDictionary(class: class, head: head) ->
      "define '"
      <> dictionary_name(class, head)
      <> "' in scope, or '"
      <> class
      <> "_any' for one that fits every type"
    error.AmbiguousDictionary(_, _, ids: ids) ->
      "only one of "
      <> string.join(ids, ", ")
      <> " can be in scope at this use site: keep one and rename or delete the others, noting that a nearer binding only stands aside a farther one of the same name"
    error.UndeterminedDictionary(_) ->
      "the value type the class is used at is not known at this use site, so no dictionary can be picked here"
    error.DictionaryMismatch(_, _) ->
      "the value a class names must be used as a record with the class' fields"
    error.DictionaryNotAMember(_, _, _) ->
      "an instance must be a record with the class' fields, all at one value type"
    error.IllFormedClass(_, _) ->
      "a class row must be a record row that mentions its parameter, and that parameter index must not be used as a row tail"
    error.AnnotatedTreeMismatch ->
      "inference annotates every node of the program it returns; report this to the tool's maintainers"
  }
}

fn base_hint(supplied, required, context: Context) -> String {
  "the value at the caret is not the type this position needs"
  <> gloss_names([supplied, required], context)
}

/// "did you mean 'a', 'b' or 'c'?" - candidates are already ranked nearest
/// first and capped, so the last one reads as the least likely.
fn did_you_mean(candidates: List(String)) -> String {
  case list.reverse(candidates) {
    [last, ..rest] ->
      case list.reverse(rest) {
        [] -> "did you mean '" <> last <> "'?"
        rest ->
          "did you mean "
          <> string.join(list.map(rest, fn(name) { "'" <> name <> "'" }), ", ")
          <> " or '"
          <> last
          <> "'?"
      }
    [] -> "did you mean?"
  }
}

/// Explain each named variable a message used, so `?a.element` is not left to
/// be guessed.
fn gloss_names(types, context: Context) -> String {
  let glosses =
    context.names
    |> dict.to_list()
    |> list.filter(fn(entry) { uses_var(types, entry.0) })
    |> list.map(fn(entry) {
      short_name(entry.1) <> " is " <> long_name(entry.1)
    })
  case glosses {
    [] -> ""
    glosses -> "; " <> string.join(glosses, ", ")
  }
}

fn uses_var(types, id: Int) -> Bool {
  list.any(types, fn(type_) { mentions_var(type_, id) })
}

fn mentions_var(type_, id: Int) -> Bool {
  case type_ {
    t.Var(i) -> i == id
    t.Fun(arg, eff, ret) ->
      mentions_var(arg, id) || mentions_var(ret, id) || mentions_in_row(eff, id)
    t.List(el) -> mentions_var(el, id)
    t.Promise(inner) -> mentions_var(inner, id)
    t.Record(rows) -> mentions_in_row(rows, id)
    t.Union(rows) -> mentions_in_row(rows, id)
    t.RowExtend(_, field, rest) ->
      mentions_var(field, id) || mentions_in_row(rest, id)
    t.EffectExtend(_, #(lift, reply), rest) ->
      mentions_var(lift, id)
      || mentions_var(reply, id)
      || mentions_in_row(rest, id)
    _ -> False
  }
}

fn mentions_in_row(rows, id: Int) -> Bool {
  case rows {
    t.Var(i) -> i == id
    t.Empty -> False
    t.RowExtend(_, field, rest) ->
      mentions_var(field, id) || mentions_in_row(rest, id)
    t.EffectExtend(_, #(lift, reply), rest) ->
      mentions_var(lift, id)
      || mentions_var(reply, id)
      || mentions_in_row(rest, id)
    _ -> False
  }
}

/// The name of the binding the selection convention looks for: `<class>_<head>`,
/// where `<head>` names the head constructor of the value type the class is used at.
fn dictionary_name(class: String, head: String) -> String {
  class <> "_" <> head
}

fn row_docs(r, label: Label) -> List(Document) {
  case r {
    t.Empty -> []
    t.Var(i) -> [doc.from_string(label.row_var(i))]
    t.RowExtend(label_, value, tail) -> {
      let field =
        doc.from_string(label_ <> ": ")
        |> doc.append(to_doc(value, label))
      [field, ..row_docs(tail, label)]
    }
    _ -> [
      doc.from_string("not a valid row"),
      doc.from_string(string.inspect(r)),
    ]
  }
}

pub fn render_effects(effects) {
  effects_doc(effects, labels(no_context()))
  |> doc.to_string(default_width)
}

/// The inference's own view of an effect row, tail variables included.
pub fn inspect_effects(effects, width: Int) -> String {
  effects_doc(effects, inference_labels())
  |> doc.to_string(width)
}

fn effects_doc(effects, label: Label) -> Document {
  case effects {
    t.Var(i) -> doc.from_string(label.row_var(i))
    t.Empty -> doc.from_string("")
    t.EffectExtend(label_, #(lift, resume), tail) ->
      collect_effect(tail, [effect_doc(label_, lift, resume, label)], label)
      |> list.reverse
      |> doc.join(with: doc.break(", ", ","))
    _ -> doc.from_string("not a valid effect")
  }
}

pub fn render_effect(label: String, lift: binding.Mono, resume: binding.Mono) {
  effect_doc(label, lift, resume, labels(no_context()))
  |> doc.to_string(default_width)
}

fn effect_doc(
  label: String,
  lift: binding.Mono,
  resume: binding.Mono,
  labels: Label,
) -> Document {
  doc.concat([
    doc.from_string(label <> "(↑"),
    to_doc(lift, labels),
    doc.from_string(" ↓"),
    to_doc(resume, labels),
    doc.from_string(")"),
  ])
}

fn collect_effect(eff, acc: List(Document), label: Label) {
  case eff {
    t.EffectExtend(label_, #(lift, resume), tail) ->
      collect_effect(
        tail,
        [effect_doc(label_, lift, resume, label), ..acc],
        label,
      )
    t.Var(i) -> [doc.from_string(label.row_var(i)), ..acc]
    t.Empty -> acc
    _ -> {
      io.println("unexpected effect")
      acc
    }
  }
}

fn wrap(open: String, inner: Document, close: String) -> Document {
  doc.concat([
    doc.from_string(open),
    doc.soft_break
      |> doc.append(inner)
      |> doc.nest(by: 2),
    doc.soft_break,
    doc.from_string(close),
  ])
  |> doc.group
}

fn separated(items: List(Document), open: String, close: String) -> Document {
  case items {
    [] -> doc.from_string(open <> close)
    _ -> {
      let separator = doc.break(", ", ",")
      let body = doc.join(items, with: separator)
      let inner =
        doc.soft_break
        |> doc.append(body)
        |> doc.nest(by: 2)

      doc.concat([
        doc.from_string(open),
        inner,
        doc.break("", ","),
        doc.from_string(close),
      ])
      |> doc.group
    }
  }
}
