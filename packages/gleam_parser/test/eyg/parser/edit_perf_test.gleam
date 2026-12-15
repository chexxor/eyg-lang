//// weave W1.3: the per-keystroke pipeline budget, measured.
////
//// The learn-or-kill signal for weave M1 is "is IR<->CST mapping fast enough
//// for per-keystroke use?". This measures the four pipeline stages on the
//// large corpus tier (programs >= 4000 bytes - the deep programs that stress
//// the CST build: 500-link let chains, 800-element lists), warm, n=10, and
//// prints the slowest iteration of each stage per program.
////
//// The budget itself (100 ms/iter on the largest program) is a construct
//// recorded in weave.md W1.3, not asserted here: asserting it would make CI
//// flaky on a loaded host. What IS asserted is a regression ceiling - about
//// double the measured worst case - so a build regression shows up as a test
//// failure instead of a slow editor. Numbers are wall time in microseconds;
//// see AGENTS.md "measure before you quote a cost".

import eyg/parser/corpus_snapshot
import eyg/parser/cst
import eyg/parser/lexer
import eyg/parser/parser
import eyg/parser/perf_clock
import eyg/parser/token as t
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import gleeunit/should

// Regression ceiling for the full pipeline (parse + render), microseconds.
// Set from the measured worst case at W1.3 with ~2x margin; tighten only
// with a fresh measurement, never by guessing.
const full_pipeline_ceiling_us = 250_000

fn lex_stage(text: String) {
  lexer.lex(text)
}

fn block_stage(text: String) {
  let stream =
    lexer.lex(text)
    |> t.drop_whitespace()
    |> t.drop_comments()
  // Called directly, not piped with arguments: pipe ambiguity.
  parser.block(stream, [])
}

fn parse_stage(text: String) {
  cst.parse(text)
}

fn full_stage(text: String) {
  use parsed <- result.try(cst.parse(text))
  Ok(cst.render(parsed))
}

/// Warm up, then run `stage` `iterations` times on `text`; return the slowest
/// iteration in microseconds. The stage is an indirect call, so its result is
/// never optimised away. The loops are top-level functions because Gleam has
/// no recursive local closures.
fn warmup(text: String, stage: fn(String) -> a, n: Int) -> Nil {
  case n {
    0 -> Nil
    _ -> {
      let _ = stage(text)
      warmup(text, stage, n - 1)
    }
  }
}

fn slowest_of(
  text: String,
  stage: fn(String) -> a,
  n: Int,
  slowest: Int,
) -> Int {
  case n {
    0 -> slowest
    _ -> {
      let started = perf_clock.now_micros()
      let _ = stage(text)
      let elapsed = perf_clock.now_micros() - started
      slowest_of(text, stage, n - 1, int.max(elapsed, slowest))
    }
  }
}

fn time_stage(text: String, stage: fn(String) -> a, iterations: Int) -> Int {
  warmup(text, stage, 2)
  slowest_of(text, stage, iterations, 0)
}

fn row(entry: corpus_snapshot.Entry) -> #(String, Int, Int, Int, Int) {
  let text = entry.text
  #(
    entry.path,
    time_stage(text, lex_stage, 10),
    time_stage(text, block_stage, 10),
    time_stage(text, parse_stage, 10),
    time_stage(text, full_stage, 10),
  )
}

pub fn per_keystroke_pipeline_test() {
  let large =
    corpus_snapshot.corpus
    |> list.filter(fn(entry) { string.length(entry.text) >= 4000 })

  // Correctness side: every large program parses and blocks, so the measured
  // work is the real work.
  list.each(large, fn(entry) {
    cst.parse(entry.text) |> should.be_ok()
    block_stage(entry.text) |> should.be_ok()
  })

  let rows = list.map(large, row)
  io.println("weave W1.3 per-keystroke pipeline, slowest of 10, warm (us):")
  list.each(rows, fn(row) {
    let #(path, lex_us, block_us, parse_us, full_us) = row
    io.println(
      path
      <> ": lex="
      <> int.to_string(lex_us)
      <> " block="
      <> int.to_string(block_us)
      <> " parse="
      <> int.to_string(parse_us)
      <> " full="
      <> int.to_string(full_us),
    )
  })

  // Regression ceiling on the full pipeline: no large corpus program may
  // regress past the ceiling.
  list.each(rows, fn(row) {
    let #(_, _, _, _, full_us) = row
    should.be_true(full_us <= full_pipeline_ceiling_us)
  })
}
