import * as $integer from "../../../eyg_ir/eyg/ir/integer.mjs";
import * as $bit_array from "../../../gleam_stdlib/gleam/bit_array.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $order from "../../../gleam_stdlib/gleam/order.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $break from "../../eyg/interpreter/break.mjs";
import * as $cast from "../../eyg/interpreter/cast.mjs";
import * as $state from "../../eyg/interpreter/state.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
  divideInt,
  isEqual,
  toBitArray,
  bitArraySlice,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/interpreter/builtin.gleam";

export const list_fold = /* @__PURE__ */ new $state.Arity3(do_list_fold);

export const list_pop = /* @__PURE__ */ new $state.Arity1(do_list_pop);

export const binary_fold = /* @__PURE__ */ new $state.Arity3(do_binary_fold);

export const binary_compare = /* @__PURE__ */ new $state.Arity2(
  do_binary_compare,
);

export const binary_concat = /* @__PURE__ */ new $state.Arity2(do_binary_concat);

export const binary_size = /* @__PURE__ */ new $state.Arity1(do_binary_size);

export const binary_from_integers = /* @__PURE__ */ new $state.Arity1(
  do_binary_from_integers,
);

export const string_from_binary = /* @__PURE__ */ new $state.Arity1(
  do_string_from_binary,
);

export const string_to_binary = /* @__PURE__ */ new $state.Arity1(
  do_string_to_binary,
);

export const string_length = /* @__PURE__ */ new $state.Arity1(do_string_length);

export const string_ends_with = /* @__PURE__ */ new $state.Arity2(
  do_string_ends_with,
);

export const string_starts_with = /* @__PURE__ */ new $state.Arity2(
  do_string_starts_with,
);

export const string_lowercase = /* @__PURE__ */ new $state.Arity1(
  do_string_lowercase,
);

export const string_uppercase = /* @__PURE__ */ new $state.Arity1(
  do_string_uppercase,
);

export const string_replace = /* @__PURE__ */ new $state.Arity3(
  do_string_replace,
);

export const string_split_once = /* @__PURE__ */ new $state.Arity2(
  do_string_split_once,
);

export const string_split = /* @__PURE__ */ new $state.Arity2(do_string_split);

export const string_append = /* @__PURE__ */ new $state.Arity2(do_string_append);

export const int_to_string = /* @__PURE__ */ new $state.Arity1(do_int_to_string);

export const int_parse = /* @__PURE__ */ new $state.Arity1(do_int_parse);

export const absolute = /* @__PURE__ */ new $state.Arity1(do_absolute);

export const divide = /* @__PURE__ */ new $state.Arity2(do_divide);

export const multiply = /* @__PURE__ */ new $state.Arity2(do_multiply);

export const subtract = /* @__PURE__ */ new $state.Arity2(do_subtract);

export const add = /* @__PURE__ */ new $state.Arity2(do_add);

export const int_compare = /* @__PURE__ */ new $state.Arity2(do_int_compare);

export const never = /* @__PURE__ */ new $state.Arity1(do_never);

export const fixed = /* @__PURE__ */ new $state.Arity2(do_fixed);

export const fix = /* @__PURE__ */ new $state.Arity1(do_fix);

export const equal = /* @__PURE__ */ new $state.Arity2(do_equal);

function do_equal(left, right, _, env, k) {
  let _block;
  let $ = isEqual(left, right);
  if ($) {
    _block = $v.true$();
  } else {
    _block = $v.false$();
  }
  let value = _block;
  return new Ok([new $state.V(value), env, k]);
}

function do_fix(builder, meta, env, k) {
  return $state.call(
    builder,
    new $v.Partial(
      new $v.Builtin("fixed"),
      listPrepend(builder, $List$Empty$const),
    ),
    meta,
    env,
    k,
  );
}

export function do_fixed(builder, arg, meta, env, k) {
  return $state.call(
    builder,
    new $v.Partial(
      new $v.Builtin("fixed"),
      listPrepend(builder, $List$Empty$const),
    ),
    meta,
    env,
    new $state.Stack(new $state.CallWith(arg, env), meta, k),
  );
}

