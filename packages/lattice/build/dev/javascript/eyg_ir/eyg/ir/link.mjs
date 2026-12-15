import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $ir from "../../eyg/ir/tree.mjs";
import { Ok, Error, Empty as $Empty, CustomType as $CustomType } from "../../gleam.mjs";

/**
 * Coverage: the module declares an extern that was given no answer.
 */
export class UndefinedSymbol extends $CustomType {
  constructor(name) {
    super();
    this.name = name;
  }
}
export const Failure$UndefinedSymbol = (name) => new UndefinedSymbol(name);
export const Failure$isUndefinedSymbol = (value) =>
  value instanceof UndefinedSymbol;
export const Failure$UndefinedSymbol$name = (value) => value.name;
export const Failure$UndefinedSymbol$0 = (value) => value.name;

/**
 * Shape: the answer's structure contradicts the extern's ascription.
 * `position` is the answer's `line:column`, rendered by the loader from
 * the answer's own source through the bytes-in-characters-out walk
 * (ADR-008), of the part that does not fit; `""` when the answer carries
 * no position. A byte offset never reaches this field - the loader
 * renders before it constructs the refusal.
 */
export class ShapeMismatch extends $CustomType {
  constructor(name, ascribed, found, position) {
    super();
    this.name = name;
    this.ascribed = ascribed;
    this.found = found;
    this.position = position;
  }
}
export const Failure$ShapeMismatch = (name, ascribed, found, position) =>
  new ShapeMismatch(name, ascribed, found, position);
export const Failure$isShapeMismatch = (value) =>
  value instanceof ShapeMismatch;
export const Failure$ShapeMismatch$name = (value) => value.name;
export const Failure$ShapeMismatch$0 = (value) => value.name;
export const Failure$ShapeMismatch$ascribed = (value) => value.ascribed;
export const Failure$ShapeMismatch$1 = (value) => value.ascribed;
export const Failure$ShapeMismatch$found = (value) => value.found;
export const Failure$ShapeMismatch$2 = (value) => value.found;
export const Failure$ShapeMismatch$position = (value) => value.position;
export const Failure$ShapeMismatch$3 = (value) => value.position;

export const Failure$name = (value) => value.name;

/**
 * Change C4: ` at <position>` when the refusal carries the answer's
 * rendered position, nothing when it does not - the clause is absent
 * rather than printed empty.
 * 
 * @ignore
 */
function at_clause(position) {
  if (position === "") {
    return position;
  } else {
    return " at " + position;
  }
}

/**
 * The loader's error wording (§3): "link error: undefined symbol: clock",
 * and with Change C4's position: "link error: the answer for `clock` at
 * 1:1 does not fit its ascription `(Unit) -> Int` (found a string)".
 */
export function report(failure) {
  if (failure instanceof UndefinedSymbol) {
    let name = failure.name;
    return "link error: undefined symbol: " + name;
  } else {
    let name = failure.name;
    let ascribed = failure.ascribed;
    let found = failure.found;
    let position = failure.position;
    return ((((((("link error: the answer for `" + name) + "`") + at_clause(
      position,
    )) + " does not fit its ascription `") + ascribed) + "` (found ") + found) + ")";
  }
}

/**
 * Coverage, in declaration order: the first declared extern with no answer.
 */
export function first_undefined(loop$declarations, loop$answered) {
  while (true) {
    let declarations = loop$declarations;
    let answered = loop$answered;
    if (declarations instanceof $Empty) {
      return new Ok(undefined);
    } else {
      let rest = declarations.tail;
      let name = declarations.head[0];
      let $ = $list.contains(answered, name);
      if ($) {
        loop$declarations = rest;
        loop$answered = answered;
      } else {
        return new Error(name);
      }
    }
  }
}

export function describe(exp) {
  if (exp instanceof $ir.Variable) {
    let label = exp.label;
    return ("the variable `" + label) + "`";
  } else if (exp instanceof $ir.Lambda) {
    return "a function";
  } else if (exp instanceof $ir.Binary) {
    return "binary data";
  } else if (exp instanceof $ir.Integer) {
    return "an integer";
  } else if (exp instanceof $ir.String) {
    return "a string";
  } else if (exp instanceof $ir.Builtin) {
    let identifier = exp.identifier;
    return ("the builtin `" + identifier) + "`";
  } else {
    return "an expression";
  }
}

/**
 * Shape, structurally: a function ascription (one containing `->`) must be
 * answered with something callable — a lambda or a builtin — and a
 * non-function ascription must not be. This is the category of mismatch the
 * v5 shape probes demonstrated; checking a full ascription is the type
 * checker's job (Change C) — the ascription here is text, not a type.
 */
export function shape(declaration, answer, position) {
  let name = declaration[0];
  let ascribed = declaration[1];
  let $ = $string.contains(ascribed, "->");
  if ($) {
    if (answer instanceof $ir.Lambda) {
      return new Ok(undefined);
    } else if (answer instanceof $ir.Builtin) {
      return new Ok(undefined);
    } else {
      return new Error(
        new ShapeMismatch(name, ascribed, describe(answer), position),
      );
    }
  } else {
    if (answer instanceof $ir.Lambda) {
      return new Error(
        new ShapeMismatch(name, ascribed, describe(answer), position),
      );
    } else if (answer instanceof $ir.Builtin) {
      return new Error(
        new ShapeMismatch(name, ascribed, describe(answer), position),
      );
    } else {
      return new Ok(undefined);
    }
  }
}

function do_fill(answers, exp) {
  if (exp instanceof $ir.Lambda) {
    let parameter = exp.label;
    let body = exp.body;
    return new $ir.Lambda(parameter, fill(answers, body));
  } else if (exp instanceof $ir.Apply) {
    let function$ = exp.func;
    let argument = exp.argument;
    return new $ir.Apply(fill(answers, function$), fill(answers, argument));
  } else if (exp instanceof $ir.Let) {
    let label = exp.label;
    let definition = exp.definition;
    let body = exp.body;
    if (definition[0] instanceof $ir.Vacant) {
      let $ = $list.key_find(answers, label);
      if ($ instanceof Ok) {
        let answer = $[0];
        return new $ir.Let(label, answer, fill(answers, body));
      } else {
        return new $ir.Let(label, definition, fill(answers, body));
      }
    } else {
      return new $ir.Let(label, fill(answers, definition), fill(answers, body));
    }
  } else {
    return exp;
  }
}

/**
 * Fill: replace each `Let(name, Vacant, body)` that has an answer with
 * `Let(name, answer, body)`. Name-keyed, per SURVEY.md §6: no ambient or
 * type-directed resolution. A Vacant binding with no answer is left alone,
 * so an unfilled module still fails loudly with the existing todo condition.
 */
export function fill(answers, exp) {
  let exp$1 = exp[0];
  let meta = exp[1];
  return [do_fill(answers, exp$1), meta];
}
