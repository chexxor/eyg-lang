import * as $filepath from "../../../filepath/filepath.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $io from "../../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $continuation from "../../../midas/midas/continuation.mjs";
import { return$, then$ } from "../../../midas/midas/continuation.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $utils from "../../eyg/ir/utils.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  isEqual,
} from "../../gleam.mjs";

export class Variable extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Variable = (label) => new Variable(label);
export const Expression$isVariable = (value) => value instanceof Variable;
export const Expression$Variable$label = (value) => value.label;
export const Expression$Variable$0 = (value) => value.label;

export class Lambda extends $CustomType {
  constructor(label, body) {
    super();
    this.label = label;
    this.body = body;
  }
}
export const Expression$Lambda = (label, body) => new Lambda(label, body);
export const Expression$isLambda = (value) => value instanceof Lambda;
export const Expression$Lambda$label = (value) => value.label;
export const Expression$Lambda$0 = (value) => value.label;
export const Expression$Lambda$body = (value) => value.body;
export const Expression$Lambda$1 = (value) => value.body;

export class Apply extends $CustomType {
  constructor(func, argument) {
    super();
    this.func = func;
    this.argument = argument;
  }
}
export const Expression$Apply = (func, argument) => new Apply(func, argument);
export const Expression$isApply = (value) => value instanceof Apply;
export const Expression$Apply$func = (value) => value.func;
export const Expression$Apply$0 = (value) => value.func;
export const Expression$Apply$argument = (value) => value.argument;
export const Expression$Apply$1 = (value) => value.argument;

export class Let extends $CustomType {
  constructor(label, definition, body) {
    super();
    this.label = label;
    this.definition = definition;
    this.body = body;
  }
}
export const Expression$Let = (label, definition, body) =>
  new Let(label, definition, body);
export const Expression$isLet = (value) => value instanceof Let;
export const Expression$Let$label = (value) => value.label;
export const Expression$Let$0 = (value) => value.label;
export const Expression$Let$definition = (value) => value.definition;
export const Expression$Let$1 = (value) => value.definition;
export const Expression$Let$body = (value) => value.body;
export const Expression$Let$2 = (value) => value.body;

export class Binary extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Expression$Binary = (value) => new Binary(value);
export const Expression$isBinary = (value) => value instanceof Binary;
export const Expression$Binary$value = (value) => value.value;
export const Expression$Binary$0 = (value) => value.value;

export class Integer extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Expression$Integer = (value) => new Integer(value);
export const Expression$isInteger = (value) => value instanceof Integer;
export const Expression$Integer$value = (value) => value.value;
export const Expression$Integer$0 = (value) => value.value;

export class String extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Expression$String = (value) => new String(value);
export const Expression$isString = (value) => value instanceof String;
export const Expression$String$value = (value) => value.value;
export const Expression$String$0 = (value) => value.value;

export class Tail extends $CustomType {}
export const Expression$Tail$const = new Tail();
export const Expression$Tail = () => Expression$Tail$const;
export const Expression$isTail = (value) => value instanceof Tail;

export class Cons extends $CustomType {}
export const Expression$Cons$const = new Cons();
export const Expression$Cons = () => Expression$Cons$const;
export const Expression$isCons = (value) => value instanceof Cons;

export class Vacant extends $CustomType {}
export const Expression$Vacant$const = new Vacant();
export const Expression$Vacant = () => Expression$Vacant$const;
export const Expression$isVacant = (value) => value instanceof Vacant;

export class Empty extends $CustomType {}
export const Expression$Empty$const = new Empty();
export const Expression$Empty = () => Expression$Empty$const;
export const Expression$isEmpty = (value) => value instanceof Empty;

export class Extend extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Extend = (label) => new Extend(label);
export const Expression$isExtend = (value) => value instanceof Extend;
export const Expression$Extend$label = (value) => value.label;
export const Expression$Extend$0 = (value) => value.label;

export class Select extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Select = (label) => new Select(label);
export const Expression$isSelect = (value) => value instanceof Select;
export const Expression$Select$label = (value) => value.label;
export const Expression$Select$0 = (value) => value.label;

export class Overwrite extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Overwrite = (label) => new Overwrite(label);
export const Expression$isOverwrite = (value) => value instanceof Overwrite;
export const Expression$Overwrite$label = (value) => value.label;
export const Expression$Overwrite$0 = (value) => value.label;

