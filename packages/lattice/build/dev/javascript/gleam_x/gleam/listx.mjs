import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  isEqual,
} from "../gleam.mjs";

export function key_sort(in$) {
  return $list.sort(
    in$,
    (a, b) => {
      let key_a = a[0];
      let key_b = b[0];
      return $string.compare(key_a, key_b);
    },
  );
}

/**
 * Delete a given key from a keylist
 */
export function key_reject(in$, rejected) {
  return $list.filter(
    in$,
    (keyword) => {
      let key = keyword[0];
      return !isEqual(key, rejected);
    },
  );
}

export function key_filter_fn(in$, predicate) {
  return $list.filter(
    in$,
    (keyword) => {
      let key = keyword[0];
      return predicate(key);
    },
  );
}

export function key_unique(list) {
  if (list instanceof $Empty) {
    return list;
  } else {
    let rest = list.tail;
    let k = list.head[0];
    let v = list.head[1];
    return listPrepend(
      [k, v],
      key_unique($list.filter(rest, (y) => { return !isEqual(y[0], k); })),
    );
  }
}

export function key_unzip(pairs) {
  return $list.fold_right(
    pairs,
    [$List$Empty$const, $List$Empty$const],
    (acc, entry) => {
      let xs = acc[0];
      let ys = acc[1];
      let key;
      let x;
      let y;
      key = entry[0];
      x = entry[1][0];
      y = entry[1][1];
      return [listPrepend([key, x], xs), listPrepend([key, y], ys)];
    },
  );
}

function do_filter_errors(loop$l, loop$acc) {
  while (true) {
    let l = loop$l;
    let acc = loop$acc;
    if (l instanceof $Empty) {
      return $list.reverse(acc);
    } else {
      let $ = l.head;
      if ($ instanceof Ok) {
        let rest = l.tail;
        loop$l = rest;
        loop$acc = acc;
      } else {
        let rest = l.tail;
        let reason = $[0];
        loop$l = rest;
        loop$acc = listPrepend(reason, acc);
      }
    }
  }
}

export function filter_errors(l) {
  return do_filter_errors(l, $List$Empty$const);
}

export function at(list, index) {
  let $ = index >= 0;
  if ($) {
    let _pipe = list;
    let _pipe$1 = $list.drop(_pipe, index);
    return $list.first(_pipe$1);
  } else {
    return new Error(undefined);
  }
}

export function insert_at(list, position, new$) {
  let pre = $list.take(list, position);
  let post = $list.drop(list, position);
  return $list.flatten(
    listPrepend(pre, listPrepend(new$, listPrepend(post, $List$Empty$const))),
  );
}

export function delete_at(items, i) {
  let pre = $list.take(items, i);
  let post = $list.drop(items, i + 1);
  return $list.flatten(listPrepend(pre, listPrepend(post, $List$Empty$const)));
}

export function map_at(items, i, f) {
  return $result.try$(
    at(items, i),
    (item) => {
      let pre = $list.take(items, i);
      let post = $list.drop(items, i + 1);
      return new Ok(
        $list.flatten(
          listPrepend(
            pre,
            listPrepend(
              listPrepend(f(item), $List$Empty$const),
              listPrepend(post, $List$Empty$const),
            ),
          ),
        ),
      );
    },
  );
}

export function starts_with(loop$list, loop$prefix) {
  while (true) {
    let list = loop$list;
    let prefix = loop$prefix;
    if (prefix instanceof $Empty) {
      return true;
    } else if (list instanceof $Empty) {
      return false;
    } else {
      let b = prefix.head;
      let a = list.head;
      if (isEqual(a, b)) {
        let prefix$1 = prefix.tail;
        let list$1 = list.tail;
        loop$list = list$1;
        loop$prefix = prefix$1;
      } else {
        return false;
      }
    }
  }
}

export function keys(pairs) {
  return $list.map(
    pairs,
    (pair) => {
      let key = pair[0];
      return key;
    },
  );
}

export function value_map(l, f) {
  return $list.map(
    l,
    (field) => {
      let k = field[0];
      let v = field[1];
      return [k, f(v)];
    },
  );
}

export function move(loop$a, loop$b) {
  while (true) {
    let a = loop$a;
    let b = loop$b;
    if (a instanceof $Empty) {
      return b;
    } else {
      let i = a.head;
      let a$1 = a.tail;
      loop$a = a$1;
      loop$b = listPrepend(i, b);
    }
  }
}

function do_split_around(loop$items, loop$left, loop$acc) {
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

export function split_around(items, at) {
  return do_split_around(items, at, $List$Empty$const);
}

export function gather_around(pre, item, post) {
  return move(pre, listPrepend(item, post));
}

export function map_cleave(cleave, f) {
  let pre = cleave[0];
  let value = cleave[1];
  let post = cleave[2];
  let pre$1 = $list.map(pre, f);
  let value$1 = f(value);
  let post$1 = $list.map(post, f);
  return [pre$1, value$1, post$1];
}

export function repeatedly(generator, times) {
  let _pipe = $int.range(
    1,
    times,
    $List$Empty$const,
    (acc, _) => { return listPrepend(generator(), acc); },
  );
  return $list.reverse(_pipe);
}
