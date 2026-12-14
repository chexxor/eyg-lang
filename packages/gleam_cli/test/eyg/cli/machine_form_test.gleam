//// The machine form, measured through the commands a tool calls.
////
//// `--format json` changes the encoding, never the channel: the same list of
//// diagnostics, on standard error, and the command still exits 1. Each test
//// decodes what a command leaves on that stream and asserts what a tool needs
//// from it - which stage spoke, which file a position belongs to, the byte
//// span, and the 1-based line and caret column that the tool would otherwise
//// have to recompute from the source.

import eyg/cli/check
import eyg/cli/compile
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/run
import eyg/parser/diagnostic
import gleam/dynamic/decode.{type Decoder}
import gleam/json
import gleam/option.{None}
import gleam/string
import loam/sandbox
import loam/system
import touch_grass/source

/// One diagnostic, as the machine form states it.
pub type Reported {
  Reported(stage: String, message: String, sites: List(At))
}

/// One site of a diagnostic, as the machine form states it.
pub type At {
  At(
    role: String,
    label: String,
    /// The half open byte span the stage recorded.
    start: Int,
    end: Int,
    mapping: String,
    /// 1-based character geometry; 0 when the mapping carries no text.
    line: Int,
    column: Int,
  )
}

/// Run a command in the sandbox and take its report apart: the exit code it
/// reports, what it left on standard output, the text of its report, and that
/// text decoded.
fn machine_form(
  effect: system.Effect(Result(Int, String)),
) -> #(Result(Int, String), List(String), String, List(Reported)) {
  let assert #(sandbox.Returned(return), sandbox) =
    effect |> sandbox.run(sandbox.sandbox())
  // Whatever the encoding, the channel is one write.
  let assert [text] = sandbox.stderr
  let assert Ok(form) = json.parse(text, decode.list(reported()))
  #(return, sandbox.stdout, text, form)
}

fn reported() -> Decoder(Reported) {
  use stage <- decode.field("stage", decode.string)
  use message <- decode.field("message", decode.string)
  use sites <- decode.field("sites", decode.list(site()))
  decode.success(Reported(stage: stage, message: message, sites: sites))
}

fn site() -> Decoder(At) {
  use role <- decode.field("role", decode.string)
  use label <- decode.field("label", decode.string)
  use span <- decode.field("span", decode.list(decode.int))
  use mapping <- decode.field("mapping", decode.string)
  use line <- decode.field("line", decode.int)
  use column <- decode.field("column", decode.int)
  let assert [start, end] = span
  decode.success(At(
    role: role,
    label: label,
    start: start,
    end: end,
    mapping: mapping,
    line: line,
    column: column,
  ))
}

/// A checker failure, decoded. The message, the hint, and the position the
/// reader has to go to.
pub fn a_check_failure_is_json_test() {
  let #(return, stdout, text, form) =
    machine_form(check.execute(source.Code("x"), helpers.config, report.Json))
  assert Ok(1) == return
  // Nothing a tool has to sift through on standard output.
  assert [] == stdout
  let assert [
    Reported(
      "check",
      "missing variable 'x'",
      [At("primary", "<inline>", 0, 1, "text", 1, 1)],
    ),
  ] = form
  assert string.contains(text, "\"hint\":\"check 'x' is defined\"")
}

/// A type mismatch carries its origin: a second site, a frame, at the construct
/// that set the requirement. The caret stays on what the reader has to fix.
pub fn a_type_mismatch_frames_its_requirement_test() {
  let code = "let f = (x) -> { !int_add(x, 1) }  f(\"s\")"
  let #(_, _, text, form) =
    machine_form(check.execute(source.Code(code), helpers.config, report.Json))
  let assert [Reported(_, _, sites)] = form
  let assert [primary, frame] = sites
  assert ["primary", "frame"] == [primary.role, frame.role]
  // The caret is on the argument; the frame is on the body use that fixed the
  // parameter's type.
  assert [37, 40] == [primary.start, primary.end]
  assert [17, 28] == [frame.start, frame.end]
  // The frame names the type the position needs.
  assert string.contains(text, "\"detail\":\"needs Integer\"")
}