export function do_never(arg, _, _1, _2) {
  return new Error(new $break.IncorrectTerm("Never", arg));
}

function do_int_compare(left, right, _, env, k) {
  return try$(
    $cast.as_integer(left),
    (left) => {
      return try$(
        $cast.as_integer(right),
        (right) => {
          let _block;
          let $ = $int.compare(left, right);
          if ($ instanceof $order.Lt) {
            _block = new $v.Tagged("Lt", $v.unit());
          } else if ($ instanceof $order.Eq) {
            _block = new $v.Tagged("Eq", $v.unit());
          } else {
            _block = new $v.Tagged("Gt", $v.unit());
          }
          let return$ = _block;
          return new Ok([new $state.V(return$), env, k]);
        },
      );
    },
  );
}

function do_add(left_value, right_value, _, env, k) {
  return try$(
    $cast.as_integer(left_value),
    (left) => {
      return try$(
        $cast.as_integer(right_value),
        (right) => {
          let return$ = left + right;
          let $ = $integer.is_safe(return$);
          if ($) {
            return new Ok([new $state.V(new $v.Integer(return$)), env, k]);
          } else {
            return new Error(
              new $break.Unrepresentable(
                "int_add",
                listPrepend(
                  left_value,
                  listPrepend(right_value, $List$Empty$const),
                ),
              ),
            );
          }
        },
      );
    },
  );
}

function do_subtract(left_value, right_value, _, env, k) {
  return try$(
    $cast.as_integer(left_value),
    (left) => {
      return try$(
        $cast.as_integer(right_value),
        (right) => {
          let return$ = left - right;
          let $ = $integer.is_safe(return$);
          if ($) {
            return new Ok([new $state.V(new $v.Integer(return$)), env, k]);
          } else {
            return new Error(
              new $break.Unrepresentable(
                "int_subtract",
                listPrepend(
                  left_value,
                  listPrepend(right_value, $List$Empty$const),
                ),
              ),
            );
          }
        },
      );
    },
  );
}

function do_multiply(left_value, right_value, _, env, k) {
  return try$(
    $cast.as_integer(left_value),
    (left) => {
      return try$(
        $cast.as_integer(right_value),
        (right) => {
          let return$ = left * right;
          let $ = $integer.is_safe(return$);
          if ($) {
            return new Ok([new $state.V(new $v.Integer(return$)), env, k]);
          } else {
            return new Error(
              new $break.Unrepresentable(
                "int_multiply",
                listPrepend(
                  left_value,
                  listPrepend(right_value, $List$Empty$const),
                ),
              ),
            );
          }
        },
      );
    },
  );
}

function do_divide(left, right, _, env, k) {
  return try$(
    $cast.as_integer(left),
    (left) => {
      return try$(
        $cast.as_integer(right),
        (right) => {
          let _block;
          if (right === 0) {
            _block = $v.error($v.unit());
          } else {
            _block = $v.ok(new $v.Integer(divideInt(left, right)));
          }
          let value = _block;
          return new Ok([new $state.V(value), env, k]);
        },
      );
    },
  );
}

function do_absolute(x, _, env, k) {
  return try$(
    $cast.as_integer(x),
    (x) => {
      return new Ok(
        [new $state.V(new $v.Integer($int.absolute_value(x))), env, k],
      );
    },
  );
}

function do_int_parse(raw_value, _, env, k) {
  return try$(
    $cast.as_string(raw_value),
    (raw) => {
      let $ = $int.parse(raw);
      if ($ instanceof Ok) {
        let i = $[0];
        let $1 = $integer.is_safe(i);
        if ($1) {
          return new Ok([new $state.V($v.ok(new $v.Integer(i))), env, k]);
        } else {
          return new Error(
            new $break.Unrepresentable(
              "int_parse",
              listPrepend(raw_value, $List$Empty$const),
            ),
          );
        }
      } else {
        return new Ok([new $state.V($v.error($v.unit())), env, k]);
      }
    },
  );
}

function do_int_to_string(x, _, env, k) {
  return try$(
    $cast.as_integer(x),
    (x) => {
      return new Ok([new $state.V(new $v.String($int.to_string(x))), env, k]);
    },
  );
}

