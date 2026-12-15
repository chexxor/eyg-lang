import * as $infer from "../../eyg_analysis/eyg/analysis/inference/levels_j/contextual.mjs";
import * as $binding from "../../eyg_analysis/eyg/analysis/type_/binding.mjs";
import * as $error from "../../eyg_analysis/eyg/analysis/type_/binding/error.mjs";
import * as $unify from "../../eyg_analysis/eyg/analysis/type_/binding/unify.mjs";
import * as $t from "../../eyg_analysis/eyg/analysis/type_/isomorphic.mjs";
import * as $capture from "../../eyg_interpreter/eyg/interpreter/capture.mjs";
import * as $v from "../../eyg_interpreter/eyg/interpreter/value.mjs";
import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../gleam_stdlib/gleam/dict.mjs";
import * as $stdlib$dict from "../../gleam_stdlib/gleam/dict.mjs";
import * as $io from "../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $v1 from "../../multiformats/multiformats/cid/v1.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  NonEmpty as $NonEmpty,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
  bitArraySlice,
  bitArraySliceToInt,
  BitArray as $BitArray,
  List as $List,
  UtfCodepoint as $UtfCodepoint,
} from "../gleam.mjs";
import * as $e from "../morph/editable.mjs";
import * as $projection from "../morph/projection.mjs";

const FILEPATH = "src/morph/analysis.gleam";

export class Release extends $CustomType {
  constructor(package$, version, module) {
    super();
    this.package = package$;
    this.version = version;
    this.module = module;
  }
}
export const Release$Release = (package$, version, module) =>
  new Release(package$, version, module);
export const Release$isRelease = (value) => value instanceof Release;
export const Release$Release$package = (value) => value.package;
export const Release$Release$0 = (value) => value.package;
export const Release$Release$version = (value) => value.version;
export const Release$Release$1 = (value) => value.version;
export const Release$Release$module = (value) => value.module;
export const Release$Release$2 = (value) => value.module;

export class Context extends $CustomType {
  constructor(bindings, scope, effects, references, index) {
    super();
    this.bindings = bindings;
    this.scope = scope;
    this.effects = effects;
    this.references = references;
    this.index = index;
  }
}
export const Context$Context = (bindings, scope, effects, references, index) =>
  new Context(bindings, scope, effects, references, index);
export const Context$isContext = (value) => value instanceof Context;
export const Context$Context$bindings = (value) => value.bindings;
export const Context$Context$0 = (value) => value.bindings;
export const Context$Context$scope = (value) => value.scope;
export const Context$Context$1 = (value) => value.scope;
export const Context$Context$effects = (value) => value.effects;
export const Context$Context$2 = (value) => value.effects;
export const Context$Context$references = (value) => value.references;
export const Context$Context$3 = (value) => value.references;
export const Context$Context$index = (value) => value.index;
export const Context$Context$4 = (value) => value.index;

export class Analysis extends $CustomType {
  constructor(bindings, inferred, context) {
    super();
    this.bindings = bindings;
    this.inferred = inferred;
    this.context = context;
  }
}
export const Analysis$Analysis = (bindings, inferred, context) =>
  new Analysis(bindings, inferred, context);
export const Analysis$isAnalysis = (value) => value instanceof Analysis;
export const Analysis$Analysis$bindings = (value) => value.bindings;
export const Analysis$Analysis$0 = (value) => value.bindings;
export const Analysis$Analysis$inferred = (value) => value.inferred;
export const Analysis$Analysis$1 = (value) => value.inferred;
export const Analysis$Analysis$context = (value) => value.context;
export const Analysis$Analysis$2 = (value) => value.context;

export function context() {
  return new Context(
    $dict.new$(),
    $List$Empty$const,
    $List$Empty$const,
    $dict.new$(),
    $List$Empty$const,
  );
}