export class Tag extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Tag = (label) => new Tag(label);
export const Expression$isTag = (value) => value instanceof Tag;
export const Expression$Tag$label = (value) => value.label;
export const Expression$Tag$0 = (value) => value.label;

export class Case extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Case = (label) => new Case(label);
export const Expression$isCase = (value) => value instanceof Case;
export const Expression$Case$label = (value) => value.label;
export const Expression$Case$0 = (value) => value.label;

export class NoCases extends $CustomType {}
export const Expression$NoCases$const = new NoCases();
export const Expression$NoCases = () => Expression$NoCases$const;
export const Expression$isNoCases = (value) => value instanceof NoCases;

export class Perform extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Perform = (label) => new Perform(label);
export const Expression$isPerform = (value) => value instanceof Perform;
export const Expression$Perform$label = (value) => value.label;
export const Expression$Perform$0 = (value) => value.label;

export class Handle extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Expression$Handle = (label) => new Handle(label);
export const Expression$isHandle = (value) => value instanceof Handle;
export const Expression$Handle$label = (value) => value.label;
export const Expression$Handle$0 = (value) => value.label;

export class Builtin extends $CustomType {
  constructor(identifier) {
    super();
    this.identifier = identifier;
  }
}
export const Expression$Builtin = (identifier) => new Builtin(identifier);
export const Expression$isBuiltin = (value) => value instanceof Builtin;
export const Expression$Builtin$identifier = (value) => value.identifier;
export const Expression$Builtin$0 = (value) => value.identifier;

export class Reference extends $CustomType {
  constructor(reference) {
    super();
    this.reference = reference;
  }
}
export const Expression$Reference = (reference) => new Reference(reference);
export const Expression$isReference = (value) => value instanceof Reference;
export const Expression$Reference$reference = (value) => value.reference;
export const Expression$Reference$0 = (value) => value.reference;

export class Content extends $CustomType {
  constructor(cid) {
    super();
    this.cid = cid;
  }
}
export const Reference$Content = (cid) => new Content(cid);
export const Reference$isContent = (value) => value instanceof Content;
export const Reference$Content$cid = (value) => value.cid;
export const Reference$Content$0 = (value) => value.cid;

export class Package extends $CustomType {
  constructor(package$) {
    super();
    this.package = package$;
  }
}
export const Reference$Package = (package$) => new Package(package$);
export const Reference$isPackage = (value) => value instanceof Package;
export const Reference$Package$package = (value) => value.package;
export const Reference$Package$0 = (value) => value.package;

export class Version extends $CustomType {
  constructor(package$, version) {
    super();
    this.package = package$;
    this.version = version;
  }
}
export const Reference$Version = (package$, version) =>
  new Version(package$, version);
export const Reference$isVersion = (value) => value instanceof Version;
export const Reference$Version$package = (value) => value.package;
export const Reference$Version$0 = (value) => value.package;
export const Reference$Version$version = (value) => value.version;
export const Reference$Version$1 = (value) => value.version;

export class Pinned extends $CustomType {
  constructor(release) {
    super();
    this.release = release;
  }
}
export const Reference$Pinned = (release) => new Pinned(release);
export const Reference$isPinned = (value) => value instanceof Pinned;
export const Reference$Pinned$release = (value) => value.release;
export const Reference$Pinned$0 = (value) => value.release;

export class Relative extends $CustomType {
  constructor(location) {
    super();
    this.location = location;
  }
}
export const Reference$Relative = (location) => new Relative(location);
export const Reference$isRelative = (value) => value instanceof Relative;
export const Reference$Relative$location = (value) => value.location;
export const Reference$Relative$0 = (value) => value.location;

export class Release extends $CustomType {
  constructor(package$, version, module) {
    super();
    this.package = package$;
    this.version = version;
    this.module = module;
  }
}
export const Release$Release = (package$, version, module) =>
  new Release(package$, version, module);
export const Release$isRelease = (value) => value instanceof Release;
export const Release$Release$package = (value) => value.package;
export const Release$Release$0 = (value) => value.package;
export const Release$Release$version = (value) => value.version;
export const Release$Release$1 = (value) => value.version;
export const Release$Release$module = (value) => value.module;
export const Release$Release$2 = (value) => value.module;

