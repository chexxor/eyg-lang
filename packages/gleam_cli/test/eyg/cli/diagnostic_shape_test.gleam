// The one shape, four vocabularies.
//
// Each stage builds the same container from its own reason type and its own
// words, and `diagnostic.render` is the only thing that turns it back into text.
// The corpus snapshots show this in command output; this one shows the four
// containers side by side so a change to the shape or the renderer is visible in
// one place.
import birdie
import eyg/analysis/inference/levels_j/contextual as infer
import eyg/analysis/type_/binding/debug
import eyg/analysis/type_/binding/error
import eyg/cli/diagnostics
import eyg/interpreter/expression
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/diagnostic
import gleam/list
import gleam/option.{None}
import gleam/string
import loam/execute
import touch_grass/source

const origin_dir = "/corpus"

/// The code as a checked program would see it: every node annotated with the
/// file and span it came from.
fn located(code: String, file: String) -> ir.Node(source.Location) {
  let assert Ok(node) =
    source.parse_input(code, source.File(origin_dir <> "/" <> file))
  node
}

pub fn four_vocabularies_one_renderer_test() {
  // Parse: the reason carries the bytes; the stage has no file to name.
  let broken = "[1, 2"
  let assert Error(reason) = parser.all_from_string(broken)
  let from_parse = parser.from_reason(reason, broken)

  // Check: the checker's report, position and context and all.
  let node = located("missing_thing", "B1.eyg")
  let from_check =
    diagnostics.from_analysis(
      [
        infer.Report(
          node: node.1,
          reason: error.MissingVariable(label: "missing_thing", candidates: []),
          context: debug.no_context(),
          origin: None,
        ),
      ],
      origin_dir,
    )

  // Run: a real failure, with the frame the reader has to fix marked.
  let run_node = located("match 5 {}", "C1.eyg")
  let assert Error(#(reason, location, _env, stack)) =
    expression.execute(run_node, [])
  let from_run = execute.diagnose(reason, location, stack, origin_dir)

  // The editor's vocabulary: a reason with a node path and no span.
  let from_editor = diagnostics.from_reason(error.MissingRow("Log"))

  list.flatten([
    list.wrap(from_parse),
    from_check,
    list.wrap(from_run),
    list.wrap(from_editor),
  ])
  |> diagnostic.render
  |> string.trim
  |> birdie.snap(title: "four vocabularies one renderer")
}
