// The one renderer's rules, pinned directly.
//
// The corpus snapshots show these rules in real output; these assert them on
// hand-built containers so a rule cannot change without a test naming it.
import eyg/parser/diagnostic
import gleam/list
import gleam/option.{None, Some}
import gleam/string

/// A parse failure: the stage's words and the caret, no location row, because
/// the parser does not know which file the bytes came from.
fn parse_diagnostic() -> diagnostic.Diagnostic {
  diagnostic.Diagnostic(
    stage: diagnostic.Parse,
    message: "unexpected `)` at position 9",
    hint: Some("view the syntax guide"),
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
    stage: diagnostic.Check,
    message: "missing variable 'missing_thing'",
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
      stage: diagnostic.Run,
      message: "no cases matched for: 1",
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
      stage: diagnostic.Run,
      message: "unhandled effect Log(\"x\")",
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
      stage: diagnostic.Check,
      message: "code incomplete",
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
      stage: diagnostic.Parse,
      message: "unclosed list — expected `]` to close the `[` opened at position 0",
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
      stage: diagnostic.Parse,
      message: "expected `=` after let binding name at position 6",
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
      stage: diagnostic.Run,
      message: "Aborted with reason: \"bad arg\"",
      hint: None,
      sites: [published, user],
    )
  assert diagnostic.primary(trace) == Some(user)
  assert diagnostic.render([trace])
    == "error: Aborted with reason: \"bad arg\"\n\n  in #bafy (42)\n→ in main.eyg:1 (42)\n 1 | lib(42)\n     ^^^^^^^"
}

pub fn a_batch_joins_with_a_blank_line_test() {
  let text = diagnostic.render([check_diagnostic(), check_diagnostic()])
  // Two reports in one write: the batch is joined between the caret row of one
  // and the `error:` line of the next.
  assert list.length(string.split(text, "\nerror: ")) == 2
  assert string.starts_with(text, "error: ")
  assert string.ends_with(text, "     ^^^^^^^^^^^^^")
}
