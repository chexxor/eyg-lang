//// The instruction model shared by the lowering and the WAT printer.
////
//// It is deliberately tiny: a stack machine with i32/i64 values and memory
//// access. Nothing here knows about EYG.

import gleam/list

pub type Instr {
  I32Const(Int)
  I64Const(Int)
  LocalGet(Int)
  LocalSet(Int)
  GlobalGet(String)
  GlobalSet(String)
  Load(Int, Int)
  Store(Int, Int)
  Load8(Int)
  Store8(Int)
  I32Add
  I32Sub
  I32Lt
  I32Eq
  I32Eqz
  I64Add
  I64Sub
  I64Mul
  I64DivS
  I64Eq
  I64Lt
  I64Gt
  Call(String)
  CallIndirect
  Block(String)
  Loop(String)
  Br(String)
  If(Bool)
  Else
  End
  Unreachable
  Drop
}

pub type Func {
  Func(
    name: String,
    params: List(String),
    body: List(Instr),
  )
}

// Every function in this backend has the same shape: (environment, argument)
// -> value. That uniformity is what makes indirect calls possible with a
// single function type in the table. Locals are counted from the body, so the
// lowering never has to track a frame size by hand.
pub fn func(name: String, params: List(String), body: List(Instr)) -> Func {
  Func(name: name, params: params, body: body)
}

// A fragment is a sequence of instructions that leaves exactly one value on
// the stack. Composing fragments is concatenation, which is what makes the
// lowering small.
pub fn push_all(first: List(Instr), second: List(Instr)) -> List(Instr) {
  list.append(first, second)
}
