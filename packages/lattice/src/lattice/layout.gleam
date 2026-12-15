//// The layout sidecar (lattice.md L2.3): `.eyg.layout.json`.
////
//// Disposable but versioned, and NEVER load-bearing (source pitfall 5): a
//// program opens with its defaults when the sidecar is absent, undecodable,
//// or of the wrong version. The sidecar records display choices only - the
//// notation choice and the collapse state - never anything the document or
//// the edits depend on. Losing it costs a view, never a program.
////
//// Shape (the recorded reading of the plan's "notations, collapse state"):
//// - `version`   - the sidecar format version. A shape change bumps it; a
////   sidecar of another version is dropped (defaults), never misread.
//// - `view`      - the document's notation choice: one of "text", "table",
////   "diagram" (the M2 views). Per-node-kind notation mixing is recorded
////   future work, not built here - the plan's M2 scope is one choice per
////   document.
//// - `collapsed` - IR child-index paths the user collapsed (display state).
////   The format carries it; the collapse UI is not wired at M2 depth -
////   recorded, not an oversight. The field is disposable: a sidecar without
////   it decodes to the empty list only if the field is absent... which it
////   is not (the decoder requires all three), so a hand-edited sidecar that
////   drops `collapsed` is a wrong-version-style failure and falls back to
////   defaults. That is the intended reading: the sidecar is machine-written,
////   disposable, and never hand-patched.
////
//// Encoding: `gleam_json` (an existing dependency - no new one). The sidecar
//// is written by the host (the app or a test), next to the `.eyg.json`; the
//// CLI does not read or write it (IR-only storage, L0.3, is unchanged - the
//// sidecar is a display layer, never the document).

import gleam/dynamic/decode
import gleam/json
import gleam/result
import lattice/notation.{type Registry}
import lattice/notations

/// The sidecar format version. Bump on any shape change; a sidecar of another
/// version is dropped, never misread.
pub const sidecar_version = 1

pub type Layout {
  Layout(
    /// The sidecar format version.
    version: Int,
    /// The document's notation choice: "text", "table" or "diagram".
    view: String,
    /// Collapsed IR child-index paths (display state; the collapse UI is not
    /// wired at M2 depth - recorded).
    collapsed: List(List(Int)),
  )
}

/// The defaults: a program without a sidecar (or with one that cannot be
/// read) opens in the text view, nothing collapsed. This is the never-load-
/// bearing rule in one function.
pub fn default() -> Layout {
  Layout(version: sidecar_version, view: "text", collapsed: [])
}

/// Encode a layout as the sidecar document.
pub fn encode(layout: Layout) -> String {
  json.to_string(
    json.object([
      #("version", json.int(layout.version)),
      #("view", json.string(layout.view)),
      #("collapsed", json.array(layout.collapsed, encode_path)),
    ]),
  )
}

fn encode_path(path: List(Int)) -> json.Json {
  json.array(path, json.int)
}

/// Decode a sidecar document. `Error(Nil)` when it does not decode - the
/// caller (`load`) turns that into the defaults, never into a failure to open.
pub fn decode(document: String) -> Result(Layout, Nil) {
  json.parse(document, decoder())
  |> result.map_error(fn(_) { Nil })
}

fn decoder() -> decode.Decoder(Layout) {
  use version <- decode.field("version", decode.int)
  use view <- decode.field("view", decode.string)
  use collapsed <- decode.field(
    "collapsed",
    decode.list(decode.list(decode.int)),
  )
  decode.success(Layout(version:, view:, collapsed:))
}

/// The never-load-bearing loader: absent, undecodable, or wrong-version
/// sidecar -> defaults. Never fails, never blocks opening a program (source
/// pitfall 5).
pub fn load(document: String) -> Layout {
  case decode(document) {
    Ok(layout) if layout.version == sidecar_version -> layout
    Ok(_) -> default()
    Error(Nil) -> default()
  }
}

/// The registry a layout's view choice selects. An unknown view id selects
/// the text view - the deterministic default, never a crash (the sidecar is
/// disposable; a stale id costs a view, nothing more).
pub fn registry(layout: Layout) -> Registry {
  case layout.view {
    "table" -> notations.table_view()
    "diagram" -> notations.diagram_view()
    _ -> notations.text_view()
  }
}
