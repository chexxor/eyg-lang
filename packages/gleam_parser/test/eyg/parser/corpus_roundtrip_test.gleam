//// W0.5 (weave M0 kill gate): the round-trip property over the benchmark
//// corpus. `render(parse(text)) == text` byte for byte for every corpus
//// program. The corpus snapshot is the live `editors/corpus` at generation
//// time, so this is a demonstration over the corpus. Kill gate: if the pass
//// rate is not 100%, weave stops and reports.

import eyg/parser/corpus_snapshot
import eyg/parser/cst
import gleam/int
import gleam/io
import gleam/list
import gleeunit/should

pub fn corpus_roundtrip_killgate_test() {
  let total = list.length(corpus_snapshot.corpus)

  let failures =
    corpus_snapshot.corpus
    |> list.filter(fn(entry) {
      case cst.parse(entry.text) {
        Ok(parsed) -> cst.render(parsed) != entry.text
        Error(_) -> True
      }
    })
    |> list.map(fn(entry) { entry.path })

  // Evidence: how many programs round-tripped.
  io.println(
    "weave M0 corpus round-trip: "
    <> int.to_string(total - list.length(failures))
    <> "/"
    <> int.to_string(total),
  )

  // The kill gate: every program round-trips, and the snapshot is the whole
  // corpus (32 programs since the 2026-12-15 corpus extension; M0 passed at 30).
  failures |> should.equal([])
  total |> should.equal(32)
}
