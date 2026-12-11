import dag_json as codec
import eyg/ir/integer
import eyg/ir/json_layout
import eyg/ir/tree as ir
import gleam/dynamic
import gleam/dynamic/decode as d
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import multiformats/cid/v1
import multiformats/hashes

fn label_decoder(
  for: fn(String) -> ir.Expression(meta),
  meta: meta,
) -> d.Decoder(ir.Node(meta)) {
  use label <- d.field("l", d.string)
  d.success(#(for(label), meta))
}

pub const vacant_cid =
  v1.Cid(
    297,
    hashes.Multihash(
      hashes.Sha256,
      <<
        143,
        171,
        132,
        193,
        178,
        239,
        11,
        237,
        187,
        22,
        81,
        164,
        153,
        54,
        34,
        109,
        16,
        139,
        216,
        209,
        66,
        180,
        135,
        86,
        79,
        251,
        7,
        31,
        89,
        235,
        100,
        152,
      >>,
    ),
  )

/// create a decoder that will parse JSON source to an annotated tree with the given metadata.
pub fn decoder(meta: meta) -> d.Decoder(ir.Node(meta)) {
  use switch <- d.field("0", d.string)
  case switch {
    "v" -> label_decoder(ir.Variable, meta)
    "f" -> {
      use label <- d.field("l", d.string)
      use body <- d.field("b", decoder(meta))
      d.success(#(ir.Lambda(label, body), meta))
    }
    "a" -> {
      use function <- d.field("f", decoder(meta))
      use argument <- d.field("a", decoder(meta))
      d.success(#(ir.Apply(function, argument), meta))
    }
    "l" -> {
      use label <- d.field("l", d.string)
      use value <- d.field("v", decoder(meta))
      use then <- d.field("t", decoder(meta))
      d.success(#(ir.Let(label, value, then), meta))
    }
    "x" -> {
      use bytes <- d.field("v", codec.decode_bytes())
      d.success(#(ir.Binary(bytes), meta))
    }
    "i" -> {
      use value <- d.field("v", d.int)
      // On the JavaScript target the native JSON parser rounds integers outside the safe range to the nearest double.
      // Reject values rather than returning a corrupted integer.
      // This could be made available on the decode library.
      case integer.is_safe(value) {
        True -> d.success(#(ir.Integer(value), meta))
        False ->
          d.failure(#(ir.Vacant, meta), "an exactly representable integer")
      }
    }
    "s" -> {
      use value <- d.field("v", d.string)
      d.success(#(ir.String(value), meta))
    }
    "ta" -> d.success(#(ir.Tail, meta))
    "c" -> d.success(#(ir.Cons, meta))
    "z" -> d.success(#(ir.Vacant, meta))
    "u" -> d.success(#(ir.Empty, meta))
    "e" -> label_decoder(ir.Extend, meta)
    "g" -> label_decoder(ir.Select, meta)
    "o" -> label_decoder(ir.Overwrite, meta)
    "t" -> label_decoder(ir.Tag, meta)
    "m" -> label_decoder(ir.Case, meta)
    "n" -> d.success(#(ir.NoCases, meta))
    "p" -> label_decoder(ir.Perform, meta)
    "h" -> label_decoder(ir.Handle, meta)
    "b" -> label_decoder(ir.Builtin, meta)
    "#" -> {
      use cid <- d.field("l", codec.decode_cid())
      d.success(#(ir.Reference(ir.Content(cid)), meta))
    }
    "@" -> {
      use package <- d.field("p", d.string)
      // version field used to be called release, so still uses r field in serialized code
      use version <- d.optional_field("r", None, d.map(d.int, Some))
      use module <- d.optional_field("l", None, d.map(codec.decode_cid(), Some))
      case version, module {
        None, None -> d.success(#(ir.Reference(ir.Package(package)), meta))
        Some(version), None ->
          d.success(#(ir.Reference(ir.Version(package, version)), meta))
        Some(version), Some(module) ->
          d.success(#(
            ir.Reference(ir.Pinned(ir.Release(package, version, module))),
            meta,
          ))
        None, Some(_) ->
          d.failure(
            #(ir.Vacant, meta),
            "a version when a module CID is present",
          )
      }
    }
    "." -> {
      use location <- d.field("i", d.string)
      d.success(#(ir.Reference(ir.Relative(location)), meta))
    }
    _ -> {
      d.failure(#(ir.Vacant, meta), "valid node key")
    }
  }
}

@deprecated("This function is tied to Nil metadata, use the `decoder` directly instead")
pub fn decode(
  json: dynamic.Dynamic,
) -> Result(ir.Node(Nil), List(d.DecodeError)) {
  d.run(json, decoder(Nil))
}

@deprecated("This function is tied to Nil metadata, use the `decoder` directly instead")
pub fn from_block(data: BitArray) -> Result(ir.Node(Nil), json.DecodeError) {
  json.parse_bits(data, decoder(Nil))
}

fn node(name: String, attributes: List(#(String, json.Json))) -> json.Json {
  codec.object([#("0", codec.string(name)), ..attributes])
}

fn label(value: String) -> #(String, json.Json) {
  #("l", codec.string(value))
}

pub fn to_data_model(tree: ir.Node(meta)) -> json.Json {
  let #(exp, _meta) = tree
  case exp {
    ir.Variable(x) -> node("v", [label(x)])
    // function
    ir.Lambda(x, body) -> node("f", [label(x), #("b", to_data_model(body))])
    ir.Apply(func, arg) ->
      node("a", [#("f", to_data_model(func)), #("a", to_data_model(arg))])
    ir.Let(x, value, then) ->
      [label(x), #("v", to_data_model(value)), #("t", to_data_model(then))]
      |> node("l", _)
    // b already taken when adding binary
    ir.Binary(b) -> node("x", [#("v", codec.binary(b))])
    ir.Integer(i) -> node("i", [#("v", codec.int(i))])
    // string
    ir.String(s) -> node("s", [#("v", codec.string(s))])
    ir.Tail -> node("ta", [])
    ir.Cons -> node("c", [])
    // zero
    ir.Vacant -> node("z", [])
    // unit
    ir.Empty -> node("u", [])
    ir.Extend(x) -> node("e", [label(x)])
    // get
    ir.Select(x) -> node("g", [label(x)])
    ir.Overwrite(x) -> node("o", [label(x)])
    ir.Tag(x) -> node("t", [label(x)])
    // match
    ir.Case(x) -> node("m", [label(x)])
    ir.NoCases -> node("n", [])
    ir.Perform(x) -> node("p", [label(x)])
    ir.Handle(x) -> node("h", [label(x)])
    ir.Builtin(x) -> node("b", [label(x)])
    ir.Reference(reference) ->
      case reference {
        ir.Content(identifier) -> node("#", [#("l", codec.cid(identifier))])
        ir.Package(package) -> node("@", [#("p", codec.string(package))])
        ir.Version(package, version) ->
          node("@", [
            #("p", codec.string(package)),
            #("r", codec.int(version)),
          ])
        ir.Pinned(ir.Release(package, version, module)) ->
          node("@", [
            #("p", codec.string(package)),
            #("r", codec.int(version)),
            #("l", codec.cid(module)),
          ])
        ir.Relative(location) -> node(".", [#("i", codec.string(location))])
      }
  }
}

/// Read a document and give every node the span of the bytes it was read from.
///
/// The envelope carries no position: the term is content addressed, so the wire
/// has no place to put one. A tool that has the document in hand - a reader of a
/// `.eyg.json` file - recovers the span of each node from the layout of that
/// document, matched node by node against the term it decodes to.
///
/// A document whose shape is not the shape of the term it decodes to claims no
/// positions: `Error(Nil)`, so the caller does a positionless read rather than
/// blame bytes that are not the node it means.
pub fn decode_spanned(
  text: String,
  give_span: fn(#(Int, Int)) -> meta,
) -> Result(ir.Node(meta), Nil) {
  use tree <- result.try(read_term(text))
  use layout <- result.try(json_layout.read(text))
  case corresponds(tree, layout) {
    True -> stamp(tree, layout, give_span)
    False -> Error(Nil)
  }
}

/// The document as a term, each node holding a placeholder for the span it is
/// given once the layout is matched against it. A document that is not a term in
/// this grammar claims no positions, so the decode error is not carried: there is
/// nothing here to report a position in.
fn read_term(text: String) -> Result(ir.Node(#(Int, Int)), Nil) {
  json.parse(text, decoder(#(0, 0)))
  |> result.map_error(fn(_decode_error) { Nil })
}

/// Does the document hold exactly the shape of the term it decoded to?
///
/// A node is recognised by the member names it is written with, paired by name and
/// never by order: this codec sorts the members of an object, so the order a
/// document was written in is not the order the children of a term are in. A
/// document with an extra member, or the same member twice, is not this node -
/// whatever its bytes are, they are not the bytes of the node being blamed.
fn corresponds(node: ir.Node(#(Int, Int)), layout: json_layout.Value) -> Bool {
  let #(expression, _placeholder) = node
  case layout.kind {
    json_layout.Object(fields) -> {
      let names =
        fields
        |> list.map(fn(field) {
          let #(name, _value) = field
          name
        })
        |> list.sort(by: string.compare)
      names == member_names(expression) && children_match(expression, layout)
    }
    _ -> False
  }
}

/// The member names a node of this term is written with, in the order the codec
/// sorts them. A document that decoded to this node has all of them; one more and
/// it is a different document.
fn member_names(expression: ir.Expression(#(Int, Int))) -> List(String) {
  case expression {
    ir.Variable(_) -> ["0", "l"]
    ir.Lambda(_, _) -> ["0", "b", "l"]
    ir.Apply(_, _) -> ["0", "a", "f"]
    ir.Let(_, _, _) -> ["0", "l", "t", "v"]
    ir.Binary(_) | ir.Integer(_) | ir.String(_) -> ["0", "v"]
    ir.Extend(_)
    | ir.Select(_)
    | ir.Overwrite(_)
    | ir.Tag(_)
    | ir.Case(_)
    | ir.Perform(_)
    | ir.Handle(_)
    | ir.Builtin(_) -> ["0", "l"]
    ir.Tail | ir.Cons | ir.Vacant | ir.Empty | ir.NoCases -> ["0"]
    ir.Reference(reference) ->
      case reference {
        ir.Content(_) -> ["0", "l"]
        ir.Package(_) -> ["0", "p"]
        ir.Version(_, _) -> ["0", "p", "r"]
        ir.Pinned(_) -> ["0", "l", "p", "r"]
        ir.Relative(_) -> ["0", "i"]
      }
  }
}

fn children_match(
  expression: ir.Expression(#(Int, Int)),
  layout: json_layout.Value,
) -> Bool {
  case expression {
    ir.Lambda(_, body) -> child_matches(body, layout, "b")
    ir.Apply(function, argument) ->
      child_matches(function, layout, "f")
      && child_matches(argument, layout, "a")
    ir.Let(_, value, then) ->
      child_matches(value, layout, "v") && child_matches(then, layout, "t")
    _ -> True
  }
}

fn child_matches(
  node: ir.Node(#(Int, Int)),
  layout: json_layout.Value,
  name: String,
) -> Bool {
  case json_layout.member(layout, name) {
    Ok(found) -> corresponds(node, found)
    Error(_) -> False
  }
}

/// Rebuild the tree with each node holding its own span.
fn stamp(
  node: ir.Node(#(Int, Int)),
  layout: json_layout.Value,
  give_span: fn(#(Int, Int)) -> meta,
) -> Result(ir.Node(meta), Nil) {
  let #(expression, _placeholder) = node
  case expression {
    ir.Lambda(label, body) -> {
      use body_layout <- result.try(json_layout.member(layout, "b"))
      use stamped <- result.try(stamp(body, body_layout, give_span))
      Ok(#(ir.Lambda(label, stamped), give_span(layout.span)))
    }
    ir.Apply(function, argument) -> {
      use function_layout <- result.try(json_layout.member(layout, "f"))
      use argument_layout <- result.try(json_layout.member(layout, "a"))
      use stamped_function <- result.try(stamp(
        function,
        function_layout,
        give_span,
      ))
      use stamped_argument <- result.try(stamp(
        argument,
        argument_layout,
        give_span,
      ))
      Ok(#(ir.Apply(stamped_function, stamped_argument), give_span(layout.span)))
    }
    ir.Let(label, value, then) -> {
      use value_layout <- result.try(json_layout.member(layout, "v"))
      use then_layout <- result.try(json_layout.member(layout, "t"))
      use stamped_value <- result.try(stamp(value, value_layout, give_span))
      use stamped_then <- result.try(stamp(then, then_layout, give_span))
      Ok(#(ir.Let(label, stamped_value, stamped_then), give_span(layout.span)))
    }
    // A leaf: the bytes of the object it was read from. Nothing below it to
    // give a span, so the node keeps the whole object.
    _ ->
      Ok(ir.map_annotation(node, fn(_placeholder) { give_span(layout.span) }))
  }
}

pub fn to_block(data: ir.Node(meta)) -> BitArray {
  codec.encode(to_data_model(data))
}

pub fn to_string(data: ir.Node(meta)) -> String {
  json.to_string(to_data_model(data))
}
