//// The checker's errors in the shared diagnostic shape.
////
//// The checker already blames a node - `contextual.blame` moves a type mismatch
//// to the argument or the callee - and returns `#(Location, Reason)` pairs, so
//// the position and the reason already travel together. This module is where
//// that pair becomes the container the CLI carries, with the words the checker's
//// own vocabulary supplies.

import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/compiler/capability
import eyg/parser/diagnostic
import gleam/list
import gleam/option.{None, Some}
import touch_grass/source

/// Every error of a checked program, each pointing at the node the checker
/// blamed. `cwd` shapes the label the reader would type for that file.
pub fn from_analysis(
  errors: List(#(source.Location, error.Reason)),
  cwd: String,
) -> List(diagnostic.Diagnostic) {
  list.map(errors, fn(error) {
    let #(location, reason) = error
    diagnostic.Diagnostic(
      stage: diagnostic.Check,
      message: debug.render_reason(reason),
      hint: Some(debug.hint(reason)),
      sites: [source_site(location, cwd)],
    )
  })
}

/// A checker reason with no source position attached: the editor analyses a
/// block into node paths rather than spans, so it has the reason and nothing
/// to point at. The message is still the checker's own vocabulary.
pub fn from_reason(reason: error.Reason) -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    stage: diagnostic.Check,
    message: debug.render_reason(reason),
    hint: Some(debug.hint(reason)),
    sites: [
      diagnostic.Site(
        role: diagnostic.Primary,
        label: "",
        code: "",
        span: #(0, 0),
        mapping: diagnostic.NoPosition,
        detail: None,
      ),
    ],
  )
}

/// What the compiler refuses to compile, each pointing at the construct the
/// reader has to change. The words are the compiler's own
/// (`capability.render_reason`); only the shape is shared.
///
/// This runs on the parsed tree, before `compiler.to_js` erases the meta for
/// codegen, which is the only way the position the reader typed survives into
/// the report.
pub fn from_capability(
  findings: List(#(source.Location, capability.Reason)),
  cwd: String,
) -> List(diagnostic.Diagnostic) {
  list.map(findings, fn(finding) {
    let #(location, reason) = finding
    diagnostic.Diagnostic(
      stage: diagnostic.Compile,
      message: capability.render_reason(reason),
      hint: Some(capability.hint(reason)),
      sites: [source_site(location, cwd)],
    )
  })
}

fn source_site(location: source.Location, cwd: String) -> diagnostic.Site {
  let source.Location(origin, content) = location
  let label = source.origin_label(origin, cwd)
  case content {
    source.Text(code:, span:) ->
      diagnostic.Site(
        role: diagnostic.Primary,
        label:,
        code:,
        span:,
        mapping: diagnostic.Text,
        detail: None,
      )
    // Read from IR JSON: the node has an origin but no text its span indexes.
    source.Json ->
      diagnostic.Site(
        role: diagnostic.Primary,
        label:,
        code: "",
        span: #(0, 0),
        mapping: diagnostic.NoText,
        detail: None,
      )
  }
}
