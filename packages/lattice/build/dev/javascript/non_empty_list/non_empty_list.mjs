import * as $dict from "../gleam_stdlib/gleam/dict.mjs";
import * as $list from "../gleam_stdlib/gleam/list.mjs";
import * as $order from "../gleam_stdlib/gleam/order.mjs";
import * as $pair from "../gleam_stdlib/gleam/pair.mjs";
import * as $result from "../gleam_stdlib/gleam/result.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "./gleam.mjs";

const FILEPATH = "src/non_empty_list.gleam";

export class NonEmptyList extends $CustomType {
  constructor(first, rest) {
    super();
    this.first = first;
    this.rest = rest;
  }
}
export const NonEmptyList$NonEmptyList = (first, rest) =>
  new NonEmptyList(first, rest);
export const NonEmptyList$isNonEmptyList = (value) =>
  value instanceof NonEmptyList;
export const NonEmptyList$NonEmptyList$first = (value) => value.first;
export const NonEmptyList$NonEmptyList$0 = (value) => value.first;
export const NonEmptyList$NonEmptyList$rest = (value) => value.rest;
export const NonEmptyList$NonEmptyList$1 = (value) => value.rest;

/**
 * Returns the list minus the first element. Since the remaining list could
 * be empty this functions returns a normal list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4]) |> rest == [2, 3, 4]
 * assert single(1) |> rest == []
 * ```
 */
export function rest(list) {
  return list.rest;
}

/**
 * Creates a new non-empty list given its first element and a list
 * for the rest of the elements.
 */
export function new$(first, rest) {
  return new NonEmptyList(first, rest);
}

/**
 * Attempts to turn a list into a non-empty list, fails if the starting
 * list is empty.
 *
 * ## Examples
 *
 * ```gleam
 * assert from_list([1, 2, 3, 4]) == Ok(new(1, [2, 3, 4]))
 * assert from_list(["a"]) == Ok(single("a"))
 * assert from_list([]) == Error(Nil)
 * ```
 */
export function from_list(list) {
  if (list instanceof $Empty) {
    return new Error(undefined);
  } else {
    let first$1 = list.head;
    let rest$1 = list.tail;
    return new Ok(new$(first$1, rest$1));
  }
}

/**
 * Turns a non-empty list back into a normal list with the same
 * elements.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4]) |> to_list == [1, 2, 3, 4]
 * assert single("a") |> to_list == ["a"]
 * ```
 */
export function to_list(non_empty) {
  return listPrepend(non_empty.first, non_empty.rest);
}

/**
 * Creates a new non-empty list from a given non-empty list containing the same
 * elements but in the opposite order.
 *
 * This function has to traverse the non-empty list to create the new reversed
 * non-empty list, so it runs in linear time.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4]) |> reverse == new(4, [3, 2, 1])
 * ```
 */
export function reverse(list) {
  let _block;
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.reverse(_pipe$1);
  _block = from_list(_pipe$2);
  let $ = _block;
  let reversed;
  if ($ instanceof Ok) {
    reversed = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "non_empty_list",
      523,
      "reverse",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 13231,
        end: 13317,
        pattern_start: 13242,
        pattern_end: 13254
      }
    )
  }
  return reversed;
}

function all_loop(loop$results, loop$acc_first, loop$acc_rest) {
  while (true) {
    let results = loop$results;
    let acc_first = loop$acc_first;
    let acc_rest = loop$acc_rest;
    if (results instanceof $Empty) {
      return new Ok(reverse(new$(acc_first, acc_rest)));
    } else {
      let $ = results.head;
      if ($ instanceof Ok) {
        let rest$1 = results.tail;
        let value = $[0];
        loop$results = rest$1;
        loop$acc_first = value;
        loop$acc_rest = listPrepend(acc_first, acc_rest);
      } else {
        let error = $[0];
        return new Error(error);
      }
    }
  }
}

/**
 * Gets the first element from the start of the non-empty list.
 *
 * ## Examples
 *
 * ```gleam
 * assert first(new(1, [2, 3, 4])) == 1
 * ```
 */
export function first(list) {
  return list.first;
}

/**
 * Combines a `NonEmptyList` of `Result`s into a single `Result`. If all
 *  elements in the list are `Ok` then returns an `Ok` holding the list of
 * values. If any element is `Error` then returns the first error.
 *
 * This function runs in linear time, and it traverses and copies the `Ok`
 * values or the `Error` value.
 *
 * ## Examples
 *
 * ```gleam
 * assert all(new(Ok(1), [Ok(2)])) == Ok(new(1, [2]))
 * assert all(new(Ok(1), [Error("e")])) == Error("e")
 * ```
 */
