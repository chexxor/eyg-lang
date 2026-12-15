//// Read an EYG IR dag-json file, lower it to WebAssembly text, and write the
//// module plus the coverage statistics this spike is about.
////
//// Run from this directory:
////   gleam run --module eyg2wasm/main --target javascript --runtime node
//// Paths are fixed because gleam_stdlib has no argv.

import eyg2wasm/compile
import eyg2wasm/ir
import gleam/bit_array
import gleam/io
import gleam/int
import gleam/list
import gleam/string
import simplifile

pub fn main() {
  case simplifile.read("in.json") {
    Error(_) -> io.println("cannot read in.json")
    Ok(source) -> {
      case ir.decode(source) {
        Error(reason) -> io.println("cannot decode IR: " <> string.inspect(reason))
        Ok(tree) -> {
          let #(ctx, body) = compile.compile(tree)
          let text = compile.module(ctx, body)
          let stats = [
            "functions: " <> int.to_string(39 + list.length(ctx.funcs) + 1),
            "user lambdas: " <> int.to_string(list.length(ctx.funcs)),
            "wat lines: " <> int.to_string(list.length(string.split(text, "\n"))),
            "wat bytes: " <> int.to_string(bit_array.byte_size(bit_array.from_string(text))),
            "lowered kinds: " <> int.to_string(list.length(uniq(ctx.lowered))),
            "rejected kinds: " <> int.to_string(list.length(uniq(ctx.rejected))),
          ]
          io.println(string.join(stats, "\n"))
          io.println("lowered nodes: " <> string.join(uniq(ctx.lowered), ", "))
          io.println("rejected nodes: " <> string.join(uniq(ctx.rejected), ", "))
          case simplifile.write("out.wat", text) {
            Ok(_) -> io.println("wrote out.wat")
            Error(_) -> io.println("write failed")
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
