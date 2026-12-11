// Snapshot pin of the recorded error-message corpus.
//
// Every entry holds its input program inline below, hands it to the real CLI
// command module through the loam sandbox, and snapshots the exact text the
// user sees together with the stream it lands on. The input is echoed verbatim
// into the pin between `<<<` and `>>>` markers (a program whose last byte is
// not a newline shares its line with the closing marker), so each pin is
// self-contained for review and editing an input here fails its pin.
//
// The sandbox sees the files under /corpus/<label> so that a relative
// `import "./lib.eyg"` resolves the way it does on disk. Entries that reach
// the hub (C7b, D5) or the emitted JavaScript (E3) cannot be held in a unit
// test - they live in spec/error_corpus/reproduce.mjs.
import birdie
import eyg/cli/check
import eyg/cli/compile
import eyg/cli/eval
import eyg/cli/helpers
import eyg/cli/report
import eyg/cli/run
import gleam/int
import gleam/list
import gleam/string
import loam/sandbox
import touch_grass/source

type Command {
  Eval
  Check
  Run
  Compile
}

/// `files` pairs each input's label (the name the sandbox file gets under
/// /corpus) with its verbatim source. The first file is the subject the
/// command evaluates.
type Entry {
  Entry(id: String, command: Command, files: List(#(String, String)))
}

fn virtual_path(label: String) -> String {
  "/corpus/" <> label
}

fn one(id: String, command: Command, source: String) -> Entry {
  Entry(id: id, command: command, files: [#(id <> ".eyg", source)])
}

fn syntax_entries() -> List(Entry) {
  [
    one("A1", Eval, "let x 5\n"),
    one("A2", Eval, "5 + 3\n"),
    one("A3", Eval, "[1, 2\n"),
    one("A4", Eval, "{a: 1\n"),
    one("A5", Eval, "\"hello world\n"),
    one("A6", Eval, "perform log\n"),
    one("A7", Eval, "perfom log\n"),
    one("A8", Eval, "let f = () -> { 1 } f(1)\n"),
    one("A9", Eval, "let x = \"café\"  let y 5\n"),
    one("A10", Eval, "{\"a\": 1}\n"),
  ]
}

fn import_entries() -> List(Entry) {
  [
    Entry(id: "A11", command: Eval, files: [
      #(
        "A11/main.eyg",
        "import \"./lib.eyg\"\nlet go = (x) -> {\n  x\n}\ngo(1)\n",
      ),
      #("A11/lib.eyg", "let bad = (x) -> {\n  match x {}\n}\nbad\n"),
    ]),
    Entry(id: "C6", command: Run, files: [
      #(
        "C6/caller.eyg",
        "let lib = import \"./lib.eyg\"\nlet go = (x) -> {\n  lib(1)\n}\ngo(1)\n",
      ),
      #("C6/lib.eyg", "let bad = (x) -> {\n  match x {}\n}\nbad\n"),
    ]),
  ]
}

fn analysis_entries() -> List(Entry) {
  [
    one("B1", Check, "missing_thing\n"),
    one("B2", Check, "todo\n"),
    one("B3", Check, "let n = 1 !int_add(n, \"str\")\n"),
    one("B4", Check, "perform Log(\"x\")\n"),
    one("B5", Check, "let a = missing_x  let b = missing_y  a\n"),
    one("B6", Check, "import \"./nope.eyg\"\n"),
  ]
}

fn runtime_entries() -> List(Entry) {
  [
    one("C1", Run, "match 5 {}\n"),
    one("C2", Run, "1(2)\n"),
    one("C3", Run, "{}.nope\n"),
    one("C4", Run, "perform Log(\"x\")\n"),
    one("C5", Run, "!int_multiply(4503599627370496, 2)\n"),
    one("C7a", Run, "!int_add(1)(2)\n"),
  ]
}

fn ir_entries() -> List(Entry) {
  [
    Entry(id: "D1.run", command: Run, files: [
      #(
        "D1.bad_effect.eyg.json",
        "{\"0\":\"a\",\"f\":{\"0\":\"p\",\"l\":\"Log\"},\"a\":{\"0\":\"s\",\"v\":\"x\"}}",
      ),
    ]),
    Entry(id: "D2", command: Run, files: [
      #(
        "D2.bad_builtin_arg.eyg.json",
        "{\"0\":\"a\",\"f\":{\"0\":\"p\",\"l\":\"Log\"},\"a\":{\"0\":\"a\",\"f\":{\"0\":\"b\",\"l\":\"int_add\"},\"a\":{\"0\":\"i\",\"v\":1}}}",
      ),
    ]),
    Entry(id: "D3", command: Run, files: [
      #(
        "D3.missing_import.eyg.json",
        "{\"0\":\".\",\"i\":\"./missing.eyg.json\"}",
      ),
    ]),
    Entry(id: "D4", command: Check, files: [
      #(
        "D1.bad_effect.eyg.json",
        "{\"0\":\"a\",\"f\":{\"0\":\"p\",\"l\":\"Log\"},\"a\":{\"0\":\"s\",\"v\":\"x\"}}",
      ),
    ]),
  ]
}