export function all(results) {
  let $ = first(results);
  if ($ instanceof Ok) {
    let value = $[0];
    return all_loop(rest(results), value, $List$Empty$const);
  } else {
    return $;
  }
}

/**
 * Joins a non-empty list onto the end of a non-empty list.
 *
 * This function runs in linear time, and it traverses and copies the first
 * non-empty list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4])
 *   |> append(new(5, [6, 7]))
 *   == new(1, [2, 3, 4, 5, 6, 7])
 *
 * assert single("a")
 *   |> append(new("b", ["c"])
 *   == new("a", ["b", "c"])
 * ````
 */
export function append(first, second) {
  return new$(first.first, $list.append(first.rest, to_list(second)));
}

/**
 * Joins a list onto the end of a non-empty list.
 *
 * This function runs in linear time, and it traverses and copies the first non-empty list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4])
 *   |> append_list([5, 6, 7])
 *   == new(1, [2, 3, 4, 5, 6, 7])
 *
 * assert new("a", ["b", "c"])
 *   |> append_list([])
 *   == new("a", ["b", "c"])
 * ```
 */
export function append_list(first, second) {
  return new$(first.first, $list.append(first.rest, second));
}

/**
 * Returns `True` if the given function returns `True` for any of the
 * elements in the given non-empty list. If the function returns `True` for
 * any of the elements it immediately returns `True` without checking the
 * rest of the list.
 *
 * ## Examples
 *
 * ```gleam
 * assert any(new(1, [2, 3]), satisfying: fn(x) { x > 2 })
 * ```
 *
 * ```gleam
 * assert !any(new(1, [2, 3]), satisfying: fn(x) { x > 5 })
 * ```
 */
export function any(list, predicate) {
  return predicate(list.first) || $list.any(list.rest, predicate);
}

/**
 * Returns a list that is the given non-empty list with up to the given
 * number of elements removed from the front of the list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new("a", ["b", "c"]) |> drop(up_to: 2) == ["c"]
 * assert new("a", ["b", "c"]) |> drop(up_to: 3) == []
 * ```
 */
export function drop(list, n) {
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  return $list.drop(_pipe$1, n);
}

function reverse_and_prepend(loop$prefix, loop$suffix) {
  while (true) {
    let prefix = loop$prefix;
    let suffix = loop$suffix;
    let $ = prefix.rest;
    if ($ instanceof $Empty) {
      return new$(prefix.first, to_list(suffix));
    } else {
      let first$1 = $.head;
      let rest$1 = $.tail;
      loop$prefix = new$(first$1, rest$1);
      loop$suffix = new$(prefix.first, to_list(suffix));
    }
  }
}

function do_flatten(loop$lists, loop$accumulator) {
  while (true) {
    let lists = loop$lists;
    let accumulator = loop$accumulator;
    if (lists instanceof $Empty) {
      return reverse(accumulator);
    } else {
      let list = lists.head;
      let further_lists = lists.tail;
      loop$lists = further_lists;
      loop$accumulator = reverse_and_prepend(list, accumulator);
    }
  }
}

/**
 * Flattens a non-empty list of non-empty lists into a single non-empty list.
 *
 * This function traverses all elements twice.
 *
 * ### Examples
 *
 * ```gleam
 * assert new(new(1, [2, 3]), [new(3, [4, 5])])
 *   |> flatten
 *   == new(1, [2, 3, 4, 5])
 * ```
 */
export function flatten(lists) {
  return do_flatten(lists.rest, reverse(lists.first));
}

/**
 * Returns a new non-empty list containing only the elements of the first
 * non-empty list after the function has been applied to each one.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3]) |> map(fn(x) { x + 1 }) == new(2, [3, 4])
 * ```
 */
export function map(list, fun) {
  return new$(fun(list.first), $list.map(list.rest, fun));
}

/**
 * Maps the non-empty list with the given function and then flattens it.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [3, 5])
 *   |> flat_map(fn(x) { new(x, [x + 1]) })
 *   == new(1, [2, 3, 4, 5, 6])
 * ```
 */
export function flat_map(list, fun) {
  let _pipe = list;
  let _pipe$1 = map(_pipe, fun);
  return flatten(_pipe$1);
}

