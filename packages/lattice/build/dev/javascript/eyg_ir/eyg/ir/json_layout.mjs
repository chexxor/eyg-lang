import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  CustomType as $CustomType,
} from "../../gleam.mjs";

export class Value extends $CustomType {
  constructor(span, kind) {
    super();
    this.span = span;
    this.kind = kind;
  }
}
export const Value$Value = (span, kind) => new Value(span, kind);
export const Value$isValue = (value) => value instanceof Value;
export const Value$Value$span = (value) => value.span;
export const Value$Value$0 = (value) => value.span;
export const Value$Value$kind = (value) => value.kind;
export const Value$Value$1 = (value) => value.kind;

/**
 * Members in document order: name, then the value under it.
 */
export class Object extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Kind$Object = ($0) => new Object($0);
export const Kind$isObject = (value) => value instanceof Object;
export const Kind$Object$0 = (value) => value[0];

export class Array extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Kind$Array = ($0) => new Array($0);
export const Kind$isArray = (value) => value instanceof Array;
export const Kind$Array$0 = (value) => value[0];

/**
 * A string, a number, `true`, `false` or `null`. A place, not a value.
 */
export class Scalar extends $CustomType {}
export const Kind$Scalar$const = new Scalar();
export const Kind$Scalar = () => Kind$Scalar$const;
export const Kind$isScalar = (value) => value instanceof Scalar;

class Cursor extends $CustomType {
  constructor(rest, at) {
    super();
    this.rest = rest;
    this.at = at;
  }
}

function skip_whitespace(loop$cursor) {
  while (true) {
    let cursor = loop$cursor;
    let $ = cursor.rest;
    if ($ instanceof $Empty) {
      return cursor;
    } else {
      let head = $.head;
      if (
        (((((head === " ") || (head === "\t")) || (head === "\n")) || (head === "\r")) || (head === "\r\n"))
      ) {
        let at = cursor.at;
        let rest = $.tail;
        loop$cursor = new Cursor(rest, at + $string.byte_size(head));
      } else {
        return cursor;
      }
    }
  }
}

function is_number_character(character) {
  if (character === "0") {
    return true;
  } else if (character === "1") {
    return true;
  } else if (character === "2") {
    return true;
  } else if (character === "3") {
    return true;
  } else if (character === "4") {
    return true;
  } else if (character === "5") {
    return true;
  } else if (character === "6") {
    return true;
  } else if (character === "7") {
    return true;
  } else if (character === "8") {
    return true;
  } else if (character === "9") {
    return true;
  } else if (character === "-") {
    return true;
  } else if (character === "+") {
    return true;
  } else if (character === ".") {
    return true;
  } else if (character === "e") {
    return true;
  } else if (character === "E") {
    return true;
  } else {
    return false;
  }
}

function digits(loop$cursor, loop$length) {
  while (true) {
    let cursor = loop$cursor;
    let length = loop$length;
    let $ = cursor.rest;
    if ($ instanceof $Empty) {
      return new Ok([length, cursor]);
    } else {
      let at = cursor.at;
      let head = $.head;
      let rest = $.tail;
      let $1 = is_number_character(head);
      if ($1) {
        loop$cursor = new Cursor(rest, at + $string.byte_size(head));
        loop$length = length + 1;
      } else {
        return new Ok([length, cursor]);
      }
    }
  }
}

/**
 * A number, read as its bytes: what it means is `gleam_json`'s to say.
 * 
 * @ignore
 */