/// A batch stays a batch: the machine form carries every error the checker
/// found, in the order it found them.
pub fn a_check_batch_is_an_array_test() {
  let code =
    "let x = missing_one
missing_two(x)"
  let #(_, _, _, form) =
    machine_form(check.execute(source.Code(code), helpers.config, report.Json))
  let assert [first, second] = form
  let assert [first_site] = first.sites
  let assert [second_site] = second.sites
  assert #("check", "missing variable 'missing_one'")
    == #(first.stage, first.message)
  assert #("check", "missing variable 'missing_two'")
    == #(second.stage, second.message)
  // Each error names its own place in the file.
  assert [1, 2] == [first_site.line, second_site.line]
  assert [#(8, 19), #(20, 31)]
    == [
      #(first_site.start, first_site.end),
      #(second_site.start, second_site.end),
    ]
}

/// A syntax error is a diagnostic too: stage `parse`, the span of the bracket
/// that was left open, and the file it is in.
pub fn a_parse_failure_is_json_test() {
  let #(_, _, text, form) =
    machine_form(eval.execute(
      source.Code("let v = [1, 2"),
      helpers.config,
      report.Json,
    ))
  let assert [
    Reported("parse", message, [At("primary", "<inline>", 8, 9, "text", 1, 9)]),
  ] = form
  assert string.contains(message, "unclosed list")
  assert string.contains(message, "opened at position 8")
  assert string.contains(
    text,
    "\"hint\":\"every `[` must be closed with a `]`\"",
  )
}

/// A file is named by the report: the diagnostic the parser raised knows
/// offsets, whoever read the file gives it a label.
pub fn a_parse_failure_names_the_file_test() {
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files([#("/broken.eyg", "let v = [1, 2\n")])
  let assert #(sandbox.Returned(return), sandbox) =
    eval.execute(source.File("/broken.eyg"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  assert Ok(1) == return
  let assert [text] = sandbox.stderr
  let assert Ok([
    Reported("parse", _, [At(_, "/broken.eyg", 8, 9, "text", 1, 9)]),
  ]) = json.parse(text, decode.list(reported()))
}

/// A runtime failure: stage `run`, and the caret column of the construct that
/// failed, in character geometry rather than bytes.
pub fn a_runtime_failure_is_json_test() {
  let #(_, _, _, form) =
    machine_form(eval.execute(
      source.Code("match 5 {}"),
      helpers.config,
      report.Json,
    ))
  let assert [
    Reported(
      "run",
      "no cases matched for: 5",
      [At("primary", "<inline>", 0, 10, "text", 1, 1)],
    ),
  ] = form
}

/// A failure deeper than the file the user ran keeps its whole trace: the
/// primary site is where the value broke, the frame rows are the calls that
/// reached it, each with the argument it was entered with.
pub fn a_runtime_trace_is_json_test() {
  let sandbox =
    sandbox.sandbox()
    |> sandbox.with_files([
      #(
        "/main.eyg",
        "let helper = import \"./helper.eyg\"
helper(42)
",
      ),
      #(
        "/helper.eyg",
        "let inner = (x) -> {
  perform Abort(\"bad value\")
}
inner
",
      ),
    ])
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.File("/main.eyg"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  assert Ok(1) == return
  let assert [text] = sandbox.stderr
  let assert Ok([
    Reported(
      "run",
      "Aborted with reason: \"bad value\"",
      [
        At("primary", "/helper.eyg", 23, 49, "text", 2, 3),
        At("frame", "/main.eyg", 35, 45, "text", 2, 1),
      ],
    ),
  ]) = json.parse(text, decode.list(reported()))
}

/// A boundary failure that only has words - reading a file, a hub call - is
/// still one diagnostic, with no position claimed.
pub fn words_encode_as_one_host_diagnostic_test() {
  let effect =
    report.write(
      report.words("error: could not read the file"),
      report.Json,
      fn(_) { system.Done(Ok(0)) },
    )
  let assert #(sandbox.Returned(return), sandbox) =
    effect |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == return
  let assert [text] = sandbox.stderr
  let assert Ok([Reported("host", "error: could not read the file", [])]) =
    json.parse(text, decode.list(reported()))
  assert string.contains(text, "\"hint\":null")
}

/// The pair the platform renders - an `error:` row and a `hint:` row - decodes
/// into the container's own fields: the message without the decoration, the
/// hint in a field of its own.
pub fn a_rendered_host_pair_decodes_into_its_fields_test() {
  let effect =
    report.write(
      report.words("error: no such file: /missing.eyg\nhint: check the path"),
      report.Json,
      fn(_) { system.Done(Ok(0)) },
    )
  let assert #(sandbox.Returned(return), sandbox) =
    effect |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == return
  let assert [text] = sandbox.stderr
  let assert Ok([Reported("host", "no such file: /missing.eyg", [])]) =
    json.parse(text, decode.list(reported()))
  assert string.contains(text, "\"hint\":\"check the path\"")
}

/// The decoding guard: words that happen to carry a hint-shaped row - a path
/// with a newline in it, a boundary's own multi-line words - are not decoded
/// into the wrong fields. The decode only accepts the shape the producer
/// renders, and the hint is its last line; anything else stays one message.
pub fn hint_shaped_words_that_are_not_a_pair_stay_one_message_test() {
  let words = "error: could not read \"a\nhint: not really\nb\nhint: also not"
  let effect =
    report.write(report.words(words), report.Json, fn(_) { system.Done(Ok(0)) })
  let assert #(sandbox.Returned(return), sandbox) =
    effect |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == return
  let assert [text] = sandbox.stderr
  let assert Ok([Reported("host", message, [])]) =
    json.parse(text, decode.list(reported()))
  // The hint-shaped rows never decoded: the whole text is one message.
  assert words == message
  assert string.contains(text, "\"hint\":null")
}

/// A `.eyg.json` document is text the reader can open, so a node read from it is
/// blamed at the bytes it was written with. The document carries no position; the
/// span is recovered from its layout, so a tool gets the failing node's own line,
/// column and byte span rather than the whole file or nothing.
pub fn a_json_document_blames_the_bytes_of_its_node_test() {
  let document =
    [
      "{",
      "  \"0\": \"l\",",
      "  \"l\": \"noop\",",
      "  \"v\": { \"0\": \"i\", \"v\": 1 },",
      "  \"t\": { \"0\": \"a\", \"f\": { \"0\": \"p\", \"l\": \"Log\" }, \"a\": { \"0\": \"s\", \"v\": \"x\" } }",
      "}",
    ]
    |> string.join("\n")
    <> "\n"
  let sandbox =
    sandbox.sandbox() |> sandbox.with_files([#("/program.eyg.json", document)])
  let assert #(sandbox.Returned(return), sandbox) =
    run.execute(source.File("/program.eyg.json"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  assert Ok(1) == return
  let assert [text] = sandbox.stderr
  let assert Ok([diagnostic]) = json.parse(text, decode.list(reported()))
  let assert [At("primary", "/program.eyg.json", start, end, "text", 5, 8)] =
    diagnostic.sites
  // The span is the apply node that failed - the object on line 5 - not the
  // document around it.
  assert #(65, 137) == #(start, end)
  assert string.contains(text, "unhandled effect")
}

/// The checker blames a node of a JSON document the same way: the offending
/// argument, not the file, with a real byte span and real line and column -
/// where the same term read from a hub body, text the tool does not hold, is
/// reported unmapped instead.
pub fn a_check_on_a_json_document_reports_a_position_test() {
  let document =
    [
      "{",
      "  \"0\": \"l\",",
      "  \"l\": \"noop\",",
      "  \"v\": { \"0\": \"i\", \"v\": 1 },",
      "  \"t\": { \"0\": \"a\", \"f\": { \"0\": \"b\", \"l\": \"int_add\" }, \"a\": { \"0\": \"s\", \"v\": \"x\" } }",
      "}",
    ]
    |> string.join("\n")
    <> "\n"
  let sandbox =
    sandbox.sandbox() |> sandbox.with_files([#("/program.eyg.json", document)])
  let assert #(sandbox.Returned(return), sandbox) =
    check.execute(source.File("/program.eyg.json"), helpers.config, report.Json)
    |> sandbox.run(sandbox)
  assert Ok(1) == return
  let assert [text] = sandbox.stderr
  let assert Ok([Reported("check", _, sites)]) =
    json.parse(text, decode.list(reported()))
  let assert [site, frame] = sites
  // The string node passed to `int_add`: bytes 117..139 of the document, which
  // sit on line 5 at character column 60.
  assert At("primary", "/program.eyg.json", 117, 139, "text", 5, 60) == site
  // The frame is the builtin whose parameter set the requirement, at the bytes
  // its own span indexes.
  assert At("frame", "/program.eyg.json", 82, 110, "text", 5, 25) == frame
}

/// A construct this runtime cannot compile is named by the stage that knows it,
/// at the bytes the reader typed: the whole `match 5 {}`, so a tool can point an
/// editor at the construct instead of reading a compiler crash (`E1`). And nothing
/// was emitted - standard output stays empty, so a tool that captured the
/// JavaScript gets an absent program rather than a half-built one.
pub fn a_compile_failure_names_the_construct_and_its_stage_test() {
  let #(return, stdout, _, form) =
    compile.execute(source.Code("match 5 {}"), helpers.config, report.Json)
    |> machine_form()
  assert Ok(1) == return
  assert stdout == []
  let assert [Reported("compile", message, [site])] = form
  assert message == "this match has no branch"
  assert At("primary", "<inline>", 0, 10, "text", 1, 1) == site
}

/// A site whose text the tool does not hold says so: the position is a label,
/// not a caret. This is a term whose text no reader holds - a body fetched from
/// a hub - where the span was thrown away by whoever wrote the file.
pub fn a_site_without_text_claims_no_line_test() {
  let failure =
    diagnostic.Diagnostic(
      severity: diagnostic.Error,
      stage: diagnostic.Run,
      message: "missing variable 'x'",
      cause: None,
      hint: None,
      sites: [
        diagnostic.Site(
          role: diagnostic.Primary,
          label: "a.eyg",
          code: "",
          span: #(0, 0),
          mapping: diagnostic.NoText,
          detail: None,
        ),
      ],
    )
  let text = json.to_string(diagnostic.to_json([failure]))
  let assert Ok([Reported("run", "missing variable 'x'", [site])]) =
    json.parse(text, decode.list(reported()))
  assert At("primary", "a.eyg", 0, 0, "no_text", 0, 0) == site
}

/// The encoding changes, the channel does not: the same failure under both
/// formats lands on standard error, exits 1, leaves standard output alone, and
/// says the same thing.
pub fn both_encodings_use_the_same_channel_test() {
  let input = source.Code("x")
  let assert #(sandbox.Returned(text_return), text_run) =
    check.execute(input, helpers.config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  let assert #(sandbox.Returned(json_return), json_run) =
    check.execute(input, helpers.config, report.Json)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(1) == text_return
  assert Ok(1) == json_return
  assert [] == text_run.stdout
  assert [] == json_run.stdout
  let assert [text] = text_run.stderr
  let assert [json_text] = json_run.stderr
  assert string.contains(text, "missing variable 'x'")
  assert string.contains(json_text, "missing variable 'x'")
  // The text form is what a reader sees, the machine form is decodable; a
  // tool is not left parsing prose.
  let assert Ok(decoded) = json.parse(json_text, decode.list(reported()))
  let assert [Reported("check", "missing variable 'x'", _)] = decoded
  assert string.starts_with(text, "error: missing variable 'x'")
}

/// A success is not a diagnostic: the machine form reports failures, and a
/// command that succeeds keeps writing what it produced to standard output.
pub fn a_success_is_not_a_diagnostic_test() {
  let assert #(sandbox.Returned(return), sandbox) =
    check.execute(source.Code("3"), helpers.config, report.Json)
    |> sandbox.run(sandbox.sandbox())
  assert Ok(0) == return
  assert ["Integer"] == sandbox.stdout
  assert [] == sandbox.stderr
}
