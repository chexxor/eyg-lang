import eyg/ir/tree as ir
import gleam/option.{type Option, None}
import lattice/cell.{type Kind}
import lattice/layout

/// The workbench app state (lattice.md L0.4). The document is the IR: `node`
/// is the whole `.eyg.json` decoded, `cell.editor` projects it, and every edit
/// patches `node` through `document.update`. Shared by `app` (init, update) and
/// `view` so the two do not import each other.
pub type Model {
  Model(
    /// The id of the selected program, once one is.
    selected: Option(String),
    /// The IR document: the whole `.eyg.json`, decoded. `None` before a
    /// program is selected or when its document failed to decode.
    node: Option(ir.Node(Nil)),
    /// Why the current program could not be loaded or edited, if it could not.
    failure: Option(String),
    /// The leaf being edited, if the user opened one.
    editing: Option(EditTarget),
    /// Undo stack of previous IR trees, most recent first. One edit = one
    /// entry; undo pops and restores.
    undo: List(ir.Node(Nil)),
    /// The layout sidecar state (L2.3): the notation choice (and the collapse
    /// state, carried but not consumed at M2 depth). A freshly selected
    /// program opens with the DEFAULT layout - the embedded corpus has no
    /// sidecar files; a host that has them loads them at selection (recorded:
    /// persistence is the host's job, the app holds the choice in memory).
    layout: layout.Layout,
  )
}

/// The leaf being edited: where in the IR the patch lands, the literal kind so
/// the replacement parses the same shape, and the current text for the editor.
pub type EditTarget {
  EditTarget(path: List(Int), kind: Kind, current: String)
}

/// Every user action. Mouse (click) and key (input, submit) both arrive here -
/// one `update` handles them all (source principle 6).
pub type Msg {
  /// The user picked a program by id.
  SelectProgram(String)
  /// The user clicked an editable leaf: open the editor for it.
  StartEdit(List(Int), Kind, String)
  /// The user typed in the editor: keep the pending text.
  UpdateEditField(String)
  /// The user submitted the editor: apply the edit through the one update
  /// channel, one undo entry.
  CommitEdit
  /// The user cancelled the editor.
  CancelEdit
  /// The user asked for the last edit to be undone.
  UndoEdit
  /// The user switched the document's notation (view): "text", "table",
  /// "diagram". The switch is explicit and reversible; it never touches the
  /// document or the undo history (the sidecar records the choice). Mouse
  /// (the view buttons) and key (a host binding of the same message) both
  /// arrive here - one `update` (source principle 6).
  SwitchView(String)
}

pub fn empty() -> Model {
  Model(
    selected: None,
    node: None,
    failure: None,
    editing: None,
    undo: [],
    layout: layout.default(),
  )
}
