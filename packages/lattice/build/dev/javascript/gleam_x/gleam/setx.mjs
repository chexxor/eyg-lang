import * as $set from "../../gleam_stdlib/gleam/set.mjs";

export function singleton(value) {
  let _pipe = $set.new$();
  return $set.insert(_pipe, value);
}
