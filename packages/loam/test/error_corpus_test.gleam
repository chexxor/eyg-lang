// Runtime-layer snapshots of the error corpus.
//
// Same fixtures as the CLI corpus test, but this layer calls the renderer the runtime
// uses - `execute.render_error` - so the frame line, the excerpt line and the caret
// column are pinned where they are computed. The frame/excerpt disagreement in the G
// entries is what this layer exists to catch.
//
// The origin is the fixture path, so the frame names the file the user would run; the
// code comes from the fixture on disk, so the snapshot is the corpus, not an echo of
// this file.
import birdie
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import loam/execute
import simplifile
import touch_grass/source

const fixtures_dir = "../../spec/error_corpus/fixtures"

fn read_fixture(id: String) -> String {
  let path = fixtures_dir <> "/" <> id
  case simplifile.read(path) {
    Ok(contents) -> contents
    Error(err) -> {
      let message =
        "missing corpus fixture "
        <> path
        <> ": "
        <> simplifile.describe_error(err)
      panic as message
    }
  }
}

/// The origin the frame label should show. `origin_label` strips the cwd prefix, so
/// pairing the synthetic host with this cwd gives a stable, readable frame.
const origin_dir = "/corpus"

/// Run a fixture and render the failure the way `eyg run` and `eyg eval` do.
fn snap_fixture(id: String) -> String {
  let code = read_fixture(id)
  let assert Ok(node) =
    source.parse_input(code, source.File(origin_dir <> "/" <> id))
  let assert Error(#(reason, location, _env, k)) = expression.execute(node, [])
  execute.render_error(reason, location, k, origin_dir)
}

fn snap_text_only(id: String) -> String {
  let code = read_fixture(id)
  let assert Ok(node) = source.parse_input(code, source.Code(code))
  let assert Error(#(reason, location, _env, k)) = expression.execute(node, [])
  execute.render_error(reason, location, k, "")
}

pub fn corpus_c1_no_case_matched_test() {
  snap_fixture("C1.eyg") |> birdie.snap(title: "corpus C1 no case matched")
}

pub fn corpus_c2_not_a_function_test() {
  snap_fixture("C2.eyg") |> birdie.snap(title: "corpus C2 not a function")
}

pub fn corpus_c3_missing_record_field_test() {
  snap_fixture("C3.eyg") |> birdie.snap(title: "corpus C3 missing record field")
}

pub fn corpus_c4_unhandled_effect_test() {
  snap_fixture("C4.eyg") |> birdie.snap(title: "corpus C4 unhandled effect")
}

pub fn corpus_c5_integer_out_of_range_test() {
  snap_fixture("C5.eyg") |> birdie.snap(title: "corpus C5 integer out of range")
}

/// SILENT: a partially applied builtin applied to a second value reports nothing, so
/// this entry is pinned by its *absence* - there is no failure to render. The snapshot
/// is the value the program quietly produces.
pub fn corpus_c7a_silent_partial_test() {
  let code = read_fixture("C7a.eyg")
  let assert Ok(node) = source.parse_input(code, source.Code(code))
  let assert Ok(value) = expression.execute(node, [])
  simple_debug.inspect(value)
  |> birdie.snap(title: "corpus C7a silent partial application")
}

/// Five 2-byte characters before the failure: the frame line and the excerpt line
/// disagree, and the frame is the one that is wrong.
pub fn corpus_g1_frame_line_drift_test() {
  snap_fixture("G1.multiline_multibyte.eyg")
  |> birdie.snap(title: "corpus G1 multibyte frame line drift")
}

/// Two 4-byte characters before the failure: same drift, different width.
pub fn corpus_g2_frame_line_drift_test() {
  snap_fixture("G2.four_byte_multibyte.eyg")
  |> birdie.snap(title: "corpus G2 four byte frame line drift")
}

/// A mix of 4-byte and 3-byte characters: the drift is the sum of both.
pub fn corpus_g3_frame_line_drift_test() {
  snap_fixture("G3.heavy_multibyte.eyg")
  |> birdie.snap(title: "corpus G3 heavy multibyte frame line drift")
}

/// The same program through the inline-code origin, which is where the frame label is
/// omitted and only the excerpt is printed.
pub fn corpus_g1_inline_origin_test() {
  snap_text_only("G1.multiline_multibyte.eyg")
  |> birdie.snap(title: "corpus G1 inline origin")
}
