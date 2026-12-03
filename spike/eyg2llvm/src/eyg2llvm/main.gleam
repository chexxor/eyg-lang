//// Read an EYG IR dag-json file, lower it to LLVM IR, and write out.ll.
////
////   gleam run --module eyg2llvm/main --target javascript --runtime node
////
//// Paths are fixed because gleam_stdlib has no argv and adding one would mean
//// adding an effect to the language this spike is measuring.

import eyg2llvm/compile
import eyg2llvm/ir
import gleam/bit_array
import gleam/io
import gleam/int
import gleam/list
import gleam/string
import simplifile

pub fn main() {
  case simplifile.read("runtime.ll") {
    Error(_) -> io.println("cannot read runtime.ll")
    Ok(runtime) -> {
      case simplifile.read("in.json") {
        Error(_) -> io.println("cannot read in.json")
        Ok(source) -> {
          case ir.decode(source) {
            Error(reason) -> io.println("cannot decode IR: " <> string.inspect(reason))
            Ok(tree) -> {
              let #(text, ctx) = compile.module(tree, runtime)
              let stats = [
                "ll lines: " <> int.to_string(list.length(string.split(text, "\n"))),
                "ll bytes: " <> int.to_string(bit_array.byte_size(bit_array.from_string(text))),
                "emitted functions: " <> int.to_string(list.length(ctx.funcs)),
                "lowered kinds: " <> int.to_string(list.length(uniq(ctx.lowered))),
                "rejected kinds: " <> int.to_string(list.length(uniq(ctx.rejected))),
              ]
              io.println(string.join(stats, "\n"))
              io.println("lowered nodes: " <> string.join(uniq(ctx.lowered), ", "))
              io.println("rejected nodes: " <> string.join(uniq(ctx.rejected), ", "))
              case simplifile.write("out.ll", text) {
                Ok(_) -> io.println("wrote out.ll")
                Error(_) -> io.println("write failed")
              }
            }
          }
        }
      }
    }
  }
}

fn uniq(items: List(String)) -> List(String) {
  list.fold(items, [], fn(acc, item) {
    case list.contains(acc, item) {
      True -> acc
      False -> [item, ..acc]
    }
  })
  |> list.reverse
}
