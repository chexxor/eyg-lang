//// What the compiler refuses, and why: every rule in `capability` has a
//// program it reports, with the blame on the construct the reader typed, and
//// a program the check clears.

import eyg/compiler/capability
import eyg/ir/tree as ir
import eyg/parser
import gleam/list
import gleeunit

pub fn main() {
  gleeunit.main()
}

fn parse(source: String) -> ir.Node(#(Int, Int)) {
  let assert Ok(program) = parser.all_from_string(source)
  program
}

pub fn an_empty_match_is_reported_at_the_match_test() {
  // This used to die in `js.gleam` with `panic as "unsupported compilation
  // expression"`, a Gleam backtrace naming nothing the reader wrote.
  let findings = capability.unsupported(parse("match 5 {}"))
  assert list.length(findings) == 1
  let assert [#(span, reason)] = findings
  // The whole `match 5 {}`, not its `{}`: the caret goes under the construct
  // the reader has to fix.
  assert span == #(0, 10)
  assert reason == capability.EmptyMatch
}

pub fn a_branchless_match_with_no_scrutinee_is_reported_test() {
  let assert [#(span, capability.EmptyMatch)] =
    capability.unsupported(parse("match { }"))
  assert span == #(0, 9)
}

pub fn an_empty_match_nested_in_a_branch_is_reported_test() {
  let findings =
    capability.unsupported(parse("match 5 { Ok(a) -> { match 6 {} } }"))
  assert list.length(findings) == 1
  let assert [#(span, capability.EmptyMatch)] = findings
  // The nested match, not the outer one.
  assert span == #(21, 31)
}

pub fn a_match_with_branches_is_not_reported_test() {
  // A `Case` chain ends with `NoCases` as its terminating otherwise: that is
  // the parser's shape for "no more branches", not an empty match.
  assert capability.unsupported(parse("match 5 { Ok(a) -> { a } }")) == []
  assert capability.unsupported(parse(
      "match 5 { Ok(a) -> { a } | (x) -> { 0 } }",
    ))
    == []
}

pub fn ordinary_programs_are_not_reported_test() {
  assert capability.unsupported(parse("1")) == []
  assert capability.unsupported(parse("let x = 1\nx")) == []
  assert capability.unsupported(parse("(x) -> { x }")) == []
}

pub fn reasons_say_what_to_fix_test() {
  assert capability.render_reason(capability.EmptyMatch)
    == "this match has no branch"
  assert capability.hint(capability.EmptyMatch)
    == "add a branch, e.g. `match x { Ok(a) -> { a } }`"
}
