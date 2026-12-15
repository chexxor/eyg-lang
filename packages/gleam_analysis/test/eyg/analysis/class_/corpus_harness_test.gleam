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

/// Each unifier probe's recorded expectation is what `unify_with_bindings` actually returns
/// for its inputs. This is the same kind of pin as the report-kind check above, one level
/// down: it holds the *unifier* to its behaviour, independent of the class pass.
pub fn unifier_probes_match_their_expectations_test() {
  list.each(h.probes(), fn(probe) {
    should.equal(h.probe_actual(probe), probe.expect)
  })
}

/// A probe may not lean on a reason the Lean mirror does not model, and its fixtures may not
/// contain a constructor the driver cannot parse.
pub fn unifier_probes_stay_inside_the_mirror_test() {
  list.each(h.probes(), fn(probe) {
    let text =
      list.append(h.probe_record(probe), [h.probe_line(probe)])
      |> string.join("\n")
    should.equal(string.contains(text, "UNSUPPORTED"), False)
  })
}

/// Every function of `type_/binding/unify.gleam` that the mirror models is pinned by at least
/// one probe: the worklist loop, the occurs-and-levels scan, the row rewrite, the effect
/// rewrite, and the re-resolution `unify_with_bindings` does before reporting a mismatch.
pub fn unifier_probes_cover_every_mirrored_unifier_function_test() {
  let pins =
    h.probes()
    |> list.map(fn(probe) { probe.pins })
    |> list.unique
    |> list.sort(string.compare)
  should.equal(pins, [
    "unify.gleam#do_occurs_and_levels",
    "unify.gleam#do_unify",
    "unify.gleam#rewrite_effect",
    "unify.gleam#rewrite_row",
    "unify.gleam#unify_with_bindings",
  ])
}

/// At least twenty probes and fifteen distinct arms, so the unifier coverage is a designed
/// set rather than a handful of convenient examples.
pub fn unifier_probes_have_enough_coverage_test() {
  let arms = h.probes() |> list.map(fn(probe) { probe.arm }) |> list.unique
  should.equal(list.length(h.probes()) >= 20, True)
  should.equal(list.length(arms) >= 15, True)
}

/// No two probes share an id: the fixture file name is the id, so a duplicate would silently
/// overwrite a fixture.
pub fn unifier_probe_ids_are_unique_test() {
  let ids = h.probes() |> list.map(fn(probe) { probe.id })
  should.equal(list.length(ids) == list.length(list.unique(ids)), True)
}
