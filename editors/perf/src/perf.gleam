//// Trunk T3 perf harness (docs/plan/structured-editors/trunk.md).
////
//// Measures the five phases every structured editor shares, over the
//// benchmark corpus:
////
////   parse     .eyg text -> IR              (eyg_parser.all_from_string)
////   editable  IR -> morph Editable          (editable.from_annotated + open_all)
////   check     IR type inference             (editable.to_annotated + infer.check)
////   walk      navigation step cost          (walk_steps x navigation.next;
////             reported per step)
////   render    IR -> morph/lustre elements   (lustre.top)
////
//// Protocol: `passes` measured passes, each in a fresh node process (heap
//// growth and JIT state cannot carry between passes - which is exactly the
//// repeatability question). Within a pass: one discarded warmup pass over
//// the whole suite, then per phase a warmup op, a probe that sizes batches
//// so measured windows last ~target_window_ms, and the median of
//// `windows_for` windows. Phases faster than noise_floor_ms are reported
//// but excluded from the verdict. Repeatability is the learn-or-kill signal
//// (trunk.md T3): spreads within ~10%.
////
//// Usage: cd editors/perf && gleam run -- [class] [feature]
////   class    small|medium|large|realistic, "" = all (default)
////   feature  exact feature name from the manifest, "" = any (default)

import eyg/analysis/inference/levels_j/contextual as infer
import eyg/parser
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/string
import morph/editable
import morph/lustre
import morph/navigation

const corpus_dir = "../corpus"

const passes = 3

const repeatability_threshold = 0.1

// Phases whose fastest observed time is below this are under the harness's
// timer/GC noise floor: their spread is not a meaningful measurement, so
// they are reported but excluded from the verdict.
const noise_floor_ms = 0.05

// Measurement protocol: every phase is timed in windows of ~target_window_ms,
// batched adaptively (a probe op sizes the batch), so timer resolution and
// per-call jitter are amortised whether an op costs 3 microseconds or 200
// milliseconds. windows_for counts the measured windows per phase.
const target_window_ms = 5.0

const max_batch = 2000

const probe_batch = 10

fn clamp_batch(n: Float) -> Int {
  case n <. 1.0 {
    True -> 1
    False ->
      case n >. int.to_float(max_batch) {
        True -> max_batch
        False -> float.truncate(n)
      }
  }
}

fn windows_for(class: String) -> Int {
  case class {
    "small" -> 9
    _ -> 7
  }
}

// The walk phase runs a fixed number of navigation steps per window (see
// run_walk): closure detection is the property tests' job (T2), and on large
// programs projection equality grows with the walk, making closure the wrong
// thing to measure per keystroke.
const walk_steps = 200

// -- FFI -------------------------------------------------------------------

@external(javascript, "./perf_ffi.mjs", "now_ms")
fn now_ms() -> Float

@external(javascript, "./perf_ffi.mjs", "now_iso")
fn now_iso() -> String

@external(javascript, "./perf_ffi.mjs", "node_version")
fn node_version() -> String

@external(javascript, "./perf_ffi.mjs", "read_file_text")
fn read_file_text(path: String) -> String

@external(javascript, "./perf_ffi.mjs", "argv_count")
fn argv_count() -> Int

@external(javascript, "./perf_ffi.mjs", "argv_at")
fn argv_at(i: Int) -> String

@external(javascript, "./perf_ffi.mjs", "attempt")
fn attempt_ffi(thunk: fn() -> a) -> #(Bool, a, String)

fn attempt(thunk: fn() -> a) -> Result(a, String) {
  let #(ok, value, message) = attempt_ffi(thunk)
  case ok {
    True -> Ok(value)
    False -> Error(message)
  }
}

@external(javascript, "./perf_ffi.mjs", "child_mode")
fn child_mode() -> Bool

@external(javascript, "./perf_ffi.mjs", "run_child")
fn run_child() -> String

@external(javascript, "./perf_ffi.mjs", "load_avg")
fn load_avg() -> Float

// -- Types -------------------------------------------------------------------

pub type Entry {
  Entry(id: String, class: String, nodes: Int, features: String)
}

pub type PhaseStatus {
  Timed
  Failed(reason: String)
  Skipped(reason: String)
}