function do_string_append(left, right, _, env, k) {
  return try$(
    $cast.as_string(left),
    (left) => {
      return try$(
        $cast.as_string(right),
        (right) => {
          return new Ok(
            [new $state.V(new $v.String($string.append(left, right))), env, k],
          );
        },
      );
    },
  );
}

export function do_string_split(s, pattern, _, env, k) {
  return try$(
    $cast.as_string(s),
    (s) => {
      return try$(
        $cast.as_string(pattern),
        (pattern) => {
          let _block;
          let $1 = $string.split(s, pattern);
          if ($1 instanceof $Empty) {
            _block = ["", $List$Empty$const];
          } else {
            let first = $1.head;
            let parts = $1.tail;
            _block = [first, parts];
          }
          let $ = _block;
          let first = $[0];
          let parts = $[1];
          let parts$1 = new $v.LinkedList(
            $list.map(parts, (var0) => { return new $v.String(var0); }),
          );
          let value = new $v.Record(
            $dict.from_list(
              listPrepend(
                ["head", new $v.String(first)],
                listPrepend(["tail", parts$1], $List$Empty$const),
              ),
            ),
          );
          return new Ok([new $state.V(value), env, k]);
        },
      );
    },
  );
}

export function do_string_split_once(s, pattern, _, env, k) {
  return try$(
    $cast.as_string(s),
    (s) => {
      return try$(
        $cast.as_string(pattern),
        (pattern) => {
          let _block;
          if (pattern === "") {
            _block = new Ok(["", s]);
          } else {
            _block = $string.split_once(s, pattern);
          }
          let split = _block;
          let _block$1;
          if (split instanceof Ok) {
            let pre = split[0][0];
            let post = split[0][1];
            let record = new $v.Record(
              $dict.from_list(
                listPrepend(
                  ["pre", new $v.String(pre)],
                  listPrepend(["post", new $v.String(post)], $List$Empty$const),
                ),
              ),
            );
            _block$1 = $v.ok(record);
          } else {
            _block$1 = $v.error($v.unit());
          }
          let value = _block$1;
          return new Ok([new $state.V(value), env, k]);
        },
      );
    },
  );
}

export function do_string_replace(in$, from, to, _, env, k) {
  return try$(
    $cast.as_string(in$),
    (in$) => {
      return try$(
        $cast.as_string(from),
        (from) => {
          return try$(
            $cast.as_string(to),
            (to) => {
              let _block;
              if (from === "") {
                if (in$ === "") {
                  _block = to;
                } else {
                  _block = (to + $string.join($string.to_graphemes(in$), to)) + to;
                }
              } else {
                _block = $string.replace(in$, from, to);
              }
              let replaced = _block;
              return new Ok([new $state.V(new $v.String(replaced)), env, k]);
            },
          );
        },
      );
    },
  );
}

export function do_string_uppercase(value, _, env, k) {
  return try$(
    $cast.as_string(value),
    (value) => {
      return new Ok(
        [new $state.V(new $v.String($string.uppercase(value))), env, k],
      );
    },
  );
}

export function do_string_lowercase(value, _, env, k) {
  return try$(
    $cast.as_string(value),
    (value) => {
      return new Ok(
        [new $state.V(new $v.String($string.lowercase(value))), env, k],
      );
    },
  );
}

function bool(value) {
  if (value) {
    return $v.true$();
  } else {
    return $v.false$();
  }
}

export function do_string_starts_with(value, t, _, env, k) {
  return try$(
    $cast.as_string(value),
    (value) => {
      return try$(
        $cast.as_string(t),
        (t) => {
          return new Ok(
            [new $state.V(bool($string.starts_with(value, t))), env, k],
          );
        },
      );
    },
  );
}

export function do_string_ends_with(value, t, _, env, k) {
  return try$(
    $cast.as_string(value),
    (value) => {
      return try$(
        $cast.as_string(t),
        (t) => {
          return new Ok(
            [new $state.V(bool($string.ends_with(value, t))), env, k],
          );
        },
      );
    },
  );
}

export function do_string_length(value, _, env, k) {
  return try$(
    $cast.as_string(value),
    (value) => {
      return new Ok(
        [new $state.V(new $v.Integer($string.length(value))), env, k],
      );
    },
  );
}

