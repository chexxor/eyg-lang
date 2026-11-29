// The assertions about the corpus cases: what the pass decides on each of them, and that no
// case leans on a constructor, reference or reason the Lean mirror does not model. The
// canonical text each case produces is printed by `corpus_harness`, not here, so the suite
// stays readable.

import eyg/analysis/class_/corpus_harness as h
import gleam/list
import gleam/string
import gleeunit/should

// ------------------------------------------------------------------- the checks

/// The pass's own behaviour on every corpus case, pinned in the package's own suite.
pub fn corpus_reports_match_their_expectations_test() {
  list.each(h.cases(), fn(spec) {
    should.equal(h.report_kind(h.run(spec)), spec.expect)
  })
}

/// No case may lean on an IR constructor, reference or reason the mirror does not model.
pub fn corpus_records_stay_inside_the_mirror_test() {
  list.each(h.cases(), fn(spec) {
    let text =
      list.append(h.record(h.run(spec)), [h.body(h.run(spec))])
      |> string.join("\n")
    should.equal(string.contains(text, "UNSUPPORTED"), False)
  })
}

/// Every report kind the pass can produce from a real program appears in the corpus.
/// `Malformed` is absent because the pass cannot reach it while `contextual` keeps its
/// node-for-node shape, which that module asserts with `strict_zip`.
pub fn corpus_covers_every_reachable_report_test() {
  let kinds =
    h.cases()
    |> list.map(fn(spec) { spec.expect })
    |> list.unique
    |> list.sort(string.compare)
  should.equal(kinds, [
    "ambiguous", "class_ill_formed", "class_mismatch", "missing", "not_a_member",
    "ok", "undetermined", "unresolved",
  ])
}

/// The corpus is at least twelve cases, which is where the report-kind coverage stops
/// being an accident of whatever programs were handy.
pub fn corpus_has_enough_cases_test() {
  should.equal(list.length(h.cases()) >= 12, True)
}
