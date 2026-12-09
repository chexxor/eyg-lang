// Snapshot pin of the recorded error-message corpus.
//
// The corpus is notes/error-message-corpus.md; the input programs are the fixture
// files under spec/error_corpus/fixtures/. Each entry reads its fixture from disk,
// hands it to the real CLI command module through the loam sandbox, and snapshots
// the exact text the user sees together with the stream it lands on.
//
// The fixtures are the single source of truth: `eyg <command>
// spec/error_corpus/fixtures/<id>.eyg` reproduces the same output outside the test
// suite. The completeness test at the bottom fails if a fixture is added to the
// directory without an entry here, so the corpus cannot drift silently.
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
import simplifile
import touch_grass/source

const fixtures_dir = "../../spec/error_corpus/fixtures"

type Command {
  Eval
  Check
  Run
  Compile
}

type Entry {
  Entry(id: String, command: Command, paths: List(String))
}

/// Fixture paths are repo/package relative; the sandbox sees them under /corpus so
/// that a relative `import "./lib.eyg"` resolves the way it does on disk.
fn virtual_path(path: String) -> String {
  "/corpus/" <> string.replace(path, fixtures_dir <> "/", "")
}

fn entry(id: String, command: Command, paths: List(String)) -> Entry {
  Entry(id: id, command: command, paths: paths)
}

fn one(id: String, command: Command) -> Entry {
  entry(id, command, [fixtures_dir <> "/" <> id <> ".eyg"])
}

fn syntax_entries() -> List(Entry) {
  list.map(
    ["A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9", "A10"],
    fn(id) { one(id, Eval) },
  )
}

fn import_entries() -> List(Entry) {
  [
    Entry(id: "A11", command: Eval, paths: [
      fixtures_dir <> "/A11/main.eyg",
      fixtures_dir <> "/A11/lib.eyg",
    ]),
    Entry(id: "C6", command: Run, paths: [
      fixtures_dir <> "/C6/caller.eyg",
      fixtures_dir <> "/C6/lib.eyg",
    ]),
  ]
}

fn analysis_entries() -> List(Entry) {
  list.map(["B1", "B2", "B3", "B4", "B5", "B6"], fn(id) { one(id, Check) })
}

fn runtime_entries() -> List(Entry) {
  list.map(["C1", "C2", "C3", "C4", "C5", "C7a"], fn(id) { one(id, Run) })
}

fn ir_entries() -> List(Entry) {
  [
    Entry(id: "D1.run", command: Run, paths: [
      fixtures_dir <> "/D1.bad_effect.eyg.json",
    ]),
    Entry(id: "D2", command: Run, paths: [
      fixtures_dir <> "/D2.bad_builtin_arg.eyg.json",
    ]),
    Entry(id: "D3", command: Run, paths: [
      fixtures_dir <> "/D3.missing_import.eyg.json",
    ]),
    Entry(id: "D4", command: Check, paths: [
      fixtures_dir <> "/D1.bad_effect.eyg.json",
    ]),
  ]
}

/// `E1` and `E2` sit here now because the compile path no longer crashes: the
/// failure is a diagnostic a snapshot can hold. `E3` is about the JavaScript the
/// compiler emits, which this suite does not run, so it stays in reproduce.sh.
fn compile_entries() -> List(Entry) {
  [one("E1", Compile), one("E2", Compile)]
}

/// The five extra reproductions recorded in notes/error-message-bottlenecks.md: three
/// multi-byte line-number cases and two unclosed brackets producing one message.
fn reproduction_entries() -> List(Entry) {
  list.map(
    [
      #("G1", "G1.multiline_multibyte"),
      #("G2", "G2.four_byte_multibyte"),
      #("G3", "G3.heavy_multibyte"),
      #("G4", "G4.two_unclosed_brackets"),
    ],
    fn(pair) {
      Entry(id: pair.0, command: Eval, paths: [
        fixtures_dir <> "/" <> pair.1 <> ".eyg",
      ])
    },
  )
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

/// The text the user sees, on the stream it landed on, with the exit status the
/// command reports. Every command writes diagnostics to standard error and keeps
/// standard output for the value it produces, so one rule covers every entry here
/// and `2>/dev/null` silences any of them.
fn snapshot_text(
  value: Result(Int, String),
  sandbox: sandbox.Sandbox(_),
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

fn read_fixture(path: String) -> String {
  case simplifile.read(path) {
    Ok(contents) -> contents
    Error(err) -> {
      let message =
        "missing corpus fixture "
        <> path
        <> ": "
        <> simplifile.describe_error(err)
      panic as message
    }
  }
}

fn snapshot_entry(id: String) -> Nil {
  let subject = find_entry(id)
  let files =
    list.map(subject.paths, fn(path) {
      #(virtual_path(path), read_fixture(path))
    })
  let sandbox = sandbox.with_files(sandbox.sandbox(), files)
  let assert Ok(first) = list.first(subject.paths)
  let input = source.File(virtual_path(first))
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
  snapshot_text(value, sandbox) |> birdie.snap(title: "corpus " <> id)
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

/// Every fixture on disk must be pinned by an entry here, except the ones listed
/// below, which are pinned by `spec/error_corpus/reproduce.sh` against a real CLI
/// process. Adding a fixture without pinning it fails here.
fn walk(dir: String) -> List(String) {
  case simplifile.read_directory(dir) {
    Error(_) -> []
    Ok(names) ->
      list.fold(names, [], fn(acc, name) {
        let path = dir <> "/" <> name
        case simplifile.is_directory(path) {
          Ok(True) -> list.append(acc, walk(path))
          _ ->
            case
              string.ends_with(path, ".eyg")
              || string.ends_with(path, ".eyg.json")
            {
              True -> list.append(acc, [path])
              False -> acc
            }
        }
      })
  }
}

/// Fixture path suffix and the reason a snapshot in this suite cannot hold it.
fn pinned_elsewhere() -> List(#(String, String)) {
  [
    #(
      "C7b.eyg",
      "resolving @standard reaches the configured hub; a unit test must not depend on the network",
    ),
    #(
      "D5.eyg",
      "resolving a named release reaches the configured hub; a unit test must not depend on the network",
    ),
    #(
      "E3.eyg",
      "the defect is in the emitted JavaScript, which this suite does not run",
    ),
  ]
}

pub fn corpus_fixtures_are_pinned_test() {
  let on_disk =
    walk(fixtures_dir)
    |> list.map(fn(path) { string.replace(path, fixtures_dir <> "/", "") })
    |> list.sort(string.compare)
  let pinned =
    entries()
    |> list.flat_map(fn(each) { each.paths })
    |> list.map(fn(path) { string.replace(path, fixtures_dir <> "/", "") })
    |> list.unique
    |> list.sort(string.compare)
  let exceptions =
    pinned_elsewhere()
    |> list.map(fn(pair) { pair.0 })
    |> list.sort(string.compare)
  let unpinned = list.filter(on_disk, fn(path) { !list.contains(pinned, path) })
  assert exceptions == unpinned
  assert on_disk != []
}
