// The declared boundary, tested from the command line.
//
// Every case here is the same question in different clothes: can a name be
// called, and who decided it can? The answer is always a declaration - the
// contract for the builtin set, a certificate for a host function - never what
// the program happens to write.
//
// The fixtures are real files on disk (test/fixtures/ffi). The contract and the
// certificates are read from the host's own filesystem rather than through the
// program's effect surface, so a test can point at them without building a
// filesystem, and a program cannot rewrite the rules it is checked against.

import eyg/cli/check
import eyg/cli/helpers
import eyg/cli/internal/config
import eyg/cli/report
import eyg/cli/run
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import loam/sandbox
import touch_grass/source

const host = "test/fixtures/ffi/host.mjs"

const self_certifying = "test/fixtures/ffi/self_certifying.json"

const missing_export = "test/fixtures/ffi/missing_export.json"

const builtin_clash = "test/fixtures/ffi/builtin_clash.json"

const empty_module = "test/fixtures/ffi/empty.mjs"

// A host with one function at each arity the reference runtime can marshal: 1..4.
const ladder = "test/fixtures/ffi/ladder.mjs"

// A certificate declaring a five-argument host function.
const arity_too_high = "test/fixtures/ffi/arity_too_high.json"

// A certificate with two declarations outside the marshalling range.
const arity_out_of_range = "test/fixtures/ffi/arity_out_of_range.json"

// A certificate whose two declarations name exports the module does not have.
const two_missing = "test/fixtures/ffi/two_missing.json"

// The shipped contract with `list_fold` narrowed to callbacks ["Log"].
const narrowed_contract = "test/fixtures/ffi/reentrant_contract.json"

fn with_ffi(modules: List(String)) -> config.Config {
  config.Config(
    ..helpers.config,
    opt_in: config.OptIn(
      classes: None,
      contract: None,
      ffi: modules,
      certificates: [],
    ),
  )
}

fn with_certificate(certificates: List(String)) -> config.Config {
  config.Config(
    ..helpers.config,
    opt_in: config.OptIn(
      classes: None,
      contract: None,
      ffi: [],
      certificates: certificates,
    ),
  )
}

fn with_contract(path: String) -> config.Config {
  config.Config(
    ..helpers.config,
    opt_in: config.OptIn(
      classes: None,
      contract: Some(path),
      ffi: [],
      certificates: [],
    ),
  )
}

fn checked(
  config: config.Config,
  code: String,
) -> #(Result(Int, String), sandbox.Sandbox(Nil)) {
  let assert #(sandbox.Returned(result), sandbox) =
    check.execute(source.Code(code), config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  #(result, sandbox)
}

fn ran(
  config: config.Config,
  code: String,
) -> #(Result(Int, String), sandbox.Sandbox(Nil)) {
  let assert #(sandbox.Returned(result), sandbox) =
    run.execute(source.Code(code), config, report.Text)
    |> sandbox.run(sandbox.sandbox())
  #(result, sandbox)
}

fn any_line(lines: List(String), needle: String) -> Bool {
  list.any(lines, fn(line) { string.contains(line, needle) })
}

fn refused(reason: Result(Int, String), needle: String) -> Bool {
  case reason {
    Error(message) -> string.contains(message, needle)
    Ok(_) -> False
  }
}

// ---------------------------------------------------------------- the grant

/// A name the contract does not grant is refused by the checker, not by the
/// machine. The refusal travels on the one diagnostic channel: the command exits
/// non-zero and the report is on standard error, in the rendering the analysis
/// gives a missing name. (The merged renderer does not name the contract; the
/// reader follows the missing-name hint, not a contract pointer.)
pub fn a_name_outside_the_contract_is_refused_statically_test() {
  let #(output, sandbox) = checked(helpers.config, "!not_granted(1)")
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "missing variable '!not_granted'")
}

/// A granted function runs. `!slug` is not a builtin anywhere; it exists only
/// because the host declared it. The program prints the result, so the value is
/// observed: a program that performs no effect exits under the silence rule.
pub fn a_declared_host_function_runs_test() {
  let #(output, sandbox) =
    ran(with_ffi([host]), "perform StandardOut(!slug(\"Hello World\"))")
  assert Ok(0) == output
  assert any_line(sandbox.stdout, "hello-world")
}

/// A certificate that names its own module needs no `--ffi` flag.
pub fn a_certificate_that_names_its_module_needs_no_flag_test() {
  let #(output, _sandbox) =
    ran(
      with_certificate([self_certifying]),
      "perform StandardOut(!shout(\"quiet\"))",
    )
  assert Ok(0) == output
}

// ------------------------------------------------------- declarations that lie

/// The declaration is checked against the code. An export the module does not
/// have is caught before the program runs, not on the first call.
pub fn a_certificate_naming_a_missing_export_is_an_error_test() {
  let #(output, _sandbox) =
    checked(with_certificate([missing_export]), "!mumble(\"x\")")
  assert refused(output, "does not export")
  assert refused(output, "1 declaration names an export")
  assert refused(output, "error:")
  assert refused(output, "hint:")
}

