// The one renderer's rules, pinned directly.
//
// The corpus snapshots show these rules in real output; these assert them on
// hand-built containers so a rule cannot change without a test naming it.
import eyg/parser/diagnostic
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/string

/// A parse failure: the stage's words and the caret, no location row, because
/// the parser does not know which file the bytes came from.
fn parse_diagnostic() -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    severity: diagnostic.Error,
    stage: diagnostic.Parse,
    message: "unexpected `)` at position 9",
    cause: None,
    hint: Some(
      "view the syntax guide at https://eyg.run/guides/eyg-syntax-guide",
    ),
    sites: [
      diagnostic.Site(
        role: diagnostic.Primary,
        label: "",
        code: "let x = f(1)",
        span: #(9, 10),
        mapping: diagnostic.Text,
        detail: None,
      ),
    ],
  )
}

fn check_diagnostic() -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    severity: diagnostic.Error,
    stage: diagnostic.Check,
    message: "missing variable 'missing_thing'",
    cause: None,
    hint: Some("check 'missing_thing' is defined"),
    sites: [
      diagnostic.Site(
        role: diagnostic.Primary,
        label: "main.eyg",
        code: "missing_thing",
        span: #(0, 13),
        mapping: diagnostic.Text,
        detail: None,
      ),
    ],
  )
}

pub fn describe_without_hint_test() {
  let without = diagnostic.Diagnostic(..parse_diagnostic(), hint: None)
  assert diagnostic.render([without])
    == "error: unexpected `)` at position 9\n\n 1 | let x = f(1)\n              ^"
}

pub fn primary_row_names_the_line_test() {
  assert diagnostic.render([check_diagnostic()])
    == "error: missing variable 'missing_thing'\nhint: check 'missing_thing' is defined\n\n→ in main.eyg:1\n 1 | missing_thing\n     ^^^^^^^^^^^^^"
}

pub fn frame_rows_summarise_without_an_excerpt_test() {
  let frame =
    diagnostic.Site(
      role: diagnostic.Frame,
      label: "caller.eyg",
      code: "lib(1)",
      span: #(4, 10),
      mapping: diagnostic.Text,
      detail: Some("1"),
    )
  let run =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Run,
      message: "no cases matched for: 1",
      cause: None,
      hint: Some(
        "add a matching case branch or an otherwise branch for this tag",
      ),
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "lib.eyg",
          code: "match x {}",
          span: #(4, 14),
          mapping: diagnostic.Text,
          detail: None,
        ),
        frame,
      ],
    )
  assert diagnostic.render([run])
    == "error: no cases matched for: 1\nhint: add a matching case branch or an otherwise branch for this tag\n\n→ in lib.eyg:1\n 1 | match x {}\n         ^^^^^^\n  in caller.eyg:1 (1)"
}

pub fn unmapped_primary_says_so_test() {
  let unmapped =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Run,
      message: "unhandled effect Log(\"x\")",
      cause: None,
      hint: Some(
        "handle this effect or run the program in a runtime that supports it",
      ),
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "@standard:3",
          code: "",
          span: #(0, 0),
          mapping: diagnostic.NoText,
          detail: None,
        ),
      ],
    )
  assert diagnostic.render([unmapped])
    == "error: unhandled effect Log(\"x\")\nhint: handle this effect or run the program in a runtime that supports it\n\n→ in @standard:3 (no source)"
}

pub fn no_position_prints_nothing_test() {
  let nowhere =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Check,
      message: "code incomplete",
      cause: None,
      hint: None,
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
  assert diagnostic.render([nowhere]) == "error: code incomplete"
}

pub fn empty_span_on_a_site_draws_no_excerpt_test() {
  // `#(0, 0)` is "no position", not position zero: a stage that has no span to
  // point at says so in its words (here, "opened at position 0") and prints no
  // excerpt rather than a caret at the start of line 1.
  let at_end =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Parse,
      message: "unclosed list — expected `]` to close the `[` opened at position 0",
      cause: None,
      hint: Some("every `[` must be closed with a `]`"),
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "",
          code: "[1, 2",
          span: #(0, 0),
          mapping: diagnostic.Text,
          detail: None,
        ),
      ],
    )
  assert diagnostic.render([at_end])
    == "error: unclosed list — expected `]` to close the `[` opened at position 0\nhint: every `[` must be closed with a `]`"
}

