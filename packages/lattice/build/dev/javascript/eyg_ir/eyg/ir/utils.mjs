import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import { prepend as listPrepend } from "../../gleam.mjs";

export function push_new(existing, new$) {
  let $ = $list.contains(existing, new$);
  if ($) {
    return existing;
  } else {
    return listPrepend(new$, existing);
  }
}
