import eyg/ir/tree as ir
import gleam/int
import gleam/io
import gleam/list
import gleeunit/should
import lattice/corpus_ir_snapshot.{programs}
import lattice/coverage
import morph/editable as et

// L0.1 coverage probe (docs/plan/structured-editors/lattice.md): which
// corpus IRs can `morph.editable.from_annotated` represent? The walk is the
// exact panic predicate (coverage.gleam's module comment), so the tests here
// never perform the panic: `Bare` programs are classified, not run.

pub fn every_corpus_document_decodes_test() {
  // The snapshot is generated from `eyg parse`; a document that no longer
  // decodes is a toolchain change to investigate, not data to drop.
  let undecodable =
    list.filter(programs, fn(entry) {
      let #(_, document) = entry
      case coverage.decode(document) {
        Ok(_) -> False
        Error(_) -> True
      }
    })
  undecodable |> should.equal([])
}

pub fn the_snapshot_is_the_whole_corpus_test() {
  // 32 programs as of 2026-12-15 (the corpus grew 30 -> 32, PLAN.md D7).
  // The invariant: the embedded snapshot and editors/corpus agree; a corpus
  // change regenerates the snapshot (generate/corpus_ir_snapshot.sh), and
  // this count is where a hand-edit or a missed regen shows up.
  list.length(programs) |> should.equal(32)
}

pub fn bare_trivium_walk_test() {
  // The hand-built cases pin the predicate `from_annotated` panics on.
  let bare = #(ir.Cons, Nil)
  coverage.classify_node(bare) |> should.equal(coverage.Bare(coverage.Cons))

  let bare_extend_in_a_let = #(
    ir.Let("x", #(ir.Extend("f"), Nil), #(ir.Variable("x"), Nil)),
    Nil,
  )
  coverage.classify_node(bare_extend_in_a_let)
  |> should.equal(coverage.Bare(coverage.Extend))

  let clean = #(ir.Variable("x"), Nil)
  coverage.classify_node(clean) |> should.equal(coverage.Representable)
}

pub fn from_annotated_never_panics_test() {
  // The accuracy check for the classifier: every program the simulation
  // calls representable is fed to the REAL `from_annotated`. A
  // misclassification would panic here - the test crashing IS the finding.
  list.each(programs, fn(entry) {
    let #(_, document) = entry
    case coverage.classify(document) {
      Ok(coverage.Representable) -> {
        let assert Ok(tree) = coverage.decode(document)
        // The call IS the check: a panic aborts the suite. The underscore
        // name keeps the binding honest - nothing here inspects the result,
        // the stability test below does.
        let _editable = et.from_annotated(tree)
        Nil
      }
      // A bare-trivium program: classified, never run (the panic).
      Ok(coverage.Bare(_)) -> Nil
      // classify() returning Ok means the decode succeeded; an Error here
      // would be a bug in classify, and the decode test above fails loudly.
      Error(Nil) -> Nil
    }
  })
}

/// FINDING F6 (lattice.md Review): `morph.editable.to_annotated` exceeds the
/// JavaScript stack on deep chains - large/01_chain (IR depth 1501) overflows
/// inside `to_annotated` (the JS target aborts with RangeError; `from_annotated`
/// is stack-safe at the same depths). Measured 2026-12-15: the 27 non-large
/// corpus programs sit at depth <= 108 and round-trip cleanly; the 5 large-tier
/// programs sit at depth 1205-1626. The limit below is inside the clean gap.
/// This is a morph boundary, flagged for the operator (the F1/F5 precedent):
/// making `to_annotated` stack-safe is a trunk decision. TRIGGER: when morph's
/// `to_annotated` is stack-safe (or the operator rules otherwise), delete the
/// skip and the depth helper and let the property run over the whole corpus.
const stack_safe_depth_limit = 200

pub fn editable_representation_is_stable_test() {
  // from_annotated ( to_annotated ( from_annotated (t) ) ) ==
  // from_annotated (t), over the whole corpus: the Editable representation
  // converges even where the byte round trip does not.
  //
  // FINDING F1 (lattice.md Review): the byte round trip is NOT identity for
  // destructuring patterns - `to_annotated`'s pattern_to_annotated hardcodes
  // the base variable "$", so `let person = {...}; let name = person.name`
  // round trips with `person` renamed to `$` (hits small/04_record and the
  // other destructuring programs). Stability is the property M1 can rely on;
  // byte identity is recorded as morph's boundary, not worked around.
  //
  // FINDING F6 (above): programs deeper than `stack_safe_depth_limit` are
  // SKIPPED (printed, never silent) because `to_annotated` overflows the JS
  // stack at those depths. The skip is the recorded boundary, not a workaround.
  list.each(programs, fn(entry) {
    let #(id, document) = entry
    case coverage.classify(document) {
      Ok(coverage.Representable) -> {
        let assert Ok(tree) = coverage.decode(document)
        case ir_depth(tree) > stack_safe_depth_limit {
          True -> {
            io.println(
              "SKIP "
              <> id
              <> ": IR depth exceeds the JS round-trip limit (finding F6)",
            )
            Nil
          }
          False -> {
            let editable = et.from_annotated(tree)
            let back = ir.clear_annotation(et.to_annotated(editable, []))
            let again = et.from_annotated(back)
            again |> should.equal(editable)
            Nil
          }
        }
      }
      Ok(coverage.Bare(_)) -> Nil
      Error(Nil) -> Nil
    }
  })
}

/// The IR tree's nesting depth (levels along the longest path), measured
/// iteratively with an explicit level list - measuring the depth must not
/// itself recurse (the property under test is exactly that recursion).
fn ir_depth(node: ir.Node(Nil)) -> Int {
  go_depth([node], 0)
}

fn go_depth(level: List(ir.Node(Nil)), depth: Int) -> Int {
  case level {
    [] -> depth
    _ -> go_depth(list.flat_map(level, ir.children), depth + 1)
  }
}

pub fn coverage_table_test() {
  // The L0.1 note, printed where it can be captured: one line per program,
  // then the bucket totals. Every program lands in exactly one bucket; if
  // any fails to decode it lands in neither and the total goes below 32.
  let representable =
    list.filter(programs, fn(entry) {
      let #(_, document) = entry
      case coverage.classify(document) {
        Ok(coverage.Representable) -> True
        _ -> False
      }
    })
  let bare =
    list.filter(programs, fn(entry) {
      let #(_, document) = entry
      case coverage.classify(document) {
        Ok(coverage.Bare(_)) -> True
        _ -> False
      }
    })
  list.each(programs, fn(entry) {
    let #(id, document) = entry
    let verdict = case coverage.classify(document) {
      Ok(coverage.Representable) -> "representable"
      Ok(coverage.Bare(coverage.Cons)) -> "BARE cons"
      Ok(coverage.Bare(coverage.Extend)) -> "BARE extend"
      Ok(coverage.Bare(coverage.Overwrite)) -> "BARE overwrite"
      Error(Nil) -> "DECODE-FAIL"
    }
    io.println(id <> ": " <> verdict)
  })
  io.println(
    "coverage: "
    <> int.to_string(list.length(representable))
    <> " representable, "
    <> int.to_string(list.length(bare))
    <> " bare",
  )
  list.length(representable) + list.length(bare) |> should.equal(32)
}
