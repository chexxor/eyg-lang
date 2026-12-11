// Runtime-layer snapshots of the error corpus.
//
// The same programs as the CLI corpus test, but this layer calls the renderer the
// runtime uses - `execute.render_error` - so the frame line, the excerpt line and
// the caret column are pinned where they are computed. The G entries are the
// geometry rule: byte offsets internally, characters only where the message is
// printed.
//
// Every program lives inline in this file and is echoed verbatim into its pin
// between `<<<` and `>>>` markers (a program whose last byte is not a newline
// shares its line with the closing marker), so each pin is self-contained for
// review and editing an input here fails its pin. The origin is the fixture
// label, so the frame names the file the user would run.
import birdie
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import loam/execute
import touch_grass/source

const c1 = "match 5 {}\n"

const c2 = "1(2)\n"

const c3 = "{}.nope\n"

const c4 = "perform Log(\"x\")\n"

const c5 = "!int_multiply(4503599627370496, 2)\n"

const c7a = "!int_add(1)(2)\n"

const g1 = "let x = \"ééééé\"\nlet y = 1\nu\n"

const g2 = "let x = \"😀😀\"\nu\n"

const g3 = "let x = \"👋👋→→→→\"\n\nlet c = 1\n\nunused_value\n"

/// The origin the frame label should show. `origin_label` strips the cwd prefix, so
/// pairing the synthetic host with this cwd gives a stable, readable frame.
const origin_dir = "/corpus"

/// The input echoed into the pin: the source verbatim between `<<<` and `>>>`.
fn input_block(label: String, source: String) -> String {
  "input " <> label <> ":\n<<<\n" <> source <> ">>>"
}

/// Run a program and render the failure the way `eyg run` and `eyg eval` do.
fn snap_fixture(id: String, code: String) -> String {
  let assert Ok(node) =
    source.parse_input(code, source.File(origin_dir <> "/" <> id))
  let assert Error(#(reason, location, _env, k)) = expression.execute(node, [])
  input_block(id, code)
  <> "\n"
  <> execute.render_error(reason, location, k, origin_dir)
}

fn snap_text_only(code: String) -> String {
  let assert Ok(node) = source.parse_input(code, source.Code(code))
  let assert Error(#(reason, location, _env, k)) = expression.execute(node, [])
  input_block("G1.multiline_multibyte.eyg", code)
  <> "\n"
  <> execute.render_error(reason, location, k, "")
}

pub fn corpus_c1_no_case_matched_test() {
  snap_fixture("C1.eyg", c1) |> birdie.snap(title: "corpus C1 no case matched")
}

pub fn corpus_c2_not_a_function_test() {
  snap_fixture("C2.eyg", c2) |> birdie.snap(title: "corpus C2 not a function")
}

pub fn corpus_c3_missing_record_field_test() {
  snap_fixture("C3.eyg", c3)
  |> birdie.snap(title: "corpus C3 missing record field")
}

pub fn corpus_c4_unhandled_effect_test() {
  snap_fixture("C4.eyg", c4) |> birdie.snap(title: "corpus C4 unhandled effect")
}

pub fn corpus_c5_integer_out_of_range_test() {
  snap_fixture("C5.eyg", c5)
  |> birdie.snap(title: "corpus C5 integer out of range")
}

/// SILENT: a partially applied builtin applied to a second value reports nothing, so
/// this entry is pinned by its *absence* - there is no failure to render. The snapshot
/// is the value the program quietly produces.
pub fn corpus_c7a_silent_partial_test() {
  let assert Ok(node) = source.parse_input(c7a, source.Code(c7a))
  let assert Ok(value) = expression.execute(node, [])
  let pinned =
    input_block("C7a.eyg", c7a) <> "\n" <> simple_debug.inspect(value)
  pinned
  |> birdie.snap(title: "corpus C7a silent partial application")
}

/// Five 2-byte characters before the failure. This fixture is the geometry case:
/// counting the line of a byte offset by characters used to put the frame on line 4
/// while the excerpt under it showed line 3.
pub fn corpus_g1_frame_and_excerpt_agree_test() {
  frame_and_excerpt_lines_agree("G1.multiline_multibyte.eyg", g1)
  snap_fixture("G1.multiline_multibyte.eyg", g1)
  |> birdie.snap(title: "corpus G1 frame and excerpt agree")
}

/// Two 4-byte characters before the failure: same rule, different byte width.
pub fn corpus_g2_frame_and_excerpt_agree_test() {
  frame_and_excerpt_lines_agree("G2.four_byte_multibyte.eyg", g2)
  snap_fixture("G2.four_byte_multibyte.eyg", g2)
  |> birdie.snap(title: "corpus G2 four byte frame and excerpt agree")
}

/// A mix of 4-byte and 3-byte characters: the byte/character gap is the sum of both.
pub fn corpus_g3_frame_and_excerpt_agree_test() {
  frame_and_excerpt_lines_agree("G3.heavy_multibyte.eyg", g3)
  snap_fixture("G3.heavy_multibyte.eyg", g3)
  |> birdie.snap(title: "corpus G3 heavy multibyte frame and excerpt agree")
}

/// The contract behind the G snapshots, stated rather than only pictured: the line
/// number in the `→ in file:line` header is the line number of the source row printed
/// under it. Byte offsets in, characters only at print time.
fn frame_and_excerpt_lines_agree(id: String, code: String) -> Nil {
  let #(frame, excerpt) =
    frame_and_following(string.split(snap_fixture(id, code), "\n"))
  let assert Ok(frame_line) =
    frame |> string.split(":") |> list.last |> result.unwrap("") |> int.parse
  let assert Ok(excerpt_line) =
    excerpt
    |> string.split("|")
    |> list.first
    |> result.unwrap("")
    |> string.trim
    |> int.parse
  assert frame_line == excerpt_line
}

/// The frame header and the source row drawn under it, found by their shape rather
/// than by a fixed line index.
fn frame_and_following(lines: List(String)) -> #(String, String) {
  case lines {
    [first, second, ..rest] ->
      case string.starts_with(first, "→ in ") {
        True -> #(first, second)
        False -> frame_and_following([second, ..rest])
      }
    _ -> panic as "no frame header in the rendered error"
  }
}

/// The same program through the inline-code origin, which is where the frame label is
/// omitted and only the excerpt is printed.
pub fn corpus_g1_inline_origin_test() {
  snap_text_only(g1) |> birdie.snap(title: "corpus G1 inline origin")
}