export class InvalidPath extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const DependencyError$InvalidPath = ($0) => new InvalidPath($0);
export const DependencyError$isInvalidPath = (value) =>
  value instanceof InvalidPath;
export const DependencyError$InvalidPath$0 = (value) => value[0];

export class BadReference extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const DependencyError$BadReference = ($0) => new BadReference($0);
export const DependencyError$isBadReference = (value) =>
  value instanceof BadReference;
export const DependencyError$BadReference$0 = (value) => value[0];

export class ReferenceCycle extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const DependencyError$ReferenceCycle = ($0) => new ReferenceCycle($0);
export const DependencyError$isReferenceCycle = (value) =>
  value instanceof ReferenceCycle;
export const DependencyError$ReferenceCycle$0 = (value) => value[0];

export function release_to_string(release) {
  let package$1 = release.package;
  let version$1 = release.version;
  let module = release.module;
  return (((("@" + package$1) + ":") + $int.to_string(version$1)) + ":") + $v1.to_string(
    module,
  );
}

export function reference_to_string(reference) {
  if (reference instanceof Content) {
    let cid = reference.cid;
    return "#" + $v1.to_string(cid);
  } else if (reference instanceof Package) {
    let package$1 = reference.package;
    return "@" + package$1;
  } else if (reference instanceof Version) {
    let package$1 = reference.package;
    let version$1 = reference.version;
    return (("@" + package$1) + ":") + $int.to_string(version$1);
  } else if (reference instanceof Pinned) {
    let release$1 = reference.release;
    return release_to_string(release$1);
  } else {
    let location = reference.location;
    return location;
  }
}

export function variable(label) {
  return [new Variable(label), undefined];
}

export function lambda(label, body) {
  return [new Lambda(label, body), undefined];
}

export function apply(func, argument) {
  return [new Apply(func, argument), undefined];
}

export function let_(label, value, then$) {
  return [new Let(label, value, then$), undefined];
}

export function binary(value) {
  return [new Binary(value), undefined];
}

export function integer(value) {
  return [new Integer(value), undefined];
}

export function string(value) {
  return [new String(value), undefined];
}

export function tail() {
  return [Expression$Tail$const, undefined];
}

export function cons() {
  return [Expression$Cons$const, undefined];
}

export function vacant() {
  return [Expression$Vacant$const, undefined];
}

export function empty() {
  return [Expression$Empty$const, undefined];
}

export function extend(label) {
  return [new Extend(label), undefined];
}

export function select(label) {
  return [new Select(label), undefined];
}

export function overwrite(label) {
  return [new Overwrite(label), undefined];
}

export function tag(label) {
  return [new Tag(label), undefined];
}

export function case_(label) {
  return [new Case(label), undefined];
}

export function nocases() {
  return [Expression$NoCases$const, undefined];
}

export function perform(label) {
  return [new Perform(label), undefined];
}

export function handle(label) {
  return [new Handle(label), undefined];
}

export function builtin(identifier) {
  return [new Builtin(identifier), undefined];
}

export function reference(identifier) {
  return [new Reference(new Content(identifier)), undefined];
}

export function package$(package$) {
  return [new Reference(new Package(package$)), undefined];
}

export function version(package$, version) {
  return [new Reference(new Version(package$, version)), undefined];
}

export function release(package$, version, module) {
  return [
    new Reference(new Pinned(new Release(package$, version, module))),
    undefined,
  ];
}

export function relative(location) {
  return [new Reference(new Relative(location)), undefined];
}

export function do_list(loop$reversed, loop$acc) {
  while (true) {
    let reversed = loop$reversed;
    let acc = loop$acc;
    if (reversed instanceof $Empty) {
      return acc;
    } else {
      let item = reversed.head;
      let rest = reversed.tail;
      loop$reversed = rest;
      loop$acc = apply(apply(cons(), item), acc);
    }
  }
}

export function list(items) {
  return do_list($list.reverse(items), tail());
}

export function func(params, body) {
  return $list.fold_right(
    params,
    body,
    (acc, param) => { return lambda(param, acc); },
  );
}

export function call(f, args) {
  return $list.fold(args, f, (acc, arg) => { return apply(acc, arg); });
}

