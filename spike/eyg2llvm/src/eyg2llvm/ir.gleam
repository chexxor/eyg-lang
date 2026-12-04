//// A second, independent reader of the EYG IR.
////
//// This is not the library decoder
//// (packages/gleam_ir/src/eyg/ir/dag_json.gleam); it is written from scratch
//// against spec/README.md so that the spike measures what a new backend has to
//// build before it can compile anything at all.

import gleam/bit_array
import gleam/dict
import gleam/dynamic/decode as d
import gleam/json

pub type Node {
  Variable(label: String)
  Lambda(label: String, body: Node)
  Apply(func: Node, argument: Node)
  Let(label: String, value: Node, then: Node)
  Binary(bytes: BitArray)
  Integer(value: Int)
  String(value: String)
  Tail
  Cons
  Vacant
  Empty
  Extend(label: String)
  Select(label: String)
  Overwrite(label: String)
  Tag(label: String)
  Case(label: String)
  NoCases
  Perform(label: String)
  Handle(label: String)
  Builtin(identifier: String)
  Reference(target: String)
}

/// Every node code the IR uses, in the order spec/README.md lists them.
/// The three extra entries ("#", "@", ".") are the three reference shapes.
pub const codes = [
  "v", "f", "a", "l", "x", "i", "s", "ta", "c", "z", "u", "e", "g", "o", "t", "m",
  "n", "p", "h", "b", "#", "@", ".",
]

fn cid() -> d.Decoder(String) {
  d.then(
    d.dict(d.string, d.string),
    fn(parts) {
      case dict.get(parts, "/") {
        Ok(value) -> d.success(value)
        Error(_) -> d.failure("", "CID map has no '/' entry")
      }
    },
  )
}

fn labelled(for: fn(String) -> Node) -> d.Decoder(Node) {
  use label <- d.field("l", d.string)
  d.success(for(label))
}

fn bytes() -> d.Decoder(BitArray) {
  use encoded <- d.field("/", d.field("bytes", d.string, d.success))
  case bit_array.base64_decode(encoded) {
    Ok(bits) -> d.success(bits)
    Error(_) -> d.failure(<<>>, "invalid base64")
  }
}

fn decoder() -> d.Decoder(Node) {
  use code <- d.field("0", d.string)
  case code {
    "v" -> labelled(Variable)
    "f" -> {
      use label <- d.field("l", d.string)
      use body <- d.field("b", decoder())
      d.success(Lambda(label, body))
    }
    "a" -> {
      use func <- d.field("f", decoder())
      use argument <- d.field("a", decoder())
      d.success(Apply(func, argument))
    }
    "l" -> {
      use label <- d.field("l", d.string)
      use value <- d.field("v", decoder())
      use then <- d.field("t", decoder())
      d.success(Let(label, value, then))
    }
    "x" -> {
      use value <- d.field("v", bytes())
      d.success(Binary(value))
    }
    "i" -> {
      use value <- d.field("v", d.int)
      d.success(Integer(value))
    }
    "s" -> {
      use value <- d.field("v", d.string)
      d.success(String(value))
    }
    "ta" -> d.success(Tail)
    "c" -> d.success(Cons)
    "z" -> d.success(Vacant)
    "u" -> d.success(Empty)
    "e" -> labelled(Extend)
    "g" -> labelled(Select)
    "o" -> labelled(Overwrite)
    "t" -> labelled(Tag)
    "m" -> labelled(Case)
    "n" -> d.success(NoCases)
    "p" -> labelled(Perform)
    "h" -> labelled(Handle)
    "b" -> labelled(Builtin)
    // dag-cbor writes a CID as a tagged map, {"/": "baguq..."}, so a content
    // reference is `l` holding that map, not a plain string.
    "#" -> {
      use target <- d.field("l", cid())
      d.success(Reference("cid:" <> target))
    }
    "@" -> {
      use package <- d.field("p", d.string)
      d.success(Reference("@" <> package))
    }
    "." -> {
      use location <- d.field("i", d.string)
      d.success(Reference(location))
    }
    _ -> d.failure(Vacant, "unknown node code " <> code)
  }
}

pub fn decode(source: String) -> Result(Node, json.DecodeError) {
  json.parse(source, decoder())
}

/// The node code of a decoded node, used for the coverage table.
pub fn code(node: Node) -> String {
  case node {
    Variable(_) -> "v"
    Lambda(_, _) -> "f"
    Apply(_, _) -> "a"
    Let(_, _, _) -> "l"
    Binary(_) -> "x"
    Integer(_) -> "i"
    String(_) -> "s"
    Tail -> "ta"
    Cons -> "c"
    Vacant -> "z"
    Empty -> "u"
    Extend(_) -> "e"
    Select(_) -> "g"
    Overwrite(_) -> "o"
    Tag(_) -> "t"
    Case(_) -> "m"
    NoCases -> "n"
    Perform(_) -> "p"
    Handle(_) -> "h"
    Builtin(_) -> "b"
    Reference(_) -> "#"
  }
}
