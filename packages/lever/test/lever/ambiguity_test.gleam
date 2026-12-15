import gleam/list
import gleeunit/should
import lever/ambiguity
import lever/handle
import lever/provenance
import lever/run

// L2.3 (lever.md): the source's lever M2 signal - "How often is the naive
// edit ambiguous? Log a rate." The measurement is empirical: every candidate
// single-node replacement at a traced path is applied, the edited program is
// re-traced, and the gesture's structural route is walked to its leaf
// (lever/ambiguity.gleam). No chooser UI - that is M3; the rate is the
// finding.
//
// Two surfaces are measured:
//
// - the corpus: the five programs below are the WHOLE editable corpus
//   surface (13 and 14 joined at the L2.1 ruling - PLAN.md D7 - to give the
//   list-element and constant lenses a demonstrable home, with 13 carrying
//   the shared use the L2.3 finding asked for). 09_hole is refused by the
//   tracer (a hole has no value); every other corpus program uses builtins,
//   imports or externs and falls through to the freshness gate (L1.5).
//   03_identity's lambda application traces to Computed, so it freezes
//   (L1.4) and offers no gesture at all.
// - designed probes: the ambiguity phenomena the tracer can produce (shared
//   let-bound use, duplicated values), which the corpus did not contain
//   before D7. The L2.3 finding recorded in lever.md: without 13 and 14 the
//   corpus surface was too thin to measure the rate on alone.

fn report_of(src: String) -> ambiguity.Report {
  let assert Ok(node) = run.source_to_node(src)
  let assert Ok(traced) = provenance.trace_program(node)
  ambiguity.measure(node, handle.from_traced(traced))
}

// Copied from editors/corpus/small/ (trailing newline omitted).
const corpus_03_identity =
  "// small 03: identity lambda and application.\nlet identity = (x) -> { x }\nlet applied = identity(42)\napplied"

const corpus_04_record =
  "// small 04: record literal and field access.\nlet person = {name: \"Alice\", age: 30}\nlet name = person.name\n{name}"

const corpus_10_destructure =
  "// small 10: record destructuring in let.\nlet person = {name: \"Bob\", age: 25, admin: True({})}\nlet {name, age} = person\n{name}"

// Added at the L2.1 ruling (PLAN.md D7): the demo programs for the
// list-element and constant lenses. 13 carries the shared use the L2.3
// finding asked for: one let-bound list feeding two record fields, so every
// element position is scope-ambiguous (one patch, both lists).
const corpus_13_shared_list =
  "// small 13: one let-bound list, two record fields - shared use (L2.3).\nlet items = [1, 2, 3]\nlet pair = {first: items, second: items}\npair"

const corpus_14_numeric_record =
  "// small 14: numeric record fields - constant lens targets (L2.2).\nlet point = {x: 3, y: 4}\npoint"

pub fn corpus_03_identity_offers_no_gestures_test() {
  // The identity application's result is Computed: the tracer does not
  // reconstruct provenance through a lambda body, the canvas freezes it.
  report_of(corpus_03_identity)
  |> should.equal(ambiguity.Report(
    gestures: 0,
    pinned: 0,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 0,
    duplicated: 0,
  ))
}

pub fn corpus_04_record_pins_its_gesture_test() {
  // One editable leaf ("Alice"); the re-trace check proves no other traced
  // path satisfies the gesture: provenance pins the edit.
  report_of(corpus_04_record)
  |> should.equal(ambiguity.Report(
    gestures: 1,
    pinned: 1,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 0,
    duplicated: 0,
  ))
}

pub fn corpus_10_destructure_pins_its_gesture_test() {
  report_of(corpus_10_destructure)
  |> should.equal(ambiguity.Report(
    gestures: 1,
    pinned: 1,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 0,
    duplicated: 0,
  ))
}

pub fn shared_let_use_is_scope_ambiguous_test() {
  // Two positions, one provenance path: the naive edit patches the shared
  // definition, changing both. The gesture cannot say "only this one" - the
  // M3 chooser's "apply to all occurrences" question, without a chooser.
  report_of("let x = 5\nlet pair = {a: x, b: x}\npair")
  |> should.equal(ambiguity.Report(
    gestures: 2,
    pinned: 2,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 2,
    duplicated: 0,
  ))
}

pub fn shared_plus_independent_test() {
  // The shared pair and one independent field: only the two shared positions
  // are scope-ambiguous.
  report_of("let x = 5\nlet pair = {a: x, b: x, c: 7}\npair")
  |> should.equal(ambiguity.Report(
    gestures: 3,
    pinned: 3,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 2,
    duplicated: 0,
  ))
}

pub fn duplicated_literals_are_value_ambiguous_test() {
  // Distinct paths, one value: per-position gestures are pinned, but the
  // value "5" shows twice - a value-based reading multiplies (M3 surface).
  report_of("let pair = {a: 5, b: 5}\npair")
  |> should.equal(ambiguity.Report(
    gestures: 2,
    pinned: 2,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 0,
    duplicated: 1,
  ))
}

pub fn duplicated_elements_test() {
  report_of("let xs = [1, 2, 2]\nxs")
  |> should.equal(ambiguity.Report(
    gestures: 3,
    pinned: 3,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 0,
    duplicated: 1,
  ))
}

pub fn let_chain_sharing_test() {
  // `let y = x` binds y to x's traced value: both fields inherit the same
  // path, two hops away from the definition.
  report_of("let x = 5\nlet y = x\nlet pair = {a: y, b: x}\npair")
  |> should.equal(ambiguity.Report(
    gestures: 2,
    pinned: 2,
    multi_edit_ambiguous: 0,
    scope_ambiguous: 2,
    duplicated: 0,
  ))
}

pub fn corpus_13_shared_list_is_scope_ambiguous_test() {
  // Six positions, three provenance paths: every element of either list
  // patches the shared literal, changing both lists. The demo shows the M3
  // chooser's "apply to all occurrences" question without a chooser.
  report_of(corpus_13_shared_list)
  |> should.equal(
    ambiguity.Report(
      gestures: 6,
      pinned: 6,
      multi_edit_ambiguous: 0,
      scope_ambiguous: 6,
      duplicated: 0,
    ),
  )
}

pub fn corpus_14_numeric_record_pins_its_gestures_test() {
  // Two numeric leaves, distinct paths: the constant lens's demo targets,
  // every gesture pinned.
  report_of(corpus_14_numeric_record)
  |> should.equal(
    ambiguity.Report(
      gestures: 2,
      pinned: 2,
      multi_edit_ambiguous: 0,
      scope_ambiguous: 0,
      duplicated: 0,
    ),
  )
}

pub fn invariant_pinned_plus_multi_is_gestures_test() {
  // The measurement's invariant: every gesture's own path always satisfies,
  // so every gesture is pinned or multi-edit-ambiguous - never unsatisfied.
  let reports = [
    report_of(corpus_03_identity),
    report_of(corpus_04_record),
    report_of(corpus_10_destructure),
    report_of(corpus_13_shared_list),
    report_of(corpus_14_numeric_record),
    report_of("let x = 5\nlet pair = {a: x, b: x}\npair"),
    report_of("let x = 5\nlet pair = {a: x, b: x, c: 7}\npair"),
    report_of("let pair = {a: 5, b: 5}\npair"),
    report_of("let xs = [1, 2, 2]\nxs"),
    report_of("let x = 5\nlet y = x\nlet pair = {a: y, b: x}\npair"),
  ]
  reports
  |> list.all(fn(report) {
    report.pinned + report.multi_edit_ambiguous == report.gestures
  })
  |> should.be_true
}
