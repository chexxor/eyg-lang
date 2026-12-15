//// The workbench buffer (lattice.md L1.3): undo/redo history + the analysis
//// rule, over the IR document.
////
//// **Design decision (recorded, refines the plan's "morph.Buffer for
//// undo").** The plan named `morph.Buffer` for undo; this buffer implements
//// the SAME state machine (undo/redo stacks, analysis invalidation) but
//// stores IR documents in the history instead of projections. The reason is
//// fidelity: `morph.Buffer` keeps projections, and its `source` round trip
//// (`to_annotated` ∘ `from_annotated`) renames a destructured base to `$`
//// (finding F1) - a projection-history buffer would rewrite a
//// destructuring document on every undo/redo cycle (7 of the 32 corpus
//// programs carry a destructuring pattern). Lattice's editors commit IR
//// through `document.replace_at`, so the history that matches the document
//// is IR history. Principle 1 (the document is the IR) decides it. The
//// justification is pinned by `undo_restores_the_document_exactly_test`.
////
//// **The analysis rule (source principle 4): navigation preserves analysis;
//// only edits invalidate it.** `move`/`next`/`previous` change the position
//// and keep `analysis`; `edit`, `undo` and `redo` set it to `None` (morph's
//// own rule: "restoring code invalidates its analysis"). `check` runs the
//// real analysis - `gleam_analysis` over the document, through morph's
//// public `morph/analysis` module (`do_analyse` over the document's
//// projection), so no new dependency enters this package.
////
//// Recorded boundaries (M1 depth):
//// - The analysis runs over the projection re-derived from the document;
////   for destructuring programs the analyzed tree is the F1-renamed one.
////   Types are unaffected by the rename; document fidelity is (and the
////   history stores the untouched IR).
//// - References (imports) are unresolved: `check` uses an empty context, so
////   a program that imports another module reports analysis errors at the
////   import sites. Resolving them is the host's job (the caller would pass
////   a context with references; the trunk's LSP path does exactly that).
//// - Diagnostics are exposed as a count, not messages: rendering reasons
////   needs the analysis error type, which lives in eyg/analysis (not a
////   lattice dependency). A host that needs the text imports it itself.

import eyg/ir/tree as ir
import gleam/list
import gleam/option.{type Option, None, Some}
import lattice/navigate
import morph/analysis as morph_analysis
import morph/editable as e
import morph/projection.{type Projection}

pub type Buffer {
  Buffer(
    /// The document: the whole IR (L0.3).
    doc: ir.Node(Nil),
    /// Undo stack of previous documents, most recent first (one edit = one
    /// entry - the L0.4 rule).
    undo: List(ir.Node(Nil)),
    /// Redo stack of documents undo removed, most recent first.
    redo: List(ir.Node(Nil)),
    /// The analysis of `doc`, if checked. `None` = invalidated (an edit, an
    /// undo or a redo just happened).
    analysis: Option(morph_analysis.Analysis),
    /// The current position in screen order (the navigation truth).
    position: Projection,
  )
}

/// Open a document: no history, no analysis, position at the first screen
/// order position.
pub fn open(doc: ir.Node(Nil)) -> Buffer {
  Buffer(
    doc: doc,
    undo: [],
    redo: [],
    analysis: None,
    position: navigate.initial(e.from_annotated(doc)),
  )
}

/// Run the analysis over the document (gleam_analysis, through morph's
/// public analysis module). The result replaces any previous analysis.
pub fn check(buffer: Buffer) -> Buffer {
  let editable = e.from_annotated(buffer.doc)
  let analysis = morph_analysis.do_analyse(editable, morph_analysis.context())
  Buffer(..buffer, analysis: Some(analysis))
}

/// Has the document been checked since the last invalidation?
pub fn is_checked(buffer: Buffer) -> Bool {
  case buffer.analysis {
    Some(_) -> True
    None -> False
  }
}

/// How many analysis errors the checked document has (0 when unchecked -
/// an unchecked buffer has no diagnostics, the trunk buffer's rule).
pub fn error_count(buffer: Buffer) -> Int {
  case buffer.analysis {
    Some(analysis) -> list.length(morph_analysis.type_errors(analysis))
    None -> 0
  }
}

/// One edit = one undo entry. The edit INVALIDATES the analysis (source
/// principle 4). The position is kept as-is (the trunk buffer's rule: a code
/// change does not move the selection; the app re-resolves a stale position).
pub fn edit(buffer: Buffer, new_doc: ir.Node(Nil)) -> Buffer {
  Buffer(
    doc: new_doc,
    undo: [buffer.doc, ..buffer.undo],
    redo: [],
    analysis: None,
    position: buffer.position,
  )
}

/// Undo the last edit: restore the previous document, push the current one
/// onto redo, invalidate the analysis (the trunk buffer's rule: "restoring
/// code invalidates its analysis").
pub fn undo(buffer: Buffer) -> Result(Buffer, Nil) {
  case buffer.undo {
    [first, ..rest] ->
      Ok(Buffer(
        doc: first,
        undo: rest,
        redo: [buffer.doc, ..buffer.redo],
        analysis: None,
        position: buffer.position,
      ))
    [] -> Error(Nil)
  }
}

/// Redo the last undone edit. Invalidates the analysis, like undo.
pub fn redo(buffer: Buffer) -> Result(Buffer, Nil) {
  case buffer.redo {
    [first, ..rest] ->
      Ok(Buffer(
        doc: first,
        undo: [buffer.doc, ..buffer.undo],
        redo: rest,
        analysis: None,
        position: buffer.position,
      ))
    [] -> Error(Nil)
  }
}

/// Navigation: move the position and PRESERVE the analysis (source principle
/// 4 - this is the whole rule in one function).
pub fn move(buffer: Buffer, position: Projection) -> Buffer {
  Buffer(..buffer, position: position)
}

pub fn next(buffer: Buffer) -> Buffer {
  move(buffer, navigate.next(buffer.position))
}

pub fn previous(buffer: Buffer) -> Buffer {
  move(buffer, navigate.previous(buffer.position))
}