/// `E1` and `E2` sit here now because the compile path no longer crashes: the
/// failure is a diagnostic a snapshot can hold. `E3` is about the JavaScript the
/// compiler emits, which this suite does not run, so it stays in reproduce.mjs.
fn compile_entries() -> List(Entry) {
  [
    one("E1", Compile, "match 5 {}\n"),
    one(
      "E2",
      Compile,
      "let boom = (x) -> { perform NoSuchEffect(x) } boom(1)\n",
    ),
  ]
}

/// The extra reproductions: three multi-byte line-number cases and two
/// unclosed brackets producing one message.
fn reproduction_entries() -> List(Entry) {
  [
    Entry(id: "G1", command: Eval, files: [
      #("G1.multiline_multibyte.eyg", "let x = \"ééééé\"\nlet y = 1\nu\n"),
    ]),
    Entry(id: "G2", command: Eval, files: [
      #("G2.four_byte_multibyte.eyg", "let x = \"😀😀\"\nu\n"),
    ]),
    Entry(id: "G3", command: Eval, files: [
      #(
        "G3.heavy_multibyte.eyg",
        "let x = \"👋👋→→→→\"\n\nlet c = 1\n\nunused_value\n",
      ),
    ]),
    Entry(id: "G4", command: Eval, files: [
      #("G4.two_unclosed_brackets.eyg", "let a = [1, 2\nlet b = {x: 1\na\n"),
    ]),
  ]
}

fn entries() -> List(Entry) {
  list.flatten([
    syntax_entries(),
    import_entries(),
    analysis_entries(),
    runtime_entries(),
    ir_entries(),
    compile_entries(),
    reproduction_entries(),
  ])
}

fn find_entry(id: String) -> Entry {
  case list.find(entries(), fn(each) { each.id == id }) {
    Ok(found) -> found
    Error(_) -> {
      let message = "no corpus entry named " <> id
      panic as message
    }
  }
}

