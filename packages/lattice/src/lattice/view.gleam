import gleam/list
import gleam/option.{type Option, None, Some}
import lattice/cell
import lattice/corpus
import lattice/layout
import lattice/model.{
  type Model, type Msg, CancelEdit, CommitEdit, SelectProgram, StartEdit,
  SwitchView, UndoEdit, UpdateEditField,
}
import lattice/notation
import lustre/attribute as a
import lustre/element.{type Element, text}
import lustre/element/html as h
import lustre/event

/// Turn the model into the page: the program list, the projected cell tree, and
/// the editor for the leaf the user opened. The cell tree is `cell.editor`'s
/// projection of the IR - the same pure core a TUI host would render. Every
/// control (a program button, a leaf button, the editor's input) dispatches a
/// message to the one `update` (source principle 6: nothing is mouse-only or
/// key-only; both paths go through one update).
pub fn page(model: Model) -> Element(Msg) {
  h.div([a.class("lattice")], [
    header(model),
    h.div([a.class("panes")], [
      h.section([a.class("tree")], [tree_pane(model)]),
      h.section([a.class("side")], [edit_panel(model), undo_panel(model)]),
    ]),
  ])
}

fn header(model: Model) -> Element(Msg) {
  h.header([], [
    h.h1([], [text("lattice")]),
    program_list(corpus.programs, model.selected),
  ])
}

fn program_list(
  programs: List(corpus.Program),
  selected: Option(String),
) -> Element(Msg) {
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
            a.title(program.id),
          ],
          [text(program.id)],
        ),
      ])
    }),
  )
}

fn tree_pane(model: Model) -> Element(Msg) {
  case model.node {
    Some(node) ->
      h.div([], [
        view_switcher(model.layout.view),
        // The projection of the selected notation (L2.2/L2.3): the registry
        // resolves the notation per node, so a record nested in a let block
        // still meets the table notation. The document is the IR - the
        // notation is a view of it, never a second copy.
        render_cell(notation.render(layout.registry(model.layout), [], node)),
      ])
    None ->
      h.p([], [
        text(case model.failure {
          Some(failure) -> failure
          None -> "no program selected"
        }),
      ])
  }
}

/// The notation switcher: one button per view (mouse path; a host key binding
/// dispatches the same `SwitchView` message - one `update`, principle 6).
/// The switch is explicit and reversible; it never touches the document.
fn view_switcher(current: String) -> Element(Msg) {
  let views = ["text", "table", "diagram"]
  h.div(
    [a.class("view-switcher")],
    list.map(views, fn(view) {
      let class = case view == current {
        True -> " view current"
        False -> " view"
      }
      h.button(
        [
          event.on_click(SwitchView(view)),
          a.class(class),
          a.title("show this document in the " <> view <> " notation"),
        ],
        [text(view)],
      )
    }),
  )
}

/// Render one cell. A Constant is text; a Property is a button that opens the
/// editor for it; a Collection and a Child recurse. This is the whole view of
/// the projection - one function, no per-node code (the M0 signal, in the view
/// too).
fn render_cell(cell: cell.Cell) -> Element(Msg) {
  case cell {
    cell.Constant(content) -> h.span([a.class("constant")], [text(content)])
    cell.Property(lens) ->
      h.button(
        [
          event.on_click(StartEdit(lens.path, lens.kind, lens.current)),
          a.class("property"),
          a.title("edit this value"),
        ],
        [text(lens.current)],
      )
    cell.Collection(children) ->
      h.span([a.class("collection")], list.map(children, render_cell))
    cell.Child(child) -> render_cell(child)
  }
}

/// The editor for the leaf the user clicked: a controlled input prefilled with
/// the current literal. Submitting applies the edit through the one update
/// channel.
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
        h.button([a.type_("submit")], [text("apply")]),
        h.button([a.type_("button"), event.on_click(CancelEdit)], [
          text("cancel"),
        ]),
      ])
    None -> h.div([], [])
  }
}

fn undo_panel(model: Model) -> Element(Msg) {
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