/// A host cannot replace a builtin. The contract is the outer bound.
pub fn a_host_function_cannot_replace_a_builtin_test() {
  let #(output, _sandbox) =
    checked(with_certificate([builtin_clash]), "!int_add(1, 2)")
  assert refused(output, "already a builtin")
}

/// A declaration promises how many arguments the runtime will hand the host. The
/// reference interpreter marshals at most four, so a five-argument declaration checks
/// and then mis-executes. The bound is read where the declaration is decoded, so the
/// run never starts and the message names the entry, the arity and the limit.
pub fn a_declaration_above_the_arity_limit_is_refused_before_the_run_test() {
  let #(output, _sandbox) =
    ran(with_certificate([arity_too_high]), "!five(1, 2, 3, 4, 5)")
  assert refused(output, "!five declares arity 5")
  assert refused(output, "between 1 and 4")
  assert refused(output, arity_too_high)
  assert refused(output, "error:")
  assert refused(output, "hint:")
}

/// Every out-of-range declaration is named in the same message, so a caller fixes the
/// certificate in one pass rather than one error per run.
pub fn every_out_of_range_arity_is_named_at_once_test() {
  let #(output, _sandbox) = checked(with_certificate([arity_out_of_range]), "1")
  assert refused(output, "!zero declares arity 0")
  assert refused(output, "!negative declares arity -1")
}

/// The four arities the ladder can build all work, and 4 is the ceiling - the bound
/// admits it rather than rejecting it.
pub fn every_arity_the_runtime_can_marshal_runs_test() {
  let assert #(Ok(0), sandbox) =
    ran(with_ffi([ladder]), "perform StandardOut(!int_to_string(!one(1)))")
  assert any_line(sandbox.stdout, "1")
  let assert #(Ok(0), sandbox) =
    ran(with_ffi([ladder]), "perform StandardOut(!int_to_string(!two(1, 2)))")
  assert any_line(sandbox.stdout, "3")
  let assert #(Ok(0), sandbox) =
    ran(
      with_ffi([ladder]),
      "perform StandardOut(!int_to_string(!three(1, 2, 3)))",
    )
  assert any_line(sandbox.stdout, "6")
  let assert #(Ok(0), sandbox) =
    ran(
      with_ffi([ladder]),
      "perform StandardOut(!int_to_string(!four(1, 2, 3, 4)))",
    )
  assert any_line(sandbox.stdout, "10")
}

/// An `--ffi` module that declares nothing is a mistake, not a no-op.
pub fn a_module_declaring_nothing_is_an_error_test() {
  let #(output, _sandbox) = checked(with_ffi([empty_module]), "1")
  assert refused(output, "no declaration")
}

/// The audit lists every declaration whose export is absent, not the first one, and
/// says what the module does export - the two things a reader needs to fix the
/// certificate without guessing.
pub fn the_grant_audit_lists_every_missing_export_test() {
  let #(output, _sandbox) = checked(with_certificate([two_missing]), "1")
  assert refused(
    output,
    "2 declarations name an export the module does not export",
  )
  assert refused(output, "!alpha expects export alpha")
  assert refused(output, "!beta expects export beta")
  assert refused(output, "exports 4 names:")
  assert refused(output, "one")
  assert refused(output, "two")
  assert refused(output, "three")
  assert refused(output, "four")
  assert refused(output, two_missing)
}

// ----------------------------------------------------------- re-entrancy

// The fold is wrapped in a handler so the program closes its own effect row.
// What the declaration constrains is the row the reducer resumes in.
const fold_performing_log =
  "let fold = (u) -> { !list_fold([1, 2], 0, (acc, x) -> { let _ = perform Log(\"step\") acc }) }\nhandle Log((v, resume) -> { resume(v) }, fold)"

const fold_performing_stdout =
  "let fold = (u) -> { !list_fold([1, 2], 0, (acc, x) -> { let _ = perform StandardOut(\"step\") acc }) }\nhandle Log((v, resume) -> { resume(v) }, fold)"

/// A re-entrant builtin resumes in an effect row the declaration fixes. Under a
/// contract that declares `list_fold` with callbacks ["Log"], a reducer that
/// performs only `Log` is accepted.
pub fn a_reentrant_callback_may_perform_its_declared_labels_test() {
  let #(output, _sandbox) =
    checked(with_contract(narrowed_contract), fold_performing_log)
  assert Ok(0) == output
}

/// The same reducer performing a label the declaration did not list is a check
/// error, not an `UnhandledEffect` at run time. The message names the builtin and
/// the label it was caught on.
pub fn a_reentrant_callback_performing_another_label_is_refused_test() {
  let #(output, sandbox) =
    checked(with_contract(narrowed_contract), fold_performing_stdout)
  assert Ok(1) == output
  let assert [message] = sandbox.stderr
  assert string.contains(message, "list_fold")
  assert string.contains(message, "StandardOut")
  assert string.contains(message, "does not allow")
}

/// Under the shipped contract the callbacks are `"all"`: the reducer resumes in
/// whatever row is in scope, so the identical program checks.
pub fn an_open_callback_set_admits_any_row_test() {
  let #(output, _sandbox) = checked(helpers.config, fold_performing_stdout)
  assert Ok(0) == output
}