/**
 * Finds the first element in a given non-empty list for which the given
 * function returns `True`.
 *
 * Returns `Error(Nil)` if no such element is found.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3]) |> find(one_that: fn(x) { x > 1 }) == Ok(2)
 * ```
 *
 * ```gleam
 * assert new(1, [2, 3]) |> find(one_that: fn(x) { x > 5 }) == Error(Nil)
 * ```
 */
export function find(list, is_desired) {
  let $ = is_desired(list.first);
  if ($) {
    return new Ok(list.first);
  } else {
    return $list.find(list.rest, is_desired);
  }
}

/**
 * Reduces a non-empty list of elements into a single value by calling a
 * given function on each element, going from left to right.
 *
 * `fold(new(1, [2, 3]), 0, add)` is the equivalent of
 * `add(add(add(0, 1), 2), 3)`.
 *
 * This function runs in linear time.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4])
 *   |> fold(from: 0, with: fn(acc, x) { acc + x })
 *   == 10
 * ```
 *
 * ```gleam
 * assert single(5) |> fold(from: 0, with: fn(acc, x) { acc + x }) == 5
 * ```
 */
export function fold(list, initial, fun) {
  return $list.fold(list.rest, fun(initial, list.first), fun);
}

/**
 * Takes a list and groups the values by a key
 * which is built from a key function.
 *
 * Does not preserve the initial value order.
 *
 * ## Examples
 *
 * ```gleam
 * import gleam/dict
 *
 * assert new(1, [2, 3, 4, 5])
 *   |> group(by: fn(i) { i - i / 3 * 3 })
 *   == dict.from_list([
 *     #(0, new(3, [])),
 *     #(1, new(4, [1])),
 *     #(2, new(5, [2]))
 *   ]
 * ```
 */
export function group(list, key) {
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.group(_pipe$1, key);
  return $dict.map_values(
    _pipe$2,
    (_, group) => {
      let $ = from_list(group);
      let group$1;
      if ($ instanceof Ok) {
        group$1 = $[0];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "non_empty_list",
          291,
          "group",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $,
            start: 7128,
            end: 7167,
            pattern_start: 7139,
            pattern_end: 7148
          }
        )
      }
      return group$1;
    },
  );
}

function do_index_map(loop$list, loop$accumulator, loop$index, loop$fun) {
  while (true) {
    let list = loop$list;
    let accumulator = loop$accumulator;
    let index = loop$index;
    let fun = loop$fun;
    if (list instanceof $Empty) {
      return $list.reverse(accumulator);
    } else {
      let first$1 = list.head;
      let rest$1 = list.tail;
      loop$list = rest$1;
      loop$accumulator = listPrepend(fun(index, first$1), accumulator);
      loop$index = index + 1;
      loop$fun = fun;
    }
  }
}

/**
 * Returns a new list containing only the elements of the first list after the
 * function has been applied to each one and their index.
 *
 * The index starts at 0, so the first element is 0, the second is 1, and so on.
 *
 * ## Examples
 *
 * ```gleam
 * assert new("a", ["b", "c"])
 *   |> index_map(fn(index, letter) { #(index, letter) })
 *   == new(#(0, "a"), [#(1, "b"), #(2, "c")])
 * ```
 */
export function index_map(list, fun) {
  return new$(
    fun(0, list.first),
    do_index_map(list.rest, $List$Empty$const, 1, fun),
  );
}

/**
 * Inserts a given value between each existing element in a given list.
 *
 * This function runs in linear time and copies the list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3]) |> intersperse(with: 0) == new(1, [0, 2, 0, 3])
 * assert single("a") |> intersperse(with: "z") == single("a")
 * ```
 */
export function intersperse(list, elem) {
  let $ = list.rest;
  if ($ instanceof $Empty) {
    return list;
  } else {
    let first$1 = list.first;
    let rest$1 = $;
    return new$(first$1, listPrepend(elem, $list.intersperse(rest$1, elem)));
  }
}

/**
 * Returns the last element in the given list.
 *
 * This function runs in linear time.
 * For a collection oriented around performant access at either end,
 * see `gleam/queue.Queue`.
 *
 * ## Examples
 *
 * ```gleam
 * assert last(single(1)) == 1
 * assert last(new(1, [2, 3, 4])) == 4
 * ```
 */
export function last(list) {
  let _pipe = $list.last(list.rest);
  return $result.unwrap(_pipe, list.first);
}

/**
 * Counts the number of elements in a given list.
 *
 * This function has to traverse the list to determine the number of elements,
 *  so it runs in linear time.
 *
 * ## Examples
 *
 * ```gleam
 * assert length(single(0)) == 1
 * assert length(new(0, [1])) == 2
 * ```
 */
