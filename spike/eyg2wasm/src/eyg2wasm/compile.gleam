//// EYG IR -> WebAssembly text.
////
//// The value model, and the reason it exists: WebAssembly has no values, no
//// closures, no strings and no heap. It has one array of bytes and an
//// operand stack. So every meaning an EYG program has has to be built out of
//// those bytes.
////
//// A value is a 16-byte cell in linear memory:
////   offset 0   tag
////   offset 4   slot A
////   offset 8   slot B
////   offset 12  slot C
//// An integer keeps its 64-bit value in slots A+B (offset 4).
////
////   tag 0 int      A+B = i64
////   tag 1 unit     the empty record, a single static cell
////   tag 2 string   A = pointer, B = length
////   tag 3 bytes    A = pointer, B = length
////   tag 4 closure  A = function index, B = captured environment
////   tag 5 entry    A = key, B = value, C = next entry
////   tag 6 cons     A = head, B = tail
////   tag 7 tagged   A = label, B = payload
////   tag 8 tail     the empty list
////
//// Environments and records are the same thing: a linked chain of entry
//// cells. That is the one simplification the model makes, and it is a
//// finding: EYG's environments, records and captured scopes all reduce to the
//// same structure.
////
//// Currying is the other thing WebAssembly does not have. Every IR node that
//// is a function (Extend, Select, Tag, Case, Cons, a builtin) is lowered to a
//// closure over a runtime helper, and each further argument is a new
//// application. That is why the runtime is bigger than the program.

import eyg2wasm/instr.{
  Block, Br, Call, CallIndirect, End, Else, type Func, func, GlobalGet, GlobalSet, I32Add,
  I32Const, I32Eq, I32Eqz, I32Lt, I32Sub, If, I64Add, I64Const, I64DivS, I64Eq, I64Gt, I64Lt, I64Mul,
  I64Sub, type Instr, Load, Load8, LocalGet, LocalSet, Loop, Store, Store8, Unreachable, Drop,
}
import eyg2wasm/ir.{
  Apply, Binary, Builtin, Case, Cons, Empty, Extend, Handle, Integer, Lambda, Let,
  NoCases, Overwrite, Perform, Reference, Select, String, Tail, Tag, type Node,
  Variable, Vacant,
}
import eyg2wasm/wat
import gleam/bit_array
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/string

pub const tag_int = 0
pub const tag_unit = 1
pub const tag_string = 2
pub const tag_bytes = 3
pub const tag_closure = 4
pub const tag_entry = 5
pub const tag_cons = 6
pub const tag_tagged = 7
pub const tag_tail = 8

// Keys that only the runtime uses, chosen so they can never collide with a
// label, which is interned from 200 upwards.
pub const k_acc = -1
pub const k_label = -2
pub const k_branch = -3
pub const k_other = -4
pub const k_head = -5
pub const k_tail = -6

pub const data_base = 16384
// The four static cells are the first 64 bytes of the data section. Gleam
// constants cannot do arithmetic, so these are written out.
pub const unit_addr = 16384
pub const tail_addr = 16400
pub const true_addr = 16416
pub const false_addr = 16432
pub const arena_start = 64

pub const id_true = 100
pub const id_false = 101
pub const id_eq = 102
pub const id_lt = 103
pub const id_gt = 104
pub const id_ok = 105
pub const id_error = 106

pub type Ctx {
  Ctx(
    funcs: List(Func),
    names: Dict(String, Int),
    next_name: Int,
    data: BitArray,
    lowered: List(String),
    rejected: List(String),
  )
}

// Gleam has no record update syntax, so the context is rebuilt by hand. This
// is bookkeeping noise, not semantics, and it is part of what is measured.
fn keep(ctx: Ctx, funcs: List(Func), names: Dict(String, Int), next: Int, data: BitArray) -> Ctx {
  Ctx(
    funcs: funcs,
    names: names,
    next_name: next,
    data: data,
    lowered: ctx.lowered,
    rejected: ctx.rejected,
  )
}

fn with_funcs(ctx: Ctx, funcs: List(Func)) -> Ctx {
  keep(ctx, funcs, ctx.names, ctx.next_name, ctx.data)
}

fn with_data(ctx: Ctx, data: BitArray) -> Ctx {
  keep(ctx, ctx.funcs, ctx.names, ctx.next_name, data)
}

fn with_names(ctx: Ctx, names: Dict(String, Int), next: Int) -> Ctx {
  keep(ctx, ctx.funcs, names, next, ctx.data)
}

