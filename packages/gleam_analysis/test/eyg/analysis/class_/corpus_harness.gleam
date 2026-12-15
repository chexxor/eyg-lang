// The Gleam half of the differential corpus in `formal/lean/corpus/`.
//
// A case is an EYG program plus the class table, the reference table and the published
// instances that `class_/elaborate` eats. This module runs the real pass over every case
// and prints one line per case:
//
//   CORPUS <id> fp <first-pass data> res <what the pass decided>
//
// `formal/lean/Driver.lean` prints the same line for the same case, with the first-pass
// data read from `formal/lean/corpus/<id>.txt` instead of recomputed, because inference is
// not mirrored (obligation 9). `formal/lean/check_corpus.sh` runs both and compares. Two
// things follow from the text matching: the mirror's selection rules decide the same
// dictionary the pass does, and the recorded first pass is still the one `contextual`
// produces today - a stale fixture shows up as an `fp` mismatch, not as a silent lie.
//
// What it does not show is written in `formal/lean/corpus/README.md`: agreement here is
// evidence about the mirror over these inputs, not a proof that the Lean definitions match
// the Gleam functions.
//
// The fixtures themselves are the output of `record` below. To regenerate them after
// changing a case, print `record(one)` for every case from a temporary test, write the
// blocks to `formal/lean/corpus/<id>.txt`, and delete the temporary test: the records are
// long, and the package suite's output is read by people.

import eyg/analysis/class_/canonical
import eyg/analysis/class_/elaborate as e
import eyg/analysis/inference/levels_j/contextual as j
import eyg/analysis/type_/binding
import eyg/analysis/type_/binding/error
import eyg/analysis/type_/binding/unify
import eyg/analysis/type_/isomorphic as t
import eyg/ir/tree as ir
import eyg/parser
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import multiformats/cid/v1
import multiformats/hashes

