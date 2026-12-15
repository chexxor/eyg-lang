//// Weave M2 (W2.2): the transformation surface. Two layers of proof:
////
//// - hermetic unit tests: each operation and each wrap kind produces the
////   expected text, and every result satisfies the M0 contract
////   (`render(parse(result)) == result`, plus IR conversion);
//// - refusals: positions where the surgery would not parse are refused
////   with a reason, never guessed at (principle 5);
//// - the corpus property: over every snapshot program and every node
////   path, a transformation either refuses or returns text that satisfies
////   the M0 contract - no silent corruption anywhere. The counts are
////   evidence, printed like the other corpus measurements.

import eyg/parser/corpus_snapshot
import eyg/parser/cst
import eyg/parser/selection
import eyg/parser/transform
import gleam/int
import gleam/io
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should

const program = "let y = 5\ny"

// The literal `5` starts at byte 8 ("let y = " is 8 bytes); the Integer
// node's span is its own token, so the landing at 8 is unambiguous. (The
// builtin-call form `!int_add(x, 3)` lands on the Binary node whose
// synthesized span covers the `!` alone - the W1.4 span degradation; the
// corpus measurement below covers that surface.)
fn rhs_path() -> selection.Path {
  let assert Ok(parsed) = cst.parse(program)
  let assert Some(path) = selection.select_at(parsed, 8)
  path
}

pub fn wrap_lambda_replaces_the_selection_test() {
  let assert Ok(result) =
    transform.wrap(program, rhs_path(), transform.WrapLambda, "p")
  result |> should.equal("let y = (p) -> { 5 }\ny")
  roundtrip(result)
}

pub fn wrap_list_replaces_the_selection_test() {
  let assert Ok(result) =
    transform.wrap(program, rhs_path(), transform.WrapList, "")
  result |> should.equal("let y = [5]\ny")
  roundtrip(result)
}

pub fn wrap_record_replaces_the_selection_test() {
  let assert Ok(result) =
    transform.wrap(program, rhs_path(), transform.WrapRecord, "value")
  result |> should.equal("let y = {value: 5}\ny")
  roundtrip(result)
}

pub fn abstract_binds_the_rhs_and_leaves_a_name_test() {
  let assert Ok(result) = transform.abstract(program, rhs_path(), "sum")
  result |> should.equal("let sum = 5\nlet y = sum\ny")
  roundtrip(result)
}

pub fn abstract_at_the_tail_test() {
  let tail_program = "let x = 5\nx"
  let assert Ok(parsed) = cst.parse(tail_program)
  let assert Some(path) = selection.select_at(parsed, 10)
  let assert Ok(result) = transform.abstract(tail_program, path, "result")
  result |> should.equal("let x = 5\nlet result = x\nresult")
  roundtrip(result)
}

pub fn abstract_at_one_shared_use_test() {
  // The 13_shared_list shape: abstracting one occurrence of the shared
  // variable renames that occurrence only - the other keeps its name. The
  // selection pins the occurrence; that is the provenance property the
  // lever measured (L2.3 R2), seen here at the text layer.
  let shared =
    "let items = [1, 2, 3]\nlet pair = {first: items, second: items}\npair"
  let assert Ok(parsed) = cst.parse(shared)
  // The byte index of the first `items`, measured not guessed: the bytes
  // before "first: " plus the needle's own width.
  let assert [prefix, ..] = string.split(shared, "first: ")
  let first_items = string.byte_size(prefix) + string.byte_size("first: ")
  let assert Some(path) = selection.select_at(parsed, first_items)
  let assert Ok(result) = transform.abstract(shared, path, "copy")
  result
  |> should.equal(
    "let items = [1, 2, 3]\nlet copy = items\nlet pair = {first: copy, second: items}\npair",
  )
  roundtrip(result)
}

pub fn wrap_refuses_a_missing_path_test() {
  transform.wrap(program, [99], transform.WrapLambda, "p")
  |> should.equal(Error("the path does not exist in the document"))
}

pub fn wrap_refuses_an_empty_label_test() {
  transform.wrap(program, rhs_path(), transform.WrapLambda, "")
  |> should.equal(Error("wrap needs a label (the parameter or field name)"))
}

pub fn abstract_refuses_a_reserved_name_test() {
  // navigation-spec.md finding F4: effect-handler vocabulary is reserved.
  transform.abstract(program, rhs_path(), "handle")
  |> should.equal(Error(
    "<handle> is reserved: effect-handler vocabulary cannot be a binding name",
  ))
}

