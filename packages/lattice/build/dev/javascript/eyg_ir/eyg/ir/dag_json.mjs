import * as $codec from "../../../dag_json/dag_json.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $dynamic from "../../../gleam_stdlib/gleam/dynamic.mjs";
import * as $d from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $hashes from "../../../multiformats/multiformats/hashes.mjs";
import * as $integer from "../../eyg/ir/integer.mjs";
import * as $json_layout from "../../eyg/ir/json_layout.mjs";
import * as $ir from "../../eyg/ir/tree.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  isEqual,
  toBitArray,
} from "../../gleam.mjs";

export const vacant_cid = /* @__PURE__ */ new $v1.Cid(
  297,
  /* @__PURE__ */ new $hashes.Multihash(
    $hashes.Algorithm$Sha256$const,
    /* @__PURE__ */ toBitArray([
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
    ]),
  ),
);

function label_decoder(for$, meta) {
  return $d.field(
    "l",
    $d.string,
    (label) => { return $d.success([for$(label), meta]); },
  );
}

/**
 * create a decoder that will parse JSON source to an annotated tree with the given metadata.
 */
export function decoder(meta) {
  return $d.field(
    "0",
    $d.string,
    (switch$) => {
      if (switch$ === "v") {
        return label_decoder((var0) => { return new $ir.Variable(var0); }, meta);
      } else if (switch$ === "f") {
        return $d.field(
          "l",
          $d.string,
          (label) => {
            return $d.field(
              "b",
              decoder(meta),
              (body) => {
                return $d.success([new $ir.Lambda(label, body), meta]);
              },
            );
          },
        );
      } else if (switch$ === "a") {
        return $d.field(
          "f",
          decoder(meta),
          (function$) => {
            return $d.field(
              "a",
              decoder(meta),
              (argument) => {
                return $d.success([new $ir.Apply(function$, argument), meta]);
              },
            );
          },
        );
      } else if (switch$ === "l") {
        return $d.field(
          "l",
          $d.string,
          (label) => {
            return $d.field(
              "v",
              decoder(meta),
              (value) => {
                return $d.field(
                  "t",
                  decoder(meta),
                  (then$) => {
                    return $d.success([new $ir.Let(label, value, then$), meta]);
                  },
                );
              },
            );
          },
        );
      } else if (switch$ === "x") {
        return $d.field(
          "v",
          $codec.decode_bytes(),
          (bytes) => { return $d.success([new $ir.Binary(bytes), meta]); },
        );
      } else if (switch$ === "i") {
        return $d.field(
          "v",
          $d.int,
          (value) => {
            let $ = $integer.is_safe(value);
            if ($) {
              return $d.success([new $ir.Integer(value), meta]);
            } else {
              return $d.failure(
                [$ir.Expression$Vacant$const, meta],
                "an exactly representable integer",
              );
            }
          },
        );
      } else if (switch$ === "s") {
        return $d.field(
          "v",
          $d.string,
          (value) => { return $d.success([new $ir.String(value), meta]); },
        );
      } else if (switch$ === "ta") {
        return $d.success([$ir.Expression$Tail$const, meta]);
      } else if (switch$ === "c") {
        return $d.success([$ir.Expression$Cons$const, meta]);
      } else if (switch$ === "z") {
        return $d.success([$ir.Expression$Vacant$const, meta]);
      } else if (switch$ === "u") {
        return $d.success([$ir.Expression$Empty$const, meta]);
      } else if (switch$ === "e") {
        return label_decoder((var0) => { return new $ir.Extend(var0); }, meta);
      } else if (switch$ === "g") {
        return label_decoder((var0) => { return new $ir.Select(var0); }, meta);
      } else if (switch$ === "o") {
        return label_decoder(
          (var0) => { return new $ir.Overwrite(var0); },
          meta,
        );
      } else if (switch$ === "t") {
        return label_decoder((var0) => { return new $ir.Tag(var0); }, meta);
      } else if (switch$ === "m") {
        return label_decoder((var0) => { return new $ir.Case(var0); }, meta);
      } else if (switch$ === "n") {
        return $d.success([$ir.Expression$NoCases$const, meta]);
      } else if (switch$ === "p") {
        return label_decoder((var0) => { return new $ir.Perform(var0); }, meta);
      } else if (switch$ === "h") {
        return label_decoder((var0) => { return new $ir.Handle(var0); }, meta);
      } else if (switch$ === "b") {
        return label_decoder((var0) => { return new $ir.Builtin(var0); }, meta);
      } else if (switch$ === "#") {
        return $d.field(
          "l",
          $codec.decode_cid(),
          (cid) => {
            return $d.success([new $ir.Reference(new $ir.Content(cid)), meta]);
          },
        );
      } else if (switch$ === "@") {
        return $d.field(
          "p",
          $d.string,
          (package$) => {
            return $d.optional_field(
              "r",
              Option$None$const,
              $d.map($d.int, (var0) => { return new Some(var0); }),
              (version) => {
                return $d.optional_field(
                  "l",
                  Option$None$const,
                  $d.map(
                    $codec.decode_cid(),
                    (var0) => { return new Some(var0); },
                  ),
                  (module) => {
                    if (version instanceof Some) {
                      if (module instanceof Some) {
                        let version$1 = version[0];
                        let module$1 = module[0];
                        return $d.success(
                          [
                            new $ir.Reference(
                              new $ir.Pinned(
                                new $ir.Release(package$, version$1, module$1),
                              ),
                            ),
                            meta,
                          ],
                        );
                      } else {
                        let version$1 = version[0];
                        return $d.success(
                          [
                            new $ir.Reference(
                              new $ir.Version(package$, version$1),
                            ),
                            meta,
                          ],
                        );
                      }
                    } else if (module instanceof Some) {
                      return $d.failure(
                        [$ir.Expression$Vacant$const, meta],
                        "a version when a module CID is present",
                      );
                    } else {
                      return $d.success(
                        [new $ir.Reference(new $ir.Package(package$)), meta],
                      );
                    }
                  },
                );
              },
            );
          },
        );
      } else if (switch$ === ".") {
        return $d.field(
          "i",
          $d.string,
          (location) => {
            return $d.success(
              [new $ir.Reference(new $ir.Relative(location)), meta],
            );
          },
        );
      } else {
        return $d.failure([$ir.Expression$Vacant$const, meta], "valid node key");
      }
    },
  );
}

