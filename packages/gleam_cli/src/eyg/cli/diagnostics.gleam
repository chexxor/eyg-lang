//// The checker's errors in the shared diagnostic shape.
////
//// The checker already blames a node - `contextual.blame` moves a type mismatch
//// to the argument or the callee - and reports it with the context of that node,
//// so the position, the reason and what each unresolved type is called all
//// travel together. This module is where that report becomes the container the
//// CLI carries, with the words the checker's own vocabulary supplies. It also
//// builds the one message no stage raised from a reason: the run-time
//// "produced nothing" info (`produced_nothing`).

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/compiler/capability
import eyg/parser/diagnostic
import gleam/list
import gleam/option.{type Option, None, Some}
import touch_grass/source

/// Every error of a checked program, each pointing at the node the checker
/// blamed. `cwd` shapes the label the reader would type for that file.
pub fn from_analysis(
  reports: List(infer.Report(source.Location)),
  cwd: String,
) -> List(diagnostic.Diagnostic) {
  list.map(reports, fn(report) {
    diagnostic.Diagnostic(
      stage: diagnostic.Check,
      severity: diagnostic.Error,
      message: debug.render_reason_at(report.reason, report.context),
      cause: None,
      hint: Some(debug.hint_at(report.reason, report.context)),
      sites: report_sites(report, cwd),
    )
  })
}

/// The caret's site, plus a frame when a mismatch says where its requirement
/// came from. Only a type mismatch has an origin worth showing: every other
/// reason is about one node, and a frame for it would point the reader at a
/// construct they have not been told is involved.
fn report_sites(
  report: infer.Report(source.Location),
  cwd: String,
) -> List(diagnostic.Site) {
  let primary = source_site(report.node, cwd)
  case report.origin, report.reason {
    Some(infer.Origin(node: location, by: _)),
      error.TypeMismatch(supplied:, required:)
    -> [
      primary,
      site_at(
        diagnostic.Frame,
        Some(debug.frame_detail(supplied, required, report.context)),
        location,
        cwd,
      ),
    ]
    _, _ -> [primary]
  }
}

/// A checker reason with no source position attached: the editor analyses a
/// block into node paths rather than spans, so it has the reason and nothing
/// to point at. The message is still the checker's own vocabulary.
pub fn from_reason(reason: error.Reason) -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    stage: diagnostic.Check,
    severity: diagnostic.Error,
    message: debug.render_reason(reason),
    cause: None,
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
      severity: diagnostic.Error,
      message: capability.render_reason(reason),
      cause: None,
      hint: Some(capability.hint(reason)),
      sites: [source_site(location, cwd)],
    )
  })
}

fn source_site(location: source.Location, cwd: String) -> diagnostic.Site {
  site_at(diagnostic.Primary, None, location, cwd)
}

/// A program that ran to completion without performing an effect of its own.
///
/// Exiting 0 here is silent success: nothing tells the reader a program that
/// did nothing apart from one that was compiled down to nothing (corpus `C7`,
/// `E3`, bottleneck `bn15`). The message is info, not even a warning - nothing
/// went wrong and nothing needs attention, the reader just deserves to know -
/// and `eyg run` exits non-zero so a script can notice.
/// There is no site: the program has no position to blame; it ran, to the end,
/// and did nothing observable.
pub fn produced_nothing() -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    stage: diagnostic.Run,
    severity: diagnostic.Info,
    message: "the program produced nothing",
    cause: None,
    hint: Some(
      "the program performed no effect, so it had nothing to show - print a value with perform StandardOut, or perform another effect",
    ),
    sites: [],
  )
}

fn site_at(
  role: diagnostic.Role,
  detail: Option(String),
  location: source.Location,
  cwd: String,
) -> diagnostic.Site {
  let source.Location(origin, content) = location
  let label = source.origin_label(origin, cwd)
  case content {
    source.Text(code:, span:) ->
      diagnostic.Site(
        role:,
        label:,
        code:,
        span:,
        mapping: diagnostic.Text,
        detail:,
      )
    // Read from IR JSON: the node has an origin but no text its span indexes.
    source.Json ->
      diagnostic.Site(
        role:,
        label:,
        code: "",
        span: #(0, 0),
        mapping: diagnostic.NoText,
        detail:,
      )
  }
}