export function length(list) {
  let $ = list.rest;
  if ($ instanceof $Empty) {
    return 1;
  } else {
    let rest$1 = $;
    return 1 + $list.length(rest$1);
  }
}

/**
 * Creates a non-empty list with a single element.
 *
 * ## Examples
 *
 * ```gleam
 * assert single(1) == new(1, [])
 * ```
 */
export function single(first) {
  return new$(first, $List$Empty$const);
}

/**
 * Prefixes an item to a non-empty list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(2, [3, 4]) |> prepend(1) == new(1, [2, 3, 4])
 * ```
 */
export function prepend(list, item) {
  return new$(item, listPrepend(list.first, list.rest));
}

function do_map2(loop$acc, loop$list1, loop$list2, loop$fun) {
  while (true) {
    let acc = loop$acc;
    let list1 = loop$list1;
    let list2 = loop$list2;
    let fun = loop$fun;
    if (list1 instanceof $Empty) {
      return reverse(acc);
    } else if (list2 instanceof $Empty) {
      return reverse(acc);
    } else {
      let first_a = list1.head;
      let rest_as = list1.tail;
      let first_b = list2.head;
      let rest_bs = list2.tail;
      let _pipe = prepend(acc, fun(first_a, first_b));
      loop$acc = _pipe;
      loop$list1 = rest_as;
      loop$list2 = rest_bs;
      loop$fun = fun;
    }
  }
}

/**
 * Combines two non-empty lists into a single non-empty list using the given
 * function.
 *
 * If a list is longer than the other the extra elements are dropped.
 *
 * ## Examples
 *
 * ```gleam
 * assert map2(new(1, [2, 3]), new(4, [5, 6]), fn(x, y) { x + y })
 *   == new(5, [7, 9])
 * assert map2(new(1, [2]), new("a", ["b", "c"]), fn(i, x) { #(i, x) })
 *   == new(#(1, "a"), [#(2, "b")])
 * ```
 */
export function map2(list1, list2, fun) {
  return do_map2(
    single(fun(list1.first, list2.first)),
    list1.rest,
    list2.rest,
    fun,
  );
}

/**
 * Similar to `map` but also lets you pass around an accumulated value.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3])
 *   |> map_fold(from: 100, with: fn(memo, n) { #(memo + i, i * 2) })
 *   == #(106, new(2, [4, 6]))
 * ```
 */
export function map_fold(list, acc, fun) {
  let $ = fun(acc, list.first);
  let acc$1 = $[0];
  let first_elem = $[1];
  let _pipe = $list.fold(
    list.rest,
    [acc$1, single(first_elem)],
    (acc_non_empty, item) => {
      let acc$2 = acc_non_empty[0];
      let non_empty = acc_non_empty[1];
      let $1 = fun(acc$2, item);
      let acc$3 = $1[0];
      let new_item = $1[1];
      return [acc$3, prepend(non_empty, new_item)];
    },
  );
  return $pair.map_second(_pipe, reverse);
}

/**
 * This function acts similar to fold, but does not take an initial state.
 * Instead, it starts from the first element in the non-empty list and combines it with each
 * subsequent element in turn using the given function.
 * The function is called as `fun(accumulator, current_element)`.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4]) |> reduce(fn(acc, x) { acc + x }) == 10
 * ```
 */
export function reduce(list, fun) {
  return $list.fold(list.rest, list.first, fun);
}

/**
 * Similar to fold, but yields the state of the accumulator at each stage.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4])
 *   |> scan(from: 100, with: fn(acc, i) { acc + i })
 *   == new(101 [103, 106, 110])
 * ```
 */
export function scan(list, initial, fun) {
  let _block;
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.scan(_pipe$1, initial, fun);
  _block = from_list(_pipe$2);
  let $ = _block;
  let scanned;
  if ($ instanceof Ok) {
    scanned = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "non_empty_list",
      546,
      "scan",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 13689,
        end: 13797,
        pattern_start: 13700,
        pattern_end: 13711
      }
    )
  }
  return scanned;
}

/**
 * Takes a non-empty list, randomly sorts all items and returns the shuffled
 * non-empty list.
 *
 * This function uses Erlang's `:rand` module or Javascript's
 * `Math.random()` to calcuate the index shuffling.
 *
 * ## Examples
 *
 * ```gleam
 * assert new("a", ["b", "c", "d"]) |> shuffle == new("c", ["a", "d", "b"])
 * ```
 */
