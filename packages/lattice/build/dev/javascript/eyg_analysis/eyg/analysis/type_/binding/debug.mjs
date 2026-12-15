import * as $ir from "../../../../../eyg_ir/eyg/ir/tree.mjs";
import * as $doc from "../../../../../glam/glam/doc.mjs";
import * as $int from "../../../../../gleam_stdlib/gleam/int.mjs";
import * as $io from "../../../../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../../../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../../../../gleam_stdlib/gleam/string.mjs";
import * as $v1 from "../../../../../multiformats/multiformats/cid/v1.mjs";
import * as $binding from "../../../../eyg/analysis/type_/binding.mjs";
import * as $error from "../../../../eyg/analysis/type_/binding/error.mjs";
import * as $t from "../../../../eyg/analysis/type_/isomorphic.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
} from "../../../../gleam.mjs";

const default_width = 80;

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

function separated(items, open, close) {
  if (items instanceof $Empty) {
    return $doc.from_string(open + close);
  } else {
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
}

function row_docs(r) {
  if (r instanceof $t.Var) {
    let i = r.key;
    return listPrepend(
      $doc.from_string($string.append("..", $int.to_string(i))),
      $List$Empty$const,
    );
  } else if (r instanceof $t.Empty) {
    return $List$Empty$const;
  } else if (r instanceof $t.RowExtend) {
    let label = r[0];
    let value = r[1];
    let tail = r[2];
    let _block;
    let _pipe = $doc.from_string(label + ": ");
    _block = $doc.append(_pipe, to_doc(value));
    let field = _block;
    return listPrepend(field, row_docs(tail));
  } else {
    return listPrepend(
      $doc.from_string("not a valid row"),
      listPrepend($doc.from_string($string.inspect(r)), $List$Empty$const),
    );
  }
}

function effect_doc(label, lift, resume) {
  return $doc.concat(
    listPrepend(
      $doc.from_string(label + "(↑"),
      listPrepend(
        to_doc(lift),
        listPrepend(
          $doc.from_string(" ↓"),
          listPrepend(
            to_doc(resume),
            listPrepend($doc.from_string(")"), $List$Empty$const),
          ),
        ),
      ),
    ),
  );
}

function collect_effect(loop$eff, loop$acc) {
  while (true) {
    let eff = loop$eff;
    let acc = loop$acc;
    if (eff instanceof $t.Var) {
      let i = eff.key;
      return listPrepend(
        $doc.from_string($string.append("..", $int.to_string(i))),
        acc,
      );
    } else if (eff instanceof $t.Empty) {
      return acc;
    } else if (eff instanceof $t.EffectExtend) {
      let label = eff[0];
      let tail = eff[2];
      let lift = eff[1][0];
      let resume = eff[1][1];
      loop$eff = tail;
      loop$acc = listPrepend(effect_doc(label, lift, resume), acc);
    } else {
      $io.println("unexpected effect");
      return acc;
    }
  }
}

function effects_doc(effects) {
  if (effects instanceof $t.Var) {
    let i = effects.key;
    return $doc.from_string(".." + $int.to_string(i));
  } else if (effects instanceof $t.Empty) {
    return $doc.from_string("");
  } else if (effects instanceof $t.EffectExtend) {
    let label = effects[0];
    let tail = effects[2];
    let lift = effects[1][0];
    let resume = effects[1][1];
    let _pipe = collect_effect(
      tail,
      listPrepend(effect_doc(label, lift, resume), $List$Empty$const),
    );
    let _pipe$1 = $list.reverse(_pipe);
    return $doc.join(_pipe$1, $doc.break$(", ", ","));
  } else {
    return $doc.from_string("not a valid effect");
  }
}

function argument_doc(arg) {
  let arg$1 = arg[0];
  let eff = arg[1];
  if (eff instanceof $t.Empty) {
    return to_doc(arg$1);
  } else {
    let _pipe = to_doc(arg$1);
    let _pipe$1 = $doc.append(_pipe, $doc.space);
    return $doc.append(_pipe$1, wrap("<", effects_doc(eff), ">"));
  }
}

function function_doc(loop$to, loop$acc) {
  while (true) {
    let to = loop$to;
    let acc = loop$acc;
    if (to instanceof $t.Fun) {
      let from = to[0];
      let eff = to[1];
      let to$1 = to[2];
      loop$to = to$1;
      loop$acc = listPrepend([from, eff], acc);
    } else {
      let args = $list.reverse(acc);
      let rendered = $list.map(args, argument_doc);
      let _pipe = separated(rendered, "(", ")");
      let _pipe$1 = $doc.append(_pipe, $doc.from_string(" -> "));
      return $doc.append(_pipe$1, to_doc(to));
    }
  }
}

function to_doc(typ) {
  if (typ instanceof $t.Var) {
    let i = typ.key;
    return $doc.from_string($int.to_string(i));
  } else if (typ instanceof $t.Fun) {
    let from = typ[0];
    let eff = typ[1];
    let to = typ[2];
    return function_doc(to, listPrepend([from, eff], $List$Empty$const));
  } else if (typ instanceof $t.Binary) {
    return $doc.from_string("Binary");
  } else if (typ instanceof $t.Integer) {
    return $doc.from_string("Integer");
  } else if (typ instanceof $t.String) {
    return $doc.from_string("String");
  } else if (typ instanceof $t.List) {
    let el = typ[0];
    return wrap("List(", to_doc(el), ")");
  } else if (typ instanceof $t.Record) {
    let row = typ[0];
    return separated(row_docs(row), "{", "}");
  } else if (typ instanceof $t.Union) {
    let row = typ[0];
    return wrap(
      "[",
      (() => {
        let _pipe = row_docs(row);
        return $doc.join(_pipe, $doc.break$(" | ", " |"));
      })(),
      "]",
    );
  } else if (typ instanceof $t.EffectExtend) {
    return wrap("<", effects_doc(typ), ">");
  } else if (typ instanceof $t.Never) {
    return $doc.from_string("Never");
  } else if (typ instanceof $t.Promise) {
    let inner = typ[0];
    return wrap("Promise(", to_doc(inner), ")");
  } else {
    let row = typ;
    return wrap(
      "{",
      (() => {
        let _pipe = row_docs(row);
        return $doc.join(_pipe, $doc.from_string(""));
      })(),
      "}",
    );
  }
}

export function render(typ, width) {
  let _pipe = typ;
  let _pipe$1 = to_doc(_pipe);
  return $doc.to_string(_pipe$1, width);
}

export function render_type(typ) {
  return render(typ, default_width);
}

export function mono(type_) {
  return render_type(type_);
}

function render_reference(reference) {
  if (reference instanceof $ir.Content) {
    let cid = reference.cid;
    return "#" + $v1.to_string(cid);
  } else if (reference instanceof $ir.Package) {
    let package$ = reference.package;
    return "@" + package$;
  } else if (reference instanceof $ir.Version) {
    let package$ = reference.package;
    let version = reference.version;
    return (("@" + package$) + ":") + $int.to_string(version);
  } else if (reference instanceof $ir.Pinned) {
    let package$ = reference.release.package;
    let version = reference.release.version;
    let module = reference.release.module;
    return (((("@" + package$) + ":") + $int.to_string(version)) + ":") + $v1.to_string(
      module,
    );
  } else {
    let location = reference.location;
    return location;
  }
}

export function render_reason(reason) {
  if (reason instanceof $error.Todo) {
    return "code incomplete";
  } else if (reason instanceof $error.MissingVariable) {
    let label = reason[0];
    return ("missing variable '" + label) + "'";
  } else if (reason instanceof $error.MissingBuiltin) {
    let label = reason[0];
    return ("missing variable '!" + label) + "'";
  } else if (reason instanceof $error.MissingReference) {
    let reference = reason.reference;
    return "missing reference " + render_reference(reference);
  } else if (reason instanceof $error.TypeMismatch) {
    let expected = reason[0];
    let given = reason[1];
    return (("type mismatch given: " + render_type(given)) + " expected: ") + render_type(
      expected,
    );
  } else if (reason instanceof $error.MissingRow) {
    let label = reason[0];
    return ("missing row '" + label) + "'";
  } else if (reason instanceof $error.Recursive) {
    return "Recursive";
  } else {
    let expected = reason[0];
    let given = reason[1];
    return (("same tail given: " + render_type(given)) + " expected: ") + render_type(
      expected,
    );
  }
}

export function reason(r) {
  return render_reason(r);
}

export function render_effects(effects) {
  let _pipe = effects_doc(effects);
  return $doc.to_string(_pipe, default_width);
}

export function effect(e) {
  return render_effects(e);
}

export function pretty_reason(reason) {
  return render_reason(reason);
}

export function hint(reason) {
  if (reason instanceof $error.Todo) {
    return "this expression is not yet implemented";
  } else if (reason instanceof $error.MissingVariable) {
    let label = reason[0];
    return ("check '" + label) + "' is defined";
  } else if (reason instanceof $error.MissingBuiltin) {
    let label = reason[0];
    return ("check the builtin '!" + label) + "' exists";
  } else if (reason instanceof $error.MissingReference) {
    return "the referenced module is not available";
  } else if (reason instanceof $error.TypeMismatch) {
    return "check the expression matches the expected type";
  } else if (reason instanceof $error.MissingRow) {
    let label = reason[0];
    return ("the record or union is missing '" + label) + "'";
  } else if (reason instanceof $error.Recursive) {
    return "this expression has a recursive type which is not supported";
  } else {
    return "the row tails must be different";
  }
}

export function render_effect(label, lift, resume) {
  let _pipe = effect_doc(label, lift, resume);
  return $doc.to_string(_pipe, default_width);
}
