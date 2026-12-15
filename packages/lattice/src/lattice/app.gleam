import gleam/io
import gleam/option.{None, Some}
import lattice/cell
import lattice/corpus
import lattice/document
import lattice/layout
import lattice/model.{
  type Model, type Msg, CancelEdit, CommitEdit, EditTarget, Model, SelectProgram,
  StartEdit, SwitchView, UndoEdit, UpdateEditField, empty,
}
import lattice/view
import lustre
import lustre/effect

/// The lattice workbench application (lattice.md L0.4). The IR is the document:
/// a program's `.eyg.json` decodes to an IR tree, `cell.editor` projects it to
/// a cell tree, and an edit patches the tree through `document.update` - the
/// one edit channel. Mouse (click a leaf) and key (type, submit) both arrive at
/// the single `update` below (source principle 6). Pure core, browser shell:
/// the same `update` a TUI host would call.
pub fn main() {
  let app =
    lustre.application(init: fn(_) { init() }, update: update, view: view.page)

  case lustre.start(app, "#app", Nil) {
    Ok(_) -> Nil
    Error(_) -> io.println("lattice: not running in a browser")
  }
}

/// The corpus is embedded (no fetch), so init selects the first program
/// synchronously. Public so a headless test - or a TUI host - can start the
/// app without a browser.
pub fn init() -> #(Model, effect.Effect(Msg)) {
  case corpus.programs {
    [first, ..] -> select(empty(), first.id)
    [] -> #(empty(), effect.none())
  }
}

/// The ONE update function: every message - mouse and key alike - goes through
/// here (source principle 6).
pub fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    SelectProgram(id) -> select(model, id)
    StartEdit(path, kind, current) -> #(
      Model(..model, editing: Some(EditTarget(path:, kind:, current:))),
      effect.none(),
    )
    UpdateEditField(text) ->
      case model.editing {
        Some(target) -> #(
          Model(..model, editing: Some(EditTarget(..target, current: text))),
          effect.none(),
        )
        None -> #(model, effect.none())
      }
    CommitEdit -> commit(model)
    CancelEdit -> #(Model(..model, editing: None), effect.none())
    UndoEdit -> undo(model)
    // The notation switch: the document and the undo history are untouched -
    // a notation is a view of the document, not an edit of it. The choice
    // lives in the layout (the sidecar state); an unknown id falls back to
    // the text view at render time (the deterministic default, never a
    // crash).
    SwitchView(id) -> #(
      Model(..model, layout: layout.Layout(..model.layout, view: id)),
      effect.none(),
    )
  }
}

/// Select a program: decode its document into the IR. The document is the
/// whole state - nothing else is loaded.
fn select(model: Model, id: String) -> #(Model, effect.Effect(Msg)) {
  case corpus.find(id) {
    Error(Nil) -> #(
      Model(
        ..model,
        selected: Some(id),
        node: None,
        failure: Some("program not in corpus"),
      ),
      effect.none(),
    )
    Ok(program) ->
      // A freshly selected program opens with the DEFAULT layout: the
      // embedded corpus has no sidecar files, and a host that has them
      // loads them here (recorded: persistence is the host's job).
      case document.open(program.document) {
        Error(Nil) -> #(
          Model(
            selected: Some(id),
            node: None,
            failure: Some("document did not decode"),
            editing: None,
            undo: [],
            layout: layout.default(),
          ),
          effect.none(),
        )
        Ok(node) -> #(
          Model(
            selected: Some(id),
            node: Some(node),
            failure: None,
            editing: None,
            undo: [],
            layout: layout.default(),
          ),
          effect.none(),
        )
      }
  }
}

/// Apply the edit the editor holds, through the one update channel. The edit is
/// explicit (the user opened a leaf and typed), so it applies directly with one
/// undo entry - there is no inferred edit to preview (lever's pitfall 5 does not
/// arise here).
fn commit(model: Model) -> #(Model, effect.Effect(Msg)) {
  case model.editing, model.node {
    Some(target), Some(node) -> {
      let lens =
        cell.Lens(path: target.path, kind: target.kind, current: target.current)
      case document.update(node, lens, target.current) {
        Ok(updated) -> #(
          Model(
            ..model,
            node: Some(updated),
            editing: None,
            undo: [node, ..model.undo],
            failure: None,
          ),
          effect.none(),
        )
        Error(error) -> #(
          Model(..model, failure: Some(describe(error))),
          effect.none(),
        )
      }
    }
    _, _ -> #(model, effect.none())
  }
}

/// Restore the most recent undone tree.
fn undo(model: Model) -> #(Model, effect.Effect(Msg)) {
  case model.undo {
    [previous, ..rest] -> #(
      Model(
        ..model,
        node: Some(previous),
        undo: rest,
        editing: None,
        failure: None,
      ),
      effect.none(),
    )
    [] -> #(model, effect.none())
  }
}

fn describe(error: document.EditError) -> String {
  case error {
    document.InvalidValue(reason) -> "edit refused: " <> reason
    document.PathMismatch(what) -> "edit refused: " <> what
  }
}
