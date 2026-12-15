import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $builtin from "../../eyg/interpreter/builtin.mjs";
import * as $state from "../../eyg/interpreter/state.mjs";
import { Ok, Error } from "../../gleam.mjs";

function loop(loop$c, loop$env, loop$k) {
  while (true) {
    let c = loop$c;
    let env = loop$env;
    let k = loop$k;
    if (
      c instanceof $state.E &&
      k instanceof $state.Empty &&
      c[0][0] instanceof $ir.Vacant
    ) {
      return new Ok([Option$None$const, env.scope]);
    } else {
      let $ = $state.step(c, env, k);
      if ($ instanceof $state.Loop) {
        let c$1 = $[0];
        let env$1 = $[1];
        let k$1 = $[2];
        loop$c = c$1;
        loop$env = env$1;
        loop$k = k$1;
      } else {
        let $1 = $[0];
        if ($1 instanceof Ok) {
          let value = $1[0];
          return new Ok([new Some(value), env.scope]);
        } else {
          let reason = $1[0];
          return new Error(reason);
        }
      }
    }
  }
}

/**
 * Execute a block of code.
 * If there is no final expression no value is returned.
 * 
 * On success the block's scope is returned for use in REPLs.
 */
export function execute(exp, scope) {
  return loop(
    new $state.E(exp),
    $builtin.default$(scope),
    $state.Stack$Empty$const,
  );
}

/**
 * Call an evaluated function with arguments
 */
export function call(f, args, env) {
  let k = $list.fold_right(
    args,
    $state.Stack$Empty$const,
    (k, arg) => {
      let value = arg[0];
      let meta = arg[1];
      return new $state.Stack(new $state.CallWith(value, env), meta, k);
    },
  );
  return loop(new $state.V(f), env, k);
}

/**
 * Resume the interpretation loop with a value from a previous break position.
 * This can be used to resume after any break but is normally used to implement
 * effects and reference lookup
 */
export function resume(value, env, k) {
  return loop(new $state.V(value), env, k);
}