fn intern(ctx: Ctx, name: String) -> #(Int, Ctx) {
  case dict.get(ctx.names, name) {
    Ok(id) -> #(id, ctx)
    Error(_) ->
      #(
        ctx.next_name,
        with_names(ctx, dict.insert(ctx.names, name, ctx.next_name), ctx.next_name + 1),
      )
  }
}

fn record(ctx: Ctx, kind: String, ok: Bool) -> Ctx {
  Ctx(
    funcs: ctx.funcs,
    names: ctx.names,
    next_name: ctx.next_name,
    data: ctx.data,
    lowered: case ok {
      True -> [kind, ..ctx.lowered]
      False -> ctx.lowered
    },
    rejected: case ok {
      True -> ctx.rejected
      False -> [kind, ..ctx.rejected]
    },
  )
}

/// Runtime functions, in emission order. main is 0, so a runtime helper is
/// 1 + its position in this list.
pub fn runtime() -> List(Func) {
  [
  func("alloc", [], [
    GlobalGet("arena"),
    LocalSet(0),
    GlobalGet("arena"),
    I32Const(16),
    I32Add,
    GlobalSet("arena"),
    LocalGet(0),
  ]),
  func("alloc_n", ["i32"], [
    GlobalGet("arena"),
    LocalSet(1),
    GlobalGet("arena"),
    LocalGet(0),
    I32Add,
    GlobalSet("arena"),
    LocalGet(1),
  ]),
  func("mk_int", ["i64"], [
    Call("alloc"),
    LocalSet(1),
    LocalGet(1),
    I32Const(tag_int),
    Store(0, 4),
    LocalGet(1),
    LocalGet(0),
    Store(4, 8),
    LocalGet(1),
  ]),
  func("mk_cell", ["i32", "i32", "i32", "i32"], [
    Call("alloc"),
    LocalSet(4),
    LocalGet(4),
    LocalGet(0),
    Store(0, 4),
    LocalGet(4),
    LocalGet(1),
    Store(4, 4),
    LocalGet(4),
    LocalGet(2),
    Store(8, 4),
    LocalGet(4),
    LocalGet(3),
    Store(12, 4),
    LocalGet(4),
  ]),
  func("lookup", ["i32", "i32"], [
    LocalGet(0),
    I32Eqz,
    If(False),
    Unreachable,
    End,
    LocalGet(0),
    Load(4, 4),
    LocalGet(1),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(8, 4),
    Else,
    LocalGet(0),
    Load(12, 4),
    LocalGet(1),
    Call("lookup"),
    End,
  ]),
  func("apply", ["i32", "i32"], [
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_closure),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(8, 4),
    LocalGet(1),
    LocalGet(0),
    Load(4, 4),
    CallIndirect,
    Else,
    Unreachable,
    End,
  ]),
  // cons : the list constructor, curried over head then tail.
  func("cons1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("cons2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("cons2", ["i32", "i32"], [
    I32Const(tag_cons),
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    LocalGet(1),
    I32Const(0),
    Call("mk_cell"),
  ]),
  // extend label value record. overwrite uses the same two helpers: a new
  // entry is prepended and lookup takes the first match, which is the newest.
  func("ext1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("ext2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("ext2", ["i32", "i32"], [
    I32Const(tag_entry),
    LocalGet(0),
    I32Const(k_label),
    Call("lookup"),
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    LocalGet(1),
    Call("mk_cell"),
  ]),
  func("sel2", ["i32", "i32"], [
    LocalGet(1),
    LocalGet(0),
    I32Const(k_label),
    Call("lookup"),
    Call("lookup"),
  ]),
  func("tag1", ["i32", "i32"], [
    I32Const(tag_tagged),
    LocalGet(0),
    I32Const(k_label),
    Call("lookup"),
    LocalGet(1),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("case1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("case2")),
    I32Const(tag_entry),
    I32Const(k_branch),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("case2", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("case3")),
    I32Const(tag_entry),
    I32Const(k_other),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("case3", ["i32", "i32"], [
    LocalGet(1),
    Load(0, 4),
    I32Const(tag_tagged),
    I32Eq,
    If(True),
    LocalGet(0),
    I32Const(k_label),
    Call("lookup"),
    LocalGet(1),
    Load(4, 4),
    I32Eq,
    If(True),
    LocalGet(0),
    I32Const(k_branch),
    Call("lookup"),
    LocalGet(1),
    Load(8, 4),
    Call("apply"),
    Else,
    LocalGet(0),
    I32Const(k_other),
    Call("lookup"),
    LocalGet(1),
    Call("apply"),
    End,
    Else,
    Unreachable,
    End,
  ]),
  func("nocases", ["i32", "i32"], [Unreachable]),
  // integer builtins
  func("int_add1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("int_add2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("int_add2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Add,
    Call("mk_int"),
  ]),
  func("int_sub1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("int_sub2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("int_sub2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Sub,
    Call("mk_int"),
  ]),
  func("int_mul1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("int_mul2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("int_mul2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Mul,
    Call("mk_int"),
  ]),
  func("int_div1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("int_div2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("int_div2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64DivS,
    Call("mk_int"),
  ]),
  func("int_abs", ["i32", "i32"], [
    LocalGet(1),
    Load(4, 8),
    I64Const(0),
    I64Lt,
    If(True),
    LocalGet(1),
    Load(4, 8),
    I64Const(0),
    I64Sub,
    Call("mk_int"),
    Else,
    LocalGet(1),
    End,
  ]),
  func("cmp1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("cmp2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("cmp2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Lt,
    If(True),
    I32Const(tag_tagged),
    I32Const(id_lt),
    I32Const(unit_addr),
    I32Const(0),
    Call("mk_cell"),
    Else,
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Gt,
    If(True),
    I32Const(tag_tagged),
    I32Const(id_gt),
    I32Const(unit_addr),
    I32Const(0),
    Call("mk_cell"),
    Else,
    I32Const(tag_tagged),
    I32Const(id_eq),
    I32Const(unit_addr),
    I32Const(0),
    Call("mk_cell"),
    End,
    End,
  ]),
  func("eq1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("eq2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("eq2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    LocalGet(1),
    Call("value_equal"),
  ]),
  func("mk_bool", ["i32"], [
    LocalGet(0),
    If(True),
    I32Const(true_addr),
    Else,
    I32Const(false_addr),
    End,
  ]),
  // Structural equality. Records are entry chains, so set equality is two
  // subset checks.
  func("value_equal", ["i32", "i32"], [
    LocalGet(0),
    LocalGet(1),
    I32Eq,
    If(True),
    I32Const(true_addr),
    Else,
    LocalGet(0),
    Load(0, 4),
    LocalGet(1),
    Load(0, 4),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_int),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(4, 8),
    LocalGet(1),
    Load(4, 8),
    I64Eq,
    Call("mk_bool"),
    Else,
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_tagged),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(4, 4),
    LocalGet(1),
    Load(4, 4),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(8, 4),
    LocalGet(1),
    Load(8, 4),
    Call("value_equal"),
    Else,
    I32Const(false_addr),
    End,
    Else,
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_cons),
    I32Eq,
    If(True),
    LocalGet(0),
    Load(4, 4),
    LocalGet(1),
    Load(4, 4),
    Call("value_equal"),
    If(True),
    LocalGet(0),
    Load(8, 4),
    LocalGet(1),
    Load(8, 4),
    Call("value_equal"),
    Else,
    I32Const(false_addr),
    End,
    Else,
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_entry),
    I32Eq,
    If(True),
    LocalGet(0),
    LocalGet(1),
    Call("chain_subset"),
    If(True),
    LocalGet(1),
    LocalGet(0),
    Call("chain_subset"),
    Else,
    I32Const(false_addr),
    End,
    Else,
    I32Const(false_addr),
    End,
    End,
    End,
    End,
    Else,
    I32Const(false_addr),
    End,
    End,
  ]),
  func("chain_subset", ["i32", "i32"], [
    LocalGet(0),
    Load(0, 4),
    I32Const(tag_entry),
    I32Eq,
    If(True),
    LocalGet(1),
    LocalGet(0),
    Load(4, 4),
    Call("find"),
    LocalSet(2),
    LocalGet(2),
    I32Eqz,
    If(True),
    I32Const(false_addr),
    Else,
    LocalGet(0),
    Load(8, 4),
    LocalGet(2),
    Load(8, 4),
    Call("value_equal"),
    If(True),
    LocalGet(0),
    Load(12, 4),
    LocalGet(1),
    Call("chain_subset"),
    Else,
    I32Const(false_addr),
    End,
    End,
    Else,
    LocalGet(1),
    Load(0, 4),
    I32Const(tag_entry),
    I32Eq,
    Call("mk_bool"),
    End,
  ]),
  func("find", ["i32", "i32"], [
    LocalGet(0),
    I32Eqz,
    If(True),
    I32Const(0),
    Else,
    LocalGet(0),
    Load(4, 4),
    LocalGet(1),
    I32Eq,
    If(True),
    LocalGet(0),
    Else,
    LocalGet(0),
    Load(12, 4),
    LocalGet(1),
    Call("find"),
    End,
    End,
  ]),
  // Recursive rather than looping: one call per byte. A spike limitation worth
  // naming - a real backend would use a loop and pay the block/label bookkeeping.
  func("bytes_equal", ["i32", "i32", "i32"], [
    LocalGet(2),
    I32Eqz,
    If(True),
    I32Const(true_addr),
    Else,
    LocalGet(0),
    Load8(0),
    LocalGet(1),
    Load8(0),
    I32Eq,
    If(True),
    LocalGet(0),
    I32Const(1),
    I32Add,
    LocalGet(1),
    I32Const(1),
    I32Add,
    LocalGet(2),
    I32Const(1),
    I32Sub,
    Call("bytes_equal"),
    Else,
    I32Const(false_addr),
    End,
    End,
  ]),
  func("str_len", ["i32", "i32"], [
    LocalGet(1),
    Load(8, 4),
    Call("mk_int_from_i32"),
  ]),
  func("mk_int_from_i32", ["i32"], [
    Call("alloc"),
    LocalSet(1),
    LocalGet(1),
    I32Const(tag_int),
    Store(0, 4),
    LocalGet(1),
    LocalGet(0),
    Store(4, 4),
    LocalGet(1),
  ]),
  func("str_append1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("str_append2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("str_append2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    LocalSet(2),
    LocalGet(2),
    Load(8, 4),
    LocalSet(3),
    LocalGet(1),
    Load(8, 4),
    LocalSet(4),
    LocalGet(3),
    LocalGet(4),
    I32Add,
    Call("alloc_n"),
    LocalSet(5),
    LocalGet(5),
    LocalGet(2),
    Load(4, 4),
    LocalGet(3),
    Call("copy"),
    Drop,
    LocalGet(5),
    LocalGet(3),
    I32Add,
    LocalGet(1),
    Load(4, 4),
    LocalGet(4),
    Call("copy"),
    Drop,
    I32Const(tag_string),
    LocalGet(5),
    LocalGet(3),
    LocalGet(4),
    I32Add,
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("copy", ["i32", "i32", "i32"], [
    Loop("step"),
    LocalGet(2),
    If(False),
    LocalGet(0),
    LocalGet(2),
    I32Const(1),
    I32Sub,
    I32Add,
    LocalGet(1),
    LocalGet(2),
    I32Const(1),
    I32Sub,
    I32Add,
    Load8(0),
    Store8(0),
    LocalGet(2),
    I32Const(1),
    I32Sub,
    LocalSet(2),
    Br("step"),
    End,
    End,
    I32Const(unit_addr),
  ]),
  func("starts1", ["i32", "i32"], [
    I32Const(tag_closure),
    I32Const(rt("starts2")),
    I32Const(tag_entry),
    I32Const(k_acc),
    LocalGet(1),
    LocalGet(0),
    Call("mk_cell"),
    I32Const(0),
    Call("mk_cell"),
  ]),
  func("starts2", ["i32", "i32"], [
    LocalGet(0),
    I32Const(k_acc),
    Call("lookup"),
    LocalSet(2),
    LocalGet(2),
    Load(8, 4),
    LocalGet(1),
    Load(8, 4),
    I32Lt,
    If(True),
    I32Const(false_addr),
    Else,
    LocalGet(1),
    Load(4, 4),
    LocalGet(2),
    Load(4, 4),
    LocalGet(2),
    Load(8, 4),
    Call("bytes_equal"),
    End,
  ]),
  func("bin_size", ["i32", "i32"], [
    LocalGet(1),
    Load(8, 4),
    Call("mk_int_from_i32"),
  ]),
  func("list_pop", ["i32", "i32"], [
    LocalGet(1),
    Load(0, 4),
    I32Const(tag_cons),
    I32Eq,
    I32Eqz,
    If(False),
    Unreachable,
    End,
    I32Const(tag_entry),
    I32Const(k_head),
    LocalGet(1),
    Load(4, 4),
    I32Const(unit_addr),
    Call("mk_cell"),
    LocalSet(2),
    I32Const(tag_entry),
    I32Const(k_tail),
    LocalGet(1),
    Load(8, 4),
    LocalGet(2),
    Call("mk_cell"),
    LocalSet(2),
    I32Const(tag_tagged),
    I32Const(id_ok),
    LocalGet(2),
    I32Const(0),
    Call("mk_cell"),
  ]),
  ]
}

// Order MUST match the order the runtime is emitted above; rt() is a function
// index into the table, so a mismatch silently calls the wrong function.
const runtime_names = [
  "alloc", "alloc_n", "mk_int", "mk_cell", "lookup", "apply",
  "cons1", "cons2", "ext1", "ext2", "sel2", "tag1",
  "case1", "case2", "case3", "nocases",
  "int_add1", "int_add2", "int_sub1", "int_sub2", "int_mul1", "int_mul2",
  "int_div1", "int_div2", "int_abs", "cmp1", "cmp2", "eq1", "eq2",
  "mk_bool", "value_equal", "chain_subset", "find",
  "bytes_equal", "str_len", "mk_int_from_i32", "str_append1", "str_append2",
  "copy", "starts1", "starts2", "bin_size", "list_pop",
]

fn rt(name: String) -> Int {
  position(runtime_names, name, 0)
}

fn position(names: List(String), wanted: String, index: Int) -> Int {
  case names {
    [] -> 0
    [first, ..rest] ->
      case first == wanted {
        True -> 1 + index
        False -> position(rest, wanted, index + 1)
      }
  }
}

// The builtins this backend can execute. Everything else is reported as
// rejected rather than silently mis-compiled.
const builtins = [
  #("int_add", "int_add1"),
  #("int_subtract", "int_sub1"),
  #("int_multiply", "int_mul1"),
  #("int_divide", "int_div1"),
  #("int_absolute", "int_abs"),
  #("int_compare", "cmp1"),
  #("equal", "eq1"),
  #("string_length", "str_len"),
  #("string_append", "str_append1"),
  #("string_starts_with", "starts1"),
  #("binary_size", "bin_size"),
  #("list_pop", "list_pop"),
]

fn closure(ctx: Ctx, target: Int, captured: List(Instr)) -> List(Instr) {
  [
    I32Const(tag_closure),
    I32Const(target),
  ]
  |> list.append(captured)
  |> list.append([I32Const(0), Call("mk_cell")])
}

fn captured_label(ctx: Ctx, id: Int) -> List(Instr) {
  [
    I32Const(tag_entry),
    I32Const(k_label),
    I32Const(id),
    LocalGet(0),
    Call("mk_cell"),
  ]
}

fn static_closure(target: Int) -> List(Instr) {
  [
    I32Const(tag_closure),
    I32Const(target),
    I32Const(unit_addr),
    I32Const(0),
    Call("mk_cell"),
  ]
}

pub fn compile(root: Node) -> #(Ctx, List(Instr)) {
  let ctx0 = Ctx(
      funcs: [],
      names: dict.from_list([
        #("True", id_true),
        #("False", id_false),
        #("Eq", id_eq),
        #("Lt", id_lt),
        #("Gt", id_gt),
        #("Ok", id_ok),
        #("Error", id_error),
      ]),
      next_name: 200,
      // Little-endian, because that is what WebAssembly memory is.
      data: <<
        tag_unit:32-little, 0:32-little, 0:32-little, 0:32-little,
        tag_tail:32-little, 0:32-little, 0:32-little, 0:32-little,
        tag_tagged:32-little, id_true:32-little, unit_addr:32-little, 0:32-little,
        tag_tagged:32-little, id_false:32-little, unit_addr:32-little, 0:32-little
      >>,
      lowered: [],
      rejected: [],
    )
  let #(body, ctx) = compile_node(root, ctx0)
  #(ctx, body)
}

fn main_function(body: List(Instr)) -> Func {
  func("main", [], list.append([I32Const(unit_addr), LocalSet(0)], body))
}

fn compile_node(node: Node, ctx: Ctx) -> #(List(Instr), Ctx) {
  case node {
    Variable(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #([LocalGet(0), I32Const(id), Call("lookup")], record(ctx2, "Variable", True))
    }

    Lambda(label, body) -> {
      let #(id, ctx2) = intern(ctx, label)
      let index = 1 + list.length(runtime()) + list.length(ctx2.funcs)
      let #(code, ctx3) = compile_node(body, ctx2)
      let fun =
        func(
          label <> "_" <> int.to_string(index),
          ["i32", "i32"],
          list.append(
            [I32Const(tag_entry), I32Const(id), LocalGet(1), LocalGet(0), Call("mk_cell"), LocalSet(0)],
            code,
          ),
        )
      #(
        closure(ctx3, index, [LocalGet(0)]),
        record(
          with_funcs(ctx3, [fun, ..ctx3.funcs]),
          "Lambda",
          True,
        )
      )
    }

    Apply(func, argument) -> {
      let #(fcode, ctx2) = compile_node(func, ctx)
      let #(acode, ctx3) = compile_node(argument, ctx2)
      #(
        list.append(fcode, list.append(acode, [Call("apply")])),
        record(ctx3, "Apply", True),
      )
    }

    Let(label, value, then) -> {
      let #(id, ctx2) = intern(ctx, label)
      let #(vcode, ctx3) = compile_node(value, ctx2)
      let #(tcode, ctx4) = compile_node(then, ctx3)
      #(
        list.append(
          vcode,
          list.append(
            [
              LocalSet(2),
              I32Const(tag_entry),
              I32Const(id),
              LocalGet(2),
              LocalGet(0),
              Call("mk_cell"),
              LocalSet(0),
            ],
            tcode,
          ),
        ),
        record(ctx4, "Let", True),
      )
    }

    Integer(value) ->
      #([I64Const(value), Call("mk_int")], record(ctx, "Integer", True))

    String(value) -> {
      let bits = bit_array.from_string(value)
      let offset = data_base + bit_array.byte_size(ctx.data)
      let ctx2 = with_data(ctx, bit_array.concat([ctx.data, bits]))
      #(
        [
          I32Const(tag_string),
          I32Const(offset),
          I32Const(bit_array.byte_size(bits)),
          I32Const(0),
          Call("mk_cell"),
        ],
        record(ctx2, "String", True),
      )
    }

    Binary(value) -> {
      let offset = data_base + bit_array.byte_size(ctx.data)
      let ctx2 = with_data(ctx, bit_array.concat([ctx.data, value]))
      #(
        [
          I32Const(tag_bytes),
          I32Const(offset),
          I32Const(bit_array.byte_size(value)),
          I32Const(0),
          Call("mk_cell"),
        ],
        record(ctx2, "Binary", True),
      )
    }

    Empty -> #([I32Const(unit_addr)], record(ctx, "Empty", True))
    Tail -> #([I32Const(tail_addr)], record(ctx, "Tail", True))

    Cons ->
      #(
        [
          I32Const(tag_closure),
          I32Const(rt("cons1")),
          I32Const(unit_addr),
          I32Const(0),
          Call("mk_cell"),
        ],
        record(ctx, "Cons", True),
      )

    Vacant -> #([Unreachable], record(ctx, "Vacant", True))

    Extend(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #(closure(ctx2, rt("ext1"), captured_label(ctx2, id)), record(ctx2, "Extend", True))
    }

    Overwrite(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #(closure(ctx2, rt("ext1"), captured_label(ctx2, id)), record(ctx2, "Overwrite", True))
    }

    Select(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #(closure(ctx2, rt("sel2"), captured_label(ctx2, id)), record(ctx2, "Select", True))
    }

    Tag(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #(closure(ctx2, rt("tag1"), captured_label(ctx2, id)), record(ctx2, "Tag", True))
    }

    Case(label) -> {
      let #(id, ctx2) = intern(ctx, label)
      #(closure(ctx2, rt("case1"), captured_label(ctx2, id)), record(ctx2, "Case", True))
    }

    NoCases -> #(static_closure(rt("nocases")), record(ctx, "NoCases", True))

    Builtin(identifier) ->
      case dict.get(dict.from_list(builtins), identifier) {
        Ok(name) ->
          #(static_closure(rt(name)), record(ctx, "Builtin " <> identifier, True))
        Error(_) ->
          #(
            [Unreachable],
            record(ctx, "Builtin " <> identifier, False),
          )
      }

    Perform(_) -> #([Unreachable], record(ctx, "Perform", False))
    Handle(_) -> #([Unreachable], record(ctx, "Handle", False))
    Reference(_) -> #([Unreachable], record(ctx, "Reference", False))
  }
}

pub fn module(ctx: Ctx, body: List(Instr)) -> String {
  wat.module(
    list.append([main_function(body), ..runtime()], list.reverse(ctx.funcs)),
    ctx.data,
    data_base,
  )
}
