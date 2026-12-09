//// One diagnostic shape, one renderer.
////
//// Every stage keeps its own reason type and its own words - the parser says
//// "unexpected `)`", the checker says "missing variable 'x'", the interpreter
//// says "no cases matched" - and each stage converts its reason into this
//// container at its own boundary. The container is what travels to the CLI;
//// `render` is the only place that turns it back into text, so the excerpt,
//// the caret and the frame rows are spelled one way for every stage.
////
//// A container is: what to say (`message`), what to do about it (`hint`,
//// absent when there is no action), where it happened (`sites`, each with the
//// text its span indexes and the state of the mapping from span to text), and
//// which stage spoke (`stage`).

import eyg/parser/location.{type Span}
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// The stage that produced the diagnostic. It says which vocabulary the words
/// came from; the shape is the same whatever it is.
pub type Stage {
  Parse
  Check
  Run
  /// A failure of the host the tool runs on: reading a file, a network error.
  Host
}

/// The state of the mapping from a site's span to source text the reader can
/// see. The tool always knows *which* module a position belongs to; it does
/// not always hold that module's text.
pub type Mapping {
  /// `code` is the text `span` indexes: a file, inline code, stdin.
  Text
  /// The site names a module whose text the tool does not have - IR JSON read
  /// from disk, a published release. The label is all the reader gets.
  NoText
  /// The stage has no position for this at all.
  NoPosition
}

/// How a site relates to the thing the reader has to fix.
pub type Role {
  /// The site the diagnostic is about.
  Primary
  /// A site along the way: a caller frame, a module the value came from.
  Frame
}

pub type Site {
  Site(
    role: Role,
    /// Which module this position belongs to, as the reader writes it. Empty
    /// when the stage has nothing to name - then no row is printed.
    label: String,
    /// The text `span` indexes; empty unless `mapping` is `Text`.
    code: String,
    span: Span,
    mapping: Mapping,
    /// Extra data the stage recorded at this position, e.g. the argument a
    /// frame was entered with.
    detail: Option(String),
  )
}

pub type Diagnostic {
  Diagnostic(
    stage: Stage,
    message: String,
    hint: Option(String),
    /// Display order, innermost first. The `Primary` site is marked, not put
    /// first, because a failure inside a published module still has to show
    /// the user's call that reached it in order.
    sites: List(Site),
  )
}

/// The one renderer: a list of diagnostics as the text a user sees.
pub fn render(diagnostics: List(Diagnostic)) -> String {
  diagnostics
  |> list.map(render_diagnostic)
  |> string.join("\n")
}

/// The primary site of a diagnostic, for callers that need the position itself
/// rather than its text.
pub fn primary(diagnostic: Diagnostic) -> Option(Site) {
  case list.find(diagnostic.sites, fn(site) { site.role == Primary }) {
    Ok(site) -> Some(site)
    Error(_) -> None
  }
}

fn render_diagnostic(diagnostic: Diagnostic) -> String {
  let head = case diagnostic.hint {
    Some(hint) -> ["error: " <> diagnostic.message, "hint: " <> hint]
    None -> ["error: " <> diagnostic.message]
  }
  case list.flat_map(diagnostic.sites, site_lines) {
    [] -> string.join(head, "\n")
    lines -> string.join(list.append(head, ["", ..lines]), "\n")
  }
}

/// A site's rows: a location row when the site can name where it is, then the
/// excerpt and caret under the primary site.
///
/// Only the primary gets an excerpt. A frame row is a summary of where a value
/// came from; drawing the source under every frame turns a trace into a wall of
/// quotations for the one line the reader has to fix.
fn site_lines(site: Site) -> List(String) {
  let excerpt = case site.role, site.mapping, location.is_empty(site.span) {
    // An empty span means the stage has no position, not position zero.
    Primary, Text, False -> location.source_context(site.code, site.span)
    _, _, _ -> []
  }
  case site.label {
    "" -> excerpt
    label -> [site_row(site, label), ..excerpt]
  }
}

fn site_row(site: Site, label: String) -> String {
  let prefix = case site.role {
    Primary -> "→ in "
    Frame -> "  in "
  }
  let line = case site.mapping {
    Text -> location.line_at(site.code, site.span.0)
    _ -> 0
  }
  // Only the primary says it has no text: it is the site that would otherwise
  // have shown an excerpt. A frame row is a summary either way.
  let unmapped = case site.mapping, site.role {
    NoText, Primary -> " (no source)"
    _, _ -> ""
  }
  let detail = case site.detail {
    Some(value) -> " (" <> value <> ")"
    None -> ""
  }
  prefix
  <> label
  <> case line {
    0 -> ""
    line -> ":" <> int.to_string(line)
  }
  <> unmapped
  <> detail
}