export function block(assignments, then$) {
  return $list.fold_right(
    assignments,
    then$,
    (acc, assignment) => {
      let label = assignment[0];
      let value = assignment[1];
      return let_(label, value, acc);
    },
  );
}

export function do_record(loop$reversed, loop$acc) {
  while (true) {
    let reversed = loop$reversed;
    let acc = loop$acc;
    if (reversed instanceof $Empty) {
      return acc;
    } else {
      let rest = reversed.tail;
      let key = reversed.head[0];
      let value = reversed.head[1];
      loop$reversed = rest;
      loop$acc = apply(apply(extend(key), value), acc);
    }
  }
}

export function record(fields) {
  return do_record($list.reverse(fields), empty());
}

export function unit() {
  return empty();
}

export function get(value, label) {
  return apply(select(label), value);
}

export function tagged(label, inner) {
  return apply(tag(label), inner);
}

export function true$() {
  return tagged("True", unit());
}

export function false$() {
  return tagged("False", unit());
}

export function match(value, matches) {
  let m = $list.fold_right(
    matches,
    nocases(),
    (acc, match) => {
      let label = match[0];
      let branch = match[1];
      return call(
        case_(label),
        listPrepend(branch, listPrepend(acc, $List$Empty$const)),
      );
    },
  );
  return apply(m, value);
}

export function add(a, b) {
  return apply(apply(builtin("int_add"), a), b);
}

export function subtract(a, b) {
  return apply(apply(builtin("int_subtract"), a), b);
}

export function multiply(a, b) {
  return apply(apply(builtin("int_multiply"), a), b);
}

/**
 * Return the children of the given node in canonical order.
 */
export function children(node) {
  let exp = node[0];
  if (exp instanceof Lambda) {
    let body = exp.body;
    return listPrepend(body, $List$Empty$const);
  } else if (exp instanceof Apply) {
    let func$1 = exp.func;
    let argument = exp.argument;
    return listPrepend(func$1, listPrepend(argument, $List$Empty$const));
  } else if (exp instanceof Let) {
    let definition = exp.definition;
    let body = exp.body;
    return listPrepend(definition, listPrepend(body, $List$Empty$const));
  } else {
    return $List$Empty$const;
  }
}

function do_fold(nodes, acc, f) {
  if (nodes instanceof $Empty) {
    return return$(acc);
  } else {
    let n = nodes.head;
    let rest = nodes.tail;
    let rest$1 = $list.append(children(n), rest);
    return then$(f(acc, n), (acc) => { return do_fold(rest$1, acc, f); });
  }
}

/**
 * Visit each node in a pre-order depth-first traversal and accumulate a value
 */
export function fold(node, acc, f) {
  return do_fold(listPrepend(node, $List$Empty$const), acc, f);
}

export function get_annotation(node) {
  return fold(
    node,
    $List$Empty$const,
    (acc, node) => { return return$(listPrepend(node[1], acc)); },
  )($list.reverse);
}

/**
 * Apply a function f to the children of an expression.
 * 
 * Note `map_children` works over expressions, not nodes.
 * This allows the returned metadata type to be transformed by the `f`.
 * The parent metadata is mapped explicitly when rebuilding `Node(b)`
 */