export function value_to_type(value, bindings, meta) {
  if (value instanceof $v.Binary) {
    return [$t.Type$Binary$const, bindings];
  } else if (value instanceof $v.Integer) {
    return [$t.Type$Integer$const, bindings];
  } else if (value instanceof $v.String) {
    return [$t.Type$String$const, bindings];
  } else if (value instanceof $v.LinkedList) {
    let $ = value.elements;
    if ($ instanceof $Empty) {
      let level = 0;
      let $1 = $binding.poly(level, bindings);
      let var$ = $1[0];
      let bindings$1 = $1[1];
      return [new $t.List(var$), bindings$1];
    } else {
      let item = $.head;
      let $1 = value_to_type(item, bindings, meta);
      let item_type = $1[0];
      let bindings$1 = $1[1];
      return [new $t.List(item_type), bindings$1];
    }
  } else if (value instanceof $v.Record) {
    let fields = value.fields;
    let fields$1 = $dict.to_list(fields);
    let $ = $list.map_fold(
      fields$1,
      bindings,
      (bindings, field) => {
        let label = field[0];
        let value$1 = field[1];
        let $1 = value_to_type(value$1, bindings, meta);
        let type_ = $1[0];
        let bindings$1 = $1[1];
        return [bindings$1, [label, type_]];
      },
    );
    let bindings$1 = $[0];
    let fields$2 = $[1];
    let rows$1 = $list.fold_right(
      fields$2,
      $t.Type$Empty$const,
      (rest, field) => {
        let label = field[0];
        let type_ = field[1];
        return new $t.RowExtend(label, type_, rest);
      },
    );
    return [new $t.Record(rows$1), bindings$1];
  } else if (value instanceof $v.Tagged) {
    let label = value.label;
    let value$1 = value.value;
    let $ = value_to_type(value$1, bindings, meta);
    let type_ = $[0];
    let bindings$1 = $[1];
    let level = 0;
    let $1 = $binding.poly(level, bindings$1);
    let var$ = $1[0];
    let bindings$2 = $1[1];
    return [new $t.Union(new $t.RowExtend(label, type_, var$)), bindings$2];
  } else if (value instanceof $v.Closure) {
    let _block;
    let _record = $infer.pure();
    _block = new $infer.Context(
      _record.env,
      _record.eff,
      0,
      bindings,
      _record.expected_type,
    );
    let icontext = _block;
    let _block$1;
    let _pipe = $capture.capture(value, meta);
    _block$1 = ((_capture) => {
      return $infer.check_with_references(icontext, $dict.new$(), _capture);
    })(_pipe);
    let $ = _block$1;
    let bindings$1 = $.bindings;
    let tree = $.tree;
    let $1 = tree[1];
    let type_ = $1[1];
    return [$binding.gen(type_, -1, bindings$1), bindings$1];
  } else {
    let $ = value.switch;
    if ($ instanceof $v.Builtin) {
      let args = value.arguments;
      let id = $.identifier;
      let $1 = $list.key_find($infer.builtins(), id);
      if ($1 instanceof Ok) {
        let func = $1[0];
        let $2 = $binding.instantiate(func, 1, bindings);
        let func$1 = $2[0];
        let bindings$1 = $2[1];
        let $3 = $list.fold(
          args,
          [func$1, bindings$1],
          (acc, arg) => {
            let level = 1;
            let func$2 = acc[0];
            let bindings$2 = acc[1];
            let $4 = value_to_type(arg, bindings$2, meta);
            let t_arg = $4[0];
            let bindings$3 = $4[1];
            let $5 = $binding.instantiate(t_arg, 1, bindings$3);
            let t_arg$1 = $5[0];
            let bindings$4 = $5[1];
            let $6 = $binding.mono(level, bindings$4);
            let ty_ret = $6[0];
            let bindings$5 = $6[1];
            let $7 = $binding.mono(level, bindings$5);
            let test_eff = $7[0];
            let bindings$6 = $7[1];
            let _block;
            let $8 = $unify.unify_with_bindings(
              new $t.Fun(t_arg$1, test_eff, ty_ret),
              func$2,
              level,
              bindings$6,
            );
            if ($8 instanceof Ok) {
              let bindings$7 = $8[0];
              _block = bindings$7;
            } else {
              let bindings$7 = $8[0][1];
              _block = bindings$7;
            }
            let bindings$7 = _block;
            return [ty_ret, bindings$7];
          },
        );
        let func$2 = $3[0];
        let bindings$2 = $3[1];
        return [$binding.gen(func$2, 1, bindings$2), bindings$2];
      } else {
        throw makeError(
          "panic",
          FILEPATH,
          "morph/analysis",
          153,
          "value_to_type",
          "where did this builtin come from",
          {}
        )
      }
    } else {
      $io.println($string.inspect(value));
      throw makeError(
        "panic",
        FILEPATH,
        "morph/analysis",
        158,
        "value_to_type",
        "These value cannot be cast to a type, they should not occur in the standard editable programs",
        {}
      )
    }
  }
}

