import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import { List$Empty$const as $List$Empty$const, prepend as listPrepend } from "../gleam.mjs";
import * as $listx from "../gleam/listx.mjs";
import {
  foldGraphemes as fold_graphemes,
  foldGraphemes as index_fold_graphemes,
  byte_slice_from,
  byte_slice_range,
} from "../gleam_stringx_ffi.mjs";

export {
  byte_slice_from,
  byte_slice_range,
  fold_graphemes,
  index_fold_graphemes,
};

export function insert_at(original, at, new$) {
  let _pipe = $string.to_graphemes(original);
  let _pipe$1 = $listx.insert_at(_pipe, at, $string.to_graphemes(new$));
  return $string.concat(_pipe$1);
}

export function replace_at(original, from, to, new$) {
  let letters = $string.to_graphemes(original);
  let pre = $list.take(letters, from);
  let post = $list.drop(letters, to);
  let _pipe = $list.flatten(
    listPrepend(
      pre,
      listPrepend(
        $string.to_graphemes(new$),
        listPrepend(post, $List$Empty$const),
      ),
    ),
  );
  return $string.concat(_pipe);
}

export function wrap(content, pre, post) {
  return $string.concat(
    listPrepend(pre, listPrepend(content, listPrepend(post, $List$Empty$const))),
  );
}
