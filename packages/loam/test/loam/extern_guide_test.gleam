import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import eyg/interpreter/value as v
import eyg/ir/link as failure
import gleam/list
import gleam/string
import loam/link
import simplifile
import touch_grass/source

// The guides/extern.md examples, run.
//
// Every labeled ```eyg block in the guide is extracted here and driven through
// the real loader (loam/link), so the guide cannot drift from what the
// toolchain does: a block the test does not know, an example whose recorded
// output no longer holds, or a load that no longer refuses fails the suite.
// The guide's own convention: a block whose first line is `-- <label>` names
// its source; the recorded ```text block after a scenario is what must come
// out.

const guide_path = "../../guides/extern.md"

/// The label of the module the guide demonstrates.
const service_label = "service.eyg"

pub fn every_guide_block_is_known_and_pinned_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let labels = list.map(blocks, fn(pair) { pair.0 })
  // No block without a label, and no label the test does not drive: an
  // example nothing runs would rot in the guide unnoticed.
  let sorted = list.sort(labels, fn(a, b) { string.compare(a, b) })
  assert sorted
    == [
      "answer.clock",
      "answer.http",
      "mock.clock",
      "mock.http",
      "service.eyg",
    ]
}

pub fn the_guide_service_links_with_production_answers_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let service = labeled(blocks, service_label)
  let answers = [
    labeled_pair(blocks, "answer.http", "http"),
    labeled_pair(blocks, "answer.clock", "clock"),
  ]
  let assert Ok(filled) = link.plan(service, source.Inline, answers)
  let assert Ok(value) = expression.execute(filled, [])
  // The output the guide records for the production link.
  assert value == v.String("[t=9000] Welcome, ada")
  assert string.contains(guide, "[t=9000] Welcome, ada")
}

pub fn the_guide_service_links_with_mock_answers_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let service = labeled(blocks, service_label)
  let answers = [
    labeled_pair(blocks, "mock.http", "http"),
    labeled_pair(blocks, "mock.clock", "clock"),
  ]
  let assert Ok(filled) = link.plan(service, source.Inline, answers)
  let assert Ok(value) = expression.execute(filled, [])
  // The output the guide records for the test link.
  assert value == v.String("[t=0] MOCK ada")
  assert string.contains(guide, "[t=0] MOCK ada")
}

pub fn a_missing_answer_fails_the_load_with_the_guide_wording_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let service = labeled(blocks, service_label)
  // Only http is answered: coverage refuses the load, naming clock, before
  // any module code runs.
  let answers = [labeled_pair(blocks, "answer.http", "http")]
  let assert Error(link.Refused(f)) = link.plan(service, source.Inline, answers)
  assert f == failure.UndefinedSymbol("clock")
  let report = failure.report(f)
  assert report == "link error: undefined symbol: clock"
  assert string.contains(guide, report)
}

pub fn a_wrong_shaped_answer_fails_the_load_with_the_guide_wording_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let service = labeled(blocks, service_label)
  // clock is ascribed (Unit) -> Int and answered with a String source.
  let answers = [
    labeled_pair(blocks, "answer.http", "http"),
    #("clock", "\"noon\""),
  ]
  let assert Error(link.Refused(f)) = link.plan(service, source.Inline, answers)
  // C4: the refusal carries the answer's position - `"noon"` fails as a
  // whole, at 1:1 of the answer's own source.
  assert f == failure.ShapeMismatch("clock", "(Unit) -> Int", "a string", "1:1")
  let report = failure.report(f)
  assert string.contains(guide, report)
}

pub fn the_unfilled_service_module_fails_loudly_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let service = labeled(blocks, service_label)
  let assert Ok(module) = source.parse(service, source.Inline)
  // The guide's first scenario: run the module as it stands. The Vacant
  // binding refuses, with the wording the guide records.
  let assert Error(debug) = expression.execute(module, [])
  let #(reason, _, _, _) = debug
  assert simple_debug.describe(reason) == "tried to run a todo"
  let assert Ok(guide_text) = simplifile.read(guide_path)
  assert string.contains(guide_text, "tried to run a todo")
}

/// The guide's labeled blocks: every ```eyg fence whose first line is
/// `-- <label>`, with its source. A fence without the label is a malformed
/// example — the guide would carry source nothing pins.
fn guide_blocks(guide: String) -> List(#(String, String)) {
  do_guide_blocks(string.split(guide, "\n"), [])
}

fn do_guide_blocks(
  lines: List(String),
  acc: List(#(String, String)),
) -> List(#(String, String)) {
  case lines {
    [] -> list.reverse(acc)
    [line, ..rest] ->
      case string.trim(line) {
        "```eyg" -> {
          let #(block, rest) = until_fence(rest, [])
          case string.split(block, "\n") {
            [first, ..body] ->
              case string.starts_with(string.trim(first), "-- ") {
                True -> {
                  let label =
                    string.trim(string.slice(
                      string.trim(first),
                      3,
                      string.length(string.trim(first)),
                    ))
                  let content = string.join(list.append(body, [""]), "\n")
                  do_guide_blocks(rest, [#(label, content), ..acc])
                }
                False ->
                  panic as "the extern guide has a block without a `-- <label>` first line"
              }
            [] -> do_guide_blocks(rest, acc)
          }
        }
        _ -> do_guide_blocks(rest, acc)
      }
  }
}

/// Collects fence lines until the closing ``` and returns them joined.
fn until_fence(
  lines: List(String),
  acc: List(String),
) -> #(String, List(String)) {
  case lines {
    [] -> panic as "the extern guide has an unterminated ```eyg block"
    [line, ..rest] ->
      case string.trim(line) {
        "```" -> #(string.join(list.reverse(acc), "\n"), rest)
        _ -> until_fence(rest, [line, ..acc])
      }
  }
}

fn labeled(blocks: List(#(String, String)), label: String) -> String {
  case list.key_find(blocks, label) {
    Ok(source) -> source
    Error(Nil) ->
      panic as { "the extern guide lost the block `" <> label <> "`" }
  }
}

fn labeled_pair(
  blocks: List(#(String, String)),
  label: String,
  name: String,
) -> #(String, String) {
  #(name, labeled(blocks, label))
}