export function do_string_to_binary(in$, _, env, k) {
  return try$(
    $cast.as_string(in$),
    (in$) => {
      return new Ok(
        [new $state.V(new $v.Binary($bit_array.from_string(in$))), env, k],
      );
    },
  );
}

export function do_string_from_binary(in$, _, env, k) {
  return $result.try$(
    $cast.as_binary(in$),
    (in$) => {
      let _block;
      let $ = $bit_array.to_string(in$);
      if ($ instanceof Ok) {
        let bytes = $[0];
        _block = $v.ok(new $v.String(bytes));
      } else {
        _block = $v.error($v.unit());
      }
      let value = _block;
      return new Ok([new $state.V(value), env, k]);
    },
  );
}

function do_list_pop(term, _, env, k) {
  return $result.try$(
    $cast.as_list(term),
    (elements) => {
      let _block;
      if (elements instanceof $Empty) {
        _block = $v.error($v.unit());
      } else {
        let head = elements.head;
        let tail = elements.tail;
        _block = $v.ok(
          new $v.Record(
            $dict.from_list(
              listPrepend(
                ["head", head],
                listPrepend(
                  ["tail", new $v.LinkedList(tail)],
                  $List$Empty$const,
                ),
              ),
            ),
          ),
        );
      }
      let return$ = _block;
      return new Ok([new $state.V(return$), env, k]);
    },
  );
}

function do_list_fold(list, state, func, meta, env, k) {
  return try$(
    $cast.as_list(list),
    (elements) => {
      if (elements instanceof $Empty) {
        return new Ok([new $state.V(state), env, k]);
      } else {
        let element = elements.head;
        let rest = elements.tail;
        return $state.call(
          func,
          element,
          meta,
          env,
          new $state.Stack(
            new $state.CallWith(state, env),
            meta,
            new $state.Stack(
              new $state.Apply(
                new $v.Partial(
                  new $v.Builtin("list_fold"),
                  listPrepend(new $v.LinkedList(rest), $List$Empty$const),
                ),
                env,
              ),
              meta,
              new $state.Stack(new $state.CallWith(func, env), meta, k),
            ),
          ),
        );
      }
    },
  );
}

export function do_binary_from_integers(term, _, env, k) {
  return $result.try$(
    $cast.as_list(term),
    (parts) => {
      let content = $list.fold(
        $list.reverse(parts),
        toBitArray([]),
        (acc, el) => {
          let i;
          if (el instanceof $v.Integer) {
            i = el.value;
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "eyg/interpreter/builtin",
              328,
              "do_binary_from_integers",
              "Pattern match failed, no pattern matched the value.",
              {
                value: el,
                start: 9377,
                end: 9405,
                pattern_start: 9388,
                pattern_end: 9400
              }
            )
          }
          return toBitArray([i, acc]);
        },
      );
      return new Ok([new $state.V(new $v.Binary(content)), env, k]);
    },
  );
}

export function do_binary_size(term, _, env, k) {
  return try$(
    $cast.as_binary(term),
    (bytes) => {
      return new Ok(
        [new $state.V(new $v.Integer($bit_array.byte_size(bytes))), env, k],
      );
    },
  );
}

export function do_binary_concat(left, right, _, env, k) {
  return try$(
    $cast.as_binary(left),
    (left) => {
      return try$(
        $cast.as_binary(right),
        (right) => {
          return new Ok(
            [
              new $state.V(new $v.Binary($bit_array.append(left, right))),
              env,
              k,
            ],
          );
        },
      );
    },
  );
}

export function do_binary_compare(left, right, _, env, k) {
  return try$(
    $cast.as_binary(left),
    (left) => {
      return try$(
        $cast.as_binary(right),
        (right) => {
          let _block;
          let $ = $bit_array.compare(left, right);
          if ($ instanceof $order.Lt) {
            _block = new $v.Tagged("Lt", $v.unit());
          } else if ($ instanceof $order.Eq) {
            _block = new $v.Tagged("Eq", $v.unit());
          } else {
            _block = new $v.Tagged("Gt", $v.unit());
          }
          let return$ = _block;
          return new Ok([new $state.V(return$), env, k]);
        },
      );
    },
  );
}