pub fn zero_width_span_draws_one_caret_test() {
  let missing =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Parse,
      message: "expected `=` after let binding name at position 6",
      cause: None,
      hint: Some("let bindings use the form `let name = expression`"),
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "",
          code: "let x 5",
          span: #(6, 6),
          mapping: diagnostic.Text,
          detail: None,
        ),
      ],
    )
  assert diagnostic.render([missing])
    == "error: expected `=` after let binding name at position 6\nhint: let bindings use the form `let name = expression`\n\n 1 | let x 5\n           ^"
}

pub fn primary_is_marked_not_first_test() {
  let published =
    diagnostic.Site(
      role: diagnostic.Frame,
      label: "#bafy",
      code: "",
      span: #(0, 0),
      mapping: diagnostic.NoText,
      detail: Some("42"),
    )
  let user =
    diagnostic.Site(
      role: diagnostic.Primary,
      label: "main.eyg",
      code: "lib(42)",
      span: #(0, 7),
      mapping: diagnostic.Text,
      detail: Some("42"),
    )
  let trace =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Run,
      message: "Aborted with reason: \"bad arg\"",
      cause: None,
      hint: None,
      sites: [published, user],
    )
  assert diagnostic.primary(trace) == Some(user)
  assert diagnostic.render([trace])
    == "error: Aborted with reason: \"bad arg\"\n\n  in #bafy (42)\n→ in main.eyg:1 (42)\n 1 | lib(42)\n     ^^^^^^^"
}

/// A cause layer: the `caused by:` row sits between the message and the hint,
/// so the report says what stopped and what broke under it before what to do.
pub fn a_cause_sits_between_message_and_hint_test() {
  let with_cause =
    diagnostic.Diagnostic(
      ..check_diagnostic(),
      cause: Some("./missing.eyg could not be read"),
    )
  assert diagnostic.render([with_cause])
    == "error: missing variable 'missing_thing'\ncaused by: ./missing.eyg could not be read\nhint: check 'missing_thing' is defined\n\n→ in main.eyg:1\n 1 | missing_thing\n     ^^^^^^^^^^^^^"
}

/// The cause travels in the machine form too: a nullable field beside the
/// message, null when there is no deeper cause, never absent.
pub fn machine_form_carries_the_cause_test() {
  let with_cause =
    diagnostic.Diagnostic(
      ..check_diagnostic(),
      cause: Some("the module could not be read"),
    )
  assert string.contains(
    json.to_string(diagnostic.to_json([with_cause])),
    "\"cause\":\"the module could not be read\"",
  )
  assert string.contains(
    json.to_string(diagnostic.to_json([check_diagnostic()])),
    "\"cause\":null",
  )
}

pub fn a_batch_joins_with_a_blank_line_test() {
  let text = diagnostic.render([check_diagnostic(), check_diagnostic()])
  // Two reports in one write: the batch is joined between the caret row of one
  // and the `error:` line of the next.
  assert list.length(string.split(text, "\nerror: ")) == 2
  assert string.starts_with(text, "error: ")
  assert string.ends_with(text, "     ^^^^^^^^^^^^^")
}

/// The machine form of the container above, byte for byte.
///
/// The text and the machine form come from the same container, so the words a
/// reader sees and the fields a tool reads cannot drift apart.
pub fn machine_form_of_the_same_diagnostic_test() {
  json.to_string(diagnostic.to_json([check_diagnostic()]))
  == "[{\"stage\":\"check\",\"message\":\"missing variable 'missing_thing'\",\"cause\":null,\"hint\":\"check 'missing_thing' is defined\",\"sites\":[{\"role\":\"primary\",\"label\":\"main.eyg\",\"span\":[0,13],\"mapping\":\"text\",\"detail\":null,\"line\":1,\"column\":1}]}]"
}

