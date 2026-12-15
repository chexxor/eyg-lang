import * as $dynamic from "../../gleam_stdlib/gleam/dynamic.mjs";
import { identity as do_from, identity as do_unsafe_coerce } from "../gleam_dynamicx_ffi.mjs";

export function from(a) {
  return do_from(a);
}

export function unsafe_coerce(a) {
  return do_unsafe_coerce(a);
}
