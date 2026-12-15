import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $doc from "../../../glam/glam/doc.mjs";
import * as $bit_array from "../../../gleam_stdlib/gleam/bit_array.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $break from "../../eyg/interpreter/break.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
} from "../../gleam.mjs";

/**
 * Default width used when none is supplied.
 */
export const default_width = 80;

/**
 * Maximum structural nesting rendered before substructures are elided with
 * `…`. Error and shell output must stay readable and, crucially, must not
 * recurse so deeply that the layout overflows the call stack — a recursive
 * EYG program can build values nested tens of thousands of levels deep.
 * 
 * @ignore
 */
const max_depth = 8;

/**
 * Wrap a single document between an opening and closing string. Used when
 * the contents have already been laid out (eg. nested Tagged values).
 * 
 * @ignore
 */
function wrap(open, inner, close) {
  let _pipe = $doc.concat(
    listPrepend(
      $doc.from_string(open),
      listPrepend(
        (() => {
          let _pipe = $doc.soft_break;
          let _pipe$1 = $doc.append(_pipe, inner);
          return $doc.nest(_pipe$1, 2);
        })(),
        listPrepend(
          $doc.soft_break,
          listPrepend($doc.from_string(close), $List$Empty$const),
        ),
      ),
    ),
  );
  return $doc.group(_pipe);
}

/**
 * Lay out a list of items between delimiters. When the contents fit on the
 * current line they appear on one line separated by ", "; otherwise each
 * item appears on its own indented line with a trailing comma.
 * 
 * @ignore
 */
function separated(items, open, close) {
  let separator = $doc.break$(", ", ",");
  let body = $doc.join(items, separator);
  let _block;
  let _pipe = $doc.soft_break;
  let _pipe$1 = $doc.append(_pipe, body);
  _block = $doc.nest(_pipe$1, 2);
  let inner = _block;
  let _pipe$2 = $doc.concat(
    listPrepend(
      $doc.from_string(open),
      listPrepend(
        inner,
        listPrepend(
          $doc.break$("", ","),
          listPrepend($doc.from_string(close), $List$Empty$const),
        ),
      ),
    ),
  );
  return $doc.group(_pipe$2);
}

function binary_doc(b) {
  let size = $bit_array.byte_size(b);
  let encoded = $bit_array.base64_encode(b, true);
  return $doc.from_string(
    (("Binary(" + $int.to_string(size)) + " bytes): ") + encoded,
  );
}

function escape_string(s) {
  let _pipe = s;
  let _pipe$1 = $string.replace(_pipe, "\\", "\\\\");
  let _pipe$2 = $string.replace(_pipe$1, "\"", "\\\"");
  let _pipe$3 = $string.replace(_pipe$2, "\n", "\\n");
  let _pipe$4 = $string.replace(_pipe$3, "\r", "\\r");
  return $string.replace(_pipe$4, "\t", "\\t");
}

function partial_doc(func, args, depth) {
  let head = $doc.from_string($string.inspect(func));
  if (args instanceof $Empty) {
    if (func instanceof $v.Tag) {
      let label = func.label;
      return $doc.from_string(label);
    } else {
      return wrap("Partial(", head, ")");
    }
  } else {
    let parts = listPrepend(
      head,
      $list.map(args, (arg) => { return to_doc(arg, depth + 1); }),
    );
    let _block;
    let _pipe = parts;
    _block = $doc.join(
      _pipe,
      $doc.concat(
        listPrepend(
          $doc.from_string(","),
          listPrepend($doc.space, $List$Empty$const),
        ),
      ),
    );
    let inner = _block;
    return wrap("Partial(", inner, ")");
  }
}

function list_doc(items, depth) {
  if (items instanceof $Empty) {
    return $doc.from_string("[]");
  } else {
    return separated(
      $list.map(items, (item) => { return to_doc(item, depth + 1); }),
      "[",
      "]",
    );
  }
}

function record_doc(fields, depth) {
  let $ = $dict.is_empty(fields);
  if ($) {
    return $doc.from_string("{}");
  } else {
    let _block;
    let _pipe = $dict.to_list(fields);
    let _pipe$1 = $list.sort(
      _pipe,
      (a, b) => { return $string.compare(a[0], b[0]); },
    );
    _block = $list.map(
      _pipe$1,
      (pair) => {
        let key = pair[0];
        let value = pair[1];
        let _pipe$2 = $doc.from_string(key + ": ");
        return $doc.append(_pipe$2, to_doc(value, depth + 1));
      },
    );
    let entries = _block;
    return separated(entries, "{", "}");
  }
}

