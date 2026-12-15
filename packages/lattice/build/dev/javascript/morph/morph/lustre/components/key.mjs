import * as $list from "../../../../gleam_stdlib/gleam/list.mjs";
import * as $a from "../../../../lustre/lustre/attribute.mjs";
import * as $element from "../../../../lustre/lustre/element.mjs";
import * as $h from "../../../../lustre/lustre/element/html.mjs";
import { toList, List$Empty$const as $List$Empty$const, prepend as listPrepend } from "../../../gleam.mjs";

function key_binding(binding) {
  let k = binding[0];
  let action = binding[1];
  return $h.div(
    listPrepend($a.class$(""), $List$Empty$const),
    listPrepend(
      $h.span(
        listPrepend($a.class$("font-bold"), $List$Empty$const),
        listPrepend($element.text(k), $List$Empty$const),
      ),
      listPrepend(
        $h.span(
          $List$Empty$const,
          listPrepend($element.text(": "), $List$Empty$const),
        ),
        listPrepend(
          $h.span(
            $List$Empty$const,
            listPrepend($element.text(action), $List$Empty$const),
          ),
          $List$Empty$const,
        ),
      ),
    ),
  );
}

function bindings() {
  return toList([
    ["?", "show/hide help"],
    ["SPACE", "jump to next vacant"],
    ["w", "call a function with this term"],
    ["E", "insert an assignment before this term"],
    ["e", "assign this term"],
    ["r", "create a record"],
    ["t", "create a tagged term"],
    ["y", "copy"],
    ["Y", "paste"],
    ["i", "edit this term"],
    ["o", "overwrite record fields"],
    ["p", "create a perform effect"],
    ["a", "increase the selection"],
    ["s", "create a string"],
    ["d", "delete this code"],
    ["f", "wrap in a function"],
    ["g", "select a field"],
    ["h", "create an effect handler"],
    ["j", "insert a builtin function"],
    ["k", "collapse/uncollapse code section"],
    ["l", "create a list"],
    ["#", "insert a reference"],
    ["c", "call function this function"],
    ["v", "create a variable"],
    ["b", "create a array of bytes"],
    ["n", "create a number"],
    ["m", "create a match expression"],
    ["M", "insert an open match expression"],
    [",", "add element in a list"],
    [".", "open a list for extension"],
  ]);
}

export function render() {
  return $h.div($List$Empty$const, $list.map(bindings(), key_binding));
}
