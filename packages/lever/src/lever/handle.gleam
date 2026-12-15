//// The editable widget tree (lever.md L1.2/L1.3).
////
//// M0's `value.Widget` renders every value but carries no provenance, so it
//// cannot say which IR node an edit should patch. This module rebuilds the
//// widget tree from a `provenance.Traced` value, whose `Origin` mirrors the
//// value tree (a record's fields, a list's elements, a tag's payload). Every
//// traced literal leaf becomes a `Leaf` carrying the IR path to patch; every
//// computed region becomes `Frozen`, rendered read-only with the reason
//// editing is refused (L1.4 degrade). Pure: no Lustre, no I/O.
////
//// Lens kinds are capped at the M1 set (pitfall 4): a constant leaf, a
//// record field, a list element. There is no general lens library here.

import eyg/interpreter/value as v
import gleam/dict
import gleam/int
import gleam/list
import gleam/string
import lever/provenance
import lever/value.{type Widget}

/// The literal kind of an editable leaf, so the editor can parse a
/// replacement of the same shape. Binary is not an M1 edit target.
pub type Kind {
  IntKind
  StrKind
}

/// An editable widget: the M0 widget tree plus, for traced leaves, the IR path
/// and literal kind an edit patches.
pub type Editable {
  /// A traced literal: `display` is the M0 widget, `path` is the IR path to
  /// patch, `current` is the value as text for the editor to prefill.
  Leaf(display: Widget, path: provenance.IrPath, kind: Kind, current: String)
  /// A record: fields in display order, each an editable child.
  Record(fields: List(#(String, Editable)))
  /// A linked list: elements head first, each an editable child.
  Items(items: List(Editable))
  /// A tagged value: the label and the editable payload.
  Tagged(label: String, payload: Editable)
  /// Not editable at M1: rendered read-only with the reason (L1.4). `display`
  /// is the M0 widget for the value.
  Frozen(display: Widget, reason: String)
}

/// Build the editable tree from a traced value and its origin, walking the
/// two in lockstep. The origin mirrors the value: `At` for a literal leaf,
/// `RecordFields`/`Elements`/`TagPayload` for composites, `Computed` for
/// anything the tracer could not trace to a node.
pub fn from_traced(traced: provenance.Traced) -> Editable {
  build(traced.value, traced.origin)
}

fn build(
  value: v.Value(#(Int, Int), Nil),
  origin: provenance.Origin,
) -> Editable {
  case value, origin {
    v.Integer(value: n), provenance.At(path) ->
      Leaf(
        display: value.Number(n),
        path:,
        kind: IntKind,
        current: int.to_string(n),
      )
    v.String(value: s), provenance.At(path) ->
      Leaf(display: value.Text(s), path:, kind: StrKind, current: s)
    v.Record(fields: dict), provenance.RecordFields(field_origins) ->
      Record(fields: build_fields(dict, field_origins))
    v.LinkedList(elements: elems), provenance.Elements(origins) ->
      Items(items: zip_build(elems, origins))
    v.Tagged(label:, value: payload), provenance.TagPayload(payload_origin) ->
      Tagged(label:, payload: build(payload, payload_origin))
    v.Closure(param:, ..), _ ->
      Frozen(
        display: value.from_value(value),
        reason: "lambda(" <> param <> ") is not editable at M1",
      )
    v.Partial(..), _ ->
      Frozen(
        display: value.from_value(value),
        reason: "a partially applied value is not editable at M1",
      )
    // A value paired with a Computed origin (a builtin result, an inferred
    // intermediate): degrade to read-only with the reason (L1.4).
    _, provenance.Computed(reason) ->
      Frozen(display: value.from_value(value), reason:)
    // Any other pairing: the provenance and the value disagree, so editing is
    // refused rather than guessed (principle 5: say exactly why).
    _, _ ->
      Frozen(
        display: value.from_value(value),
        reason: "provenance was not traced to a single node",
      )
  }
}

/// Pair each record field (sorted by name, as M0 renders) with its origin.
fn build_fields(
  fields: dict.Dict(String, v.Value(#(Int, Int), Nil)),
  origins: List(#(String, provenance.Origin)),
) -> List(#(String, Editable)) {
  fields
  |> dict.to_list
  |> list.sort(fn(a, b) { string.compare(a.0, b.0) })
  |> list.map(fn(field) {
    let label = field.0
    let field_value = field.1
    let origin = case list.key_find(origins, label) {
      Ok(found) -> found
      Error(Nil) -> provenance.Computed("field " <> label <> " has no origin")
    }
    #(label, build(field_value, origin))
  })
}

/// Pair each list element with its origin, head first.
fn zip_build(
  elems: List(v.Value(#(Int, Int), Nil)),
  origins: List(provenance.Origin),
) -> List(Editable) {
  case elems, origins {
    [elem, ..rest_elems], [origin, ..rest_origins] -> [
      build(elem, origin),
      ..zip_build(rest_elems, rest_origins)
    ]
    _, _ ->
      // Mismatched lengths: degrade the tail rather than guess.
      list.map(elems, fn(elem) {
        Frozen(
          display: value.from_value(elem),
          reason: "element provenance not traced",
        )
      })
  }
}

/// Render the editable tree as plain text, for headless corpus evidence.
/// Editable leaves are marked with their literal; frozen regions with `[...]`.
pub fn to_text(editable: Editable) -> String {
  case editable {
    Leaf(display:, ..) -> value.to_text(display)
    Record(fields:) ->
      "{"
      <> string.join(
        list.map(fields, fn(field) { field.0 <> ": " <> to_text(field.1) }),
        ", ",
      )
      <> "}"
    Items(items:) -> "[" <> string.join(list.map(items, to_text), ", ") <> "]"
    Tagged(label:, payload:) -> label <> "(" <> to_text(payload) <> ")"
    Frozen(display:, reason:) ->
      value.to_text(display) <> " (frozen: " <> reason <> ")"
  }
}

/// Whether any leaf in the tree is editable - i.e. whether the program offers
/// any editing at all (a fully frozen program offers none).
pub fn has_editable_leaves(editable: Editable) -> Bool {
  case editable {
    Leaf(..) -> True
    Record(fields:) ->
      list.any(fields, fn(field) { has_editable_leaves(field.1) })
    Items(items:) -> list.any(items, has_editable_leaves)
    Tagged(_, payload) -> has_editable_leaves(payload)
    Frozen(..) -> False
  }
}
