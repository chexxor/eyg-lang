import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
} from "../gleam.mjs";

const FILEPATH = "src/gleeunit/shouldx.gleam";

export function be_empty(a) {
  if (a instanceof $Empty) {
    return undefined;
  } else {
    throw makeError(
      "panic",
      FILEPATH,
      "gleeunit/shouldx",
      6,
      "be_empty",
      $string.concat(
        listPrepend(
          "\n",
          listPrepend(
            $string.inspect(a),
            listPrepend("\nshould be empty", $List$Empty$const),
          ),
        ),
      ),
      {}
    )
  }
}

export function contain1(items) {
  if (items instanceof $Empty) {
    throw makeError(
      "panic",
      FILEPATH,
      "gleeunit/shouldx",
      14,
      "contain1",
      $string.concat(
        listPrepend(
          "\n",
          listPrepend(
            $string.inspect(items),
            listPrepend("\nshould have one item", $List$Empty$const),
          ),
        ),
      ),
      {}
    )
  } else if (items.tail instanceof $Empty) {
    let a = items.head;
    return a;
  } else {
    throw makeError(
      "panic",
      FILEPATH,
      "gleeunit/shouldx",
      14,
      "contain1",
      $string.concat(
        listPrepend(
          "\n",
          listPrepend(
            $string.inspect(items),
            listPrepend("\nshould have one item", $List$Empty$const),
          ),
        ),
      ),
      {}
    )
  }
}

export function contain2(items) {
  if (items instanceof $Empty) {
    throw makeError(
      "panic",
      FILEPATH,
      "gleeunit/shouldx",
      26,
      "contain2",
      $string.concat(
        listPrepend(
          "\n",
          listPrepend(
            $string.inspect(items),
            listPrepend("\nshould have two items", $List$Empty$const),
          ),
        ),
      ),
      {}
    )
  } else {
    let $ = items.tail;
    if ($ instanceof $Empty) {
      throw makeError(
        "panic",
        FILEPATH,
        "gleeunit/shouldx",
        26,
        "contain2",
        $string.concat(
          listPrepend(
            "\n",
            listPrepend(
              $string.inspect(items),
              listPrepend("\nshould have two items", $List$Empty$const),
            ),
          ),
        ),
        {}
      )
    } else if ($.tail instanceof $Empty) {
      let a = items.head;
      let b = $.head;
      return [a, b];
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "gleeunit/shouldx",
        26,
        "contain2",
        $string.concat(
          listPrepend(
            "\n",
            listPrepend(
              $string.inspect(items),
              listPrepend("\nshould have two items", $List$Empty$const),
            ),
          ),
        ),
        {}
      )
    }
  }
}
