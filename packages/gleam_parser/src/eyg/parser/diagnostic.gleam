//// One diagnostic shape, one renderer.
////
//// Every stage keeps its own reason type and its own words - the parser says
//// "unexpected `)`", the checker says "missing variable 'x'", the interpreter
//// says "no cases matched" - and each stage converts its reason into this
//// container at its own boundary. The container is what travels to the CLI;
//// `render` is the only place that turns it back into text, so the excerpt,
//// the caret and the frame rows are spelled one way for every stage.
////
//// A container is: what to say (`message`), how serious it is (`severity`),
//// what to do about it (`hint`, absent when there is no action), where it
//// happened (`sites`, each with the text its span indexes and the state of the
//// mapping from span to text), and which stage spoke (`stage`).

import eyg/parser/location.{type Span}
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

/// The stage that produced the diagnostic. It says which vocabulary the words
/// came from; the shape is the same whatever it is.
pub type Stage {
  Parse
  Check
  /// The compiler refused the program: a construct it has no shape for, or an
  /// effect the compiled runtime does not perform. See `eyg/compiler/capability`.
  Compile
  Run
  /// A failure of the host the tool runs on: reading a file, a network error.
  Host
}

/// How serious the message is. `Warning` does not mean the command crashed or
/// produced a wrong result, and `Info` is less still: a fact the command chose
/// to state, with nothing to fix and nothing to weigh (`eyg run` of a program
/// that performed no effect at all is one, and still exits non-zero so a script
/// can notice - corpus `C7`, `E3`, bottleneck `bn15`). The severity is an
/// addition to the one-report shape of ADR-007; the encoding is a CLI contract,
/// not a wire format, so the field is additive.
pub type Severity {
  /// Something went wrong: the command could not do what the reader asked.
  Error
  /// The command completed, but the result deserves the reader's attention.
  Warning
  /// The command completed and has a fact to tell the reader: nothing went
  /// wrong and nothing needs the reader's attention, only knowing.
  Info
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
    severity: Severity,
    message: String,
    /// The underlying cause, in the author's vocabulary, when the message is
    /// the surface of a deeper failure: the runtime aborts a dependency that
    /// could not load, and the report says what the author wrote stopped and
    /// what actually broke under it. `None` when the message is the whole
    /// story. Rendered as a `caused by:` row between the message and the hint.
    cause: Option(String),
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
    // A wildcard, not `Error(_)`: the `Severity` constructors this module
    // defines shadow `Result`'s in pattern position.
    _ -> None
  }
}

/// Name the module the primary site of a diagnostic belongs to.
///
/// A stage that raises a failure from offsets does not know where the text came
/// from; whoever read the file names it here, so the row the reader acts on
/// says which file to open.
pub fn with_label(diagnostic: Diagnostic, label: String) -> Diagnostic {
  Diagnostic(
    ..diagnostic,
    sites: list.map(diagnostic.sites, fn(site) {
      case site.role {
        Primary -> Site(..site, label: label)
        Frame -> site
      }
    }),
  )
}

/// A failure of the host the tool runs on, in the same shape: words, and no
/// position to name.
pub fn host(message: String) -> Diagnostic {
  Diagnostic(
    stage: Host,
    severity: Error,
    message: message,
    cause: None,
    hint: None,
    sites: [],
  )
}

/// A host failure with a hint the boundary matched to its cause - a file that
/// is not valid UTF-8 does not get told to check the path. The hint is a field
/// of its own, so the machine form carries it apart from the message.
pub fn host_hinted(message: String, hint: String) -> Diagnostic {
  Diagnostic(
    stage: Host,
    severity: Error,
    message: message,
    cause: None,
    hint: Some(hint),
    sites: [],
  )
}

/// The machine form of the same list: a JSON array, one object per diagnostic,
/// the stages in the order they spoke.
///
/// ```json
/// [{"stage": "check", "severity": "error", "message": "missing variable 'x'",
///   "cause": null, "hint": null,
///   "sites": [{"role": "primary", "label": "main.eyg", "span": [0, 11],
///             "mapping": "text", "detail": null, "line": 1, "column": 1}]}]
/// ```
///
/// A site's `code` is deliberately not emitted: it is the whole text of the
/// module the reader is already looking at, and repeating it for every site of
/// every report makes the machine form bigger than the text it replaces. What
/// a tool cannot recompute for free is the geometry, so `line` and `column` are
/// given - 1-based, characters not bytes, `0` when the mapping carries no text.
pub fn to_json(diagnostics: List(Diagnostic)) -> json.Json {
  json.array(diagnostics, diagnostic_json)
}

fn diagnostic_json(diagnostic: Diagnostic) -> json.Json {
  json.object([
    #("stage", stage_json(diagnostic.stage)),
    #("severity", severity_json(diagnostic.severity)),
    #("message", json.string(diagnostic.message)),
    #("cause", json.nullable(diagnostic.cause, json.string)),
    #("hint", json.nullable(diagnostic.hint, json.string)),
    #("sites", json.array(diagnostic.sites, site_json)),
  ])
}

fn site_json(site: Site) -> json.Json {
  let #(line, column) = case site.mapping {
    Text -> location.position_at(site.code, site.span.0)
    NoText -> #(0, 0)
    NoPosition -> #(0, 0)
  }
  json.object([
    #(
      "role",
      json.string(case site.role {
        Primary -> "primary"
        Frame -> "frame"
      }),
    ),
    #("label", json.string(site.label)),
    #("span", json.array([site.span.0, site.span.1], json.int)),
    #("mapping", mapping_json(site.mapping)),
    #("detail", json.nullable(site.detail, json.string)),
    #("line", json.int(line)),
    #("column", json.int(column)),
  ])
}

fn stage_json(stage: Stage) -> json.Json {
  json.string(case stage {
    Parse -> "parse"
    Check -> "check"
    Compile -> "compile"
    Run -> "run"
    Host -> "host"
  })
}

fn severity_json(severity: Severity) -> json.Json {
  json.string(case severity {
    Error -> "error"
    Warning -> "warning"
    Info -> "info"
  })
}

fn mapping_json(mapping: Mapping) -> json.Json {
  json.string(case mapping {
    Text -> "text"
    NoText -> "no_text"
    NoPosition -> "no_position"
  })
}

fn render_diagnostic(diagnostic: Diagnostic) -> String {
  let head =
    list.flatten([
      [severity_prefix(diagnostic.severity) <> diagnostic.message],
      caused_by(diagnostic.cause),
      hinted(diagnostic.hint),
    ])
  case list.flat_map(diagnostic.sites, site_lines) {
    [] -> string.join(head, "\n")
    lines -> string.join(list.append(head, ["", ..lines]), "\n")
  }
}

fn severity_prefix(severity: Severity) -> String {
  case severity {
    Error -> "error: "
    Warning -> "warning: "
    Info -> "info: "
  }
}

fn caused_by(cause: Option(String)) -> List(String) {
  case cause {
    Some(cause) -> ["caused by: " <> cause]
    None -> []
  }
}

fn hinted(hint: Option(String)) -> List(String) {
  case hint {
    Some(hint) -> ["hint: " <> hint]
    None -> []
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