export function map_children(exp, f) {
  if (exp instanceof Variable) {
    let label = exp.label;
    return return$(new Variable(label));
  } else if (exp instanceof Lambda) {
    let parameter = exp.label;
    let body = exp.body;
    return then$(
      f(body),
      (body) => { return return$(new Lambda(parameter, body)); },
    );
  } else if (exp instanceof Apply) {
    let function$ = exp.func;
    let argument = exp.argument;
    return then$(
      f(function$),
      (function$) => {
        return then$(
          f(argument),
          (argument) => { return return$(new Apply(function$, argument)); },
        );
      },
    );
  } else if (exp instanceof Let) {
    let label = exp.label;
    let definition = exp.definition;
    let body = exp.body;
    return then$(
      f(definition),
      (definition) => {
        return then$(
          f(body),
          (body) => { return return$(new Let(label, definition, body)); },
        );
      },
    );
  } else if (exp instanceof Binary) {
    let value = exp.value;
    return return$(new Binary(value));
  } else if (exp instanceof Integer) {
    let value = exp.value;
    return return$(new Integer(value));
  } else if (exp instanceof String) {
    let value = exp.value;
    return return$(new String(value));
  } else if (exp instanceof Tail) {
    return return$(Expression$Tail$const);
  } else if (exp instanceof Cons) {
    return return$(Expression$Cons$const);
  } else if (exp instanceof Vacant) {
    return return$(Expression$Vacant$const);
  } else if (exp instanceof Empty) {
    return return$(Expression$Empty$const);
  } else if (exp instanceof Extend) {
    let label = exp.label;
    return return$(new Extend(label));
  } else if (exp instanceof Select) {
    let label = exp.label;
    return return$(new Select(label));
  } else if (exp instanceof Overwrite) {
    let label = exp.label;
    return return$(new Overwrite(label));
  } else if (exp instanceof Tag) {
    let label = exp.label;
    return return$(new Tag(label));
  } else if (exp instanceof Case) {
    let label = exp.label;
    return return$(new Case(label));
  } else if (exp instanceof NoCases) {
    return return$(Expression$NoCases$const);
  } else if (exp instanceof Perform) {
    let label = exp.label;
    return return$(new Perform(label));
  } else if (exp instanceof Handle) {
    let label = exp.label;
    return return$(new Handle(label));
  } else if (exp instanceof Builtin) {
    let identifier = exp.identifier;
    return return$(new Builtin(identifier));
  } else {
    let reference$1 = exp.reference;
    return return$(new Reference(reference$1));
  }
}

/**
 * Transform each node in a tree.
 * The transformation function `f` sees any children as already rewritten.
 */
export function rewrite(node, f) {
  let recur = (child) => { return rewrite(child, f); };
  let exp = node[0];
  let meta = node[1];
  return then$(
    map_children(exp, recur),
    (rebuilt) => { return f([rebuilt, meta]); },
  );
}

/**
 * Transform just the metadata in each node.
 */
export function rewrite_meta(node, f) {
  return rewrite(
    node,
    (node) => {
      let exp = node[0];
      let meta = node[1];
      return then$(f(meta), (meta) => { return return$([exp, meta]); });
    },
  );
}

export function map_annotation(in$, f) {
  return rewrite_meta(in$, (m) => { return return$(f(m)); })(
    (x) => { return x; },
  );
}

export function clear_annotation(source) {
  return map_annotation(source, (_) => { return undefined; });
}

export function list_builtins(node) {
  return fold(
    node,
    $List$Empty$const,
    (acc, _use1) => {
      let exp = _use1[0];
      let _block;
      if (exp instanceof Builtin) {
        let i = exp.identifier;
        _block = $utils.push_new(acc, i);
      } else {
        _block = acc;
      }
      let _pipe = _block;
      return return$(_pipe);
    },
  )($list.reverse);
}

export function list_references(node) {
  return fold(
    node,
    $List$Empty$const,
    (acc, _use1) => {
      let exp = _use1[0];
      let _block;
      if (exp instanceof Reference) {
        let reference$1 = exp.reference;
        _block = $utils.push_new(acc, reference$1);
      } else {
        _block = acc;
      }
      let _pipe = _block;
      return return$(_pipe);
    },
  )($list.reverse);
}

function do_free_variables(loop$node, loop$found, loop$ignore) {
  while (true) {
    let node = loop$node;
    let found = loop$found;
    let ignore = loop$ignore;
    let exp = node[0];
    if (exp instanceof Variable) {
      let var$ = exp.label;
      let $ = $list.contains(found, var$) || $list.contains(ignore, var$);
      if ($) {
        return found;
      } else {
        return listPrepend(var$, found);
      }
    } else if (exp instanceof Lambda) {
      let var$ = exp.label;
      let body = exp.body;
      let _block;
      let $ = $list.contains(ignore, var$);
      if ($) {
        _block = ignore;
      } else {
        _block = listPrepend(var$, ignore);
      }
      let ignore$1 = _block;
      loop$node = body;
      loop$found = found;
      loop$ignore = ignore$1;
    } else if (exp instanceof Apply) {
      let func$1 = exp.func;
      let arg = exp.argument;
      let found$1 = do_free_variables(func$1, found, ignore);
      loop$node = arg;
      loop$found = found$1;
      loop$ignore = ignore;
    } else if (exp instanceof Let) {
      let var$ = exp.label;
      let value = exp.definition;
      let then$1 = exp.body;
      let found$1 = do_free_variables(value, found, ignore);
      let _block;
      let $ = $list.contains(ignore, var$);
      if ($) {
        _block = ignore;
      } else {
        _block = listPrepend(var$, ignore);
      }
      let ignore$1 = _block;
      loop$node = then$1;
      loop$found = found$1;
      loop$ignore = ignore$1;
    } else {
      return found;
    }
  }
}