pub type Phase {
  Phase(ms: Float, status: PhaseStatus)
}

pub type Measurement {
  Measurement(
    entry: Entry,
    parse: Phase,
    editable: Phase,
    check: Phase,
    walk: Phase,
    render: Phase,
    findings: List(String),
  )
}

fn phase_ms(phase: Phase) -> Float {
  case phase.status {
    Timed -> phase.ms
    Failed(_) -> 0.0
    Skipped(_) -> 0.0
  }
}

fn total_ms(measurement: Measurement) -> Float {
  phase_ms(measurement.parse)
  +. phase_ms(measurement.editable)
  +. phase_ms(measurement.check)
  +. phase_ms(measurement.walk)
  +. phase_ms(measurement.render)
}

fn phases_of(measurement: Measurement) -> List(#(String, Phase)) {
  [
    #("parse", measurement.parse),
    #("editable", measurement.editable),
    #("check", measurement.check),
    #("walk", measurement.walk),
    #("render", measurement.render),
  ]
}

// -- Corpus -------------------------------------------------------------------

fn nth_or(values: List(a), i: Int, default: a) -> a {
  case list.first(list.drop(from: values, up_to: i)) {
    Ok(value) -> value
    Error(Nil) -> default
  }
}

fn field_at(parts: List(String), i: Int) -> String {
  nth_or(parts, i, "")
}

fn read_entries() -> List(Entry) {
  let text = read_file_text(corpus_dir <> "/manifest.tsv")
  text
  |> string.split("\n")
  |> list.filter(fn(row) { string.length(string.trim(row)) > 0 })
  |> list.map(fn(row) {
    let parts = string.split(string.trim(row), "\t")
    Entry(
      id: field_at(parts, 0),
      class: field_at(parts, 1),
      nodes: case int.parse(field_at(parts, 2)) {
        Ok(count) -> count
        Error(Nil) -> 0
      },
      features: field_at(parts, 3),
    )
  })
}

fn has_feature(entry: Entry, wanted: String) -> Bool {
  list.contains(string.split(entry.features, ","), wanted)
}

fn selected(
  entry: Entry,
  wanted_class: String,
  wanted_feature: String,
) -> Bool {
  let class_ok =
    string.length(wanted_class) == 0
    || wanted_class == "all"
    || entry.class == wanted_class
  let feature_ok =
    string.length(wanted_feature) == 0 || has_feature(entry, wanted_feature)
  class_ok && feature_ok
}

// -- Timing -------------------------------------------------------------------

fn range_inclusive(from: Int, to: Int) -> List(Int) {
  case from > to {
    True -> []
    False -> [from, ..range_inclusive(from + 1, to)]
  }
}

fn median(values: List(Float)) -> Float {
  let sorted = list.sort(values, by: float.compare)
  let len = list.length(sorted)
  case len {
    0 -> 0.0
    1 -> nth_or(sorted, 0, 0.0)
    _ -> {
      let mid = len / 2
      let lower = nth_or(sorted, mid - 1, 0.0)
      let upper = nth_or(sorted, mid, 0.0)
      case len / 2 * 2 == len {
        True -> { lower +. upper } /. 2.0
        False -> upper
      }
    }
  }
}

fn repeat_n(n: Int, thunk: fn() -> a) -> a {
  case n <= 1 {
    True -> thunk()
    False -> {
      let _ = thunk()
      repeat_n(n - 1, thunk)
    }
  }
}

// One measured window: `batch` consecutive ops, reported per op.
fn timed_window(batch: Int, thunk: fn() -> a) -> #(Float, Result(a, String)) {
  let start = now_ms()
  let result = attempt(fn() { repeat_n(batch, thunk) })
  let elapsed = now_ms() -. start
  #(elapsed /. int.to_float(batch), result)
}