export function env_to_tenv(scope, meta) {
  let bindings = $dict.new$();
  return $list.map_fold(
    scope,
    bindings,
    (bindings, pair) => {
      let var$ = pair[0];
      let value = pair[1];
      let $ = value_to_type(value, bindings, meta);
      let type_ = $[0];
      let bindings$1 = $[1];
      return [bindings$1, [var$, type_]];
    },
  );
}

export function within_environment(runtime_env, meta) {
  let $ = env_to_tenv(runtime_env, meta);
  let bindings = $[0];
  let scope = $[1];
  return new Context(
    bindings,
    scope,
    $List$Empty$const,
    $dict.new$(),
    $List$Empty$const,
  );
}

export function with_references(context, references) {
  return new Context(
    context.bindings,
    context.scope,
    context.effects,
    references,
    context.index,
  );
}

export function with_effects(context, effects) {
  return new Context(
    context.bindings,
    context.scope,
    effects,
    context.references,
    context.index,
  );
}

export function with_index(context, index) {
  return new Context(
    context.bindings,
    context.scope,
    context.effects,
    context.references,
    index,
  );
}

function env_at(analysis, path) {
  let inferred = analysis.inferred;
  let $ = $list.key_find(inferred, $list.reverse(path));
  if ($ instanceof Ok) {
    let env = $[0][3];
    return env;
  } else {
    echo(["didn't find env", path], undefined, "src/morph/analysis.gleam", 216);
    return $List$Empty$const;
  }
}

export function scope_vars(projection, analysis) {
  return env_at(
    analysis,
    $projection.path_to_zoom(projection[1], $List$Empty$const),
  );
}

export function do_analyse(editable, context) {
  let bindings = context.bindings;
  let scope = context.scope;
  let effects = context.effects;
  let _block;
  let _pipe = effects;
  _block = $list.fold(
    _pipe,
    $t.Type$Empty$const,
    (acc, new$) => {
      let label;
      let lift;
      let reply;
      label = new$[0];
      lift = new$[1][0];
      reply = new$[1][1];
      return new $t.EffectExtend(label, [lift, reply], acc);
    },
  );
  let eff = _block;
  let source = $e.to_annotated(editable, $List$Empty$const);
  let _block$1;
  let _record = $infer.pure();
  _block$1 = new $infer.Context(
    _record.env,
    _record.eff,
    0,
    bindings,
    _record.expected_type,
  );
  let icontext = _block$1;
  let icontext$1 = new $infer.Context(
    scope,
    eff,
    icontext.level,
    icontext.bindings,
    icontext.expected_type,
  );
  let $ = $infer.check_with_references(icontext$1, context.references, source);
  let bindings$1 = $.bindings;
  let tree = $.tree;
  let types = $ir.get_annotation(tree);
  let paths = $ir.get_annotation($e.to_annotated(editable, $List$Empty$const));
  return new Analysis(bindings$1, $list.zip(paths, types), context);
}

export function do_type_at(analysis, projection) {
  let bindings = analysis.bindings;
  let inferred = analysis.inferred;
  let path = $projection.path(projection);
  let $ = $list.key_find(inferred, $list.reverse(path));
  if ($ instanceof Ok) {
    let type_ = $[0][1];
    return new Ok($binding.resolve(type_, bindings));
  } else {
    echo(["didn't find type", path], undefined, "src/morph/analysis.gleam", 234);
    return new Error(undefined);
  }
}

function do_count_args(loop$type_, loop$acc) {
  while (true) {
    let type_ = loop$type_;
    let acc = loop$acc;
    if (type_ instanceof $t.Fun) {
      let return$ = type_[2];
      loop$type_ = return$;
      loop$acc = acc + 1;
    } else {
      return acc;
    }
  }
}

export function count_args(projection, analysis) {
  let $ = do_type_at(analysis, projection);
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 instanceof $t.Fun) {
      let return$ = $1[2];
      return new Ok(do_count_args(return$, 1));
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

function do_rows(loop$t, loop$acc) {
  while (true) {
    let t = loop$t;
    let acc = loop$acc;
    if (t instanceof $t.RowExtend) {
      let label = t[0];
      let value = t[1];
      let rest = t[2];
      loop$t = rest;
      loop$acc = listPrepend([label, value], acc);
    } else {
      return $list.reverse(acc);
    }
  }
}

export function rows(t) {
  return do_rows(t, $List$Empty$const);
}

export function type_fields(projection, analysis) {
  let $ = do_type_at(analysis, projection);
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 instanceof $t.Record) {
      let row_type = $1[0];
      return rows(row_type);
    } else {
      return $List$Empty$const;
    }
  } else {
    return $List$Empty$const;
  }
}