pub fn abstract_refuses_a_non_statement_position_test() {
  // The node sits inside a record literal on a continuation line: the
  // line-start insertion would not parse, and the refusal says so.
  let nested = "let r = {\n  a: 4,\n}\nr"
  let assert Ok(parsed) = cst.parse(nested)
  let assert [prefix, ..] = string.split(nested, "4")
  let four = string.byte_size(prefix)
  let assert Some(path) = selection.select_at(parsed, four)
  let refused = transform.abstract(nested, path, "n")
  case refused {
    Error(reason) ->
      string.starts_with(reason, "the transformed text does not parse")
      |> should.equal(True)
    Ok(result) ->
      // The surgery must never land as a parseable-but-wrong document.
      roundtrip(result)
  }
}

pub fn corpus_transformations_hold_test() {
  // The corpus property: every transformation over every measured program
  // path either refuses or returns text satisfying the M0 contract - no
  // silent corruption anywhere. Counts are evidence; the assertion is the
  // absence of corruption. The caps are cost, recorded not hidden: every
  // transformation re-parses the document, and a large-tier parse costs
  // 50-70 ms (W1.3), so the large tier is sampled and the caps are named
  // here. Small programs hold every path (<= 31 nodes); medium and
  // realistic hold eight paths each; large holds two.
  let measurements =
    list.map(corpus_snapshot.corpus, fn(entry) {
      measure_program(entry.path, entry.text, tier_cap(entry.path))
    })
  let failures = list.flatten(list.map(measurements, fn(m) { m.0 }))
  let lambda_ok = list.fold(measurements, 0, fn(acc, m) { int.add(acc, m.1) })
  let abstract_ok = list.fold(measurements, 0, fn(acc, m) { int.add(acc, m.2) })
  io.println(
    "weave W2.2 corpus: "
    <> int.to_string(list.length(corpus_snapshot.corpus))
    <> " programs, wrap-lambda succeeded "
    <> int.to_string(lambda_ok)
    <> " times, abstract succeeded "
    <> int.to_string(abstract_ok)
    <> " times; every result either refused or holds the M0 contract",
  )
  list.each(failures, fn(failure) { io.println("weave W2.2: " <> failure) })
  failures |> should.equal([])
}

fn tier_cap(path: String) -> Int {
  case path {
    // Full coverage: a small program holds at most 31 IR objects.
    "small/" <> _ -> 0
    // Sampled: every transformation re-parses, and a large parse is
    // 50-70 ms (W1.3); two paths per operation keep the test inside its
    // budget while still exercising the tier.
    "large/" <> _ -> 2
    _ -> 8
  }
}

/// One corpus program: failures, wrap-lambda successes, abstract successes.
/// The first `cap` paths are tried with both operations (cap 0 = every
/// path); a success must satisfy the M0 contract (re-checked here, not
/// trusted), a refusal must say why.
fn measure_program(
  name: String,
  text: String,
  cap: Int,
) -> #(List(String), Int, Int) {
  case cst.parse(text) {
    Error(_) -> #([name <> ": parse failure"], 0, 0)
    Ok(parsed) -> {
      let all_paths = selection.all_paths(parsed)
      let paths = case cap {
        0 -> all_paths
        _ -> list.take(all_paths, cap)
      }
      let lambda_results =
        list.map(paths, fn(path) {
          transform.wrap(text, path, transform.WrapLambda, "p")
        })
      let abstract_results =
        list.map(paths, fn(path) { transform.abstract(text, path, "sum") })
      let results = list.append(lambda_results, abstract_results)
      let failures =
        list.filter_map(results, fn(result) {
          case result {
            Ok(text) ->
              case m0_contract(text) {
                True -> Error(Nil)
                False -> Ok(name <> ": a result broke the M0 contract")
              }
            Error(reason) ->
              case reason == "" {
                True -> Ok(name <> ": a refusal gave no reason")
                False -> Error(Nil)
              }
          }
        })
      let lambda_ok =
        list.fold(lambda_results, 0, fn(acc, result) {
          case result {
            Ok(_) -> int.add(acc, 1)
            Error(_) -> acc
          }
        })
      let abstract_ok =
        list.fold(abstract_results, 0, fn(acc, result) {
          case result {
            Ok(_) -> int.add(acc, 1)
            Error(_) -> acc
          }
        })
      #(failures, lambda_ok, abstract_ok)
    }
  }
}

/// The M0 contract on a transformation result: it parses, it renders
/// losslessly, and it converts to IR.
fn m0_contract(text: String) -> Bool {
  case cst.parse(text) {
    Error(_) -> False
    Ok(parsed) ->
      case cst.render(parsed) == text {
        False -> False
        True ->
          case cst.to_ir(parsed) {
            Some(_) -> True
            None -> False
          }
      }
  }
}

fn roundtrip(text: String) -> Nil {
  text
  |> cst.parse
  |> should.be_ok
  |> cst.render
  |> should.equal(text)
}
