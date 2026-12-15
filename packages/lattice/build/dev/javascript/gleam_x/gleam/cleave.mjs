import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
} from "../gleam.mjs";

function do_around(loop$items, loop$left, loop$acc) {
  while (true) {
    let items = loop$items;
    let left = loop$left;
    let acc = loop$acc;
    if (items instanceof $Empty) {
      return new Error(undefined);
    } else if (left === 0) {
      let item = items.head;
      let after = items.tail;
      return new Ok([acc, item, after]);
    } else {
      let i = left;
      let item = items.head;
      let after = items.tail;
      loop$items = after;
      loop$left = i - 1;
      loop$acc = listPrepend(item, acc);
    }
  }
}

/**
 * split a list around an index returning
 * - items before (in reverse order)
 * - value at the index
 * - items after (in original order)
 */
export function around(items, at) {
  return do_around(items, at, $List$Empty$const);
}
