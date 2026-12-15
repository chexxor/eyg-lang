import gleam/bit_array
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lever/corpus
import lever/handle
import lever/model.{
  type Model, type Msg, CancelEdit, CommitEdit, ConfirmEdit, SelectProgram,
  StartEdit, UndoEdit, UpdateEditField,
}
import lever/run
import lever/value.{type Widget}
import lustre/attribute as a
import lustre/element.{type Element, text}
import lustre/element/html as h
import lustre/event
import morph/editable
import morph/lustre

/// Turn the model into the page: canvas (value widgets) and code pane
/// (morph's rendering of the same program) are always both visible - the
/// source doc's first lever pitfall (lever.md, L0.4). M1 adds the editor and
/// the preview-underneath-the-canvas: an edit is synthesized from the widget
/// the user clicked, previewed as a diff, and only then applied.
pub fn page(model: Model) -> Element(Msg) {
  h.div([a.class("lever")], [
    header(model),
    h.div([a.class("panes")], [
      h.section([a.class("canvas")], [
        canvas(model),
        edit_panel(model),
        preview_panel(model),
      ]),
      h.section([a.class("code")], [code_view(model)]),
    ]),
  ])
}

fn header(model: Model) -> Element(Msg) {
  h.header([], [
    h.h1([], [text("lever")]),
    undo_button(model),
    program_list(model.programs, model.selected),
  ])
}

fn undo_button(model: Model) -> Element(Msg) {
  case model.undo {
    [] -> h.div([], [])
    _ ->
      h.button(
        [
          event.on_click(UndoEdit),
          a.class("undo"),
          a.title("undo the last edit"),
        ],
        [text("undo")],
      )
  }
}

fn program_list(
  programs: List(corpus.Program),
  selected: Option(String),
) -> Element(Msg) {
  case programs {
    [] -> h.p([], [text("no programs (manifest not loaded?)")])
    _ ->
      h.ul(
        [a.class("programs")],
        list.map(programs, fn(program) {
          let current = case selected {
            Some(id) if id == program.id -> " current"
            _ -> ""
          }
          h.li([], [
            h.button(
              [
                event.on_click(SelectProgram(program.id)),
                a.class(current),
                a.title(program_title(program)),
              ],
              [text(program.id)],
            ),
          ])
        }),
      )
  }
}

fn program_title(program: corpus.Program) -> String {
  program.class
  <> ": "
  <> int.to_string(program.ir_objects)
  <> " ir objects"
  <> feature_text(program.features)
}

fn feature_text(features: List(String)) -> String {
  case features {
    [] -> ""
    _ -> ", " <> string.join(features, ", ")
  }
}

fn canvas(model: Model) -> Element(Msg) {
  case model.editable {
    Some(editable) -> editable_element(editable)
    None ->
      case model.evaluated {
        Some(widget) -> widget_element(widget)
        None ->
          h.p([], [
            text(case model.failure {
              Some(failure) -> failure
              None ->
                case model.manifest_failed {
                  Some(failure) -> failure
                  None -> "loading..."
                }
            }),
          ])
      }
  }
}

/// The editable canvas (M1): traced literal leaves are handles that open the
/// editor; record fields, list elements and tag payloads recurse; frozen
/// regions render read-only with the reason editing is refused (L1.4).
fn editable_element(editable: handle.Editable) -> Element(Msg) {
  case editable {
    handle.Leaf(display, path, kind, current) ->
      h.button(
        [
          event.on_click(StartEdit(path, kind, current)),
          a.class("leaf"),
          a.title("edit this value"),
        ],
        [widget_element(display)],
      )
    handle.Record(fields:) ->
      h.dl(
        [a.class("form")],
        list.flat_map(fields, fn(field) {
          [
            h.dt([], [text(field.0)]),
            h.dd([], [editable_element(field.1)]),
          ]
        }),
      )
    handle.Items(items:) ->
      h.div(
        [a.class("rows")],
        list.map(items, fn(item) {
          h.div([a.class("row")], [editable_element(item)])
        }),
      )
    handle.Tagged(label, payload) ->
      h.span([a.class("tagged")], [
        h.span([a.class("tag")], [text(label)]),
        editable_element(payload),
      ])
    handle.Frozen(display, reason) ->
      h.span([a.class("frozen"), a.title(reason)], [widget_element(display)])
  }
}

