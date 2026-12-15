//// A minimal WebAssembly module writer.
////
//// Enough of the spec to emit i32/i64 functions, one memory, one function table,
//// one mutable global and a data section. Written from the specification rather
//// than a library, because a backend has to own its own encoding.

import gleam/bit_array
import gleam/int
import gleam/list
import gleam/result

pub type Instr = BitArray

pub type Func {
  Func(
    name: String,
    /// 1 = i32, 2 = i64
    params: List(Int),
    locals: List(Int),
    body: List(Instr),
  )
}

pub const i32 = 1
pub const i64 = 2

/// The signatures the spike uses, in the order they are declared in the type
/// section. Index 0 is the closure signature every EYG function shares.
pub const signatures = [
  [i32, i32],
  [i32],
  [],
  [i32, i32, i32],
  [i32, i32, i32, i32],
  [i64],
]

pub fn type_index(params: List(Int)) -> Int {
  find_signature(params, signatures, 0)
}

fn find_signature(wanted: List(Int), remaining: List(List(Int)), index: Int) -> Int {
  case remaining {
    [] -> -1
    [first, ..rest] ->
      case first == wanted {
        True -> index
        False -> find_signature(wanted, rest, index + 1)
      }
  }
}

pub fn uleb(number: Int) -> BitArray {
  case number < 128 {
    True -> <<number:8>>
    False ->
      <<
        int.bitwise_or(int.modulo(number, by: 128) |> result.unwrap(0), 128):8,
        uleb(int.floor_divide(number, by: 128) |> result.unwrap(0)):bits
      >>
  }
}

/// Signed LEB128, for i32.const and i64.const.
pub fn sleb(number: Int) -> BitArray {
  let digit = int.modulo(number, by: 128) |> result.unwrap(0)
  let rest = int.floor_divide(number, by: 128) |> result.unwrap(0)
  let done = rest == 0 && digit < 64 || rest == -1 && digit >= 64
  case done {
    True -> <<digit:8>>
    False -> <<int.bitwise_or(digit, 128):8, sleb(rest):bits>>
  }
}

/// A small inclusive range; gleam_stdlib's `int.range` is a fold, not a list.
fn count(from: Int, to: Int) -> List(Int) {
  case from > to {
    True -> []
    False -> [from, ..count(from + 1, to)]
  }
}

fn vec(items: List(a), each: fn(a) -> BitArray) -> BitArray {
  <<
    uleb(list.length(items)):bits,
    bit_array.concat(list.map(items, each)):bits
  >>
}

fn section(id: Int, content: BitArray) -> BitArray {
  <<id:8, uleb(bit_array.byte_size(content)):bits, content:bits>>
}

pub fn encode(
  funcs: List(Func),
  data: BitArray,
  pages: Int,
  arena_start: Int,
) -> BitArray {
  let type_section =
    vec(
      signatures,
      fn(params) {
        <<
          0x60,
          vec(
            list.map(params, fn(t) {
              case t {
                2 -> <<0x7e>>
                _ -> <<0x7f>>
              }
            }),
            fn(x) { x }
          ):bits,
          <<0x01, 0x7f>>:bits
        >>
      },
    )

  let function_section = vec(funcs, fn(f) { uleb(type_index(f.params)) })

  let table_section =
    <<
      0x01,
      0x70,
      0x01,
      uleb(list.length(funcs)):bits,
      uleb(list.length(funcs)):bits
    >>

  let memory_section = <<0x01, 0x01, uleb(pages):bits, uleb(pages):bits>>

  let global_section =
    <<
      0x01,
      0x7f,
      0x01,
      0x41,
      sleb(arena_start):bits,
      0x0b
    >>

  let export_section =
    <<
      uleb(2):bits,
      uleb(4):bits,
      bit_array.from_string("main"):bits,
      0x00,
      uleb(0):bits,
      uleb(6):bits,
      bit_array.from_string("memory"):bits,
      0x02,
      uleb(0):bits
    >>

  let element_section =
    <<
      uleb(1):bits,
      uleb(0):bits,
      <<0x41, 0x00, 0x0b>>:bits,
      vec(count(0, list.length(funcs) - 1), uleb):bits
    >>

  let code_section =
    vec(
      funcs,
      fn(f) {
        let body =
          <<
            vec(
              f.locals,
              fn(t) {
                case t {
                  2 -> <<0x01, 0x7e>>
                  _ -> <<0x01, 0x7f>>
                }
              }
            ):bits,
            bit_array.concat(list.append(f.body, [<<0x0b:8>>])):bits
          >>
        <<uleb(bit_array.byte_size(body)):bits, body:bits>>
      },
    )

  let data_section =
    case bit_array.byte_size(data) == 0 {
      True -> <<>>
      False ->
        <<
          uleb(1):bits,
          0x00,
          <<0x41, 0x00, 0x0b>>:bits,
          uleb(bit_array.byte_size(data)):bits,
          data:bits
        >>
    }

  <<
    0x00, 0x61, 0x73, 0x6d, 0x01, 0x00, 0x00, 0x00,
    section(1, type_section):bits,
    section(3, function_section):bits,
    section(4, table_section):bits,
    section(5, memory_section):bits,
    section(6, global_section):bits,
    section(7, export_section):bits,
    section(9, element_section):bits,
    section(10, code_section):bits,
    section(11, data_section):bits
  >>
}