/**
 * The variables that are free in this expressions.
 * Free variables need to be in an environment of the expression may crash.
 */
export function free_variables(node, ignore) {
  let _pipe = do_free_variables(node, $List$Empty$const, ignore);
  return $list.reverse(_pipe);
}

export function from_block(assigns, tail) {
  return $list.fold(
    assigns,
    tail,
    (acc, assign) => {
      let label = assign[0];
      let value = assign[1];
      let meta = assign[2];
      return [new Let(label, value, acc), meta];
    },
  );
}

export function do_gather_snippets(
  loop$node,
  loop$comments,
  loop$assigns,
  loop$acc
) {
  while (true) {
    let node = loop$node;
    let comments = loop$comments;
    let assigns = loop$assigns;
    let acc = loop$acc;
    let exp = node[0];
    let meta = node[1];
    if (assigns instanceof $Empty) {
      if (exp instanceof Let) {
        let $ = exp.definition[0];
        if ($ instanceof String) {
          let $1 = exp.label;
          if ($1 === "_") {
            let then$1 = exp.body;
            let comment = $.value;
            loop$node = then$1;
            loop$comments = listPrepend(comment, comments);
            loop$assigns = assigns;
            loop$acc = acc;
          } else {
            let label = $1;
            let value = exp.definition;
            let then$1 = exp.body;
            let assigns$1 = listPrepend([label, value, meta], assigns);
            loop$node = then$1;
            loop$comments = comments;
            loop$assigns = assigns$1;
            loop$acc = acc;
          }
        } else {
          let label = exp.label;
          let value = exp.definition;
          let then$1 = exp.body;
          let assigns$1 = listPrepend([label, value, meta], assigns);
          loop$node = then$1;
          loop$comments = comments;
          loop$assigns = assigns$1;
          loop$acc = acc;
        }
      } else {
        let tail$1 = exp;
        $io.println($string.inspect(tail$1));
        return listPrepend([comments, assigns], acc);
      }
    } else if (exp instanceof Let) {
      let $ = exp.definition[0];
      if ($ instanceof String) {
        let $1 = exp.label;
        if ($1 === "_") {
          let then$1 = exp.body;
          let new$ = $.value;
          let comments$1 = $list.reverse(comments);
          let assigns$1 = $list.reverse(assigns);
          let acc$1 = listPrepend([comments$1, assigns$1], acc);
          loop$node = then$1;
          loop$comments = listPrepend(new$, $List$Empty$const);
          loop$assigns = $List$Empty$const;
          loop$acc = acc$1;
        } else {
          let label = $1;
          let value = exp.definition;
          let then$1 = exp.body;
          let assigns$1 = listPrepend([label, value, meta], assigns);
          loop$node = then$1;
          loop$comments = comments;
          loop$assigns = assigns$1;
          loop$acc = acc;
        }
      } else {
        let label = exp.label;
        let value = exp.definition;
        let then$1 = exp.body;
        let assigns$1 = listPrepend([label, value, meta], assigns);
        loop$node = then$1;
        loop$comments = comments;
        loop$assigns = assigns$1;
        loop$acc = acc;
      }
    } else {
      let tail$1 = exp;
      $io.println($string.inspect(tail$1));
      return listPrepend([comments, assigns], acc);
    }
  }
}

export function gather_snippets(source) {
  return do_gather_snippets(
    source,
    $List$Empty$const,
    $List$Empty$const,
    $List$Empty$const,
  );
}

function do_fold_post_order(nodes, acc, f) {
  if (nodes instanceof $Empty) {
    return return$(acc);
  } else {
    let n = nodes.head;
    let rest = nodes.tail;
    return then$(
      do_fold_post_order(children(n), acc, f),
      (acc) => {
        return then$(
          f(acc, n),
          (acc) => { return do_fold_post_order(rest, acc, f); },
        );
      },
    );
  }
}

