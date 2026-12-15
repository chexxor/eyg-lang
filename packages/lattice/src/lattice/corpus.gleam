//// GENERATED from test/lattice/corpus_ir_snapshot.gleam - do not edit by hand.
//// The workbench demo corpus: a curated subset of the benchmark programs
//// (let chain, lambda + apply, let inside a lambda, two-arg lambda) that
//// exercise the three core editors. The coverage probe uses the full 32-
//// program snapshot in test/; this subset is what the Lustre app embeds.

import gleam/list

pub type Program {
  Program(id: String, document: String)
}

pub const programs: List(Program) = [
  Program(
    id: "small/01_arith",
    document: "{\"0\":\"l\",\"l\":\"x\",\"t\":{\"0\":\"l\",\"l\":\"y\",\"t\":{\"0\":\"l\",\"l\":\"z\",\"t\":{\"0\":\"v\",\"l\":\"z\"},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":2},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"y\"},\"f\":{\"0\":\"b\",\"l\":\"int_multiply\"}}}},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":3},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"x\"},\"f\":{\"0\":\"b\",\"l\":\"int_add\"}}}},\"v\":{\"0\":\"i\",\"v\":5}}",
  ),
  Program(
    id: "small/03_identity",
    document: "{\"0\":\"l\",\"l\":\"identity\",\"t\":{\"0\":\"l\",\"l\":\"applied\",\"t\":{\"0\":\"v\",\"l\":\"applied\"},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":42},\"f\":{\"0\":\"v\",\"l\":\"identity\"}}},\"v\":{\"0\":\"f\",\"b\":{\"0\":\"v\",\"l\":\"x\"},\"l\":\"x\"}}",
  ),
  Program(
    id: "small/06_let_block",
    document: "{\"0\":\"l\",\"l\":\"f\",\"t\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":4},\"f\":{\"0\":\"v\",\"l\":\"f\"}},\"v\":{\"0\":\"f\",\"b\":{\"0\":\"l\",\"l\":\"y\",\"t\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"y\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"y\"},\"f\":{\"0\":\"b\",\"l\":\"int_multiply\"}}},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":1},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"x\"},\"f\":{\"0\":\"b\",\"l\":\"int_add\"}}}},\"l\":\"x\"}}",
  ),
  Program(
    id: "small/07_two_arg",
    document: "{\"0\":\"l\",\"l\":\"add\",\"t\":{\"0\":\"l\",\"l\":\"sum\",\"t\":{\"0\":\"v\",\"l\":\"sum\"},\"v\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":4},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"i\",\"v\":3},\"f\":{\"0\":\"v\",\"l\":\"add\"}}}},\"v\":{\"0\":\"f\",\"b\":{\"0\":\"f\",\"b\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"y\"},\"f\":{\"0\":\"a\",\"a\":{\"0\":\"v\",\"l\":\"x\"},\"f\":{\"0\":\"b\",\"l\":\"int_add\"}}},\"l\":\"y\"},\"l\":\"x\"}}",
  ),
]

/// Look a program up by id.
pub fn find(id: String) -> Result(Program, Nil) {
  list.find(programs, fn(program) { program.id == id })
}
