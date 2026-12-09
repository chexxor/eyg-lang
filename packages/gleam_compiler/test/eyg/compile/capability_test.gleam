//// What the compiler refuses, and what it renders instead of crashing.
////
//// Two halves, both pinned here: every rule in `capability` has a program it
//// reports, with the blame on the construct the reader typed; and a program the
//// check clears renders without a break, while a program it reports renders a
//// break rather than a Gleam panic - the check is the friendly path, the break is
//// the one that cannot crash.

import eyg/compiler
import eyg/compiler/capability
import eyg/compiler/js
import eyg/ir/tree as ir
import eyg/parser
import gleam/dict
import gleam/list
import gleam/string

fn parse(source: String) -> ir.Node(#(Int, Int)) {
  let assert Ok(program) = parser.from_string(source)
  program.0
}

fn generated(source: String) -> String {
  source |> parse |> compiler.to_js(dict.new(), js.basic())
}

pub fn an_empty_match_is_reported_at_the_match_test() {
  // `E1`: this used to die in `js.gleam` with `panic as "unsupported compilation
  // expression"`, a Gleam backtrace naming nothing the reader wrote.
  let findings = capability.unsupported(parse("match 5 {}"))
  assert list.length(findings) == 1
  let assert Ok(#(span, reason)) = list.first(findings)
  // The whole `match 5 {}`, not its `{}`: the caret goes under the construct to
  // fix, the way the runtime blames the call that matched nothing.
  assert span == #(0, 10)
  assert reason == capability.EmptyMatch

  // The same shape with the scrutinee in front of the empty body.
  let assert [#(span, capability.EmptyMatch)] =
    capability.unsupported(parse("let m = match {} m"))
  assert span == #(8, 16)
}

pub fn a_match_with_branches_is_not_reported_test() {
  // A `Case` chain ends with `NoCases` as its terminating otherwise: that is the
  // parser's shape for "no more branches", not an empty match.
  assert capability.unsupported(parse("match 5 { Ok(_) -> { 1 } }")) == []
  assert capability.unsupported(parse(
      "match 5 { Ok(_) -> { 1 } | (_) -> { 2 } }",
    ))
    == []
  assert capability.unsupported(parse(
      "let m = match { Ok(a) -> { a } Error(_) -> { 3 } } m(Ok(2))",
    ))
    == []
  // An empty match nested in a branch is still reported, at the nested match.
  assert capability.unsupported(parse("match 5 { Ok(_) -> { match 6 {} } }"))
    == [#(#(21, 31), capability.EmptyMatch)]
}

pub fn a_field_added_to_a_value_is_reported_test() {
  // Reachable only from IR a program cannot write, which is what `js.gleam`'s
  // `panic as "improper record"` used to answer it with.
  // A node built by hand, the shape a bundle off the wire has: no position at all.
  let improper =
    ir.apply(ir.apply(ir.extend("b"), ir.integer(2)), ir.integer(1))
  let assert [#(meta, reason)] = capability.unsupported(improper)
  assert meta == Nil
  assert reason == capability.ImproperRecord
  // One report for the chain, not one per link in it.
  let two_links =
    ir.apply(
      ir.apply(ir.extend("c"), ir.integer(3)),
      ir.apply(ir.extend("b"), ir.integer(2)),
    )
  assert capability.unsupported(two_links)
    == [#(Nil, capability.ImproperRecord)]
}

pub fn a_record_is_not_reported_test() {
  assert capability.unsupported(parse("{a: 1}")) == []
  assert capability.unsupported(parse("{a: 1}.b(2)")) == []
  assert capability.unsupported(parse("{a: 1}.b <- 2")) == []
  assert capability.unsupported(parse("{}")) == []
}

pub fn an_effect_the_compiled_runtime_does_not_perform_is_reported_test() {
  // `E2`: `NoSuchEffect` used to compile, and the emitted program failed in the
  // host with a `TypeError` that printed the effect table.
  assert capability.unsupported(parse(
      "let boom = (x) -> { perform NoSuchEffect(x) }\nboom(1)",
    ))
    == [#(#(20, 40), capability.UnsupportedEffect("NoSuchEffect"))]

  // `E3`: `Ask` used to be in the table as `(_) => 10`, so a compiled program got
  // the number 10 for an effect nothing implements.
  assert capability.unsupported(parse("perform Ask(1)"))
    == [#(#(0, 11), capability.UnsupportedEffect("Ask"))]

  // `handle` counts too: a handler for an effect that is not there handles nothing.
  assert capability.unsupported(parse("handle Ask { perform Log(1) }"))
    == [#(#(0, 10), capability.UnsupportedEffect("Ask"))]
}

pub fn the_effects_the_compiled_runtime_performs_are_named_test() {
  assert capability.supported_effects() == ["Alert", "Log"]
  assert capability.unsupported(parse("perform Log(1)")) == []
  assert capability.unsupported(parse("handle Log { perform Log(1) }")) == []
  assert capability.unsupported(parse("perform Alert(1)")) == []
}

pub fn a_program_the_check_clears_renders_without_a_break_test() {
  list.each(
    [
      "1",
      "{}",
      "{a: 1}",
      "{a: 1}.b(2)",
      "{a: 1}.b <- 2",
      "[1, 2]",
      "!int_add(1, 2)",
      "match 5 { Ok(_) -> { 1 } }",
      "let m = match { Ok(a) -> { a } Error(_) -> { 3 } } m(Ok(2))",
      "let m = match 5 { Ok(_) -> { 1 } | (_) -> { 2 } } m",
    ],
    fn(source) {
      assert capability.unsupported(parse(source)) == []
      let generated = generated(source)
      // The effect handler carries one break of its own, so look for the shapes
      // this module claims to have caught.
      assert string.contains(generated, "UnsupportedExpression") == False
      assert string.contains(generated, "ImproperRecord") == False
      assert string.contains(generated, "NotImplemented") == False
    },
  )
}

pub fn the_renderer_breaks_in_eyg_words_instead_of_panicking_test() {
  // IR that skips the check - a bundle read off the wire, a hand-built node -
  // still cannot crash the compiler: it renders a throw in the vocabulary the rest
  // of the emitted code uses.
  let empty_match = ir.apply(ir.nocases(), ir.integer(5))
  let generated = empty_match |> compiler.to_js(dict.new(), js.basic())
  assert string.contains(
    generated,
    "{eygBreak: {UnsupportedExpression: \"NoCases\"}}",
  )

  let improper =
    ir.apply(ir.apply(ir.extend("b"), ir.integer(2)), ir.integer(1))
  let generated = improper |> compiler.to_js(dict.new(), js.basic())
  assert string.contains(
    generated,
    "{eygBreak: {ImproperRecord: \"extended onto Integer\"}}",
  )
}

pub fn the_emitted_effect_table_says_what_it_performs_test() {
  let table = js.basic()
  assert string.contains(
    table,
    "const effects = {Alert: (x) => window.alert(x), Log: (x) => console.log(x)};",
  )
  // Defence in depth: a label the table does not have throws rather than
  // reaching for whatever the host object happens to carry at that key.
  assert string.contains(table, "Object.hasOwn(effects, label)")
  assert string.contains(table, "throw {eygBreak: {UnsupportedEffect: label}}")
  assert !string.contains(table, "Ask")
}
