import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
  isEqual,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/interpreter/capture.gleam";

function vars_used(exp, env) {
  return $ir.free_variables(exp, env);
}

function capture_defunc(switch$, args, env, meta) {
  let _block;
  if (switch$ instanceof $v.Cons) {
    _block = $ir.Expression$Cons$const;
  } else if (switch$ instanceof $v.Extend) {
    let label = switch$.label;
    _block = new $ir.Extend(label);
  } else if (switch$ instanceof $v.Overwrite) {
    let label = switch$.label;
    _block = new $ir.Overwrite(label);
  } else if (switch$ instanceof $v.Select) {
    let label = switch$.label;
    _block = new $ir.Select(label);
  } else if (switch$ instanceof $v.Tag) {
    let label = switch$.label;
    _block = new $ir.Tag(label);
  } else if (switch$ instanceof $v.Match) {
    let label = switch$.label;
    _block = new $ir.Case(label);
  } else if (switch$ instanceof $v.NoCases) {
    _block = $ir.Expression$NoCases$const;
  } else if (switch$ instanceof $v.Perform) {
    let label = switch$.label;
    _block = new $ir.Perform(label);
  } else if (switch$ instanceof $v.Handle) {
    let label = switch$.label;
    _block = new $ir.Handle(label);
  } else if (switch$ instanceof $v.Resume) {
    throw makeError(
      "panic",
      FILEPATH,
      "eyg/interpreter/capture",
      125,
      "capture_defunc",
      "not idea how to capture the func here, is it even possible",
      {}
    )
  } else {
    let identifier = switch$.identifier;
    _block = new $ir.Builtin(identifier);
  }
  let exp = _block;
  let exp$1 = [exp, meta];
  return $list.fold(
    args,
    [exp$1, env],
    (state, arg) => {
      let exp$2 = state[0];
      let env$1 = state[1];
      let $ = do_capture(arg, env$1, meta);
      let arg$1 = $[0];
      let env$2 = $[1];
      let exp$3 = [new $ir.Apply(exp$2, arg$1), meta];
      return [exp$3, env$2];
    },
  );
}

function do_capture(term, env, meta) {
  if (term instanceof $v.Binary) {
    let value = term.value;
    return [[new $ir.Binary(value), meta], env];
  } else if (term instanceof $v.Integer) {
    let value = term.value;
    return [[new $ir.Integer(value), meta], env];
  } else if (term instanceof $v.String) {
    let value = term.value;
    return [[new $ir.String(value), meta], env];
  } else if (term instanceof $v.LinkedList) {
    let items = term.elements;
    return $list.fold_right(
      items,
      [[$ir.Expression$Tail$const, meta], env],
      (state, item) => {
        let tail = state[0];
        let env$1 = state[1];
        let $ = do_capture(item, env$1, meta);
        let item$1 = $[0];
        let env$2 = $[1];
        let exp = [
          new $ir.Apply(
            [new $ir.Apply([$ir.Expression$Cons$const, meta], item$1), meta],
            tail,
          ),
          meta,
        ];
        return [exp, env$2];
      },
    );
  } else if (term instanceof $v.Record) {
    let fields = term.fields;
    return $list.fold_right(
      $dict.to_list(fields),
      [[$ir.Expression$Empty$const, meta], env],
      (state, pair) => {
        let label = pair[0];
        let item = pair[1];
        let record = state[0];
        let env$1 = state[1];
        let $ = do_capture(item, env$1, meta);
        let item$1 = $[0];
        let env$2 = $[1];
        let exp = [
          new $ir.Apply(
            [new $ir.Apply([new $ir.Extend(label), meta], item$1), meta],
            record,
          ),
          meta,
        ];
        return [exp, env$2];
      },
    );
  } else if (term instanceof $v.Tagged) {
    let label = term.label;
    let value = term.value;
    let $ = do_capture(value, env, meta);
    let value$1 = $[0];
    let env$1 = $[1];
    let exp = [new $ir.Apply([new $ir.Tag(label), meta], value$1), meta];
    return [exp, env$1];
  } else if (term instanceof $v.Closure) {
    let arg = term.param;
    let body = term.body;
    let captured = term.env;
    let captured$1 = $list.filter_map(
      vars_used(body, listPrepend(arg, $List$Empty$const)),
      (var$) => {
        return $result.try$(
          $list.key_find(captured, var$),
          (term) => { return new Ok([var$, term]); },
        );
      },
    );
    let $ = $list.fold(
      captured$1,
      [env, $List$Empty$const],
      (state, new$) => {
        let env$1 = state[0];
        let wrapped = state[1];
        let var$ = new$[0];
        let term$1 = new$[1];
        let _block;
        _block = do_capture(term$1, env$1, meta);
        let $1 = _block;
        let exp = $1[0];
        let env$2 = $1[1];
        let $2 = $list.key_find(env$2, var$);
        if ($2 instanceof Ok) {
          let old = $2[0];
          if (isEqual(old, exp)) {
            return [env$2, wrapped];
          } else {
            let pre = $list.filter(
              env$2,
              (e) => {
                return $string.starts_with(e[0], $string.append(var$, "#")) && (isEqual(
                  e[1],
                  exp
                ));
              },
            );
            if (pre instanceof $Empty) {
              let scoped_var = $string.concat(
                listPrepend(
                  var$,
                  listPrepend(
                    "#",
                    listPrepend(
                      $int.to_string($list.length(env$2)),
                      $List$Empty$const,
                    ),
                  ),
                ),
              );
              let $3 = $list.key_find(env$2, scoped_var);
              if (!($3 instanceof Error)) {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "eyg/interpreter/capture",
                  87,
                  "do_capture",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $3,
                    start: 3267,
                    end: 3321,
                    pattern_start: 3278,
                    pattern_end: 3288
                  }
                )
              }
              let wrapped$1 = listPrepend([scoped_var, var$], wrapped);
              let env$3 = listPrepend([scoped_var, exp], env$2);
              return [env$3, wrapped$1];
            } else if (pre.tail instanceof $Empty) {
              let scoped_var = pre.head[0];
              return [env$2, listPrepend([scoped_var, var$], wrapped)];
            } else {
              throw makeError(
                "panic",
                FILEPATH,
                "eyg/interpreter/capture",
                93,
                "do_capture",
                "assume only one existing",
                {}
              )
            }
          }
        } else {
          return [listPrepend([var$, exp], env$2), wrapped];
        }
      },
    );
    let env$1 = $[0];
    let wrapped = $[1];
    let exp = [new $ir.Lambda(arg, body), meta];
    let exp$1 = $list.fold(
      wrapped,
      exp,
      (exp, pair) => {
        let scoped_var = pair[0];
        let var$ = pair[1];
        return [
          new $ir.Let(var$, [new $ir.Variable(scoped_var), meta], exp),
          meta,
        ];
      },
    );
    return [exp$1, env$1];
  } else {
    let switch$ = term.switch;
    let applied = term.arguments;
    return capture_defunc(switch$, applied, env, meta);
  }
}

export function capture(term, meta) {
  let $ = do_capture(term, $List$Empty$const, meta);
  let exp = $[0];
  let env = $[1];
  return $list.fold(
    env,
    exp,
    (then$, definition) => {
      let var$ = definition[0];
      let value = definition[1];
      return [new $ir.Let(var$, value, then$), meta];
    },
  );
}
