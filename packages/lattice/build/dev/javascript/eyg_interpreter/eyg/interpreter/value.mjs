import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { None, Some } from "../../../gleam_stdlib/gleam/option.mjs";
import { List$Empty$const as $List$Empty$const, CustomType as $CustomType } from "../../gleam.mjs";

export class Binary extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Value$Binary = (value) => new Binary(value);
export const Value$isBinary = (value) => value instanceof Binary;
export const Value$Binary$value = (value) => value.value;
export const Value$Binary$0 = (value) => value.value;

export class Integer extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Value$Integer = (value) => new Integer(value);
export const Value$isInteger = (value) => value instanceof Integer;
export const Value$Integer$value = (value) => value.value;
export const Value$Integer$0 = (value) => value.value;

export class String extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Value$String = (value) => new String(value);
export const Value$isString = (value) => value instanceof String;
export const Value$String$value = (value) => value.value;
export const Value$String$0 = (value) => value.value;

export class LinkedList extends $CustomType {
  constructor(elements) {
    super();
    this.elements = elements;
  }
}
export const Value$LinkedList = (elements) => new LinkedList(elements);
export const Value$isLinkedList = (value) => value instanceof LinkedList;
export const Value$LinkedList$elements = (value) => value.elements;
export const Value$LinkedList$0 = (value) => value.elements;

export class Record extends $CustomType {
  constructor(fields) {
    super();
    this.fields = fields;
  }
}
export const Value$Record = (fields) => new Record(fields);
export const Value$isRecord = (value) => value instanceof Record;
export const Value$Record$fields = (value) => value.fields;
export const Value$Record$0 = (value) => value.fields;

export class Tagged extends $CustomType {
  constructor(label, value) {
    super();
    this.label = label;
    this.value = value;
  }
}
export const Value$Tagged = (label, value) => new Tagged(label, value);
export const Value$isTagged = (value) => value instanceof Tagged;
export const Value$Tagged$label = (value) => value.label;
export const Value$Tagged$0 = (value) => value.label;
export const Value$Tagged$value = (value) => value.value;
export const Value$Tagged$1 = (value) => value.value;

export class Closure extends $CustomType {
  constructor(param, body, env) {
    super();
    this.param = param;
    this.body = body;
    this.env = env;
  }
}
export const Value$Closure = (param, body, env) =>
  new Closure(param, body, env);
export const Value$isClosure = (value) => value instanceof Closure;
export const Value$Closure$param = (value) => value.param;
export const Value$Closure$0 = (value) => value.param;
export const Value$Closure$body = (value) => value.body;
export const Value$Closure$1 = (value) => value.body;
export const Value$Closure$env = (value) => value.env;
export const Value$Closure$2 = (value) => value.env;

export class Partial extends $CustomType {
  constructor(switch$, arguments$) {
    super();
    this.switch = switch$;
    this.arguments = arguments$;
  }
}
export const Value$Partial = (switch$, arguments$) =>
  new Partial(switch$, arguments$);
export const Value$isPartial = (value) => value instanceof Partial;
export const Value$Partial$switch = (value) => value.switch;
export const Value$Partial$0 = (value) => value.switch;
export const Value$Partial$arguments = (value) => value.arguments;
export const Value$Partial$1 = (value) => value.arguments;

export class Cons extends $CustomType {}
export const Switch$Cons$const = new Cons();
export const Switch$Cons = () => Switch$Cons$const;
export const Switch$isCons = (value) => value instanceof Cons;

export class Extend extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Extend = (label) => new Extend(label);
export const Switch$isExtend = (value) => value instanceof Extend;
export const Switch$Extend$label = (value) => value.label;
export const Switch$Extend$0 = (value) => value.label;

export class Overwrite extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Overwrite = (label) => new Overwrite(label);
export const Switch$isOverwrite = (value) => value instanceof Overwrite;
export const Switch$Overwrite$label = (value) => value.label;
export const Switch$Overwrite$0 = (value) => value.label;

export class Select extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Select = (label) => new Select(label);
export const Switch$isSelect = (value) => value instanceof Select;
export const Switch$Select$label = (value) => value.label;
export const Switch$Select$0 = (value) => value.label;

export class Tag extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Tag = (label) => new Tag(label);
export const Switch$isTag = (value) => value instanceof Tag;
export const Switch$Tag$label = (value) => value.label;
export const Switch$Tag$0 = (value) => value.label;

export class Match extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Match = (label) => new Match(label);
export const Switch$isMatch = (value) => value instanceof Match;
export const Switch$Match$label = (value) => value.label;
export const Switch$Match$0 = (value) => value.label;

export class NoCases extends $CustomType {}
export const Switch$NoCases$const = new NoCases();
export const Switch$NoCases = () => Switch$NoCases$const;
export const Switch$isNoCases = (value) => value instanceof NoCases;

export class Perform extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Perform = (label) => new Perform(label);
export const Switch$isPerform = (value) => value instanceof Perform;
export const Switch$Perform$label = (value) => value.label;
export const Switch$Perform$0 = (value) => value.label;

export class Handle extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Switch$Handle = (label) => new Handle(label);
export const Switch$isHandle = (value) => value instanceof Handle;
export const Switch$Handle$label = (value) => value.label;
export const Switch$Handle$0 = (value) => value.label;

export class Resume extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Switch$Resume = ($0) => new Resume($0);
export const Switch$isResume = (value) => value instanceof Resume;
export const Switch$Resume$0 = (value) => value[0];

export class Builtin extends $CustomType {
  constructor(identifier) {
    super();
    this.identifier = identifier;
  }
}
export const Switch$Builtin = (identifier) => new Builtin(identifier);
export const Switch$isBuiltin = (value) => value instanceof Builtin;
export const Switch$Builtin$identifier = (value) => value.identifier;
export const Switch$Builtin$0 = (value) => value.identifier;

export function unit() {
  return new Record($dict.new$());
}

export function tag(label) {
  return new Partial(new Tag(label), $List$Empty$const);
}

export function true$() {
  return new Tagged("True", unit());
}

export function false$() {
  return new Tagged("False", unit());
}

export function bool(in$) {
  if (in$) {
    return true$();
  } else {
    return false$();
  }
}

export function ok(value) {
  return new Tagged("Ok", value);
}

export function error(reason) {
  return new Tagged("Error", reason);
}

export function some(value) {
  return new Tagged("Some", value);
}

export function none() {
  return new Tagged("None", unit());
}

export function option(option, cast) {
  if (option instanceof Some) {
    let value = option[0];
    return some(cast(value));
  } else {
    return none();
  }
}