export function type_variants(projection, analysis) {
  let $ = do_type_at(analysis, projection);
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 instanceof $t.Union) {
      let row_type = $1[0];
      return rows(row_type);
    } else {
      return $List$Empty$const;
    }
  } else {
    return $List$Empty$const;
  }
}

export function type_errors(analysis) {
  let inferred = analysis.inferred;
  let _pipe = $list.filter_map(
    inferred,
    (r) => {
      let rev;
      let r$1;
      rev = r[0];
      r$1 = r[1][0];
      if (r$1 instanceof Ok) {
        return new Error(undefined);
      } else {
        let reason = r$1[0];
        return new Ok([rev, reason]);
      }
    },
  );
  return $list.map(
    _pipe,
    (pair) => {
      let path = pair[0];
      let reason = pair[1];
      return [path, reason];
    },
  );
}

function echo(value, message, file, line) {
  const grey = "\u001b[90m";
  const reset_color = "\u001b[39m";
  const file_line = `${file}:${line}`;
  const inspector = new Echo$Inspector();
  const string_value = inspector.inspect(value);
  const string_message = message === undefined ? "" : " " + message;

  if (globalThis.process?.stderr?.write) {
    // If we're in Node.js, use `stderr`
    const string = `${grey}${file_line}${reset_color}${string_message}\n${string_value}\n`;
    globalThis.process.stderr.write(string);
  } else if (globalThis.Deno) {
    // If we're in Deno, use `stderr`
    const string = `${grey}${file_line}${reset_color}${string_message}\n${string_value}\n`;
    globalThis.Deno.stderr.writeSync(new TextEncoder().encode(string));
  } else {
    // Otherwise, use `console.log`
    // The browser's console.log doesn't support ansi escape codes
    const string = `${file_line}${string_message}\n${string_value}`;
    globalThis.console.log(string);
  }

  return value;
}

class Echo$Inspector {
  #references = new globalThis.Set();