/// The input echoed into the pin: one labelled `<<<` / `>>>` block per file,
/// the source verbatim between the markers.
fn input_blocks(files: List(#(String, String))) -> String {
  let block = fn(pair: #(String, String)) {
    let #(label, source) = pair
    "input " <> label <> ":\n<<<\n" <> source <> ">>>"
  }
  string.join(list.map(files, block), "\n")
}

/// The text the user sees, on the stream it landed on, with the exit status the
/// command reports. Every command writes diagnostics to standard error and keeps
/// standard output for the value it produces, so one rule covers every entry here
/// and `2>/dev/null` silences any of them.
fn snapshot_text(
  value: Result(Int, String),
  sandbox: sandbox.Sandbox(_),
  files: List(#(String, String)),
) -> String {
  let exit = case value {
    Ok(status) -> status
    Error(_) -> 1
  }
  let returned = case value {
    Ok(status) -> "Ok(" <> int.to_string(status) <> ")"
    Error(reason) -> "Error(\"" <> reason <> "\")"
  }
  let block = fn(lines: List(String)) {
    case lines {
      [] -> "(empty)"
      _ -> string.trim(string.join(lines, "\n"))
    }
  }
  string.join(
    [
      input_blocks(files),
      "exit " <> int.to_string(exit),
      "stdout:",
      block(sandbox.stdout),
      "stderr:",
      block(sandbox.stderr),
      "returned:",
      returned,
    ],
    "\n",
  )
}

fn snapshot_entry(id: String) -> Nil {
  let subject = find_entry(id)
  let files =
    list.map(subject.files, fn(pair) { #(virtual_path(pair.0), pair.1) })
  let sandbox = sandbox.with_files(sandbox.sandbox(), files)
  let assert Ok(first) = list.first(subject.files)
  let input = source.File(virtual_path(first.0))
  let assert #(sandbox.Returned(value), sandbox) = case subject.command {
    Eval ->
      eval.execute(input, helpers.config, report.Text) |> sandbox.run(sandbox)
    Check ->
      check.execute(input, helpers.config, report.Text) |> sandbox.run(sandbox)
    Run ->
      run.execute(input, helpers.config, report.Text) |> sandbox.run(sandbox)
    Compile ->
      compile.execute(input, helpers.config, report.Text)
      |> sandbox.run(sandbox)
  }
  snapshot_text(value, sandbox, subject.files)
  |> birdie.snap(title: "corpus " <> id)
}

pub fn corpus_a1_test() {
  snapshot_entry("A1")
}

pub fn corpus_a2_test() {
  snapshot_entry("A2")
}

pub fn corpus_a3_test() {
  snapshot_entry("A3")
}

pub fn corpus_a4_test() {
  snapshot_entry("A4")
}

pub fn corpus_a5_test() {
  snapshot_entry("A5")
}

pub fn corpus_a6_test() {
  snapshot_entry("A6")
}

pub fn corpus_a7_test() {
  snapshot_entry("A7")
}

pub fn corpus_a8_test() {
  snapshot_entry("A8")
}

pub fn corpus_a9_test() {
  snapshot_entry("A9")
}

pub fn corpus_a10_test() {
  snapshot_entry("A10")
}

pub fn corpus_a11_test() {
  snapshot_entry("A11")
}

pub fn corpus_b1_test() {
  snapshot_entry("B1")
}

pub fn corpus_b2_test() {
  snapshot_entry("B2")
}

pub fn corpus_b3_test() {
  snapshot_entry("B3")
}

pub fn corpus_b4_test() {
  snapshot_entry("B4")
}

pub fn corpus_b5_test() {
  snapshot_entry("B5")
}

pub fn corpus_b6_test() {
  snapshot_entry("B6")
}

pub fn corpus_c1_test() {
  snapshot_entry("C1")
}

pub fn corpus_c2_test() {
  snapshot_entry("C2")
}

pub fn corpus_c3_test() {
  snapshot_entry("C3")
}

pub fn corpus_c4_test() {
  snapshot_entry("C4")
}

pub fn corpus_c5_test() {
  snapshot_entry("C5")
}

pub fn corpus_c6_test() {
  snapshot_entry("C6")
}

pub fn corpus_c7a_test() {
  snapshot_entry("C7a")
}

pub fn corpus_d1_run_test() {
  snapshot_entry("D1.run")
}

pub fn corpus_d2_test() {
  snapshot_entry("D2")
}

pub fn corpus_d3_test() {
  snapshot_entry("D3")
}

pub fn corpus_d4_test() {
  snapshot_entry("D4")
}

pub fn corpus_g1_test() {
  snapshot_entry("G1")
}

pub fn corpus_g2_test() {
  snapshot_entry("G2")
}

pub fn corpus_g3_test() {
  snapshot_entry("G3")
}

pub fn corpus_g4_test() {
  snapshot_entry("G4")
}

pub fn corpus_e1_test() {
  snapshot_entry("E1")
}

pub fn corpus_e2_test() {
  snapshot_entry("E2")
}

/// The corpus is self-contained: every input lives in this file and is echoed
/// into its pin, so a fixture directory can no longer drift away from the
/// entries. This test guards the shape of the entries themselves - unique ids,
/// non-empty sources, labels that name the file the sandbox will see.
pub fn corpus_entries_are_well_formed_test() {
  let all = entries()
  let ids = list.map(all, fn(each) { each.id })
  assert list.length(ids) == list.length(list.unique(ids))
  list.each(all, fn(entry) {
    let labels = list.map(entry.files, fn(pair) { pair.0 })
    let sources = list.map(entry.files, fn(pair) { pair.1 })
    assert entry.files != []
    assert list.length(labels) == list.length(list.unique(labels))
    assert list.all(labels, fn(label) {
      string.ends_with(label, ".eyg") || string.ends_with(label, ".eyg.json")
    })
    assert list.all(sources, fn(source) { source != "" })
  })
}
