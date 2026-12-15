//// WebAssembly text (WAT), flat form: one instruction per line.
////
//// Flat form is chosen because the lowering is a stack machine and a stack
//// machine prints one instruction per line. Nesting S-expressions would need
//// a second stack to track operand depth - that is serializer plumbing, not
//// semantics, and it is exactly the cost this spike tries to avoid.

import eyg2wasm/instr.{
  Block, Br, Call, CallIndirect, End, Else, type Func, GlobalGet, GlobalSet, I32Add,
  I32Const, I32Eq, I32Eqz, I32Lt, I32Sub, If, I64Add, I64Const, I64DivS, I64Eq, I64Gt, I64Lt, I64Mul,
  I64Sub, type Instr, Load, Load8, LocalGet, LocalSet, Loop, Store, Store8, Unreachable, Drop,
}
import gleam/bit_array
import gleam/int
import gleam/list
import gleam/string

fn range(from: Int, to: Int) -> List(Int) {
  case from > to {
    True -> []
    False -> [from, ..range(from + 1, to)]
  }
}

pub fn module(funcs: List(Func), data: BitArray, data_base: Int) -> String {
  let pages =
    {data_base + bit_array.byte_size(data) + 65535} / 65536
  let table = range(0, list.length(funcs) - 1)

  string.concat([
    "(module\n",
    "  (memory (export \"mem\") ",
    int.to_string(pages),
    ")\n",
    "  (global $arena (mut i32) (i32.const 64))\n",
    "  (type $fn2 (func (param i32 i32) (result i32)))\n",
    "  (table ",
    int.to_string(list.length(funcs)),
    " funcref)\n",
    "  (elem (i32.const 0) ",
    list.map(table, int.to_string) |> list.intersperse(" ") |> string.concat,
    ")\n",
    list.map(funcs, render_func) |> string.join(""),
    "  (data (i32.const ",
    int.to_string(data_base),
    ") ",
    render_data(data),
    ")\n",
    ")\n",
  ])
}

fn render_func(f: Func) -> String {
  let n_locals = local_count(f)
  let header =
    string.concat([
      "(func ",
      case f.name {
        "main" -> "(export \"main\") "
        _ -> "$" <> f.name
      },
      list.map(f.params, fn(t) { "(param " <> t <> ")" }) |> string.join(" "),
      " (result i32)",
      case n_locals {
        n if n > 0 -> " (local " <> string.repeat("i32 ", n) <> ")"
        _ -> ""
      },
      "\n",
    ])
  let body =
    list.map(f.body, fn(i) { "  " <> render_instr(i) <> "\n" })
    |> string.concat
  header <> body <> ")\n"
}

// Parameters are locals 0..n-1, so the number of extra locals is simply the
// highest index the body touches minus the parameter count.
fn local_count(f: Func) -> Int {
  list.fold(f.body, -1, fn(acc, i) {
    case i {
      LocalGet(n) -> int.max(acc, n)
      LocalSet(n) -> int.max(acc, n)
      _ -> acc
    }
  })
  |> fn(highest) { int.max(0, highest - list.length(f.params) + 1) }
}

fn render_instr(i: Instr) -> String {
  case i {
    I32Const(n) -> "i32.const " <> int.to_string(n)
    I64Const(n) -> "i64.const " <> int.to_string(n)
    LocalGet(n) -> "local.get " <> int.to_string(n)
    LocalSet(n) -> "local.set " <> int.to_string(n)
    GlobalGet(n) -> "global.get $" <> n
    GlobalSet(n) -> "global.set $" <> n
    Load(offset, 8) -> "i64.load offset=" <> int.to_string(offset)
    Load(offset, _) -> "i32.load offset=" <> int.to_string(offset)
    Load8(offset) -> "i32.load8_u offset=" <> int.to_string(offset)
    Store8(offset) -> "i32.store8 offset=" <> int.to_string(offset)
    Store(offset, 8) -> "i64.store offset=" <> int.to_string(offset)
    Store(offset, _) -> "i32.store offset=" <> int.to_string(offset)
    I32Add -> "i32.add"
    I32Sub -> "i32.sub"
    I32Lt -> "i32.lt_s"
    I32Eq -> "i32.eq"
    I32Eqz -> "i32.eqz"
    I64Add -> "i64.add"
    I64Sub -> "i64.sub"
    I64Mul -> "i64.mul"
    I64DivS -> "i64.div_s"
    I64Eq -> "i64.eq"
    I64Lt -> "i64.lt_s"
    I64Gt -> "i64.gt_s"
    Call(n) -> "call $" <> n
    CallIndirect -> "call_indirect (type $fn2)"
    Block(n) -> "block $" <> n
    Loop(n) -> "loop $" <> n
    Br(n) -> "br $" <> n
    If(True) -> "if (result i32)"
    If(False) -> "if"
    Else -> "else"
    End -> "end"
    Unreachable -> "unreachable"
    Drop -> "drop"
  }
}

// Hex escapes for every byte: no quoting bugs, no assumption about the text.
fn render_data(data: BitArray) -> String {
  "\"" <> escape(bit_array.base16_encode(data)) <> "\""
}

fn escape(hex: String) -> String {
  case string.byte_size(hex) {
    0 -> ""
    _ -> "\\" <> string.slice(hex, 0, 2) <> escape(string.slice(hex, 2, string.byte_size(hex)))
  }
}
