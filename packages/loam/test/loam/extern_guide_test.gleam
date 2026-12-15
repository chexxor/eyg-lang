import eyg/hub/cache
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import eyg/ir/link as failure
import gleam/list
import gleam/string
import loam/execute
import loam/link
import loam/sandbox
import ogre/origin
import simplifile
import touch_grass/source

// The guides/extern.md examples, run.
//
// Every labeled ```eyg block in the guide is extracted here and driven
// through the real loader, so the guide cannot drift from what the
// toolchain does: a block the test does not know, an example whose recorded
// output no longer holds, or a load that no longer refuses fails the suite.
// The guide's own convention: a block whose first line is `-- <label>` names
// its source; the recorded ```text block after a scenario is what must come
// out.
//
// The guide's module prints its receipt, so the linked scenarios run the
// filled IR through loam's tracked path - the same one `eyg run` uses - and
// pin what reaches standard output, not a bare value. The unfilled scenario
// refuses at the Vacant binding before any effect is performed, so a pure
// evaluation pins it.

const guide_path = "../../guides/extern.md"

/// The label of the module the guide demonstrates.
const module_label = "checkout.eyg"

pub fn every_guide_block_is_known_and_pinned_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let labels = list.map(blocks, fn(pair) { pair.0 })
  // No block without a label, and no label the test does not drive: an
  // example nothing runs would rot in the guide unnoticed.
  let sorted = list.sort(labels, fn(a, b) { string.compare(a, b) })
  assert sorted
    == [
      "answer.charge",
      "answer.send_receipt",
      "checkout.eyg",
      "mock.charge",
      "mock.send_receipt",
    ]
}

/// Link the guide's module with `answers` and run the filled IR the way
/// `eyg run` does - through the ordinary tracked path - returning what it
/// wrote to standard output.
fn linked_stdout(guide: String, answers: List(#(String, String))) -> String {
  let blocks = guide_blocks(guide)
  let module = labeled(blocks, module_label)
  let assert Ok(filled) = link.plan(module, source.Inline, answers)
  // The module imports nothing, so the hub origin is never reached; the
  // state only carries it.
  let state = execute.State(origin.https("eyg.run"), cache.empty())
  let assert #(sandbox.Returned(#(result, _, _)), sandbox) =
    execute.block_tracked(filled, [], state)
    |> sandbox.run(sandbox.sandbox())
  let assert Ok(_) = result
  // Captured stdout is stored newest-first; the module emits one line.
  string.join(list.reverse(sandbox.stdout), "")
}

pub fn the_guide_checkout_links_with_production_answers_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let answers = [
    labeled_pair(blocks, "answer.charge", "charge"),
    labeled_pair(blocks, "answer.send_receipt", "send_receipt"),
  ]
  let output = linked_stdout(guide, answers)
  // The output the guide records for the production link.
  assert output == "[sent] Receipt for ada@example.com | AUTH-2500"
  assert string.contains(guide, output)
}

pub fn the_guide_checkout_links_with_mock_answers_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let answers = [
    labeled_pair(blocks, "mock.charge", "charge"),
    labeled_pair(blocks, "mock.send_receipt", "send_receipt"),
  ]
  let output = linked_stdout(guide, answers)
  // The output the guide records for the test link.
  assert output == "[captured] Receipt for ada@example.com | MOCK-2500"
  assert string.contains(guide, output)
}

pub fn a_missing_answer_fails_the_load_with_the_guide_wording_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let module = labeled(blocks, module_label)
  // Only charge is answered: coverage refuses the load, naming
  // send_receipt, before any module code runs.
  let answers = [labeled_pair(blocks, "answer.charge", "charge")]
  let assert Error(link.Refused(f)) = link.plan(module, source.Inline, answers)
  assert f == failure.UndefinedSymbol("send_receipt")
  let report = failure.report(f)
  assert report == "link error: undefined symbol: send_receipt"
  assert string.contains(guide, report)
}

pub fn a_wrong_shaped_answer_fails_the_load_with_the_guide_wording_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let module = labeled(blocks, module_label)
  // charge is ascribed (Integer) -> String and answered with a String.
  let answers = [
    #("charge", "\"no charge\""),
    labeled_pair(blocks, "answer.send_receipt", "send_receipt"),
  ]
  let assert Error(link.Refused(f)) = link.plan(module, source.Inline, answers)
  // C4: the refusal carries the answer's position - `"no charge"` fails as
  // a whole, at 1:1 of the answer's own source.
  assert f
    == failure.ShapeMismatch("charge", "(Integer) -> String", "a string", "1:1")
  let report = failure.report(f)
  assert string.contains(guide, report)
}

pub fn the_unfilled_checkout_module_fails_loudly_test() {
  let assert Ok(guide) = simplifile.read(guide_path)
  let blocks = guide_blocks(guide)
  let module = labeled(blocks, module_label)
  // The guide's first scenario: run the module as it stands. The Vacant
  // binding refuses, with the wording the guide records.
  let assert Ok(parsed) = source.parse(module, source.Inline)
  let assert Error(debug) = expression.execute(parsed, [])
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
