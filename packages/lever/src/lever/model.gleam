import gleam/option.{type Option, None}
import lever/corpus
import lever/handle.{type Editable, type Kind}
import lever/patch.{type Tree}
import lever/provenance.{type IrPath, type Traced}
import lever/value.{type Widget}

/// The app's state (lever.md L0.3/L0.4, extended for M1 editing). Shared
/// between `app` (init, update) and `view` so the two modules do not import
/// each other.
pub type Model {
  Model(
    /// Every manifest row, in manifest order.
    programs: List(corpus.Program),
    /// Why the manifest could not be loaded, if it could not.
    manifest_failed: Option(String),
    /// The id of the selected program.
    selected: Option(String),
    /// The selected program's source, once fetched.
    source: Option(String),
    /// The selected program's result value, once evaluated (the real
    /// interpreter's, so it exists for every program that evaluates).
    evaluated: Option(Widget),
    /// Why the selected program could not be loaded or evaluated, if it
    /// could not.
    failure: Option(String),
    /// The current IR tree: source-parsed when loaded, replaced after each
    /// confirmed edit. Edits patch this tree, never the source text.
    node: Option(Tree),
    /// The traced value and its provenance, when the program is in the pure
    /// subset the tracer covers. `None` when the tracer refused (a builtin,
    /// an effect): the canvas then renders `evaluated` read-only and offers no
    /// editing (the freshness gate, L1.5).
    traced: Option(Traced),
    /// The editable widget tree rebuilt from `traced`. `None` exactly when
    /// `traced` is `None`.
    editable: Option(Editable),
    /// Undo stack of previous IR trees, most recent first. One gesture = one
    /// entry; undo pops and restores.
    undo: List(Tree),
    /// A pending edit awaiting confirmation (preview before apply, pitfall 5).
    preview: Option(Preview),
    /// The leaf currently being edited, if the user has opened one.
    editing: Option(EditTarget),
  )
}

/// A pending edit shown as a preview before it is applied: the IR tree before
/// and after, plus the program's value before and after (as text), so the user
/// sees what the edit will do before committing to it.
pub type Preview {
  Preview(edit: patch.Edit, before: String, after: String)
}

/// The leaf being edited: where in the IR the patch lands, the literal kind so
/// the replacement parses the same shape, and the current text for the editor.
pub type EditTarget {
  EditTarget(path: IrPath, kind: Kind, current: String)
}

pub type Msg {
  /// The corpus manifest arrived.
  ManifestFetched(Result(List(corpus.Program), String))
  /// The user picked a program by id.
  SelectProgram(String)
  /// A program's source arrived (id, result).
  ProgramFetched(String, Result(String, String))
  /// The user clicked an editable leaf: open the editor for it.
  StartEdit(IrPath, Kind, String)
  /// The user typed in the editor: keep the pending text.
  UpdateEditField(String)
  /// The user submitted the editor: synthesize the edit and preview it.
  CommitEdit
  /// The user confirmed the preview: apply the patch, one undo entry.
  ConfirmEdit
  /// The user cancelled the preview (or the editor).
  CancelEdit
  /// The user asked for the last edit to be undone.
  UndoEdit
}

pub fn empty() -> Model {
  Model(
    programs: [],
    manifest_failed: None,
    selected: None,
    source: None,
    evaluated: None,
    failure: None,
    node: None,
    traced: None,
    editable: None,
    undo: [],
    preview: None,
    editing: None,
  )
}