/// The editor for the leaf the user clicked: a controlled input prefilled with
/// the current literal. Submitting synthesizes the edit and previews it.
fn edit_panel(model: Model) -> Element(Msg) {
  case model.editing {
    Some(target) ->
      h.form([event.on_submit(fn(_) { CommitEdit }), a.class("edit-panel")], [
        h.label([], [text("edit value: ")]),
        h.input([
          a.value(target.current),
          event.on_input(UpdateEditField),
          a.attribute("autofocus", "true"),
        ]),
        h.button([a.type_("submit")], [text("preview edit")]),
        h.button([a.type_("button"), event.on_click(CancelEdit)], [
          text("cancel"),
        ]),
      ])
    None -> h.div([], [])
  }
}

/// The preview before apply (pitfall 5): the program's value before and after
/// the pending edit, with apply/cancel. Nothing has changed until apply.
fn preview_panel(model: Model) -> Element(Msg) {
  case model.preview {
    Some(preview) ->
      h.div([a.class("preview")], [
        h.p([], [text("preview - not applied yet")]),
        h.dl([], [
          h.dt([], [text("before")]),
          h.dd([], [text(preview.before)]),
          h.dt([], [text("after")]),
          h.dd([], [text(preview.after)]),
        ]),
        h.button([event.on_click(ConfirmEdit)], [text("apply")]),
        h.button([event.on_click(CancelEdit)], [text("cancel")]),
      ])
    None -> h.div([], [])
  }
}

fn code_view(model: Model) -> Element(Msg) {
  case model.source {
    Some(source) -> h.div([a.class("source")], code_elements(source))
    None -> h.pre([], [text("no program selected")])
  }
}

/// The code pane proper: morph's rendering of the parsed program. Falls
/// back to the raw source when the program does not parse.
pub fn code_elements(source: String) -> List(Element(msg)) {
  case run.source_to_node(source) {
    Ok(node) -> {
      let edit = node |> editable.from_annotated |> editable.open_all
      let no_errors: List(#(List(Int), Nil)) = []
      lustre.top(edit, no_errors)
    }
    Error(_) -> [h.pre([], [text(source)])]
  }
}

fn widget_element(widget: Widget) -> Element(Msg) {
  case widget {
    value.Number(value:) ->
      h.span([a.class("num")], [text(int.to_string(value))])
    value.Text(value:) -> h.span([a.class("str")], [text(quote(value))])
    value.Bytes(value:) -> h.code([], [text(bytes_display(value))])
    value.Rows(items:) ->
      h.div(
        [a.class("rows")],
        list.map(items, fn(item) {
          h.div([a.class("row")], [widget_element(item)])
        }),
      )
    value.Form(fields:) ->
      h.dl(
        [a.class("form")],
        list.flat_map(fields, fn(field) {
          [
            h.dt([], [text(field.0)]),
            h.dd([], [widget_element(field.1)]),
          ]
        }),
      )
    value.Tagged(label:, value:) ->
      h.span([a.class("tagged")], [
        h.span([a.class("tag")], [text(label)]),
        widget_element(value),
      ])
    value.Inert(note:) -> h.span([a.class("inert")], [text(note)])
  }
}

fn quote(value: String) -> String {
  "\"" <> value <> "\""
}

fn bytes_display(bytes: BitArray) -> String {
  "bytes(" <> int.to_string(bit_array.byte_size(bytes)) <> ")"
}