function do_binary_fold(bytes, state, func, meta, env, k) {
  return try$(
    $cast.as_binary(bytes),
    (bytes) => {
      if (bytes.bitSize === 0) {
        return new Ok([new $state.V(state), env, k]);
      } else if (bytes.bitSize >= 8 && bytes.bitSize % 8 === 0) {
        let byte = bytes.byteAt(0);
        let rest = bitArraySlice(bytes, 8);
        return $state.call(
          func,
          new $v.Integer(byte),
          meta,
          env,
          new $state.Stack(
            new $state.CallWith(state, env),
            meta,
            new $state.Stack(
              new $state.Apply(
                new $v.Partial(
                  new $v.Builtin("binary_fold"),
                  listPrepend(new $v.Binary(rest), $List$Empty$const),
                ),
                env,
              ),
              meta,
              new $state.Stack(new $state.CallWith(func, env), meta, k),
            ),
          ),
        );
      } else {
        throw makeError(
          "panic",
          FILEPATH,
          "eyg/interpreter/builtin",
          388,
          "do_binary_fold",
          "assume full bytes",
          {}
        )
      }
    },
  );
}

function all() {
  let _pipe = $dict.new$();
  let _pipe$1 = $dict.insert(_pipe, "equal", equal);
  let _pipe$2 = $dict.insert(_pipe$1, "fix", fix);
  let _pipe$3 = $dict.insert(_pipe$2, "fixed", fixed);
  let _pipe$4 = $dict.insert(_pipe$3, "never", never);
  let _pipe$5 = $dict.insert(_pipe$4, "int_compare", int_compare);
  let _pipe$6 = $dict.insert(_pipe$5, "int_add", add);
  let _pipe$7 = $dict.insert(_pipe$6, "int_subtract", subtract);
  let _pipe$8 = $dict.insert(_pipe$7, "int_multiply", multiply);
  let _pipe$9 = $dict.insert(_pipe$8, "int_divide", divide);
  let _pipe$10 = $dict.insert(_pipe$9, "int_absolute", absolute);
  let _pipe$11 = $dict.insert(_pipe$10, "int_parse", int_parse);
  let _pipe$12 = $dict.insert(_pipe$11, "int_to_string", int_to_string);
  let _pipe$13 = $dict.insert(_pipe$12, "string_append", string_append);
  let _pipe$14 = $dict.insert(_pipe$13, "string_split", string_split);
  let _pipe$15 = $dict.insert(_pipe$14, "string_split_once", string_split_once);
  let _pipe$16 = $dict.insert(_pipe$15, "string_replace", string_replace);
  let _pipe$17 = $dict.insert(_pipe$16, "string_uppercase", string_uppercase);
  let _pipe$18 = $dict.insert(_pipe$17, "string_lowercase", string_lowercase);
  let _pipe$19 = $dict.insert(
    _pipe$18,
    "string_starts_with",
    string_starts_with,
  );
  let _pipe$20 = $dict.insert(_pipe$19, "string_ends_with", string_ends_with);
  let _pipe$21 = $dict.insert(_pipe$20, "string_length", string_length);
  let _pipe$22 = $dict.insert(_pipe$21, "string_to_binary", string_to_binary);
  let _pipe$23 = $dict.insert(
    _pipe$22,
    "string_from_binary",
    string_from_binary,
  );
  let _pipe$24 = $dict.insert(
    _pipe$23,
    "binary_from_integers",
    binary_from_integers,
  );
  let _pipe$25 = $dict.insert(_pipe$24, "binary_size", binary_size);
  let _pipe$26 = $dict.insert(_pipe$25, "binary_concat", binary_concat);
  let _pipe$27 = $dict.insert(_pipe$26, "binary_compare", binary_compare);
  let _pipe$28 = $dict.insert(_pipe$27, "binary_fold", binary_fold);
  let _pipe$29 = $dict.insert(_pipe$28, "list_pop", list_pop);
  return $dict.insert(_pipe$29, "list_fold", list_fold);
}

export function default$(scope) {
  return new $state.Env(scope, all());
}
