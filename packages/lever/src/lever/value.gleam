import eyg/interpreter/value as v
import gleam/bit_array
import gleam/dict
import gleam/int
import gleam/list
import gleam/string

/// A pure description of how one interpreter value renders. Nothing here
/// touches I/O or Lustre: the app shell turns a `Widget` into elements, and
/// `to_text` renders it as plain text for headless evidence and tests
/// (milestone plan lever.md, L0.2).
///
/// M0 renders every value; it does not edit. Which widgets become editable
/// handles is M1's question (constants, record fields, list elements).
pub type Widget {
  /// An integer: a numeric field once M1 makes it a handle.
  Number(value: Int)
  /// A string: a text field once M1 makes it a handle.
  Text(value: String)
  /// A bit array, shown as its byte length and hex.
  Bytes(value: BitArray)
  /// A linked list: a stack of rows.
  Rows(items: List(Widget))
  /// A record: a form, fields sorted by name for stable rendering.
  Form(fields: List(#(String, Widget)))
  /// A tagged value: a tabbed switcher showing the label and the payload.
  Tagged(label: String, value: Widget)
  /// A value with no useful direct manipulation yet - closures, partial
  /// applications. Rendered, never editable in M0.
  Inert(note: String)
}

/// Render any interpreter value as a widget. Total over the eight
/// `eyg/interpreter/value` constructors - the M0 learn-or-kill signal is
/// whether this coverage is generic enough (lever.md, M0).
pub fn from_value(value: v.Value(m, context)) -> Widget {
  case value {
    v.Integer(value:) -> Number(value:)
    v.String(value:) -> Text(value:)
    v.Binary(value:) -> Bytes(value:)
    v.LinkedList(elements:) -> Rows(items: list.map(elements, from_value))
    v.Record(fields:) ->
      Form(
        fields: fields
        |> dict_to_list_sorted
        |> list.map(fn(field) { #(field.0, from_value(field.1)) }),
      )
    v.Tagged(label:, value:) -> Tagged(label:, value: from_value(value))
    v.Closure(param:, ..) -> Inert(note: "lambda(" <> param <> ")")
    v.Partial(switch:, ..) -> Inert(note: describe_switch(switch))
  }
}

fn dict_to_list_sorted(fields: dict.Dict(String, a)) {
  fields
  |> dict.to_list
  |> list.sort(fn(a, b) { string.compare(a.0, b.0) })
}

/// A short, stable description of a partially applied value's switch.
fn describe_switch(switch: v.Switch(context)) -> String {
  case switch {
    v.Cons -> "cons"
    v.Extend(label:) -> "extend " <> label
    v.Overwrite(label:) -> "overwrite " <> label
    v.Select(label:) -> "select ." <> label
    v.Tag(label:) -> "tag " <> label
    v.Match(label:) -> "match " <> label
    v.NoCases -> "no cases"
    v.Perform(label:) -> "perform " <> label
    v.Handle(label:) -> "handle " <> label
    v.Resume(_) -> "resume"
    v.Builtin(identifier:) -> "builtin " <> identifier
  }
}

/// Render a widget as plain text. Used by tests and by the headless corpus
/// evidence (L0.5); the browser renders the same model as HTML.
pub fn to_text(widget: Widget) -> String {
  case widget {
    Number(value:) -> int.to_string(value)
    Text(value:) -> string.inspect(value)
    Bytes(value:) ->
      "bytes("
      <> int.to_string(bit_array.byte_size(value))
      <> ": "
      <> bit_array.inspect(value)
      <> ")"
    Rows(items:) -> "[" <> string.join(list.map(items, to_text), ", ") <> "]"
    Form(fields:) ->
      "{"
      <> string.join(
        list.map(fields, fn(field) { field.0 <> ": " <> to_text(field.1) }),
        ", ",
      )
      <> "}"
    Tagged(label:, value:) -> label <> "(" <> to_text(value) <> ")"
    Inert(note:) -> note
  }
}
