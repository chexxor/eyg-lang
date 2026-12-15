import gleam/bit_array
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lever/corpus
import lever/model.{type Model, type Msg, SelectProgram}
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
/// source doc's first lever pitfall (lever.md, L0.4).
pub fn page(model: Model) -> Element(Msg) {
  h.div([a.class("lever")], [
    header(model),
    h.div([a.class("panes")], [
      h.section([a.class("canvas")], [canvas(model)]),
      h.section([a.class("code")], [code_view(model)]),
    ]),
  ])
}

fn header(model: Model) -> Element(Msg) {
  h.header([], [
    h.h1([], [text("lever")]),
    program_list(model.programs, model.selected),
  ])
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