  #isDict(value) {
    try {
      // We can only check if an object is a stdlib Dict if it is one of the
      // project's dependencies.
      // We import the public gleam/dict module, so to check if something is a
      // dict we compare the `constructor` field on the object with that of a
      // new dict.
      const empty_dict = $stdlib$dict.new$();
      const dict_class = empty_dict.constructor;
      return value instanceof dict_class;
    } catch {
      // If stdlib is not one of the project's dependencies then `$stdlib$dict`
      // will not have been imported and the check will throw an exception meaning
      // we can't check if something is actually a `Dict`.
      return false;
    }
  }

  #float(float) {
    const string = float.toString().replace("+", "");
    if (string.indexOf(".") >= 0) {
      return string;
    } else {
      const index = string.indexOf("e");
      if (index >= 0) {
        return string.slice(0, index) + ".0" + string.slice(index);
      } else if (globalThis.Number.isInteger(float)) {
        return string + ".0"
      } else {
        // For NaN and Infinity we return it as JS representation.
        return "//js(" + string + ")";
      }
    }
  }

  inspect(v) {
    const t = typeof v;
    if (v === true) return "True";
    if (v === false) return "False";
    if (v === null) return "//js(null)";
    if (v === undefined) return "Nil";
    if (t === "string") return this.#string(v);
    if (t === "bigint" || globalThis.Number.isSafeInteger(v)) return v.toString();
    if (t === "number") return this.#float(v);
    if (v instanceof $UtfCodepoint) return this.#utfCodepoint(v);
    if (v instanceof $BitArray) return this.#bit_array(v);
    if (v instanceof globalThis.RegExp) return `//js(${v})`;
    if (v instanceof globalThis.Date) return `//js(Date("${v.toISOString()}"))`;
    if (v instanceof globalThis.Error) return `//js(${v.toString()})`;
    if (v instanceof globalThis.Function) {
      const args = [];
      for (const i of globalThis.Array(v.length).keys())
        args.push(globalThis.String.fromCharCode(i + 97));
      return `//fn(${args.join(", ")}) { ... }`;
    }

    if (this.#references.size === this.#references.add(v).size) {
      return "//js(circular reference)";
    }

    let printed;
    if (globalThis.Array.isArray(v)) {
      printed = `#(${v.map((v) => this.inspect(v)).join(", ")})`;
    } else if (v instanceof $List) {
      printed = this.#list(v);
    } else if (v instanceof $CustomType) {
      printed = this.#customType(v);
    } else if (this.#isDict(v)) {
      printed = this.#dict(v);
    } else if (v instanceof Set) {
      return `//js(Set(${[...v].map((v) => this.inspect(v)).join(", ")}))`;
    } else {
      printed = this.#object(v);
    }
    this.#references.delete(v);
    return printed;
  }

  #object(v) {
    const name =
      globalThis.Object.getPrototypeOf(v)?.constructor?.name || "Object";
    const props = [];
    for (const k of globalThis.Object.keys(v)) {
      props.push(`${this.inspect(k)}: ${this.inspect(v[k])}`);
    }
    const body = props.length ? " " + props.join(", ") + " " : "";
    const head = name === "Object" ? "" : name + " ";
    return `//js(${head}{${body}})`;
  }

  #dict(map) {
    let body = "dict.from_list([";
    let first = true;

    let key_value_pairs = $stdlib$dict.fold(map, [], (pairs, key, value) => {
      pairs.push([key, value]);
      return pairs;
    });

    key_value_pairs.sort();
    key_value_pairs.forEach(([key, value]) => {
      if (!first) body = body + ", ";
      body = body + "#(" + this.inspect(key) + ", " + this.inspect(value) + ")";
      first = false;
    });
    return body + "])";
  }

  #customType(record) {
    const props = globalThis.Object.keys(record)
      .map((label) => {
        const value = this.inspect(record[label]);
        return isNaN(parseInt(label)) ? `${label}: ${value}` : value;
      })
      .join(", ");
    return props
      ? `${record.constructor.name}(${props})`
      : record.constructor.name;
  }

  #list(list) {
    if (list instanceof $Empty) {
      return "[]";
    }

    let char_out = 'charlist.from_string("';
    let list_out = "[";

    let current = list;
    while (current instanceof $NonEmpty) {
      let element = current.head;
      current = current.tail;

      if (list_out !== "[") {
        list_out += ", ";
      }
      list_out += this.inspect(element);

      if (char_out) {
        if (
          globalThis.Number.isInteger(element) &&
          element >= 32 &&
          element <= 126
        ) {
          char_out += globalThis.String.fromCharCode(element);
        } else {
          char_out = null;
        }
      }
    }

    if (char_out) {
      return char_out + '")';
    } else {
      return list_out + "]";
    }
  }

  #string(str) {
    let new_str = '"';
    for (let i = 0; i < str.length; i++) {
      const char = str[i];
      switch (char) {
        case "\n":
          new_str += "\\n";
          break;
        case "\r":
          new_str += "\\r";
          break;
        case "\t":
          new_str += "\\t";
          break;
        case "\f":
          new_str += "\\f";
          break;
        case "\\":
          new_str += "\\\\";
          break;
        case '"':
          new_str += '\\"';
          break;
        default:
          if (char < " " || (char > "~" && char < "\u{00A0}")) {
            new_str +=
              "\\u{" +
              char.charCodeAt(0).toString(16).toUpperCase().padStart(4, "0") +
              "}";
          } else {
            new_str += char;
          }
      }
    }
    new_str += '"';
    return new_str;
  }

  #utfCodepoint(codepoint) {
    return `//utfcodepoint(${globalThis.String.fromCodePoint(codepoint.value)})`;
  }

  #bit_array(bits) {
    if (bits.bitSize === 0) {
      return "<<>>";
    }

    let acc = "<<";

    for (let i = 0; i < bits.byteSize - 1; i++) {
      acc += bits.byteAt(i).toString();
      acc += ", ";
    }

    if (bits.byteSize * 8 === bits.bitSize) {
      acc += bits.byteAt(bits.byteSize - 1).toString();
    } else {
      const trailingBitsCount = bits.bitSize % 8;
      acc += bits.byteAt(bits.byteSize - 1) >> (8 - trailingBitsCount);
      acc += `:size(${trailingBitsCount})`;
    }

    acc += ">>";
    return acc;
  }
}