export function shuffle(list) {
  let _block;
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.shuffle(_pipe$1);
  _block = from_list(_pipe$2);
  let $ = _block;
  let shuffled;
  if ($ instanceof Ok) {
    shuffled = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "non_empty_list",
      567,
      "shuffle",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 14216,
        end: 14302,
        pattern_start: 14227,
        pattern_end: 14239
      }
    )
  }
  return shuffled;
}

/**
 * Sorts a given non-empty list from smallest to largest based upon the
 * ordering specified by a given function.
 *
 * ## Examples
 *
 * ```gleam
 * import gleam/int
 * assert new(4, [1, 3, 4, 2, 6, 5]) |> sort(by: int.compare)
 *   == new(1, [2, 3, 4, 4, 5, 6])
 * ```
 */
export function sort(list, compare) {
  let _block;
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.sort(_pipe$1, compare);
  _block = from_list(_pipe$2);
  let $ = _block;
  let sorted;
  if ($ instanceof Ok) {
    sorted = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "non_empty_list",
      602,
      "sort",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 14900,
        end: 14994,
        pattern_start: 14911,
        pattern_end: 14921
      }
    )
  }
  return sorted;
}

/**
 * Takes two non-empty lists and returns a single non-empty list of 2-element
 * tuples.
 *
 * If one of the non-empty lists is longer than the other, the remaining
 * elements from the longer non-empty list are not used.
 *
 * ## Examples
 *
 * ```gleam
 * assert zip(new(1, [2, 3]), single("a")) == new(#(1, "a"), [])
 * assert zip(single(1), new("a", ["b", "c"])) == new(#(1, "a"), [])
 * assert zip(new(1, [2, 3]), new("a", ["b", "c"])) ==
 *   new(#(1, "a"), [#(2, "b"), #(3, "c")])
 * ```
 */
export function zip(list, other) {
  return new$([list.first, other.first], $list.zip(list.rest, other.rest));
}

/**
 * Takes two non-empty lists and returns a single non-empty list of 2-element
 * tuples.
 *
 * If one of the non-empty lists is longer than the other, an `Error` is
 * returned.
 *
 * ## Examples
 *
 * ```gleam
 * assert strict_zip(single(1), new("a", ["b", "c"])) == Error(Nil)
 * assert strict_zip(new(1, [2, 3]), single("a")) == Error(Nil)
 * assert strict_zip(new(1, [2, 3]), new("a", ["b", "c"]))
 *   == Ok(new(#(1, "a"), [#(2, "b"), #(3, "c")]))
 * ```
 */
export function strict_zip(list, other) {
  let $ = $list.length(to_list(list)) === $list.length(to_list(other));
  if ($) {
    return new Ok(zip(list, other));
  } else {
    return new Error(undefined);
  }
}

/**
 * Returns a list containing the first given number of elements from the given
 * non-empty list.
 *
 * If the element has less than the number of elements then the full list is
 * returned.
 *
 * This function runs in linear time but does not copy the list.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [2, 3, 4]) |> take(2) == [1, 2]
 * assert new(1, [2, 3, 4]) |> take(9) == [1, 2, 3, 4]
 * ```
 */
export function take(list, n) {
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  return $list.take(_pipe$1, n);
}

/**
 * Removes any duplicate elements from a given list.
 *
 * This function returns in loglinear time.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(1, [1, 2, 3, 1, 4, 4, 3]) |> unique == new(1, [2, 3, 4])
 * ```
 */
export function unique(list) {
  let _block;
  let _pipe = list;
  let _pipe$1 = to_list(_pipe);
  let _pipe$2 = $list.unique(_pipe$1);
  _block = from_list(_pipe$2);
  let $ = _block;
  let unique$1;
  if ($ instanceof Ok) {
    unique$1 = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "non_empty_list",
      681,
      "unique",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 16876,
        end: 16959,
        pattern_start: 16887,
        pattern_end: 16897
      }
    )
  }
  return unique$1;
}

/**
 * Takes a single non-empty list of 2-element tuples and returns two
 * non-empty lists.
 *
 * ## Examples
 *
 * ```gleam
 * assert new(#(1, "a"), [#(2, "b"), #(3, "c")]) |> unzip
 *  == #(new(1, [2, 3]), new("a", ["b", "c"]))
 * ```
 */
export function unzip(list) {
  let _pipe = $list.unzip(list.rest);
  let _pipe$1 = $pair.map_first(
    _pipe,
    (_capture) => { return new$(list.first[0], _capture); },
  );
  return $pair.map_second(
    _pipe$1,
    (_capture) => { return new$(list.first[1], _capture); },
  );
}
