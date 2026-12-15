import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $builtin from "../../eyg/interpreter/builtin.mjs";
import * as $state from "../../eyg/interpreter/state.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import { List$Empty$const as $List$Empty$const, prepend as listPrepend } from "../../gleam.mjs";

function loop(loop$next) {
  while (true) {
    let next = loop$next;
    if (next instanceof $state.Loop) {
      let c = next[0];
      let e = next[1];
      let k = next[2];
      loop$next = $state.step(c, e, k);
    } else {
      let result = next[0];
      return result;
    }
  }
}

/**
 * Resume the interpretation loop with a value from a previous break position.
 * This can be used to resume after any break but is normally used to implement
 * effects and reference lookup
 */
export function resume(value, env, k) {
  return loop($state.step(new $state.V(value), env, k));
}

/**
 * Execute an expression within a scope
 */
export function execute(exp, scope) {
  return loop(
    $state.step(
      new $state.E(exp),
      $builtin.default$(scope),
      $state.Stack$Empty$const,
    ),
  );
}

/**
 * Call an evaluated function with a list of args
 */
export function call(f, args) {
  let env = $builtin.default$($List$Empty$const);
  let k = $list.fold_right(
    args,
    $state.Stack$Empty$const,
    (k, arg) => {
      let value = arg[0];
      let meta = arg[1];
      return new $state.Stack(new $state.CallWith(value, env), meta, k);
    },
  );
  return loop($state.step(new $state.V(f), env, k));
}

export function call_field(record, field, meta, args) {
  let select = new $v.Partial(new $v.Select(field), $List$Empty$const);
  return call(select, listPrepend([record, meta], args));
}