export function decode(json) {
  return $d.run(json, decoder(undefined));
}

export function from_block(data) {
  return $json.parse_bits(data, decoder(undefined));
}

function node(name, attributes) {
  return $codec.object(listPrepend(["0", $codec.string(name)], attributes));
}

function label(value) {
  return ["l", $codec.string(value)];
}

export function to_data_model(tree) {
  let exp = tree[0];
  if (exp instanceof $ir.Variable) {
    let x = exp.label;
    return node("v", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Lambda) {
    let x = exp.label;
    let body = exp.body;
    return node(
      "f",
      listPrepend(
        label(x),
        listPrepend(["b", to_data_model(body)], $List$Empty$const),
      ),
    );
  } else if (exp instanceof $ir.Apply) {
    let func = exp.func;
    let arg = exp.argument;
    return node(
      "a",
      listPrepend(
        ["f", to_data_model(func)],
        listPrepend(["a", to_data_model(arg)], $List$Empty$const),
      ),
    );
  } else if (exp instanceof $ir.Let) {
    let x = exp.label;
    let value = exp.definition;
    let then$ = exp.body;
    let _pipe = listPrepend(
      label(x),
      listPrepend(
        ["v", to_data_model(value)],
        listPrepend(["t", to_data_model(then$)], $List$Empty$const),
      ),
    );
    return ((_capture) => { return node("l", _capture); })(_pipe);
  } else if (exp instanceof $ir.Binary) {
    let b = exp.value;
    return node("x", listPrepend(["v", $codec.binary(b)], $List$Empty$const));
  } else if (exp instanceof $ir.Integer) {
    let i = exp.value;
    return node("i", listPrepend(["v", $codec.int(i)], $List$Empty$const));
  } else if (exp instanceof $ir.String) {
    let s = exp.value;
    return node("s", listPrepend(["v", $codec.string(s)], $List$Empty$const));
  } else if (exp instanceof $ir.Tail) {
    return node("ta", $List$Empty$const);
  } else if (exp instanceof $ir.Cons) {
    return node("c", $List$Empty$const);
  } else if (exp instanceof $ir.Vacant) {
    return node("z", $List$Empty$const);
  } else if (exp instanceof $ir.Empty) {
    return node("u", $List$Empty$const);
  } else if (exp instanceof $ir.Extend) {
    let x = exp.label;
    return node("e", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Select) {
    let x = exp.label;
    return node("g", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Overwrite) {
    let x = exp.label;
    return node("o", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Tag) {
    let x = exp.label;
    return node("t", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Case) {
    let x = exp.label;
    return node("m", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.NoCases) {
    return node("n", $List$Empty$const);
  } else if (exp instanceof $ir.Perform) {
    let x = exp.label;
    return node("p", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Handle) {
    let x = exp.label;
    return node("h", listPrepend(label(x), $List$Empty$const));
  } else if (exp instanceof $ir.Builtin) {
    let x = exp.identifier;
    return node("b", listPrepend(label(x), $List$Empty$const));
  } else {
    let reference = exp.reference;
    if (reference instanceof $ir.Content) {
      let identifier = reference.cid;
      return node(
        "#",
        listPrepend(["l", $codec.cid(identifier)], $List$Empty$const),
      );
    } else if (reference instanceof $ir.Package) {
      let package$ = reference.package;
      return node(
        "@",
        listPrepend(["p", $codec.string(package$)], $List$Empty$const),
      );
    } else if (reference instanceof $ir.Version) {
      let package$ = reference.package;
      let version = reference.version;
      return node(
        "@",
        listPrepend(
          ["p", $codec.string(package$)],
          listPrepend(["r", $codec.int(version)], $List$Empty$const),
        ),
      );
    } else if (reference instanceof $ir.Pinned) {
      let package$ = reference.release.package;
      let version = reference.release.version;
      let module = reference.release.module;
      return node(
        "@",
        listPrepend(
          ["p", $codec.string(package$)],
          listPrepend(
            ["r", $codec.int(version)],
            listPrepend(["l", $codec.cid(module)], $List$Empty$const),
          ),
        ),
      );
    } else {
      let location = reference.location;
      return node(
        ".",
        listPrepend(["i", $codec.string(location)], $List$Empty$const),
      );
    }
  }
}

/**
 * Rebuild the tree with each node holding its own span.
 * 
 * @ignore
 */
function stamp(node, layout, give_span) {
  let expression = node[0];
  if (expression instanceof $ir.Lambda) {
    let label$1 = expression.label;
    let body = expression.body;
    return $result.try$(
      $json_layout.member(layout, "b"),
      (body_layout) => {
        return $result.try$(
          stamp(body, body_layout, give_span),
          (stamped) => {
            return new Ok(
              [new $ir.Lambda(label$1, stamped), give_span(layout.span)],
            );
          },
        );
      },
    );
  } else if (expression instanceof $ir.Apply) {
    let function$ = expression.func;
    let argument = expression.argument;
    return $result.try$(
      $json_layout.member(layout, "f"),
      (function_layout) => {
        return $result.try$(
          $json_layout.member(layout, "a"),
          (argument_layout) => {
            return $result.try$(
              stamp(function$, function_layout, give_span),
              (stamped_function) => {
                return $result.try$(
                  stamp(argument, argument_layout, give_span),
                  (stamped_argument) => {
                    return new Ok(
                      [
                        new $ir.Apply(stamped_function, stamped_argument),
                        give_span(layout.span),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  } else if (expression instanceof $ir.Let) {
    let label$1 = expression.label;
    let value = expression.definition;
    let then$ = expression.body;
    return $result.try$(
      $json_layout.member(layout, "v"),
      (value_layout) => {
        return $result.try$(
          $json_layout.member(layout, "t"),
          (then_layout) => {
            return $result.try$(
              stamp(value, value_layout, give_span),
              (stamped_value) => {
                return $result.try$(
                  stamp(then$, then_layout, give_span),
                  (stamped_then) => {
                    return new Ok(
                      [
                        new $ir.Let(label$1, stamped_value, stamped_then),
                        give_span(layout.span),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  } else {
    return new Ok(
      $ir.map_annotation(node, (_) => { return give_span(layout.span); }),
    );
  }
}

/**
 * The member names a node of this term is written with, in the order the codec
 * sorts them. A document that decoded to this node has all of them; one more and
 * it is a different document.
 * 
 * @ignore
 */
function member_names(expression) {
  if (expression instanceof $ir.Variable) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Lambda) {
    return listPrepend(
      "0",
      listPrepend("b", listPrepend("l", $List$Empty$const)),
    );
  } else if (expression instanceof $ir.Apply) {
    return listPrepend(
      "0",
      listPrepend("a", listPrepend("f", $List$Empty$const)),
    );
  } else if (expression instanceof $ir.Let) {
    return listPrepend(
      "0",
      listPrepend("l", listPrepend("t", listPrepend("v", $List$Empty$const))),
    );
  } else if (expression instanceof $ir.Binary) {
    return listPrepend("0", listPrepend("v", $List$Empty$const));
  } else if (expression instanceof $ir.Integer) {
    return listPrepend("0", listPrepend("v", $List$Empty$const));
  } else if (expression instanceof $ir.String) {
    return listPrepend("0", listPrepend("v", $List$Empty$const));
  } else if (expression instanceof $ir.Tail) {
    return listPrepend("0", $List$Empty$const);
  } else if (expression instanceof $ir.Cons) {
    return listPrepend("0", $List$Empty$const);
  } else if (expression instanceof $ir.Vacant) {
    return listPrepend("0", $List$Empty$const);
  } else if (expression instanceof $ir.Empty) {
    return listPrepend("0", $List$Empty$const);
  } else if (expression instanceof $ir.Extend) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Select) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Overwrite) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Tag) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Case) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.NoCases) {
    return listPrepend("0", $List$Empty$const);
  } else if (expression instanceof $ir.Perform) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Handle) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else if (expression instanceof $ir.Builtin) {
    return listPrepend("0", listPrepend("l", $List$Empty$const));
  } else {
    let reference = expression.reference;
    if (reference instanceof $ir.Content) {
      return listPrepend("0", listPrepend("l", $List$Empty$const));
    } else if (reference instanceof $ir.Package) {
      return listPrepend("0", listPrepend("p", $List$Empty$const));
    } else if (reference instanceof $ir.Version) {
      return listPrepend(
        "0",
        listPrepend("p", listPrepend("r", $List$Empty$const)),
      );
    } else if (reference instanceof $ir.Pinned) {
      return listPrepend(
        "0",
        listPrepend("l", listPrepend("p", listPrepend("r", $List$Empty$const))),
      );
    } else {
      return listPrepend("0", listPrepend("i", $List$Empty$const));
    }
  }
}

function child_matches(node, layout, name) {
  let $ = $json_layout.member(layout, name);
  if ($ instanceof Ok) {
    let found = $[0];
    return corresponds(node, found);
  } else {
    return false;
  }
}

function children_match(expression, layout) {
  if (expression instanceof $ir.Lambda) {
    let body = expression.body;
    return child_matches(body, layout, "b");
  } else if (expression instanceof $ir.Apply) {
    let function$ = expression.func;
    let argument = expression.argument;
    return child_matches(function$, layout, "f") && child_matches(
      argument,
      layout,
      "a",
    );
  } else if (expression instanceof $ir.Let) {
    let value = expression.definition;
    let then$ = expression.body;
    return child_matches(value, layout, "v") && child_matches(
      then$,
      layout,
      "t",
    );
  } else {
    return true;
  }
}

/**
 * Does the document hold exactly the shape of the term it decoded to?
 *
 * A node is recognised by the member names it is written with, paired by name and
 * never by order: this codec sorts the members of an object, so the order a
 * document was written in is not the order the children of a term are in. A
 * document with an extra member, or the same member twice, is not this node -
 * whatever its bytes are, they are not the bytes of the node being blamed.
 * 
 * @ignore
 */
function corresponds(node, layout) {
  let expression = node[0];
  let $ = layout.kind;
  if ($ instanceof $json_layout.Object) {
    let fields = $[0];
    let _block;
    let _pipe = fields;
    let _pipe$1 = $list.map(
      _pipe,
      (field) => {
        let name = field[0];
        return name;
      },
    );
    _block = $list.sort(_pipe$1, $string.compare);
    let names = _block;
    return (isEqual(names, member_names(expression))) && children_match(
      expression,
      layout,
    );
  } else {
    return false;
  }
}

/**
 * The document as a term, each node holding a placeholder for the span it is
 * given once the layout is matched against it. A document that is not a term in
 * this grammar claims no positions, so the decode error is not carried: there is
 * nothing here to report a position in.
 * 
 * @ignore
 */
function read_term(text) {
  let _pipe = $json.parse(text, decoder([0, 0]));
  return $result.map_error(_pipe, (_) => { return undefined; });
}

/**
 * Read a document and give every node the span of the bytes it was read from.
 *
 * The envelope carries no position: the term is content addressed, so the wire
 * has no place to put one. A tool that has the document in hand - a reader of a
 * `.eyg.json` file - recovers the span of each node from the layout of that
 * document, matched node by node against the term it decodes to.
 *
 * A document whose shape is not the shape of the term it decodes to claims no
 * positions: `Error(Nil)`, so the caller does a positionless read rather than
 * blame bytes that are not the node it means.
 */
export function decode_spanned(text, give_span) {
  return $result.try$(
    read_term(text),
    (tree) => {
      return $result.try$(
        $json_layout.read(text),
        (layout) => {
          let $ = corresponds(tree, layout);
          if ($) {
            return stamp(tree, layout, give_span);
          } else {
            return new Error(undefined);
          }
        },
      );
    },
  );
}

export function to_block(data) {
  return $codec.encode(to_data_model(data));
}

export function to_string(data) {
  return $json.to_string(to_data_model(data));
}