pub fn machine_form_without_hint_is_null_test() {
  let without = diagnostic.Diagnostic(..parse_diagnostic(), hint: None)
  let encoded = json.to_string(diagnostic.to_json([without]))
  assert string.contains(encoded, "\"hint\":null")
  // The parser's site has no label: a parse failure knows offsets, not files.
  assert string.contains(encoded, "\"label\":\"\"")
}

/// `span` is bytes, `line` and `column` are what the reader counts: one byte
/// offset and one character column for the same place, given together so a tool
/// does not recompute the geometry and get it wrong.
pub fn machine_form_gives_bytes_and_characters_test() {
  let site =
    diagnostic.Site(
      role: diagnostic.Primary,
      label: "main.eyg",
      code: "🏃 ✅ x",
      span: #(9, 10),
      mapping: diagnostic.Text,
      detail: None,
    )
  let at =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Check,
      message: "missing variable 'x'",
      cause: None,
      hint: None,
      sites: [site],
    )
  json.to_string(diagnostic.to_json([at]))
  == "[{\"stage\":\"check\",\"message\":\"missing variable 'x'\",\"cause\":null,\"hint\":null,\"sites\":[{\"role\":\"primary\",\"label\":\"main.eyg\",\"span\":[9,10],\"mapping\":\"text\",\"detail\":null,\"line\":1,\"column\":5}]}]"
}

/// A site whose module the tool cannot show: the position is real, the text is
/// not, and the machine form says which of the two is missing.
pub fn machine_form_of_an_unmapped_site_test() {
  let unmapped =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Run,
      message: "unhandled effect Log(\"x\")",
      cause: None,
      hint: None,
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "@standard:3",
          code: "",
          span: #(0, 0),
          mapping: diagnostic.NoText,
          detail: None,
        ),
      ],
    )
  let encoded = json.to_string(diagnostic.to_json([unmapped]))
  assert string.contains(encoded, "\"mapping\":\"no_text\"")
  assert string.contains(encoded, "\"line\":0,\"column\":0")
}

/// An info message: the command completed and simply tells the reader a fact.
/// The text form prefixes `info:`; the machine form says `info`.
pub fn info_severity_is_rendered_and_encoded_test() {
  let info =
    diagnostic.Diagnostic(
      severity: diagnostic.Info,
      stage: diagnostic.Run,
      message: "the program produced nothing",
      cause: None,
      hint: None,
      sites: [],
    )
  assert diagnostic.render([info]) == "info: the program produced nothing"
  let encoded = json.to_string(diagnostic.to_json([info]))
  assert string.contains(encoded, "\"severity\":\"info\"")
}

/// A host failure has words and no position, and is encoded as one diagnostic
/// rather than as a different kind of message.
pub fn machine_form_of_a_host_failure_test() {
  json.to_string(diagnostic.to_json([diagnostic.host("could not read a.eyg")]))
  == "[{\"stage\":\"host\",\"message\":\"could not read a.eyg\",\"cause\":null,\"hint\":null,\"sites\":[]}]"
}

/// Whoever read the text names the file; the frame rows keep their own labels.
pub fn with_label_names_the_primary_site_test() {
  let labelled =
    diagnostic.with_label(
      diagnostic.Diagnostic(
        severity: diagnostic.Error,
        stage: diagnostic.Parse,
        message: "unexpected end of input",
        cause: None,
        hint: None,
        sites: [
          diagnostic.Site(
            role: diagnostic.Primary,
            label: "",
            code: "[1, 2",
            span: #(0, 0),
            mapping: diagnostic.Text,
            detail: None,
          ),
        ],
      ),
      "a.eyg",
    )
  let assert Some(site) = diagnostic.primary(labelled)
  assert site.label == "a.eyg"
  // The span and the code are untouched, only the name is added.
  assert site.code == "[1, 2"
}