/**
 * Visit each node in a post-order depth-first traversal and accumulate a value
 */
export function fold_post_order(node, acc, f) {
  return do_fold_post_order(listPrepend(node, $List$Empty$const), acc, f);
}

/**
 * Like `map_children` but with an accumulator value passed to f with each node in order.
 */
export function map_children_with(exp, acc, f) {
  if (exp instanceof Variable) {
    let label = exp.label;
    return return$([acc, new Variable(label)]);
  } else if (exp instanceof Lambda) {
    let parameter = exp.label;
    let body = exp.body;
    return then$(
      rewrite_with(body, acc, f),
      (_use0) => {
        let acc$1 = _use0[0];
        let body$1 = _use0[1];
        return return$([acc$1, new Lambda(parameter, body$1)]);
      },
    );
  } else if (exp instanceof Apply) {
    let function$ = exp.func;
    let argument = exp.argument;
    return then$(
      rewrite_with(function$, acc, f),
      (_use0) => {
        let acc$1 = _use0[0];
        let function$1 = _use0[1];
        return then$(
          rewrite_with(argument, acc$1, f),
          (_use0) => {
            let acc$2 = _use0[0];
            let argument$1 = _use0[1];
            return return$([acc$2, new Apply(function$1, argument$1)]);
          },
        );
      },
    );
  } else if (exp instanceof Let) {
    let label = exp.label;
    let definition = exp.definition;
    let body = exp.body;
    return then$(
      rewrite_with(definition, acc, f),
      (_use0) => {
        let acc$1 = _use0[0];
        let definition$1 = _use0[1];
        return then$(
          rewrite_with(body, acc$1, f),
          (_use0) => {
            let acc$2 = _use0[0];
            let body$1 = _use0[1];
            return return$([acc$2, new Let(label, definition$1, body$1)]);
          },
        );
      },
    );
  } else if (exp instanceof Binary) {
    let bytes = exp.value;
    return return$([acc, new Binary(bytes)]);
  } else if (exp instanceof Integer) {
    let integer$1 = exp.value;
    return return$([acc, new Integer(integer$1)]);
  } else if (exp instanceof String) {
    let string$1 = exp.value;
    return return$([acc, new String(string$1)]);
  } else if (exp instanceof Tail) {
    return return$([acc, Expression$Tail$const]);
  } else if (exp instanceof Cons) {
    return return$([acc, Expression$Cons$const]);
  } else if (exp instanceof Vacant) {
    return return$([acc, Expression$Vacant$const]);
  } else if (exp instanceof Empty) {
    return return$([acc, Expression$Empty$const]);
  } else if (exp instanceof Extend) {
    let label = exp.label;
    return return$([acc, new Extend(label)]);
  } else if (exp instanceof Select) {
    let label = exp.label;
    return return$([acc, new Select(label)]);
  } else if (exp instanceof Overwrite) {
    let label = exp.label;
    return return$([acc, new Overwrite(label)]);
  } else if (exp instanceof Tag) {
    let label = exp.label;
    return return$([acc, new Tag(label)]);
  } else if (exp instanceof Case) {
    let label = exp.label;
    return return$([acc, new Case(label)]);
  } else if (exp instanceof NoCases) {
    return return$([acc, Expression$NoCases$const]);
  } else if (exp instanceof Perform) {
    let label = exp.label;
    return return$([acc, new Perform(label)]);
  } else if (exp instanceof Handle) {
    let label = exp.label;
    return return$([acc, new Handle(label)]);
  } else if (exp instanceof Builtin) {
    let identifier = exp.identifier;
    return return$([acc, new Builtin(identifier)]);
  } else {
    let reference$1 = exp.reference;
    return return$([acc, new Reference(reference$1)]);
  }
}

/**
 * Transform each node in a tree while passing an accumlated value in post order.
 * The transformation function `f` sees any children as already rewritten.
 */
export function rewrite_with(node, acc, f) {
  let exp = node[0];
  let meta = node[1];
  return then$(
    map_children_with(exp, acc, f),
    (_use0) => {
      let acc$1 = _use0[0];
      let rebuilt = _use0[1];
      return f(acc$1, [rebuilt, meta]);
    },
  );
}

/**
 * Replace package and version references with pinned references.
 * Each transformed nodes metadata is returned.
 */
