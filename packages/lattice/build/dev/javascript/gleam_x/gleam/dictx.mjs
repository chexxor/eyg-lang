import * as $dict from "../../gleam_stdlib/gleam/dict.mjs";

export function singleton(k, v) {
  return $dict.insert($dict.new$(), k, v);
}
