import * as $promise from "../../../gleam_javascript/gleam/javascript/promise.mjs";
import { Ok, Error } from "../../gleam.mjs";

export function aside(p, k) {
  $promise.map(p, k);
  return undefined;
}

export function try_sync(result, then$) {
  if (result instanceof Ok) {
    let value = result[0];
    return then$(value);
  } else {
    let reason = result[0];
    return $promise.resolve(new Error(reason));
  }
}