export function pin(source, resolve) {
  return then$(
    rewrite_with(
      source,
      $List$Empty$const,
      (releases, node) => {
        let exp = node[0];
        let meta = node[1];
        if (exp instanceof Reference) {
          let reference$1 = exp.reference;
          if (reference$1 instanceof Package) {
            let package$1 = reference$1.package;
            return $continuation.then$(
              resolve(package$1, Option$None$const),
              (release) => {
                return $continuation.return$(
                  [
                    listPrepend([meta, release], releases),
                    [new Reference(new Pinned(release)), meta],
                  ],
                );
              },
            );
          } else if (reference$1 instanceof Version) {
            let package$1 = reference$1.package;
            let version$1 = reference$1.version;
            return $continuation.then$(
              resolve(package$1, new Some(version$1)),
              (release) => {
                return $continuation.return$(
                  [
                    listPrepend([meta, release], releases),
                    [new Reference(new Pinned(release)), meta],
                  ],
                );
              },
            );
          } else {
            return $continuation.return$([releases, node]);
          }
        } else {
          return $continuation.return$([releases, node]);
        }
      },
    ),
    (_use0) => {
      let found = _use0[0];
      let source$1 = _use0[1];
      return return$([$list.reverse(found), source$1]);
    },
  );
}

function do_cycle_check(loop$visited, loop$path, loop$acc) {
  while (true) {
    let visited = loop$visited;
    let path = loop$path;
    let acc = loop$acc;
    if (visited instanceof $Empty) {
      return new Ok(undefined);
    } else {
      let parent = visited.head;
      if (isEqual(parent, path)) {
        return new Error(listPrepend(path, acc));
      } else {
        let parent$1 = visited.head;
        let rest = visited.tail;
        loop$visited = rest;
        loop$path = path;
        loop$acc = listPrepend(parent$1, acc);
      }
    }
  }
}

function cycle_check(visited, path) {
  return do_cycle_check(visited, path, $List$Empty$const);
}

function locate_references(source, root, located, visited, resolve, halt) {
  return rewrite_with(
    source,
    located,
    (located, node) => {
      let exp = node[0];
      let meta = node[1];
      if (exp instanceof Reference) {
        let $ = exp.reference;
        if ($ instanceof Relative) {
          let location = $.location;
          let _block;
          let $1 = $filepath.is_absolute(location);
          if ($1) {
            _block = location;
          } else {
            _block = $filepath.join(root, location);
          }
          let path = _block;
          let $2 = $filepath.expand(path);
          if ($2 instanceof Ok) {
            let path$1 = $2[0];
            let $3 = cycle_check(visited, path$1);
            if ($3 instanceof Ok) {
              let $4 = $list.key_find(located, path$1);
              if ($4 instanceof Ok) {
                return return$(
                  [located, [new Reference(new Relative(path$1)), meta]],
                );
              } else {
                return then$(
                  resolve(path$1),
                  (dependency) => {
                    if (dependency instanceof Ok) {
                      let dependency$1 = dependency[0];
                      return then$(
                        locate_references(
                          dependency$1,
                          $filepath.directory_name(path$1),
                          located,
                          listPrepend(path$1, visited),
                          resolve,
                          halt,
                        ),
                        (_use0) => {
                          let located$1 = _use0[0];
                          let dependency$2 = _use0[1];
                          let located$2 = listPrepend(
                            [path$1, dependency$2],
                            located$1,
                          );
                          return return$(
                            [
                              located$2,
                              [new Reference(new Relative(path$1)), meta],
                            ],
                          );
                        },
                      );
                    } else {
                      let reason = dependency[0];
                      return halt(new BadReference(reason));
                    }
                  },
                );
              }
            } else {
              let cycle = $3[0];
              return halt(new ReferenceCycle(cycle));
            }
          } else {
            return halt(new InvalidPath(path));
          }
        } else {
          return return$([located, node]);
        }
      } else {
        return return$([located, node]);
      }
    },
  );
}

/**
 * Rewrite relative references to absolute paths and load their sources.
 * Located sources are before their dependencies.
 * The root directory must be absolute.
 */
export function locate(source, root, resolve, halt) {
  return locate_references(
    source,
    root,
    $List$Empty$const,
    $List$Empty$const,
    resolve,
    halt,
  );
}