fn repeat_phase(windows: Int, thunk: fn() -> a) -> #(Float, Result(a, String)) {
  // Warmup op: the first run pays for JIT compilation.
  let _ = attempt(fn() { repeat_n(1, thunk) })
  // Probe: size the batch so a measured window lasts ~target_window_ms. The
  // probe is overhead-dominated for microsecond ops, which only biases the
  // reported per-op time upward - consistently, in every pass.
  let probe_start = now_ms()
  let probe = attempt(fn() { repeat_n(probe_batch, thunk) })
  let probe_ms = case probe {
    Error(_) -> target_window_ms
    Ok(_) -> {
      let elapsed = now_ms() -. probe_start
      elapsed /. int.to_float(probe_batch)
    }
  }
  let batch = clamp_batch(target_window_ms /. probe_ms)
  let measured =
    list.map(range_inclusive(1, windows), fn(_) { timed_window(batch, thunk) })
  let ms = median(list.map(measured, fn(window) { window.0 }))
  // The artifact is the inner value of the last window; phases that consume
  // it re-run it anyway, so a panic in the last window only loses that phase.
  let last = case list.last(measured) {
    Ok(window) -> {
      let #(_, result) = window
      result
    }
    Error(Nil) -> Error("no runs")
  }
  #(ms, last)
}

// -- Phases -------------------------------------------------------------------

// The check loop from packages/morph/test/morph/property_test.gleam: a
// reference lookup fails closed (Error(Nil)) instead of resolving imports,
// so the phase measures inference over the program body, not the hub.
fn check_loop(step) {
  case step {
    infer.Done(analysis) -> analysis
    infer.Lookup(reference: _, resume:) -> check_loop(resume(Error(Nil)))
  }
}

fn run_parse(text: String) {
  parser.all_from_string(text)
}

fn run_editable(source) {
  editable.open_all(editable.from_annotated(source))
}

fn run_check(edit) {
  let annotated = editable.to_annotated(edit, [])
  check_loop(infer.pure() |> infer.check(annotated))
}

// Raw navigation step cost: `walk_steps` calls to navigation.next from the
// first projection, no seen-list dedup. An editor pays one navigation.next
// per keystroke; closure detection is O(n^2) in the number of leaves and its
// cost grows superlinearly on large programs (a morph finding, recorded in
// trunk.md's Review). The phase reports per-step ms.
fn run_walk(edit) -> Nil {
  let first = navigation.first(edit)
  do_steps(first, walk_steps)
}

fn do_steps(current, steps_left) {
  case steps_left <= 0 {
    True -> Nil
    False -> do_steps(navigation.next(current), steps_left - 1)
  }
}