// ---- instruction helpers ----

pub const unreachable = <<0x00>>
// A blocktype of 0x00 is the empty (void) block type; it is not optional.
pub const block = <<0x02, 0x00>>
pub const loop = <<0x03, 0x00>>
pub const if_ = <<0x04, 0x00>>
pub const else_ = <<0x05>>
pub const end = <<0x0b>>
pub const drop = <<0x0f>>

pub fn local_get(index: Int) -> Instr {
  <<0x20, uleb(index):bits>>
}

pub fn local_set(index: Int) -> Instr {
  <<0x21, uleb(index):bits>>
}

pub fn global_get(index: Int) -> Instr {
  <<0x23, uleb(index):bits>>
}

pub fn global_set(index: Int) -> Instr {
  <<0x24, uleb(index):bits>>
}

pub fn i32_const(value: Int) -> Instr {
  <<0x41, sleb(value):bits>>
}

pub fn i64_const(value: Int) -> Instr {
  <<0x42, sleb(value):bits>>
}

// memarg is `align offset`, where align is the log2 of the requested alignment.
// We always request alignment 1 so any offset is legal.
pub fn i32_load(offset: Int) -> Instr {
  <<0x28, 0x00:8, uleb(offset):bits>>
}

pub fn i64_load(offset: Int) -> Instr {
  <<0x29, 0x00:8, uleb(offset):bits>>
}

pub fn i32_store(offset: Int) -> Instr {
  <<0x36, 0x00:8, uleb(offset):bits>>
}

pub fn i64_store(offset: Int) -> Instr {
  <<0x37, 0x00:8, uleb(offset):bits>>
}

pub fn i32_load8(offset: Int) -> Instr {
  <<0x2d, 0x00:8, uleb(offset):bits>>
}

pub fn i32_store8(offset: Int) -> Instr {
  <<0x3a, 0x00:8, uleb(offset):bits>>
}

pub fn br(depth: Int) -> Instr {
  <<0x0c, uleb(depth):bits>>
}

pub fn br_if(depth: Int) -> Instr {
  <<0x0d, uleb(depth):bits>>
}

pub fn call(index: Int) -> Instr {
  <<0x10, uleb(index):bits>>
}

pub fn call_indirect(sig: Int, table: Int) -> Instr {
  <<0x11, uleb(sig):bits, uleb(table):bits>>
}

pub const i32_add = <<0x6a>>
pub const i32_sub = <<0x6b>>
pub const i32_eq = <<0x46>>
pub const i32_eqz = <<0x45>>
pub const i64_add = <<0x7c>>
pub const i64_sub = <<0x7d>>
pub const i64_mul = <<0x7e>>
pub const i64_eq = <<0x50>>
pub const i64_lt_s = <<0x52>>
pub const i64_gt_s = <<0x53>>
pub const i32_ne = <<0x47>>
pub const i32_wrap_i64 = <<0x66>>
pub const i64_extend_i32_s = <<0x7a>>