function to_doc(value, depth) {
  let $ = depth >= max_depth;
  if ($) {
    return $doc.from_string("…");
  } else {
    if (value instanceof $v.Binary) {
      let b = value.value;
      return binary_doc(b);
    } else if (value instanceof $v.Integer) {
      let i = value.value;
      return $doc.from_string($int.to_string(i));
    } else if (value instanceof $v.String) {
      let s = value.value;
      return $doc.from_string(("\"" + escape_string(s)) + "\"");
    } else if (value instanceof $v.LinkedList) {
      let items = value.elements;
      return list_doc(items, depth);
    } else if (value instanceof $v.Record) {
      let fields = value.fields;
      return record_doc(fields, depth);
    } else if (value instanceof $v.Tagged) {
      let label = value.label;
      let inner = value.value;
      let _pipe = $doc.from_string(label);
      return $doc.append(_pipe, wrap("(", to_doc(inner, depth + 1), ")"));
    } else if (value instanceof $v.Closure) {
      let param = value.param;
      return $doc.from_string(("fn(" + param) + ") { ... }");
    } else {
      let func = value.switch;
      let args = value.arguments;
      return partial_doc(func, args, depth);
    }
  }
}

/**
 * Render a value with an explicit line-width budget. A larger width keeps
 * more on one line; a smaller width causes earlier breaking.
 */
export function render(value, width) {
  let _pipe = value;
  let _pipe$1 = to_doc(_pipe, 0);
  return $doc.to_string(_pipe$1, width);
}

/**
 * Inspect a value at the default width.
 */
export function inspect(value) {
  return render(value, default_width);
}

/**
 * Describe a reason to stop execution.
 */
export function describe(reason) {
  if (reason instanceof $break.NotAFunction) {
    let term = reason.value;
    return "function expected got: " + inspect(term);
  } else if (reason instanceof $break.UndefinedVariable) {
    let var$ = reason.variable;
    return "variable undefined: " + var$;
  } else if (reason instanceof $break.UndefinedBuiltin) {
    let var$ = reason.identifier;
    return "builtin undefined: !" + var$;
  } else if (reason instanceof $break.UndefinedReference) {
    let $ = reason.reference;
    if ($ instanceof $ir.Content) {
      let id = $.cid;
      return "reference undefined: #" + $v1.to_string(id);
    } else if ($ instanceof $ir.Package) {
      let package$ = $.package;
      return "package undefined: @" + package$;
    } else if ($ instanceof $ir.Version) {
      let package$ = $.package;
      let version = $.version;
      return (("version undefined: @" + package$) + ":") + $int.to_string(
        version,
      );
    } else if ($ instanceof $ir.Pinned) {
      let package$ = $.release.package;
      let version = $.release.version;
      return (("release undefined: @" + package$) + ":") + $int.to_string(
        version,
      );
    } else {
      let location = $.location;
      return "relative location undefined: " + location;
    }
  } else if (reason instanceof $break.Vacant) {
    return "tried to run a todo";
  } else if (reason instanceof $break.NoMatch) {
    let term = reason.term;
    return "no cases matched for: " + inspect(term);
  } else if (reason instanceof $break.UnhandledEffect) {
    let $ = reason.label;
    if ($ === "Abort") {
      let reason$1 = reason.value;
      return "Aborted with reason: " + inspect(reason$1);
    } else {
      let effect = $;
      let lift = reason.value;
      return ((("unhandled effect " + effect) + "(") + inspect(lift)) + ")";
    }
  } else if (reason instanceof $break.IncorrectTerm) {
    let expected = reason.expected;
    let got = reason.got;
    return (("unexpected term, expected: " + expected) + " got: ") + inspect(
      got,
    );
  } else if (reason instanceof $break.MissingField) {
    let field = reason.label;
    return "missing record field: " + field;
  } else {
    return "integer out of range";
  }
}

/**
 * Suggest a possible fix for an execution error.
 */
export function hint(reason) {
  if (reason instanceof $break.NotAFunction) {
    return "only functions, builtins, and partially applied operations can be called";
  } else if (reason instanceof $break.UndefinedVariable) {
    return "check the variable name or add a `let` binding before it is used";
  } else if (reason instanceof $break.UndefinedBuiltin) {
    return "check the builtin name against the builtins reference";
  } else if (reason instanceof $break.UndefinedReference) {
    let $ = reason.reference;
    if ($ instanceof $ir.Content) {
      return "make sure the referenced module is available in the configured package hub";
    } else if ($ instanceof $ir.Package) {
      return "publish the release or pin the reference to an available module";
    } else if ($ instanceof $ir.Version) {
      return "publish the release or pin the reference to an available module";
    } else if ($ instanceof $ir.Pinned) {
      return "publish the release or pin the reference to an available module";
    } else {
      return "run the program from the directory that contains the relative module";
    }
  } else if (reason instanceof $break.Vacant) {
    return "replace the todo with an expression before running the program";
  } else if (reason instanceof $break.NoMatch) {
    return "add a matching case branch or an otherwise branch for this tag";
  } else if (reason instanceof $break.UnhandledEffect) {
    if (reason.label === "Abort") {
      return "handle the abort effect or avoid performing it in this runtime";
    } else {
      return "handle this effect or run the program in a runtime that supports it";
    }
  } else if (reason instanceof $break.IncorrectTerm) {
    return "check the value passed to this operation has the expected shape";
  } else if (reason instanceof $break.MissingField) {
    return "check the record contains this field before selecting or overwriting it";
  } else {
    return "on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)";
  }
}