fn run_render(edit) -> Int {
  // morph's render errors are (reverse path, reason) pairs; none for a perf
  // run.
  let no_errors: List(#(List(Int), Nil)) = []
  list.length(lustre.top(edit, no_errors))
}

// -- Measurement ----------------------------------------------------------------

fn skipped_phase(reason: String) -> Phase {
  Phase(0.0, Skipped(reason))
}

fn failed_phase(ms: Float, reason: String) -> Phase {
  Phase(ms, Failed(reason))
}

fn timed_phase(ms: Float) -> Phase {
  Phase(ms, Timed)
}

fn measure_program(entry: Entry) -> Measurement {
  let path = corpus_dir <> "/" <> entry.class <> "/" <> entry.id <> ".eyg"
  let windows = windows_for(entry.class)

  // The text is read once, outside the timing: the phase under test is the
  // parse, not the file read.
  let text = read_file_text(path)
  let #(parse_ms, parse_run) = repeat_phase(windows, fn() { run_parse(text) })

  case parse_run {
    Error(err) ->
      Measurement(
        entry:,
        parse: failed_phase(parse_ms, err),
        editable: skipped_phase("parse panicked"),
        check: skipped_phase("parse panicked"),
        walk: skipped_phase("parse panicked"),
        render: skipped_phase("parse panicked"),
        findings: [entry.id <> ": parse panicked: " <> err],
      )
    Ok(Error(reason)) -> {
      let detail = first_line(parser.format_error(reason, text))
      Measurement(
        entry:,
        parse: failed_phase(parse_ms, "parse error"),
        editable: skipped_phase("unparseable"),
        check: skipped_phase("unparseable"),
        walk: skipped_phase("unparseable"),
        render: skipped_phase("unparseable"),
        findings: [entry.id <> ": " <> detail],
      )
    }
    Ok(Ok(source)) -> {
      let #(editable_ms, edit_run) =
        repeat_phase(windows, fn() { run_editable(source) })
      case edit_run {
        Error(err) ->
          Measurement(
            entry:,
            parse: timed_phase(parse_ms),
            editable: failed_phase(editable_ms, err),
            check: skipped_phase("editable panicked"),
            walk: skipped_phase("editable panicked"),
            render: skipped_phase("editable panicked"),
            findings: [entry.id <> ": editable panicked: " <> err],
          )
        Ok(edit) -> {
          let #(check_ms, check_run) =
            repeat_phase(windows, fn() { run_check(edit) })
          let #(walk_window_ms, walk_run) =
            repeat_phase(windows, fn() { run_walk(edit) })
          let walk_ms = walk_window_ms /. int.to_float(walk_steps)
          let #(render_ms, render_run) =
            repeat_phase(windows, fn() { run_render(edit) })

          let check_phase = case check_run {
            Ok(_) -> timed_phase(check_ms)
            Error(err) -> failed_phase(check_ms, err)
          }
          let walk_phase = case walk_run {
            Ok(_) -> timed_phase(walk_ms)
            Error(err) -> failed_phase(walk_ms, err)
          }
          let render_phase = case render_run {
            Ok(_) -> timed_phase(render_ms)
            Error(err) -> failed_phase(render_ms, err)
          }
          let check_findings = case check_run {
            Error(err) -> [entry.id <> ": check panicked: " <> err]
            Ok(_) -> []
          }
          let walk_findings = case walk_run {
            Error(err) -> [entry.id <> ": walk panicked: " <> err]
            Ok(_) -> []
          }
          let render_findings = case render_run {
            Error(err) -> [entry.id <> ": render panicked: " <> err]
            Ok(_) -> []
          }
          let findings =
            list.append(
              check_findings,
              list.append(walk_findings, render_findings),
            )

          Measurement(
            entry:,
            parse: timed_phase(parse_ms),
            editable: timed_phase(editable_ms),
            check: check_phase,
            walk: walk_phase,
            render: render_phase,
            findings:,
          )
        }
      }
    }
  }
}

// -- Report -------------------------------------------------------------------

fn pad(text: String, width: Int) -> String {
  string.pad_end(text, to: width, with: " ")
}

fn fmt_ms(ms: Float) -> String {
  // three decimals: 0.002ms / 12.345ms
  let thousandths = float.truncate(ms *. 1000.0)
  let whole = thousandths / 1000
  let frac = thousandths - whole * 1000
  let frac_str = case frac < 10 {
    True -> "00" <> int.to_string(frac)
    False ->
      case frac < 100 {
        True -> "0" <> int.to_string(frac)
        False -> int.to_string(frac)
      }
  }
  int.to_string(whole) <> "." <> frac_str <> "ms"
}

fn fmt_pct(x: Float) -> String {
  // one decimal: 3.2%
  let tenths = float.truncate(x *. 10.0)
  int.to_string(tenths / 10)
  <> "."
  <> int.to_string(tenths - tenths / 10 * 10)
  <> "%"
}

fn fmt_num(x: Float) -> String {
  // two decimals, no suffix: 3.13
  let hundredths = float.truncate(x *. 100.0)
  let whole = hundredths / 100
  let frac = hundredths - whole * 100
  let frac_str = case frac < 10 {
    True -> "0" <> int.to_string(frac)
    False -> int.to_string(frac)
  }
  int.to_string(whole) <> "." <> frac_str
}

fn cell(phase: Phase) -> String {
  case phase.status {
    Timed -> fmt_ms(phase.ms)
    Failed(_) -> "ERR"
    Skipped(_) -> "skip"
  }
}

fn table_header() -> String {
  pad("program", 20)
  <> pad("class", 11)
  <> pad("nodes", 6)
  <> pad("parse", 10)
  <> pad("editable", 10)
  <> pad("check", 10)
  <> pad("walk", 10)
  <> pad("render", 10)
  <> pad("total", 10)
}

fn table_row(measurement: Measurement) -> String {
  pad(measurement.entry.id, 20)
  <> pad(measurement.entry.class, 11)
  <> pad(int.to_string(measurement.entry.nodes), 6)
  <> pad(cell(measurement.parse), 10)
  <> pad(cell(measurement.editable), 10)
  <> pad(cell(measurement.check), 10)
  <> pad(cell(measurement.walk), 10)
  <> pad(cell(measurement.render), 10)
  <> pad(fmt_ms(total_ms(measurement)), 10)
}

fn nth(items: List(a), i: Int) -> Result(a, Nil) {
  case items, i {
    [], _ -> Error(Nil)
    [head, ..], 0 -> Ok(head)
    [_, ..tail], n -> nth(tail, n - 1)
  }
}

// Spread of sample values: (max - min) / mean, as a percentage. 0.0 when
// there are fewer than two samples or the mean is zero.
fn spread_pct(values: List(Float)) -> Float {
  case values {
    [] -> 0.0
    [_] -> 0.0
    _ -> {
      let sorted = list.sort(values, by: float.compare)
      let lo = nth_or(sorted, 0, 0.0)
      let hi = nth_or(sorted, list.length(sorted) - 1, 0.0)
      let sum = list.fold(values, 0.0, fn(acc, v) { acc +. v })
      let mean = sum /. int.to_float(list.length(values))
      case mean >. 0.0 {
        True -> { { hi -. lo } /. mean } *. 100.0
        False -> 0.0
      }
    }
  }
}

fn worst(items: List(#(String, Float))) -> #(String, Float) {
  case items {
    [] -> #("", 0.0)
    [head, ..rest] ->
      list.fold(rest, head, fn(acc, item) {
        case item.1 >. acc.1 {
          True -> item
          False -> acc
        }
      })
  }
}

fn repeatability_section(all: List(List(Measurement))) {
  case all {
    [] -> Nil
    [_] -> Nil
    [first_pass, ..] -> {
      io.println("")
      io.println("== repeatability (learn-or-kill, trunk.md T3) ==")
      io.println(
        "per-program totals across "
        <> int.to_string(list.length(all))
        <> " passes (min / max / spread):",
      )
      let count = list.length(first_pass)

      // Per-program samples across all passes.
      let per_program =
        list.map(range_inclusive(0, count - 1), fn(i) {
          list.filter_map(all, fn(pass) { nth(pass, i) })
        })

      list.each(per_program, fn(measurements) {
        let id = case nth(measurements, 0) {
          Ok(m) -> m.entry.id
          Error(Nil) -> "?"
        }
        let totals = list.map(measurements, total_ms)
        let sorted = list.sort(totals, by: float.compare)
        io.println(
          pad(id, 20)
          <> pad(fmt_ms(nth_or(sorted, 0, 0.0)), 12)
          <> pad(fmt_ms(nth_or(sorted, list.length(sorted) - 1, 0.0)), 12)
          <> pad(fmt_pct(spread_pct(totals)), 8),
        )
      })

      let program_deviations =
        list.filter_map(per_program, fn(measurements) {
          case nth(measurements, 0) {
            Ok(first) ->
              Ok(#(first.entry.id, spread_pct(list.map(measurements, total_ms))))
            Error(Nil) -> Error(Nil)
          }
        })

      // Per-phase samples across all passes, as per-operation ms (the walk
      // phase is stored per step; scale it back to its step-budget op).
      let phase_samples =
        list.flat_map(per_program, fn(measurements) {
          let id = case nth(measurements, 0) {
            Ok(m) -> m.entry.id
            Error(Nil) -> ""
          }
          list.filter_map(range_inclusive(0, 4), fn(phase_i) {
            let timed_samples =
              list.filter_map(measurements, fn(m) {
                case nth(phases_of(m), phase_i) {
                  Ok(pair) -> {
                    let #(name, phase) = pair
                    case phase.status {
                      Timed ->
                        Ok(
                          #(name, case name {
                            "walk" -> phase.ms *. int.to_float(walk_steps)
                            _ -> phase.ms
                          }),
                        )
                      Failed(_) -> Error(Nil)
                      Skipped(_) -> Error(Nil)
                    }
                  }
                  Error(Nil) -> Error(Nil)
                }
              })
            case timed_samples {
              [] -> Error(Nil)
              [_] -> Error(Nil)
              samples -> {
                let names = list.map(samples, fn(sample) { sample.0 })
                let ms = list.map(samples, fn(sample) { sample.1 })
                let sorted = list.sort(ms, by: float.compare)
                Ok(#(
                  id <> "." <> nth_or(names, 0, ""),
                  spread_pct(ms),
                  nth_or(sorted, 0, 0.0),
                ))
              }
            }
          })
        })

      let verdict_phases =
        list.filter_map(phase_samples, fn(sample) {
          let #(label, spread, min_ms) = sample
          case min_ms <. noise_floor_ms {
            True -> Error(Nil)
            False -> Ok(#(label, spread))
          }
        })
      let noise_floor_phases =
        list.filter_map(phase_samples, fn(sample) {
          let #(label, _spread, min_ms) = sample
          case min_ms <. noise_floor_ms {
            True -> Ok(label)
            False -> Error(Nil)
          }
        })

      let #(worst_program, worst_program_pct) = worst(program_deviations)
      let #(worst_phase, worst_phase_pct) = worst(verdict_phases)
      let threshold = repeatability_threshold *. 100.0
      let repeatable =
        list.all(program_deviations, fn(pair) { pair.1 <=. threshold })
        && list.all(verdict_phases, fn(pair) { pair.1 <=. threshold })
      io.println(
        "worst program spread: "
        <> worst_program
        <> " "
        <> fmt_pct(worst_program_pct),
      )
      case noise_floor_phases {
        [] -> Nil
        labels ->
          io.println(
            "below noise floor "
            <> fmt_ms(noise_floor_ms)
            <> " (reported, excluded from verdict): "
            <> string.join(labels, with: ", "),
          )
      }
      io.println(
        "worst verdict-eligible phase: "
        <> worst_phase
        <> " "
        <> fmt_pct(worst_phase_pct),
      )
      let verdict = case repeatable {
        True ->
          "VERDICT: REPEATABLE - every program total and phase within "
          <> fmt_pct(threshold)
        False ->
          "VERDICT: NOT REPEATABLE - record why before any editor optimises against these numbers"
      }
      io.println(verdict)
    }
  }
}

fn findings_section(all: List(List(Measurement))) {
  let findings =
    all
    |> list.flat_map(fn(pass) { list.flat_map(pass, fn(m) { m.findings }) })
    |> list.unique
  case findings {
    [] -> Nil
    _ -> {
      io.println("")
      io.println("== findings ==")
      list.each(findings, fn(finding) { io.println("- " <> finding) })
    }
  }
}

fn render_report(all: List(List(Measurement))) {
  let indexes = range_inclusive(0, list.length(all) - 1)
  list.each(indexes, fn(i) {
    let pass = nth_or(all, i, [])
    io.println("")
    io.println("== pass " <> int.to_string(i + 1) <> " (fresh process) ==")
    io.println(table_header())
    list.each(pass, fn(measurement) { io.println(table_row(measurement)) })
    let pass_total = list.fold(pass, 0.0, fn(acc, m) { acc +. total_ms(m) })
    io.println("pass total: " <> fmt_ms(pass_total))
  })
  repeatability_section(all)
  findings_section(all)
}

// -- Entry point ----------------------------------------------------------------

fn arg_at(i: Int) -> String {
  case i < argv_count() {
    True -> argv_at(i)
    False -> ""
  }
}

fn first_line(text: String) -> String {
  case string.split(text, "\n") {
    [head, ..] -> head
    [] -> text
  }
}

fn selection_label(value: String) -> String {
  case string.length(value) {
    0 -> "(any)"
    _ -> value
  }
}

// -- Child/parent protocol ---------------------------------------------------

// A child process prints one RESULT line per program; findings are embedded,
// |-joined. Phase fields are ms as float text, or ERR/SKIP - reasons live in
// findings, the table only needs the status.
fn phase_token(phase: Phase) -> String {
  case phase.status {
    Timed -> float.to_string(phase.ms)
    Failed(_) -> "ERR"
    Skipped(_) -> "SKIP"
  }
}

fn result_line(measurement: Measurement) -> String {
  string.join(
    [
      "RESULT",
      measurement.entry.id,
      measurement.entry.class,
      int.to_string(measurement.entry.nodes),
      phase_token(measurement.parse),
      phase_token(measurement.editable),
      phase_token(measurement.check),
      phase_token(measurement.walk),
      phase_token(measurement.render),
      string.join(measurement.findings, with: "|"),
    ],
    with: "\t",
  )
}

fn parse_phase_token(token: String) -> Phase {
  case token {
    "ERR" -> Phase(0.0, Failed("reported by child process"))
    "SKIP" -> Phase(0.0, Skipped("reported by child process"))
    _ ->
      case float.parse(token) {
        Ok(ms) -> Phase(ms, Timed)
        Error(Nil) -> Phase(0.0, Failed("unparseable phase: " <> token))
      }
  }
}

fn parse_result_line(line: String) -> Result(Measurement, String) {
  case string.split(line, "\t") {
    [
      "RESULT",
      id,
      class,
      nodes,
      parse,
      editable,
      check,
      walk,
      render,
      findings,
      ..
    ] ->
      case int.parse(nodes) {
        Ok(node_count) ->
          Ok(
            Measurement(
              entry: Entry(id:, class:, nodes: node_count, features: ""),
              parse: parse_phase_token(parse),
              editable: parse_phase_token(editable),
              check: parse_phase_token(check),
              walk: parse_phase_token(walk),
              render: parse_phase_token(render),
              findings: case findings {
                "" -> []
                _ -> string.split(findings, "|")
              },
            ),
          )
        Error(Nil) -> Error("bad node count in: " <> line)
      }
    _ -> Error("not a RESULT line: " <> line)
  }
}

// Child mode: one warmup pass (discarded, for JIT), then one measured pass,
// printed as RESULT lines. Started by run_child with EYG_PERF_CHILD=1.
fn run_child_pass(wanted_class: String, wanted_feature: String) -> Nil {
  case attempt(read_entries) {
    Error(_) -> Nil
    Ok(entries) -> {
      let programs =
        list.filter(entries, fn(entry) {
          selected(entry, wanted_class, wanted_feature)
        })
      let _ = list.map(programs, fn(entry) { measure_program(entry) })
      list.each(programs, fn(entry) {
        io.println(result_line(measure_program(entry)))
      })
    }
  }
}

fn run_parent_passes(wanted_class: String, wanted_feature: String) -> Nil {
  io.println("EYG structured editors - trunk T3 perf harness")
  io.println(
    "measured: "
    <> now_iso()
    <> "   runtime: node "
    <> node_version()
    <> "   host load (1m): "
    <> fmt_num(load_avg()),
  )
  io.println(
    "protocol: "
    <> int.to_string(passes)
    <> " measured passes, each in a fresh node process; within a pass: 1 "
    <> "discarded warmup pass, then per phase: warmup op + probe-sized "
    <> "windows (~"
    <> int.to_string(float.truncate(target_window_ms))
    <> "ms each) + median; walk column: ms per step ("
    <> int.to_string(walk_steps)
    <> " steps per op)",
  )
  io.println(
    "corpus: "
    <> corpus_dir
    <> "   selection: class="
    <> selection_label(wanted_class)
    <> " feature="
    <> selection_label(wanted_feature),
  )

  case attempt(read_entries) {
    Error(err) ->
      io.println("cannot read " <> corpus_dir <> "/manifest.tsv: " <> err)
    Ok(entries) -> {
      let programs =
        list.filter(entries, fn(entry) {
          selected(entry, wanted_class, wanted_feature)
        })
      case programs {
        [] -> io.println("no corpus programs match the selection")
        _ -> {
          // Each measured pass runs in a fresh node process: heap growth and
          // JIT state cannot carry between passes, which is exactly the
          // repeatability question the learn-or-kill signal asks.
          let all =
            list.filter_map(range_inclusive(1, passes), fn(i) {
              case attempt(run_child) {
                Error(err) -> {
                  io.println("pass " <> int.to_string(i) <> " failed: " <> err)
                  Error(Nil)
                }
                Ok(output) -> {
                  let measurements =
                    output
                    |> string.split("\n")
                    |> list.filter(fn(line) {
                      string.starts_with(line, "RESULT")
                    })
                    |> list.filter_map(fn(line) { parse_result_line(line) })
                  Ok(measurements)
                }
              }
            })
          case all {
            [] -> io.println("every pass failed; see messages above")
            _ -> render_report(all)
          }
        }
      }
    }
  }
}

pub fn main() {
  let wanted_class = arg_at(0)
  let wanted_feature = arg_at(1)
  case child_mode() {
    True -> run_child_pass(wanted_class, wanted_feature)
    False -> run_parent_passes(wanted_class, wanted_feature)
  }
}