pub type Case {
  Case(
    id: String,
    derived_from: String,
    expect: String,
    source: String,
    classes: List(canonical.Class),
    cid_types: List(#(Int, binding.Poly)),
    externals: List(e.External),
  )
}

pub type Outcome =
  Result(
    #(ir.Node(#(Int, Int)), List(e.Selection)),
    List(e.Failure(#(Int, Int))),
  )

pub type Run {
  Run(
    spec: Case,
    analysis: j.Analysis(#(Int, Int)),
    context: j.Context,
    references: dict.Dict(v1.Cid, binding.Poly),
    outcome: Outcome,
    // The same pass run again over what the first run returned. `none` when the first run
    // reported a failure, because then there is no rewritten program to feed back in.
    again: MaybeAgain,
  )
}

/// One re-elaboration: the inference pass over the rewritten program and the class pass'
/// decision on it. This is the data behind the `IDEM` line `table` prints.
pub type Again {
  Again(analysis: j.Analysis(#(Int, Int)), outcome: Outcome)
}

pub type MaybeAgain =
  Result(Again, Nil)

// ------------------------------------------------------------- the case table

const dictionary_int: String =
  "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {empty: 0, append: append_int}\n"

const call: String =
  "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid, 1, 2)"

/// `class monoid(a) { empty: a  append: (a, a) -> a }`, as `elaborate_test.gleam` builds it.
fn monoid() -> canonical.Class {
  canonical.Class(
    label: "monoid",
    parameter: 1,
    dictionary: t.Record(canonical.open_rows(
      [
        #("empty", t.Var(#(True, 1))),
        #(
          "append",
          t.Fun(
            t.Var(#(True, 1)),
            t.Empty,
            t.Fun(t.Var(#(True, 1)), t.Empty, t.Var(#(True, 1))),
          ),
        ),
      ],
      2,
    )),
  )
}

/// The same row with a parameter index that appears nowhere in it.
fn monoid_unused_parameter() -> canonical.Class {
  canonical.Class(
    label: "monoid",
    parameter: 5,
    dictionary: monoid().dictionary,
  )
}

/// The same row with the parameter index used as the row's own tail.
fn monoid_row_tail() -> canonical.Class {
  canonical.Class(
    label: "monoid",
    parameter: 2,
    dictionary: monoid().dictionary,
  )
}

/// A class table entry that is not a record row at all.
fn monoid_not_a_row() -> canonical.Class {
  canonical.Class(label: "monoid", parameter: 1, dictionary: t.Integer)
}

fn cid(index: Int) -> v1.Cid {
  v1.Cid(
    content_type: 297,
    content: hashes.Multihash(algorithm: hashes.Sha256, digest: <<
      0,
      0,
      0,
      index,
    >>),
  )
}

fn int_record() -> binding.Poly {
  t.Record(t.RowExtend(
    "empty",
    t.Integer,
    t.RowExtend(
      "append",
      t.Fun(t.Integer, t.Empty, t.Fun(t.Integer, t.Empty, t.Integer)),
      t.Empty,
    ),
  ))
}

/// The corpus cases. Each names the `elaborate_test.gleam` test its program and table come
/// from, and the report kind it must produce. Every report kind the pass can produce from a
/// real program appears at least once; `Malformed` is the one that cannot, because
/// `contextual` keeps the node-for-shape invariant it asserts with `strict_zip`.
pub fn cases() -> List(Case) {
  [
    Case(
      id: "selects-the-instance",
      derived_from: "selects_the_instance_test",
      expect: "ok",
      source: dictionary_int <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "missing",
      derived_from: "missing_test",
      expect: "missing",
      source: call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "exact-hides-blanket",
      derived_from: "an_exact_instance_hides_the_blanket_one_test",
      expect: "ok",
      source: dictionary_int
        <> "let monoid_any = {empty: \"zero\", append: (a, b) -> { a }}\n"
        <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "broken-exact-not-rescued",
      derived_from: "a_broken_exact_instance_is_not_rescued_by_the_blanket_test",
      expect: "not_a_member",
      source: "let first = (a, b) -> { a }\n"
        <> "let monoid_int = {empty: \"zero\", append: first}\n"
        <> "let monoid_any = {empty: 0, append: (a, b) -> { !int_add(a, b) }}\n"
        <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "not-a-member",
      derived_from: "not_a_member_test",
      expect: "not_a_member",
      source: "let first = (a, b) -> { a }\nlet monoid_int = {empty: \"zero\", append: first}\n"
        <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "class-mismatch",
      derived_from: "class_mismatch_test",
      expect: "class_mismatch",
      source: "let plus_one = (x) -> { !int_add(x, 1) }\nplus_one(monoid)",
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "undetermined",
      derived_from: "undetermined_test",
      expect: "undetermined",
      source: "let use_dict = (d, x) -> { x }\nuse_dict(monoid, 1)",
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "missing-field",
      derived_from: "missing_field_test",
      expect: "not_a_member",
      source: "let append_int = (a, b) -> { !int_add(a, b) }\nlet monoid_int = {append: append_int}\n"
        <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "wider-dictionary",
      derived_from: "wider_dictionary_test",
      expect: "ok",
      source: "let append_int = (a, b) -> { !int_add(a, b) }\n"
        <> "let monoid_int = {empty: 0, append: append_int, extra: 7}\n"
        <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "explicit-dictionary",
      derived_from: "explicit_dictionary_test",
      expect: "ok",
      source: dictionary_int
        <> "let sum_pair = (d, x, y) -> { d.append(x, y) }\nsum_pair(monoid_int, 1, 2)",
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "two-holes",
      derived_from: "two_holes_test",
      expect: "ok",
      source: dictionary_int
        <> "let pair_sum = (d, x, y) -> { d.append(x, y) }\npair_sum(monoid, pair_sum(monoid, 1, 2), 3)",
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "published-instance",
      derived_from: "a_published_instance_fills_a_hole_test",
      expect: "ok",
      source: call,
      classes: [monoid()],
      cid_types: [#(7, int_record())],
      externals: [e.External(name: "monoid_int", reference: ir.Content(cid(7)))],
    ),
    Case(
      id: "two-published-entries",
      derived_from: "two_published_entries_under_one_name_are_ambiguous_test",
      expect: "ambiguous",
      source: call,
      classes: [monoid()],
      cid_types: [#(7, int_record()), #(8, int_record())],
      externals: [
        e.External(name: "monoid_int", reference: ir.Content(cid(7))),
        e.External(name: "monoid_int", reference: ir.Content(cid(8))),
      ],
    ),
    Case(
      id: "class-ill-formed-unused-parameter",
      derived_from: "an_ill_formed_class_entry_is_reported_test",
      expect: "class_ill_formed",
      source: dictionary_int <> call,
      classes: [monoid_unused_parameter()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "class-ill-formed-parameter-is-row-tail",
      derived_from: "an_ill_formed_class_entry_is_reported_test",
      expect: "class_ill_formed",
      source: dictionary_int <> call,
      classes: [monoid_row_tail()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "class-ill-formed-not-a-record-row",
      derived_from: "an_ill_formed_class_entry_is_reported_test",
      expect: "class_ill_formed",
      source: dictionary_int <> call,
      classes: [monoid_not_a_row()],
      cid_types: [],
      externals: [],
    ),
    Case(
      id: "unresolved-second-pass",
      derived_from: "an_unrelated_type_error_is_still_reported_test",
      expect: "unresolved",
      source: "let bad = !int_add(\"a\", 1)\n" <> dictionary_int <> call,
      classes: [monoid()],
      cid_types: [],
      externals: [],
    ),
  ]
}

// ---------------------------------------------------------- the unifier probes
//
// `type_/binding/unify.gleam` is mirrored in `formal/lean/Theorems.lean` as `step`,
// `doUnifyF`, `occursF`, `rewriteRowF` and `rewriteEffectF`. The class corpus reaches the
// unifier only through the whole pass, so nothing in it says which arm of the worklist
// loop ran on which input. Each probe calls `unify_with_bindings` directly with a pair of
// types and a store, and prints one line:
//
//   UNI <id> lvl <level> store <store entries> t1 <type> t2 <type> res <outcome>
//
// `formal/lean/Driver.lean` reads the same inputs from
// `formal/lean/corpus/unify/<id>.txt` and prints the mirror's answer for them; the gate
// compares the two lines, re-derives each probe's recorded expectation, and checks the
// fixture on disk is the record this harness just generated. As with the class corpus this
// is agreement between two implementations over these inputs, not a theorem that the Lean
// definitions are the Gleam functions.
//
// A probe whose store does not hold an entry for a variable it mentions is deliberately
// left out: `do_occurs_and_levels`, `rewrite_row` and `resolve` panic there in Gleam
// (`let assert Ok(binding) = dict.get(bindings, i)`), so the mirror's written-out default
// for that case (obligation 6) cannot be pinned by running both sides. The `pins` field
// names the Gleam function each probe is about.
pub type Probe {
  Probe(
    id: String,
    pins: String,
    arm: String,
    expect: String,
    fuel: Int,
    level: Int,
    t1: binding.Mono,
    t2: binding.Mono,
    store: dict.Dict(Int, binding.Binding),
  )
}

fn var(index: Int) -> binding.Mono {
  t.Var(index)
}

fn fun(
  arg: binding.Mono,
  effect_: binding.Mono,
  result_: binding.Mono,
) -> binding.Mono {
  t.Fun(arg, effect_, result_)
}

fn row(label: String, field: binding.Mono, rest: binding.Mono) -> binding.Mono {
  t.RowExtend(label, field, rest)
}

fn effect(
  label: String,
  eff: #(binding.Mono, binding.Mono),
  rest: binding.Mono,
) -> binding.Mono {
  t.EffectExtend(label, eff, rest)
}

fn entries(
  list: List(#(Int, binding.Binding)),
) -> dict.Dict(Int, binding.Binding) {
  list.fold(list, dict.new(), fn(table, entry) {
    dict.insert(table, entry.0, entry.1)
  })
}

pub fn probes() -> List(Probe) {
  [
    Probe(
      id: "unify-identical-variable",
      pins: "unify.gleam#do_unify",
      arm: "identical-variable",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: var(0),
      store: entries([]),
    ),
    Probe(
      id: "unify-bind-unbound-variable",
      pins: "unify.gleam#do_unify",
      arm: "bind-an-unbound-variable",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: t.Integer,
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-two-unbound-variables",
      pins: "unify.gleam#do_unify",
      arm: "bind-two-unbound-variables",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: var(1),
      store: entries([#(0, binding.Unbound(1)), #(1, binding.Unbound(3))]),
    ),
    Probe(
      id: "unify-unwrap-bound-both-sides",
      pins: "unify.gleam#do_unify",
      arm: "unwrap-a-bound-variable-on-both-sides",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: var(1),
      store: entries([
        #(0, binding.Bound(t.Integer)),
        #(1, binding.Bound(t.Integer)),
      ]),
    ),
    Probe(
      id: "unify-occurs-clamps-level",
      pins: "unify.gleam#do_occurs_and_levels",
      arm: "occurs-check-clamps-a-younger-level",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: fun(var(1), t.Empty, var(1)),
      store: entries([#(0, binding.Unbound(1)), #(1, binding.Unbound(5))]),
    ),
    Probe(
      id: "unify-occurs-recursive",
      pins: "unify.gleam#do_occurs_and_levels",
      arm: "occurs-check-reports-a-recursive-type",
      expect: "recursive",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: fun(var(0), t.Empty, t.Integer),
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-occurs-follows-a-bound-variable",
      pins: "unify.gleam#do_occurs_and_levels",
      arm: "occurs-check-follows-a-bound-variable",
      expect: "recursive",
      fuel: 500,
      level: 1,
      t1: var(0),
      t2: t.List(var(1)),
      store: entries([
        #(0, binding.Unbound(1)),
        #(1, binding.Bound(t.List(var(0)))),
      ]),
    ),
    Probe(
      id: "unify-arrow-components",
      pins: "unify.gleam#do_unify",
      arm: "unify-a-function-componentwise",
      expect: "ok",
      fuel: 500,
      level: 2,
      t1: fun(t.Integer, t.Empty, t.Integer),
      t2: fun(var(0), var(1), var(2)),
      store: entries([
        #(0, binding.Unbound(2)),
        #(1, binding.Unbound(2)),
        #(2, binding.Unbound(2)),
      ]),
    ),
    Probe(
      id: "unify-list-element",
      pins: "unify.gleam#do_unify",
      arm: "unify-a-list-element",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: t.List(t.Integer),
      t2: t.List(var(0)),
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-promise-never",
      pins: "unify.gleam#do_unify",
      arm: "unify-a-promise-and-never",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: t.Promise(t.Never),
      t2: t.Promise(var(0)),
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-leaf-mismatch",
      pins: "unify.gleam#do_unify",
      arm: "report-a-mismatch-of-two-leaves",
      expect: "mismatch",
      fuel: 500,
      level: 1,
      t1: t.Integer,
      t2: t.String,
      store: entries([]),
    ),
    Probe(
      id: "unify-row-order-reordered",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-skips-earlier-fields",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, row("b", t.String, t.Empty)),
      t2: row("b", t.String, row("a", t.Integer, t.Empty)),
      store: entries([]),
    ),
    Probe(
      id: "unify-row-tails-must-line-up",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-aligns-the-two-tails",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, t.Empty),
      t2: row("b", t.String, row("a", t.Integer, t.Empty)),
      store: entries([]),
    ),
    Probe(
      id: "unify-row-missing-on-empty",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-reports-a-missing-field",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, t.Empty),
      t2: t.Empty,
      store: entries([]),
    ),
    Probe(
      id: "unify-row-tail-extends-a-variable",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-extends-an-unbound-row-tail",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, row("c", t.String, t.Empty)),
      t2: row("b", t.String, var(0)),
      store: entries([#(0, binding.Unbound(3))]),
    ),
    Probe(
      id: "unify-row-same-tail",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-same-tail-guard",
      expect: "same_tail",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, var(0)),
      t2: row("b", t.String, var(0)),
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-row-through-a-bound-variable",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-follows-an-already-bound-variable",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: row("a", t.Integer, t.Empty),
      t2: var(0),
      store: entries([#(0, binding.Bound(row("b", t.String, t.Empty)))]),
    ),
    Probe(
      id: "unify-union-rows-in-order",
      pins: "unify.gleam#do_unify",
      arm: "unify-two-union-rows-in-order",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: t.Union(row("a", t.Integer, row("b", t.String, t.Empty))),
      t2: t.Union(row("a", var(0), row("b", t.String, t.Empty))),
      store: entries([#(0, binding.Unbound(1))]),
    ),
    Probe(
      id: "unify-union-row-order-matters",
      pins: "unify.gleam#rewrite_row",
      arm: "row-rewrite-is-order-sensitive",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: t.Union(row("a", t.Integer, t.Empty)),
      t2: t.Union(row("b", t.String, t.Empty)),
      store: entries([]),
    ),
    Probe(
      id: "unify-effect-order-reordered",
      pins: "unify.gleam#rewrite_effect",
      arm: "effect-rewrite-skips-earlier-effects",
      expect: "ok",
      fuel: 500,
      level: 1,
      t1: effect(
        "io",
        #(fun(t.Integer, t.Empty, t.Integer), t.Empty),
        effect("sleep", #(fun(t.Empty, t.Empty, t.Empty), t.Empty), t.Empty),
      ),
      t2: effect(
        "sleep",
        #(fun(t.Empty, t.Empty, t.Empty), t.Empty),
        effect("io", #(fun(t.Integer, t.Empty, t.Integer), t.Empty), t.Empty),
      ),
      store: entries([]),
    ),
    Probe(
      id: "unify-effect-tails-must-line-up",
      pins: "unify.gleam#rewrite_effect",
      arm: "effect-rewrite-aligns-the-two-tails",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: effect("fetch", #(fun(t.String, t.Empty, t.String), t.Empty), t.Empty),
      t2: effect(
        "sleep",
        #(fun(t.Empty, t.Empty, t.Empty), t.Empty),
        effect("fetch", #(fun(t.String, t.Empty, t.String), t.Empty), t.Empty),
      ),
      store: entries([]),
    ),
    Probe(
      id: "unify-effect-tail-extends-a-variable",
      pins: "unify.gleam#rewrite_effect",
      arm: "effect-rewrite-extends-an-unbound-row-tail",
      expect: "missing_row",
      fuel: 500,
      level: 1,
      t1: effect("io", #(fun(t.Integer, t.Empty, t.Integer), t.Empty), t.Empty),
      t2: effect("sleep", #(fun(t.Empty, t.Empty, t.Empty), t.Empty), var(0)),
      store: entries([#(0, binding.Unbound(4))]),
    ),
    Probe(
      id: "unify-effect-same-tail",
      pins: "unify.gleam#unify_with_bindings",
      arm: "effect-rewrite-same-tail-re-resolves-the-report",
      expect: "mismatch",
      fuel: 500,
      level: 1,
      t1: effect("io", #(fun(t.Integer, t.Empty, t.Integer), t.Empty), var(0)),
      t2: effect("sleep", #(fun(t.Empty, t.Empty, t.Empty), t.Empty), var(0)),
      store: entries([#(0, binding.Unbound(1))]),
    ),
  ]
}

// ------------------------------------------------------------------ running one

pub fn run(spec: Case) -> Run {
  let assert Ok(source) = parser.all_from_string(spec.source)
  let references =
    spec.cid_types
    |> list.fold(dict.new(), fn(table, entry) {
      dict.insert(table, cid(entry.0), entry.1)
    })
  let context = j.pure()
  let analysis = j.check_with_references(context, references, source)
  let outcome =
    e.elaborate(source, spec.classes, context, references, spec.externals)
  Run(
    spec: spec,
    analysis: analysis,
    context: context,
    references: references,
    outcome: outcome,
    again: again_run(spec, context, references, outcome),
  )
}

// Elaborating the program the pass just produced. Only reached when the first run rewrote
// something; a program the pass refused has no rewritten half to feed back, so `table`
// prints no second line for it.
fn again_run(
  spec: Case,
  context: j.Context,
  references: dict.Dict(v1.Cid, binding.Poly),
  outcome: Outcome,
) -> MaybeAgain {
  case outcome {
    Ok(#(rewritten, _)) ->
      Ok(Again(
        analysis: j.check_with_references(context, references, rewritten),
        outcome: e.elaborate(
          rewritten,
          spec.classes,
          context,
          references,
          spec.externals,
        ),
      ))
    Error(_) -> Error(Nil)
  }
}

/// The errors the second inference pass reported, taken from the pass's own report rather
/// than recomputed. `elaborate` runs `contextual` again on the rewritten tree only after
/// `solve` succeeds, so only an `Unresolved` report carries second-pass errors: every other
/// case never reaches that pass, and its `Check` is empty.
fn second_pass_errors(one: Run) -> List(error.Reason) {
  case one.outcome {
    Ok(_) -> []
    Error(failures) ->
      case failures {
        [e.Unresolved(errors: errors), ..] ->
          list.map(errors, fn(pair) { pair.1 })
        _ -> []
      }
  }
}

pub fn report_kind(one: Run) -> String {
  case one.outcome {
    Ok(_) -> "ok"
    Error([failure, ..]) ->
      case failure {
        e.Missing(..) -> "missing"
        e.Ambiguous(..) -> "ambiguous"
        e.Undetermined(..) -> "undetermined"
        e.ClassMismatch(..) -> "class_mismatch"
        e.NotAMember(..) -> "not_a_member"
        e.ClassIllFormed(..) -> "class_ill_formed"
        e.Unresolved(..) -> "unresolved"
        e.Malformed -> "malformed"
      }
    Error([]) -> "no-report"
  }
}

// ------------------------------------------------------- the canonical text, out

fn poly(type_: binding.Poly) -> String {
  case type_ {
    t.Var(#(False, key)) -> "(v " <> int.to_string(key) <> ")"
    t.Var(#(True, key)) -> "(q " <> int.to_string(key) <> ")"
    t.Fun(arg, effect_, result_) ->
      "(-> " <> poly(arg) <> " " <> poly(effect_) <> " " <> poly(result_) <> ")"
    t.Binary -> "binary"
    t.Integer -> "int"
    t.String -> "string"
    t.List(item) -> "(list " <> poly(item) <> ")"
    t.Record(row) -> "(rec " <> poly(row) <> ")"
    t.Union(row) -> "(uni " <> poly(row) <> ")"
    t.Empty -> "empty"
    t.RowExtend(label, field, rest) ->
      "(field " <> label <> " " <> poly(field) <> " " <> poly(rest) <> ")"
    t.EffectExtend(label, #(lift, reply), rest) ->
      "(effect "
      <> label
      <> " "
      <> poly(lift)
      <> " "
      <> poly(reply)
      <> " "
      <> poly(rest)
      <> ")"
    t.Never -> "never"
    t.Promise(item) -> "(promise " <> poly(item) <> ")"
  }
}

fn mono(type_: binding.Mono) -> String {
  case type_ {
    t.Var(key) -> "(v " <> int.to_string(key) <> ")"
    t.Fun(arg, effect_, result_) ->
      "(-> " <> mono(arg) <> " " <> mono(effect_) <> " " <> mono(result_) <> ")"
    t.Binary -> "binary"
    t.Integer -> "int"
    t.String -> "string"
    t.List(item) -> "(list " <> mono(item) <> ")"
    t.Record(row) -> "(rec " <> mono(row) <> ")"
    t.Union(row) -> "(uni " <> mono(row) <> ")"
    t.Empty -> "empty"
    t.RowExtend(label, field, rest) ->
      "(field " <> label <> " " <> mono(field) <> " " <> mono(rest) <> ")"
    t.EffectExtend(label, #(lift, reply), rest) ->
      "(effect "
      <> label
      <> " "
      <> mono(lift)
      <> " "
      <> mono(reply)
      <> " "
      <> mono(rest)
      <> ")"
    t.Never -> "never"
    t.Promise(item) -> "(promise " <> mono(item) <> ")"
  }
}

fn binding_text(entry: binding.Binding) -> String {
  case entry {
    binding.Bound(type_) -> "(bound " <> mono(type_) <> ")"
    binding.Unbound(level) -> "(unbound " <> int.to_string(level) <> ")"
  }
}

/// A reference is named by one integer, the last byte of the digest of the `v1.Cid` this
/// harness builds. The mirror names the same one `Ref.content k`.
fn reference(reference: ir.Reference) -> String {
  case reference {
    ir.Content(content) ->
      "(ref content " <> int.to_string(cid_index(content)) <> ")"
    ir.Pinned(release) ->
      "(ref pinned " <> int.to_string(cid_index(release.module)) <> ")"
    ir.Package(name) -> "(UNSUPPORTED Reference Package " <> name <> ")"
    ir.Version(name, version) ->
      "(UNSUPPORTED Reference Version "
      <> name
      <> " "
      <> int.to_string(version)
      <> ")"
    ir.Relative(location) ->
      "(UNSUPPORTED Reference Relative " <> location <> ")"
  }
}

fn cid_index(content: v1.Cid) -> Int {
  case content.content.digest {
    <<0, 0, 0, index>> -> index
    _ -> -1
  }
}

/// The IR in canonical text. Every constructor `class_/elaborate` looks through or rewrites
/// is named; the rest are `(other <kind> 0)`, because the mirror keeps every other node as
/// one opaque kind and no payload at all (obligation 8). The payload is written `0` on
/// purpose: it is not part of what the mirror can see, so writing it would make the corpus
/// text richer than the comparison. What a node's payload did is still recorded in the
/// node's inferred type, which is compared.
fn render_node(node: ir.Node(a)) -> String {
  let #(expression, _meta) = node
  case expression {
    ir.Variable(label) -> "(var " <> label <> ")"
    ir.Lambda(label, body) ->
      "(lambda " <> label <> " " <> render_node(body) <> ")"
    ir.Apply(fun, argument) ->
      "(apply " <> render_node(fun) <> " " <> render_node(argument) <> ")"
    ir.Let(label, definition, body) ->
      "(let "
      <> label
      <> " "
      <> render_node(definition)
      <> " "
      <> render_node(body)
      <> ")"
    ir.Reference(value) -> reference(value)
    ir.Integer(_) -> "(other Integer 0)"
    ir.String(_) -> "(other String 0)"
    ir.Binary(_) -> "(other Binary 0)"
    ir.Builtin(_) -> "(other Builtin 0)"
    ir.Extend(_) -> "(other Extend 0)"
    ir.Select(_) -> "(other Select 0)"
    ir.Overwrite(_) -> "(other Overwrite 0)"
    ir.Tag(_) -> "(other Tag 0)"
    ir.Case(_) -> "(other Case 0)"
    ir.Perform(_) -> "(other Perform 0)"
    ir.Handle(_) -> "(other Handle 0)"
    ir.Tail -> "(other Tail 0)"
    ir.Cons -> "(other Cons 0)"
    ir.Vacant -> "(other Vacant 0)"
    ir.Empty -> "(other Empty 0)"
    ir.NoCases -> "(other NoCases 0)"
  }
}

/// Only the six reasons the mirror names are printable. Anything else prints `UNSUPPORTED`,
/// and `corpus_records_stay_inside_the_mirror_test` fails on it: the corpus may not quietly
/// lean on a reason the mirror does not model. `formal/lean/census.sh` prints that boundary.
fn reason_text(reason: error.Reason) -> String {
  case reason {
    error.MissingVariable(label: name, candidates: _) ->
      "(missing_var " <> quote(name) <> ")"
    error.MissingReference(value) -> reference(value)
    error.TypeMismatch(expected, given) ->
      "(mismatch " <> mono(expected) <> " " <> mono(given) <> ")"
    error.MissingRow(label) -> "(missing_row " <> quote(label) <> ")"
    error.Recursive -> "recursive"
    error.SameTail(expected, given) ->
      "(same_tail " <> mono(expected) <> " " <> mono(given) <> ")"
    error.Todo -> "(UNSUPPORTED Reason Todo)"
    error.MissingBuiltin(label: name, candidates: _) ->
      "(UNSUPPORTED Reason MissingBuiltin " <> quote(name) <> ")"
    error.MissingEffect(label: name, candidates: _) ->
      "(UNSUPPORTED Reason MissingEffect " <> quote(name) <> ")"
    error.MissingDictionary(class:, head:) ->
      "(UNSUPPORTED Reason MissingDictionary " <> class <> " " <> head <> ")"
    error.AmbiguousDictionary(class:, head:, ids:) ->
      "(UNSUPPORTED Reason AmbiguousDictionary "
      <> class
      <> " "
      <> head
      <> " "
      <> string.join(ids, " ")
      <> ")"
    error.UndeterminedDictionary(class:) ->
      "(UNSUPPORTED Reason UndeterminedDictionary " <> class <> ")"
    error.DictionaryMismatch(class:, reason: _) ->
      "(UNSUPPORTED Reason DictionaryMismatch " <> class <> ")"
    error.DictionaryNotAMember(class:, instance:, reason: _) ->
      "(UNSUPPORTED Reason DictionaryNotAMember "
      <> class
      <> " "
      <> instance
      <> ")"
    error.IllFormedClass(class:, problem:) ->
      "(UNSUPPORTED Reason IllFormedClass " <> class <> " " <> problem <> ")"
    error.AnnotatedTreeMismatch -> "(UNSUPPORTED Reason AnnotatedTreeMismatch)"
    error.UnallowedCallback(builtin:, label:) ->
      "(UNSUPPORTED Reason UnallowedCallback "
      <> quote(builtin)
      <> " "
      <> quote(label)
      <> ")"
  }
}

fn quote(text: String) -> String {
  "\"" <> string.replace(text, "\"", "\\\"") <> "\""
}

fn scope(entries: List(#(String, binding.Poly))) -> String {
  case entries {
    [] -> "(sc)"
    _ ->
      "(sc "
      <> list.map(entries, fn(entry) { entry.0 <> ":" <> poly(entry.1) })
      |> string.join(" ")
      <> ")"
  }
}

fn selection_text(selection: e.Selection) -> String {
  let origin = case selection.origin {
    e.InScope -> "in-scope"
    e.Published(value) -> reference(value)
  }
  "(instance "
  <> selection.class
  <> " "
  <> selection.instance
  <> " "
  <> selection.head
  <> " "
  <> origin
  <> ")"
}

fn problem_text(problem: e.IllFormedProblem) -> String {
  case problem {
    e.NotARecordRow -> "not_a_record_row"
    e.UnusedParameter -> "unused_parameter"
    e.ParameterIsRowTail -> "parameter_is_row_tail"
  }
}

fn failure_text(report: e.Failure(a)) -> String {
  case report {
    e.Missing(class:, head:) -> "(missing " <> class <> " " <> head <> ")"
    // The candidate ids the pass carries are `name@<cid text>`; the cid spelling is the
    // caller's, and the mirror spells a reference `(ref content k)`, so the corpus names
    // the candidates and leaves the cid spelling out of the comparison.
    e.Ambiguous(class:, head:, ids:) ->
      "(ambiguous "
      <> class
      <> " "
      <> head
      <> " "
      <> list.map(ids, fn(id) {
        case string.split(id, "@") {
          [name, ..] -> name
          [] -> id
        }
      })
      |> string.join(" ")
      <> ")"
    e.Undetermined(class:) -> "(undetermined " <> class <> ")"
    e.ClassMismatch(class:, reason:) ->
      "(class_mismatch " <> class <> " " <> reason_text(reason) <> ")"
    e.NotAMember(class:, instance:, reason:) ->
      "(not_a_member "
      <> class
      <> " "
      <> instance
      <> " "
      <> reason_text(reason)
      <> ")"
    e.ClassIllFormed(class:, problem:) ->
      "(class_ill_formed " <> class <> " " <> problem_text(problem) <> ")"
    e.Unresolved(errors:) ->
      "(unresolved "
      <> list.map(errors, fn(pair: #(a, error.Reason)) { reason_text(pair.1) })
      |> string.join(" ")
      <> ")"
    e.Malformed -> "(malformed)"
  }
}

/// What the pass decided, in the text the Lean mirror reproduces for the same decision.
pub fn body(one: Run) -> String {
  case one.outcome {
    Ok(#(rewritten, selections)) ->
      list.append(list.map(selections, selection_text), [
        "rewritten " <> render_node(rewritten),
      ])
      |> string.join(" ")
    Error(failures) -> list.map(failures, failure_text) |> string.join(" ")
  }
}

/// The inference pass over a tree, as canonical text: level, store, annotated tree, source
/// tree. The mirror is handed this text because inference is not mirrored (obligation 9);
/// the pass recomputes it, so one line of it disagreeing means the fixture no longer
/// describes the real analysis. Used for the first run and for the re-elaboration.
fn pass_lines(analysis: j.Analysis(#(Int, Int)), level: Int) -> List(String) {
  let store =
    analysis.bindings
    |> dict.to_list
    |> list.sort(fn(left, right) { int.compare(left.0, right.0) })
    |> list.map(fn(entry) {
      "binding " <> int.to_string(entry.0) <> " " <> binding_text(entry.1)
    })
  let annotated =
    e.nodes(analysis.tree)
    |> list.map(fn(node) {
      let #(_expression, #(outcome, type_, effect_, scope_)) = node
      let outcome_text = case outcome {
        Ok(_) -> "ok"
        Error(why) -> "(err " <> reason_text(why) <> ")"
      }
      "node "
      <> render_node(node)
      <> " "
      <> outcome_text
      <> " "
      <> mono(type_)
      <> " "
      <> mono(effect_)
      <> " "
      <> scope(scope_)
    })
  let originals =
    e.nodes(analysis.original)
    |> list.map(fn(node) { "original " <> render_node(node) })
  list.append(
    ["level " <> int.to_string(level)],
    list.append(store, list.append(annotated, originals)),
  )
}

/// One line per case, and a second line for every case the pass rewrote: the same pass run
/// again on the program it produced. `formal/lean/check_corpus.sh` compares each line with
/// the mirror's.
pub fn table(one: Run) -> String {
  let first =
    "CORPUS "
    <> one.spec.id
    <> " fp "
    <> string.join(pass_lines(one.analysis, one.context.level), " ; ")
    <> " res "
    <> body(one)
  case one.again {
    Ok(again) ->
      first
      <> "\n"
      <> "IDEM "
      <> one.spec.id
      <> " fp "
      <> string.join(pass_lines(again.analysis, one.context.level), " ; ")
      <> " res "
      <> body_of(again.outcome)
    Error(_) -> first
  }
}

/// What a run decided, in the canonical text. `body` is the same function applied to the
/// first run's outcome.
fn body_of(outcome: Outcome) -> String {
  case outcome {
    Ok(#(rewritten, selections)) ->
      list.append(list.map(selections, selection_text), [
        "rewritten " <> render_node(rewritten),
      ])
      |> string.join(" ")
    Error(failures) -> list.map(failures, failure_text) |> string.join(" ")
  }
}

/// The fixture text for one case: header, inputs, first pass, second-pass report, and - for
/// a case the pass rewrote - the inference pass over the rewritten program. Written to
/// `formal/lean/corpus/<id>.txt`; the Lean driver reads it back. `check_corpus.sh` rebuilds
/// these records from the harness and fails if a fixture on disk is not what the harness
/// generates, so regenerating is a gate, not a chore.
/// The re-elaboration fields, with a `2` suffix: the inference pass over the program the
/// first run returned. The fixture carries no `src2` and no `original2` line: the second
/// run's source tree is whatever the mirror's own `elaborate` returned, so recording it
/// would let the mirror be compared against a copy of its own output rather than against
/// its output.
fn again_fields(one: Run) -> List(String) {
  case one.again {
    Ok(again) ->
      pass_lines(again.analysis, one.context.level)
      |> list.filter(fn(line) { !string.starts_with(line, "original ") })
      |> list.map(fn(line) {
        case line {
          "level " <> rest -> "level2 " <> rest
          "binding " <> rest -> "binding2 " <> rest
          "node " <> rest -> "node2 " <> rest
          other -> other
        }
      })
    Error(_) -> []
  }
}

pub fn record(one: Run) -> List(String) {
  let spec = one.spec
  let assert Ok(source) = parser.all_from_string(spec.source)
  let header = [
    "id " <> spec.id,
    "from_test " <> spec.derived_from,
    "expect " <> spec.expect,
    "fuel 500",
  ]
  let inputs =
    list.append(
      list.map(spec.classes, fn(class: canonical.Class) {
        "class "
        <> class.label
        <> " "
        <> int.to_string(class.parameter)
        <> " "
        <> poly(class.dictionary)
      }),
      list.append(
        list.map(spec.cid_types, fn(entry: #(Int, binding.Poly)) {
          "reference " <> int.to_string(entry.0) <> " " <> poly(entry.1)
        }),
        list.append(
          list.map(spec.externals, fn(entry: e.External) {
            "external " <> entry.name <> " " <> reference(entry.reference)
          }),
          ["src " <> render_node(source)],
        ),
      ),
    )
  let chk = case second_pass_errors(one) {
    [] -> ["chk clean"]
    reasons -> [
      "chk unresolved " <> list.map(reasons, reason_text) |> string.join(" "),
    ]
  }
  list.append(
    header,
    list.append(
      inputs,
      list.append(
        list.append(pass_lines(one.analysis, one.context.level), chk),
        again_fields(one),
      ),
    ),
  )
}

/// The store as canonical text, sorted by index so the two sides print the same order: a
/// Gleam `Dict` has no iteration order, and the mirror's association list is built by
/// `filter`-then-append. Same rule as the `binding` lines of a class fixture.
fn store_text(store: dict.Dict(Int, binding.Binding)) -> String {
  store
  |> dict.to_list
  |> list.sort(fn(left, right) { int.compare(left.0, right.0) })
  |> list.map(fn(entry) {
    "binding " <> int.to_string(entry.0) <> " " <> binding_text(entry.1)
  })
  |> string.join(" ")
}

fn unify_result_text(
  result: Result(
    dict.Dict(Int, binding.Binding),
    #(error.Reason, dict.Dict(Int, binding.Binding)),
  ),
) -> String {
  case result {
    Ok(store) -> "(ok " <> store_text(store) <> ")"
    Error(#(reason, store)) ->
      "(error " <> reason_text(reason) <> " " <> store_text(store) <> ")"
  }
}

/// The probe's outcome reduced to the word its fixture records as `expect`: `ok`, or the
/// reason the worklist reported. `probe_reports_match_their_expectations_test` asserts it.
pub fn probe_actual(probe: Probe) -> String {
  case unify.unify_with_bindings(probe.t1, probe.t2, probe.level, probe.store) {
    Ok(_) -> "ok"
    Error(#(reason, _)) ->
      case reason {
        error.Recursive -> "recursive"
        error.MissingRow(_label) -> "missing_row"
        error.SameTail(_expected, _given) -> "same_tail"
        error.TypeMismatch(_expected, _given) -> "mismatch"
        _ -> "UNSUPPORTED"
      }
  }
}

pub fn probe_line(probe: Probe) -> String {
  "UNI "
  <> probe.id
  <> " lvl "
  <> int.to_string(probe.level)
  <> " store "
  <> store_text(probe.store)
  <> " t1 "
  <> mono(probe.t1)
  <> " t2 "
  <> mono(probe.t2)
  <> " res "
  <> unify_result_text(unify.unify_with_bindings(
    probe.t1,
    probe.t2,
    probe.level,
    probe.store,
  ))
}

/// The fixture the Lean driver reads for one probe. `fuel` is the mirror's unifier bound
/// (obligation 3); the Gleam unifier has none, so a probe is only meaningful while the bound
/// is far above the worklist the probe actually runs.
pub fn probe_record(probe: Probe) -> List(String) {
  list.append(
    [
      "id " <> probe.id,
      "pins " <> probe.pins,
      "arm " <> probe.arm,
      "expect " <> probe.expect,
      "fuel " <> int.to_string(probe.fuel),
      "level " <> int.to_string(probe.level),
      "probe " <> mono(probe.t1) <> " " <> mono(probe.t2),
    ],
    probe.store
      |> dict.to_list
      |> list.sort(fn(left, right) { int.compare(left.0, right.0) })
      |> list.map(fn(entry) {
        "binding " <> int.to_string(entry.0) <> " " <> binding_text(entry.1)
      }),
  )
}

/// Print one line per case, one line per unifier probe, and the fixture records
/// `check_corpus.sh` compares against the files under `formal/lean/corpus/`. The records are
/// printed in the same run, so the gate that checks them needs no second compile.
pub fn main() {
  let runs = list.map(cases(), run)
  list.each(runs, fn(one) { io.println(table(one)) })
  list.each(probes(), fn(probe) { io.println(probe_line(probe)) })
  io.println("BEGIN FIXTURES")
  list.each(runs, fn(one) {
    io.println("BEGIN FIXTURE " <> one.spec.id)
    list.each(record(one), io.println)
    io.println("END FIXTURE " <> one.spec.id)
  })
  io.println("BEGIN UNIFY FIXTURES")
  list.each(probes(), fn(probe) {
    io.println("BEGIN UNIFY FIXTURE " <> probe.id)
    list.each(probe_record(probe), io.println)
    io.println("END UNIFY FIXTURE " <> probe.id)
  })
}