function number(cursor, at) {
  let $ = digits(cursor, 0);
  if ($ instanceof Ok) {
    let length = $[0][0];
    if (length > 0) {
      let end = $[0][1];
      return new Ok([new Value([at, at + length], Kind$Scalar$const), end]);
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

function is_lowercase(character) {
  if (character === "a") {
    return true;
  } else if (character === "b") {
    return true;
  } else if (character === "c") {
    return true;
  } else if (character === "d") {
    return true;
  } else if (character === "e") {
    return true;
  } else if (character === "f") {
    return true;
  } else if (character === "g") {
    return true;
  } else if (character === "h") {
    return true;
  } else if (character === "i") {
    return true;
  } else if (character === "j") {
    return true;
  } else if (character === "k") {
    return true;
  } else if (character === "l") {
    return true;
  } else if (character === "m") {
    return true;
  } else if (character === "n") {
    return true;
  } else if (character === "o") {
    return true;
  } else if (character === "p") {
    return true;
  } else if (character === "q") {
    return true;
  } else if (character === "r") {
    return true;
  } else if (character === "s") {
    return true;
  } else if (character === "t") {
    return true;
  } else if (character === "u") {
    return true;
  } else if (character === "v") {
    return true;
  } else if (character === "w") {
    return true;
  } else if (character === "x") {
    return true;
  } else if (character === "y") {
    return true;
  } else if (character === "z") {
    return true;
  } else {
    return false;
  }
}

function word(loop$cursor, loop$acc) {
  while (true) {
    let cursor = loop$cursor;
    let acc = loop$acc;
    let $ = cursor.rest;
    if ($ instanceof $Empty) {
      return new Ok([$string.concat($list.reverse(acc)), cursor]);
    } else {
      let at = cursor.at;
      let head = $.head;
      let rest = $.tail;
      let $1 = is_lowercase(head);
      if ($1) {
        loop$cursor = new Cursor(rest, at + $string.byte_size(head));
        loop$acc = $list.prepend(acc, head);
      } else {
        return new Ok([$string.concat($list.reverse(acc)), cursor]);
      }
    }
  }
}

/**
 * `true`, `false` or `null`, read as words so that `truxe` is not a value.
 * 
 * @ignore
 */
function literal(cursor, at) {
  let $ = word(cursor, $List$Empty$const);
  if ($ instanceof Ok) {
    let word$1 = $[0][0];
    if ((((word$1 === "true") || (word$1 === "false")) || (word$1 === "null"))) {
      let end = $[0][1];
      return new Ok([new Value([at, end.at], Kind$Scalar$const), end]);
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

function skip_string(loop$cursor) {
  while (true) {
    let cursor = loop$cursor;
    let $ = cursor.rest;
    if ($ instanceof $Empty) {
      return new Error(undefined);
    } else {
      let $1 = $.head;
      if ($1 === "\"") {
        let at = cursor.at;
        let rest = $.tail;
        return new Ok(new Cursor(rest, at + 1));
      } else if ($1 === "\\") {
        let $2 = $.tail;
        if ($2 instanceof $Empty) {
          let at = cursor.at;
          let head = $1;
          let rest = $2;
          loop$cursor = new Cursor(rest, at + $string.byte_size(head));
        } else {
          let at = cursor.at;
          let escape = $2.head;
          let rest = $2.tail;
          loop$cursor = new Cursor(rest, (at + 1) + $string.byte_size(escape));
        }
      } else {
        let at = cursor.at;
        let head = $1;
        let rest = $.tail;
        loop$cursor = new Cursor(rest, at + $string.byte_size(head));
      }
    }
  }
}

/**
 * A quoted string: only its extent matters, so it is skipped, escape aware.
 * 
 * @ignore
 */
function quoted(cursor, open_at) {
  let $ = skip_string(cursor);
  if ($ instanceof Ok) {
    let end = $[0];
    return new Ok([new Value([open_at, end.at], Kind$Scalar$const), end]);
  } else {
    return new Error(undefined);
  }
}

function colon(cursor) {
  let $ = skip_whitespace(cursor);
  let $1 = $.rest;
  if ($1 instanceof $Empty) {
    return new Error(undefined);
  } else if ($1.head === ":") {
    let at = $.at;
    let rest = $1.tail;
    return new Ok(new Cursor(rest, at + 1));
  } else {
    return new Error(undefined);
  }
}

function name(loop$cursor, loop$acc) {
  while (true) {
    let cursor = loop$cursor;
    let acc = loop$acc;
    let $ = cursor.rest;
    if ($ instanceof $Empty) {
      return new Error(undefined);
    } else {
      let $1 = $.head;
      if ($1 === "\"") {
        let at = cursor.at;
        let rest = $.tail;
        return new Ok(
          [$string.concat($list.reverse(acc)), new Cursor(rest, at + 1)],
        );
      } else if ($1 === "\\") {
        let $2 = $.tail;
        if ($2 instanceof $Empty) {
          let at = cursor.at;
          let head = $1;
          let rest = $2;
          loop$cursor = new Cursor(rest, at + $string.byte_size(head));
          loop$acc = $list.prepend(acc, head);
        } else {
          let at = cursor.at;
          let escape = $2.head;
          let rest = $2.tail;
          loop$cursor = new Cursor(rest, (at + 1) + $string.byte_size(escape));
          loop$acc = (() => {
            let _pipe = acc;
            let _pipe$1 = $list.prepend(_pipe, "\\");
            return $list.prepend(_pipe$1, escape);
          })();
        }
      } else {
        let at = cursor.at;
        let head = $1;
        let rest = $.tail;
        loop$cursor = new Cursor(rest, at + $string.byte_size(head));
        loop$acc = $list.prepend(acc, head);
      }
    }
  }
}

function key(cursor) {
  let $ = cursor.rest;
  if ($ instanceof $Empty) {
    return new Error(undefined);
  } else if ($.head === "\"") {
    let at = cursor.at;
    let rest = $.tail;
    return name(new Cursor(rest, at + 1), $List$Empty$const);
  } else {
    return new Error(undefined);
  }
}

/**
 * A comma inside an array is followed by another element.
 * 
 * @ignore
 */
function after_array_comma(cursor, acc) {
  let $ = skip_whitespace(cursor);
  let $1 = $.rest;
  if ($1 instanceof $Empty) {
    let next = $;
    return items(next, acc);
  } else if ($1.head === "]") {
    return new Error(undefined);
  } else {
    let next = $;
    return items(next, acc);
  }
}

function items(cursor, acc) {
  let cursor$1 = skip_whitespace(cursor);
  let $ = cursor$1.rest;
  if ($ instanceof $Empty) {
    return $result.try$(
      value(cursor$1),
      (_use0) => {
        let item = _use0[0];
        let cursor$2 = _use0[1];
        let acc$1 = $list.prepend(acc, item);
        let $1 = cursor$2.rest;
        if ($1 instanceof $Empty) {
          return items(cursor$2, acc$1);
        } else if ($1.head === ",") {
          let at = cursor$2.at;
          let rest = $1.tail;
          return after_array_comma(new Cursor(rest, at + 1), acc$1);
        } else {
          return items(cursor$2, acc$1);
        }
      },
    );
  } else if ($.head === "]") {
    return new Ok([$list.reverse(acc), cursor$1]);
  } else {
    return $result.try$(
      value(cursor$1),
      (_use0) => {
        let item = _use0[0];
        let cursor$2 = _use0[1];
        let acc$1 = $list.prepend(acc, item);
        let $1 = cursor$2.rest;
        if ($1 instanceof $Empty) {
          return items(cursor$2, acc$1);
        } else if ($1.head === ",") {
          let at = cursor$2.at;
          let rest = $1.tail;
          return after_array_comma(new Cursor(rest, at + 1), acc$1);
        } else {
          return items(cursor$2, acc$1);
        }
      },
    );
  }
}

function array(cursor, open_at) {
  return $result.try$(
    items(skip_whitespace(cursor), $List$Empty$const),
    (_use0) => {
      let elements = _use0[0];
      let cursor$1 = _use0[1];
      let $ = cursor$1.rest;
      if ($ instanceof $Empty) {
        return new Error(undefined);
      } else if ($.head === "]") {
        let at = cursor$1.at;
        let rest = $.tail;
        return new Ok(
          [
            new Value([open_at, at + 1], new Array(elements)),
            new Cursor(rest, at + 1),
          ],
        );
      } else {
        return new Error(undefined);
      }
    },
  );
}

/**
 * A comma inside an object is followed by another member: `{"a":1,}` is not an
 * object, and a reader that called it one would give a position to nothing.
 * 
 * @ignore
 */
function after_comma(cursor, acc) {
  let $ = skip_whitespace(cursor);
  let $1 = $.rest;
  if ($1 instanceof $Empty) {
    let next = $;
    return members(next, acc);
  } else if ($1.head === "}") {
    return new Error(undefined);
  } else {
    let next = $;
    return members(next, acc);
  }
}

function members(cursor, acc) {
  let cursor$1 = skip_whitespace(cursor);
  let $ = cursor$1.rest;
  if ($ instanceof $Empty) {
    return $result.try$(
      key(cursor$1),
      (_use0) => {
        let name$1 = _use0[0];
        let cursor$2 = _use0[1];
        return $result.try$(
          colon(cursor$2),
          (cursor) => {
            return $result.try$(
              value(skip_whitespace(cursor)),
              (_use0) => {
                let item = _use0[0];
                let cursor$3 = _use0[1];
                let acc$1 = $list.prepend(acc, [name$1, item]);
                let $1 = cursor$3.rest;
                if ($1 instanceof $Empty) {
                  return members(cursor$3, acc$1);
                } else if ($1.head === ",") {
                  let at = cursor$3.at;
                  let rest = $1.tail;
                  return after_comma(new Cursor(rest, at + 1), acc$1);
                } else {
                  return members(cursor$3, acc$1);
                }
              },
            );
          },
        );
      },
    );
  } else if ($.head === "}") {
    return new Ok([$list.reverse(acc), cursor$1]);
  } else {
    return $result.try$(
      key(cursor$1),
      (_use0) => {
        let name$1 = _use0[0];
        let cursor$2 = _use0[1];
        return $result.try$(
          colon(cursor$2),
          (cursor) => {
            return $result.try$(
              value(skip_whitespace(cursor)),
              (_use0) => {
                let item = _use0[0];
                let cursor$3 = _use0[1];
                let acc$1 = $list.prepend(acc, [name$1, item]);
                let $1 = cursor$3.rest;
                if ($1 instanceof $Empty) {
                  return members(cursor$3, acc$1);
                } else if ($1.head === ",") {
                  let at = cursor$3.at;
                  let rest = $1.tail;
                  return after_comma(new Cursor(rest, at + 1), acc$1);
                } else {
                  return members(cursor$3, acc$1);
                }
              },
            );
          },
        );
      },
    );
  }
}

function object(cursor, open_at) {
  return $result.try$(
    members(skip_whitespace(cursor), $List$Empty$const),
    (_use0) => {
      let fields = _use0[0];
      let cursor$1 = _use0[1];
      let $ = cursor$1.rest;
      if ($ instanceof $Empty) {
        return new Error(undefined);
      } else if ($.head === "}") {
        let at = cursor$1.at;
        let rest = $.tail;
        return new Ok(
          [
            new Value([open_at, at + 1], new Object(fields)),
            new Cursor(rest, at + 1),
          ],
        );
      } else {
        return new Error(undefined);
      }
    },
  );
}

function value(cursor) {
  let $ = cursor.rest;
  if ($ instanceof $Empty) {
    return new Error(undefined);
  } else {
    let $1 = $.head;
    if ($1 === "{") {
      let at = cursor.at;
      let rest = $.tail;
      return object(new Cursor(rest, at + 1), at);
    } else if ($1 === "[") {
      let at = cursor.at;
      let rest = $.tail;
      return array(new Cursor(rest, at + 1), at);
    } else if ($1 === "\"") {
      let at = cursor.at;
      let rest = $.tail;
      return quoted(new Cursor(rest, at + 1), at);
    } else {
      let at = cursor.at;
      let head = $1;
      if (head === "t") {
        return literal(cursor, at);
      } else if (head === "f") {
        return literal(cursor, at);
      } else if (head === "n") {
        return literal(cursor, at);
      } else if (head === "-") {
        return number(cursor, at);
      } else if (head === "0") {
        return number(cursor, at);
      } else if (head === "1") {
        return number(cursor, at);
      } else if (head === "2") {
        return number(cursor, at);
      } else if (head === "3") {
        return number(cursor, at);
      } else if (head === "4") {
        return number(cursor, at);
      } else if (head === "5") {
        return number(cursor, at);
      } else if (head === "6") {
        return number(cursor, at);
      } else if (head === "7") {
        return number(cursor, at);
      } else if (head === "8") {
        return number(cursor, at);
      } else if (head === "9") {
        return number(cursor, at);
      } else {
        return new Error(undefined);
      }
    }
  }
}

/**
 * Read the layout of a whole document. `Error(Nil)` when the text is not one
 * JSON value: a tool does not claim positions in text it could not read.
 */
export function read(document) {
  let start = new Cursor($string.to_graphemes(document), 0);
  return $result.try$(
    value(skip_whitespace(start)),
    (_use0) => {
      let root = _use0[0];
      let rest = _use0[1];
      let $ = skip_whitespace(rest);
      if ($.rest instanceof $Empty) {
        return new Ok(root);
      } else {
        return new Error(undefined);
      }
    },
  );
}

/**
 * The value written under a member name, if this object has one.
 *
 * The name is looked up, never counted: this grammar's codec sorts the members of
 * an object, so the order a document was written in tells you nothing about which
 * child of a term a member is.
 */
export function member(object, name) {
  let $ = object.kind;
  if ($ instanceof Object) {
    let entries = $[0];
    let $1 = $list.find(
      entries,
      (entry) => {
        let key$1 = entry[0];
        return key$1 === name;
      },
    );
    if ($1 instanceof Ok) {
      let value$1 = $1[0][1];
      return new Ok(value$1);
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}
