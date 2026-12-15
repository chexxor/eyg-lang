import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $io from "../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $non_empty_list from "../../non_empty_list/non_empty_list.mjs";
import { NonEmptyList } from "../../non_empty_list/non_empty_list.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "../gleam.mjs";

const FILEPATH = "src/morph/editable.gleam";

export class Bind extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Pattern$Bind = ($0) => new Bind($0);
export const Pattern$isBind = (value) => value instanceof Bind;
export const Pattern$Bind$0 = (value) => value[0];

export class Destructure extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Pattern$Destructure = ($0) => new Destructure($0);
export const Pattern$isDestructure = (value) => value instanceof Destructure;
export const Pattern$Destructure$0 = (value) => value[0];

export class Variable extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Variable = ($0) => new Variable($0);
export const Expression$isVariable = (value) => value instanceof Variable;
export const Expression$Variable$0 = (value) => value[0];

export class Block extends $CustomType {
  constructor($0, $1, open) {
    super();
    this[0] = $0;
    this[1] = $1;
    this.open = open;
  }
}
export const Expression$Block = ($0, $1, open) => new Block($0, $1, open);
export const Expression$isBlock = (value) => value instanceof Block;
export const Expression$Block$0 = (value) => value[0];
export const Expression$Block$1 = (value) => value[1];
export const Expression$Block$open = (value) => value.open;
export const Expression$Block$2 = (value) => value.open;

export class Call extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Expression$Call = ($0, $1) => new Call($0, $1);
export const Expression$isCall = (value) => value instanceof Call;
export const Expression$Call$0 = (value) => value[0];
export const Expression$Call$1 = (value) => value[1];

export class Function extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Expression$Function = ($0, $1) => new Function($0, $1);
export const Expression$isFunction = (value) => value instanceof Function;
export const Expression$Function$0 = (value) => value[0];
export const Expression$Function$1 = (value) => value[1];

export class Vacant extends $CustomType {}
export const Expression$Vacant$const = new Vacant();
export const Expression$Vacant = () => Expression$Vacant$const;
export const Expression$isVacant = (value) => value instanceof Vacant;

export class Integer extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Integer = ($0) => new Integer($0);
export const Expression$isInteger = (value) => value instanceof Integer;
export const Expression$Integer$0 = (value) => value[0];

export class Binary extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Binary = ($0) => new Binary($0);
export const Expression$isBinary = (value) => value instanceof Binary;
export const Expression$Binary$0 = (value) => value[0];

export class String extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$String = ($0) => new String($0);
export const Expression$isString = (value) => value instanceof String;
export const Expression$String$0 = (value) => value[0];

export class List extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Expression$List = ($0, $1) => new List($0, $1);
export const Expression$isList = (value) => value instanceof List;
export const Expression$List$0 = (value) => value[0];
export const Expression$List$1 = (value) => value[1];

export class Record extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Expression$Record = ($0, $1) => new Record($0, $1);
export const Expression$isRecord = (value) => value instanceof Record;
export const Expression$Record$0 = (value) => value[0];
export const Expression$Record$1 = (value) => value[1];

export class Select extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Expression$Select = ($0, $1) => new Select($0, $1);
export const Expression$isSelect = (value) => value instanceof Select;
export const Expression$Select$0 = (value) => value[0];
export const Expression$Select$1 = (value) => value[1];

export class Tag extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Tag = ($0) => new Tag($0);
export const Expression$isTag = (value) => value instanceof Tag;
export const Expression$Tag$0 = (value) => value[0];

export class Case extends $CustomType {
  constructor(top, matches, otherwise) {
    super();
    this.top = top;
    this.matches = matches;
    this.otherwise = otherwise;
  }
}
export const Expression$Case = (top, matches, otherwise) =>
  new Case(top, matches, otherwise);
export const Expression$isCase = (value) => value instanceof Case;
export const Expression$Case$top = (value) => value.top;
export const Expression$Case$0 = (value) => value.top;
export const Expression$Case$matches = (value) => value.matches;
export const Expression$Case$1 = (value) => value.matches;
export const Expression$Case$otherwise = (value) => value.otherwise;
export const Expression$Case$2 = (value) => value.otherwise;

export class Perform extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Perform = ($0) => new Perform($0);
export const Expression$isPerform = (value) => value instanceof Perform;
export const Expression$Perform$0 = (value) => value[0];

export class Deep extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Deep = ($0) => new Deep($0);
export const Expression$isDeep = (value) => value instanceof Deep;
export const Expression$Deep$0 = (value) => value[0];

export class Builtin extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Builtin = ($0) => new Builtin($0);
export const Expression$isBuiltin = (value) => value instanceof Builtin;
export const Expression$Builtin$0 = (value) => value[0];

export class Reference extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Expression$Reference = ($0) => new Reference($0);
export const Expression$isReference = (value) => value instanceof Reference;
export const Expression$Reference$0 = (value) => value[0];

export function open_all(source) {
  if (source instanceof Block) {
    let assignments = source[0];
    let then$ = source[1];
    let assignments$1 = open_assignments(assignments);
    let then$1 = open_all(then$);
    return new Block(assignments$1, then$1, true);
  } else if (source instanceof Call) {
    let func = source[0];
    let args = source[1];
    let func$1 = open_all(func);
    let args$1 = $list.map(args, open_all);
    return new Call(func$1, args$1);
  } else if (source instanceof Function) {
    let patterns = source[0];
    let body = source[1];
    return new Function(patterns, open_all(body));
  } else if (source instanceof List) {
    let elements = source[0];
    let tail = source[1];
    let elements$1 = $list.map(elements, open_all);
    let tail$1 = $option.map(tail, open_all);
    return new List(elements$1, tail$1);
  } else if (source instanceof Record) {
    let fields = source[0];
    let overwrite = source[1];
    let fields$1 = $list.map(
      fields,
      (a) => {
        let label = a[0];
        let value = a[1];
        return [label, open_all(value)];
      },
    );
    let overwrite$1 = $option.map(overwrite, open_all);
    return new Record(fields$1, overwrite$1);
  } else if (source instanceof Select) {
    let from = source[0];
    let label = source[1];
    return new Select(open_all(from), label);
  } else if (source instanceof Case) {
    let value = source.top;
    let matches = source.matches;
    let otherwise = source.otherwise;
    let value$1 = open_all(value);
    let matches$1 = $list.map(
      matches,
      (a) => {
        let label = a[0];
        let value$2 = a[1];
        return [label, open_all(value$2)];
      },
    );
    let otherwise$1 = $option.map(otherwise, open_all);
    return new Case(value$1, matches$1, otherwise$1);
  } else {
    return source;
  }
}

export function open_assignments(assignments) {
  return $list.map(
    assignments,
    (a) => {
      let pattern = a[0];
      let value = a[1];
      return [pattern, open_all(value)];
    },
  );
}

function is_free(loop$x, loop$source) {
  while (true) {
    let x = loop$x;
    let source = loop$source;
    let exp = source[0];
    if (exp instanceof $ir.Variable) {
      let var$ = exp.label;
      return x === var$;
    } else if (exp instanceof $ir.Lambda) {
      let param = exp.label;
      if (param === x) {
        return false;
      } else {
        let body = exp.body;
        loop$x = x;
        loop$source = body;
      }
    } else if (exp instanceof $ir.Apply) {
      let func = exp.func;
      let arg = exp.argument;
      return is_free(x, func) || is_free(x, arg);
    } else if (exp instanceof $ir.Let) {
      let var$ = exp.label;
      if (var$ === x) {
        let value = exp.definition;
        loop$x = x;
        loop$source = value;
      } else {
        let value$1 = exp.definition;
        let then$ = exp.body;
        return is_free(x, value$1) || is_free(x, then$);
      }
    } else {
      return false;
    }
  }
}

function do_gather_destructure(loop$node, loop$var, loop$acc) {
  while (true) {
    let node = loop$node;
    let var$ = loop$var;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Let) {
      let $ = exp.definition[0];
      if ($ instanceof $ir.Apply) {
        let $1 = $.func[0];
        if ($1 instanceof $ir.Select) {
          let $2 = $.argument[0];
          if ($2 instanceof $ir.Variable) {
            let v = $2.label;
            if (v === var$) {
              let x = exp.label;
              let then$ = exp.body;
              let l = $1.label;
              loop$node = then$;
              loop$var = var$;
              loop$acc = listPrepend([l, x], acc);
            } else {
              return [$list.reverse(acc), node];
            }
          } else {
            return [$list.reverse(acc), node];
          }
        } else {
          return [$list.reverse(acc), node];
        }
      } else {
        return [$list.reverse(acc), node];
      }
    } else {
      return [$list.reverse(acc), node];
    }
  }
}

function gather_destructure(node, var$) {
  let $ = do_gather_destructure(node, var$, $List$Empty$const);
  let ds = $[0];
  let rest = $[1];
  let _block;
  if (ds instanceof $Empty) {
    _block = new Bind(var$);
  } else {
    let first = ds.head;
    let rest$1 = ds.tail;
    _block = new Destructure(new NonEmptyList(first, rest$1));
  }
  let p = _block;
  let $1 = is_free(var$, rest);
  if ($1) {
    return [new Bind(var$), node];
  } else {
    return [p, rest];
  }
}

function gather_otherwise(loop$node, loop$acc) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Apply) {
      let $ = exp.func[0];
      if ($ instanceof $ir.Apply) {
        let $1 = $.func[0];
        if ($1 instanceof $ir.Case) {
          let otherwise = exp.argument;
          let branch = $.argument;
          let l = $1.label;
          loop$node = otherwise;
          loop$acc = listPrepend([l, from_annotated(branch)], acc);
        } else {
          return [$list.reverse(acc), new Some(from_annotated(node))];
        }
      } else {
        return [$list.reverse(acc), new Some(from_annotated(node))];
      }
    } else if (exp instanceof $ir.NoCases) {
      return [$list.reverse(acc), Option$None$const];
    } else {
      return [$list.reverse(acc), new Some(from_annotated(node))];
    }
  }
}

function gather_overwrite(loop$node, loop$acc) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Apply) {
      let $ = exp.func[0];
      if ($ instanceof $ir.Apply) {
        let $1 = $.func[0];
        if ($1 instanceof $ir.Overwrite) {
          let rest = exp.argument;
          let value = $.argument;
          let l = $1.label;
          loop$node = rest;
          loop$acc = listPrepend([l, from_annotated(value)], acc);
        } else {
          return new Record($list.reverse(acc), new Some(from_annotated(node)));
        }
      } else {
        return new Record($list.reverse(acc), new Some(from_annotated(node)));
      }
    } else {
      return new Record($list.reverse(acc), new Some(from_annotated(node)));
    }
  }
}

function gather_extends(loop$node, loop$acc) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Apply) {
      let $ = exp.func[0];
      if ($ instanceof $ir.Apply) {
        let $1 = $.func[0];
        if ($1 instanceof $ir.Extend) {
          let rest = exp.argument;
          let value = $.argument;
          let l = $1.label;
          loop$node = rest;
          loop$acc = listPrepend([l, from_annotated(value)], acc);
        } else {
          return new Record(
            $list.reverse(acc),
            new Some(new Variable("Record extend")),
          );
        }
      } else {
        return new Record(
          $list.reverse(acc),
          new Some(new Variable("Record extend")),
        );
      }
    } else if (exp instanceof $ir.Empty) {
      return new Record($list.reverse(acc), Option$None$const);
    } else {
      return new Record(
        $list.reverse(acc),
        new Some(new Variable("Record extend")),
      );
    }
  }
}

function gather_cons(loop$node, loop$acc) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Apply) {
      let $ = exp.func[0];
      if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Cons) {
        let rest = exp.argument;
        let value = $.argument;
        loop$node = rest;
        loop$acc = listPrepend(from_annotated(value), acc);
      } else {
        return new List($list.reverse(acc), new Some(from_annotated(node)));
      }
    } else if (exp instanceof $ir.Tail) {
      return new List($list.reverse(acc), Option$None$const);
    } else {
      return new List($list.reverse(acc), new Some(from_annotated(node)));
    }
  }
}

export function gather_assignments(loop$node, loop$acc, loop$open) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let open = loop$open;
    let exp = node[0];
    if (exp instanceof $ir.Let) {
      let x = exp.label;
      let value = exp.definition;
      let then$ = exp.body;
      let $ = gather_destructure(then$, x);
      let p = $[0];
      let then$1 = $[1];
      loop$node = then$1;
      loop$acc = listPrepend([p, from_annotated(value)], acc);
      loop$open = open;
    } else {
      return new Block($list.reverse(acc), from_annotated(node), open);
    }
  }
}

function gather_parameters(loop$node, loop$acc) {
  while (true) {
    let node = loop$node;
    let acc = loop$acc;
    let exp = node[0];
    if (exp instanceof $ir.Lambda) {
      let x = exp.label;
      let body = exp.body;
      let $ = gather_destructure(body, x);
      let pattern = $[0];
      let rest = $[1];
      loop$node = rest;
      loop$acc = listPrepend(pattern, acc);
    } else {
      return new Function($list.reverse(acc), from_annotated(node));
    }
  }
}

export function from_annotated(node) {
  let exp = node[0];
  if (exp instanceof $ir.Variable) {
    let var$ = exp.label;
    return new Variable(var$);
  } else if (exp instanceof $ir.Lambda) {
    let x = exp.label;
    let body = exp.body;
    let $ = gather_destructure(body, x);
    let pattern = $[0];
    let rest = $[1];
    return gather_parameters(rest, listPrepend(pattern, $List$Empty$const));
  } else if (exp instanceof $ir.Apply) {
    let $ = exp.func[0];
    if ($ instanceof $ir.Apply) {
      let $1 = $.func[0];
      if ($1 instanceof $ir.Apply) {
        let $2 = $1.func[0];
        if ($2 instanceof $ir.Case) {
          let value = exp.argument;
          let otherwise = $.argument;
          let branch = $1.argument;
          let l = $2.label;
          let value$1 = from_annotated(value);
          let $3 = gather_otherwise(
            otherwise,
            listPrepend([l, from_annotated(branch)], $List$Empty$const),
          );
          let matches = $3[0];
          let otherwise$1 = $3[1];
          return new Case(value$1, matches, otherwise$1);
        } else {
          let func = exp.func;
          let arg = exp.argument;
          let arg$1 = from_annotated(arg);
          let $3 = from_annotated(func);
          if ($3 instanceof Call) {
            let func$1 = $3[0];
            let args = $3[1];
            return new Call(
              func$1,
              $list.append(args, listPrepend(arg$1, $List$Empty$const)),
            );
          } else {
            let other = $3;
            return new Call(other, listPrepend(arg$1, $List$Empty$const));
          }
        }
      } else if ($1 instanceof $ir.Cons) {
        let rest = exp.argument;
        let value = $.argument;
        return gather_cons(
          rest,
          listPrepend(from_annotated(value), $List$Empty$const),
        );
      } else if ($1 instanceof $ir.Extend) {
        let rest = exp.argument;
        let value = $.argument;
        let l = $1.label;
        return gather_extends(
          rest,
          listPrepend([l, from_annotated(value)], $List$Empty$const),
        );
      } else if ($1 instanceof $ir.Overwrite) {
        let rest = exp.argument;
        let value = $.argument;
        let l = $1.label;
        return gather_overwrite(
          rest,
          listPrepend([l, from_annotated(value)], $List$Empty$const),
        );
      } else if ($1 instanceof $ir.Case) {
        let otherwise = exp.argument;
        let branch = $.argument;
        let l = $1.label;
        let $2 = gather_otherwise(
          otherwise,
          listPrepend([l, from_annotated(branch)], $List$Empty$const),
        );
        let matches = $2[0];
        let otherwise$1 = $2[1];
        return new Function(
          listPrepend(new Bind("$"), $List$Empty$const),
          new Case(new Variable("$"), matches, otherwise$1),
        );
      } else {
        let func = exp.func;
        let arg = exp.argument;
        let arg$1 = from_annotated(arg);
        let $2 = from_annotated(func);
        if ($2 instanceof Call) {
          let func$1 = $2[0];
          let args = $2[1];
          return new Call(
            func$1,
            $list.append(args, listPrepend(arg$1, $List$Empty$const)),
          );
        } else {
          let other = $2;
          return new Call(other, listPrepend(arg$1, $List$Empty$const));
        }
      }
    } else if ($ instanceof $ir.Select) {
      let from = exp.argument;
      let label = $.label;
      return new Select(from_annotated(from), label);
    } else {
      let func = exp.func;
      let arg = exp.argument;
      let arg$1 = from_annotated(arg);
      let $1 = from_annotated(func);
      if ($1 instanceof Call) {
        let func$1 = $1[0];
        let args = $1[1];
        return new Call(
          func$1,
          $list.append(args, listPrepend(arg$1, $List$Empty$const)),
        );
      } else {
        let other = $1;
        return new Call(other, listPrepend(arg$1, $List$Empty$const));
      }
    }
  } else if (exp instanceof $ir.Let) {
    return gather_assignments(node, $List$Empty$const, false);
  } else if (exp instanceof $ir.Binary) {
    let value = exp.value;
    return new Binary(value);
  } else if (exp instanceof $ir.Integer) {
    let value = exp.value;
    return new Integer(value);
  } else if (exp instanceof $ir.String) {
    let value = exp.value;
    return new String(value);
  } else if (exp instanceof $ir.Tail) {
    return new List($List$Empty$const, Option$None$const);
  } else if (exp instanceof $ir.Cons) {
    $io.println("bare cons");
    throw makeError(
      "panic",
      FILEPATH,
      "morph/editable",
      105,
      "from_annotated",
      "`panic` expression evaluated.",
      {}
    )
  } else if (exp instanceof $ir.Vacant) {
    return Expression$Vacant$const;
  } else if (exp instanceof $ir.Empty) {
    return new Record($List$Empty$const, Option$None$const);
  } else if (exp instanceof $ir.Extend) {
    $io.println("bare extend");
    throw makeError(
      "panic",
      FILEPATH,
      "morph/editable",
      113,
      "from_annotated",
      "`panic` expression evaluated.",
      {}
    )
  } else if (exp instanceof $ir.Select) {
    let label = exp.label;
    return new Function(
      listPrepend(new Bind("$"), $List$Empty$const),
      new Select(new Variable("$"), label),
    );
  } else if (exp instanceof $ir.Overwrite) {
    $io.println("bare overwrite");
    throw makeError(
      "panic",
      FILEPATH,
      "morph/editable",
      120,
      "from_annotated",
      "`panic` expression evaluated.",
      {}
    )
  } else if (exp instanceof $ir.Tag) {
    let label = exp.label;
    return new Tag(label);
  } else if (exp instanceof $ir.Case) {
    $io.println("bare case");
    return new Variable("CASE!!");
  } else if (exp instanceof $ir.NoCases) {
    $io.println("bare nocases");
    return new Variable("NOCASE!!");
  } else if (exp instanceof $ir.Perform) {
    let label = exp.label;
    return new Perform(label);
  } else if (exp instanceof $ir.Handle) {
    let label = exp.label;
    return new Deep(label);
  } else if (exp instanceof $ir.Builtin) {
    let identifier = exp.identifier;
    return new Builtin(identifier);
  } else {
    let reference = exp.reference;
    return new Reference(reference);
  }
}

function pattern_to_annotated(p, exp, rev) {
  if (p instanceof Bind) {
    let label = p[0];
    return [label, exp];
  } else {
    let ds = p[0];
    let exp$1 = $list.fold_right(
      $non_empty_list.to_list(ds),
      exp,
      (acc, d) => {
        let label = d[0];
        let var$ = d[1];
        return [
          new $ir.Let(
            var$,
            [
              new $ir.Apply(
                [new $ir.Select(label), rev],
                [new $ir.Variable("$"), rev],
              ),
              rev,
            ],
            acc,
          ),
          rev,
        ];
      },
    );
    return ["$", exp$1];
  }
}

export function to_annotated(source, rev) {
  if (source instanceof Variable) {
    let x = source[0];
    return [new $ir.Variable(x), rev];
  } else if (source instanceof Block) {
    let assigns = source[0];
    let then$ = source[1];
    let len = $list.length(assigns);
    let $ = $list.fold_right(
      assigns,
      [len, to_annotated(then$, listPrepend(len, rev))],
      (acc, assign) => {
        let i = acc[0];
        let acc$1 = acc[1];
        let i$1 = i - 1;
        let pattern = assign[0];
        let value = assign[1];
        let $1 = pattern_to_annotated(pattern, acc$1, listPrepend(i$1, rev));
        let var$ = $1[0];
        let acc$2 = $1[1];
        return [
          i$1,
          [
            new $ir.Let(
              var$,
              to_annotated(value, listPrepend(1, listPrepend(i$1, rev))),
              acc$2,
            ),
            listPrepend(i$1, rev),
          ],
        ];
      },
    );
    let exp;
    if ($[0] === 0) {
      exp = $[1];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/editable",
        325,
        "to_annotated",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $,
          start: 9047,
          end: 9523,
          pattern_start: 9058,
          pattern_end: 9067
        }
      )
    }
    return exp;
  } else if (source instanceof Call) {
    let f = source[0];
    let args = source[1];
    return $list.index_fold(
      args,
      to_annotated(f, listPrepend(0, rev)),
      (acc, arg, i) => {
        let arg$1 = to_annotated(arg, listPrepend(i + 1, rev));
        return [new $ir.Apply(acc, arg$1), rev];
      },
    );
  } else if (source instanceof Function) {
    let args = source[0];
    let body = source[1];
    let len = $list.length(args);
    let body$1 = to_annotated(body, listPrepend(len, rev));
    if (args instanceof $Empty) {
      let $ = $list.fold_right(
        args,
        [len, body$1],
        (acc, arg) => {
          let i = acc[0];
          let acc$1 = acc[1];
          let i$1 = i - 1;
          let $1 = pattern_to_annotated(arg, acc$1, listPrepend(i$1, rev));
          let var$ = $1[0];
          let body$2 = $1[1];
          return [i$1, [new $ir.Lambda(var$, body$2), rev]];
        },
      );
      let exp;
      if ($[0] === 0) {
        exp = $[1];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "morph/editable",
          311,
          "to_annotated",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $,
            start: 8608,
            end: 8932,
            pattern_start: 8619,
            pattern_end: 8628
          }
        )
      }
      return exp;
    } else {
      let $ = args.head;
      if ($ instanceof Bind && args.tail instanceof $Empty) {
        let $1 = body$1[0];
        if ($1 instanceof $ir.Apply) {
          let $2 = $1.argument[0];
          if ($2 instanceof $ir.Variable && $[0] === "$" && $2.label === "$") {
            let inner = $1.func;
            return inner;
          } else {
            let $3 = $list.fold_right(
              args,
              [len, body$1],
              (acc, arg) => {
                let i = acc[0];
                let acc$1 = acc[1];
                let i$1 = i - 1;
                let $4 = pattern_to_annotated(arg, acc$1, listPrepend(i$1, rev));
                let var$ = $4[0];
                let body$2 = $4[1];
                return [i$1, [new $ir.Lambda(var$, body$2), rev]];
              },
            );
            let exp;
            if ($3[0] === 0) {
              exp = $3[1];
            } else {
              throw makeError(
                "let_assert",
                FILEPATH,
                "morph/editable",
                311,
                "to_annotated",
                "Pattern match failed, no pattern matched the value.",
                {
                  value: $3,
                  start: 8608,
                  end: 8932,
                  pattern_start: 8619,
                  pattern_end: 8628
                }
              )
            }
            return exp;
          }
        } else {
          let $2 = $list.fold_right(
            args,
            [len, body$1],
            (acc, arg) => {
              let i = acc[0];
              let acc$1 = acc[1];
              let i$1 = i - 1;
              let $3 = pattern_to_annotated(arg, acc$1, listPrepend(i$1, rev));
              let var$ = $3[0];
              let body$2 = $3[1];
              return [i$1, [new $ir.Lambda(var$, body$2), rev]];
            },
          );
          let exp;
          if ($2[0] === 0) {
            exp = $2[1];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "morph/editable",
              311,
              "to_annotated",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $2,
                start: 8608,
                end: 8932,
                pattern_start: 8619,
                pattern_end: 8628
              }
            )
          }
          return exp;
        }
      } else {
        let $1 = $list.fold_right(
          args,
          [len, body$1],
          (acc, arg) => {
            let i = acc[0];
            let acc$1 = acc[1];
            let i$1 = i - 1;
            let $2 = pattern_to_annotated(arg, acc$1, listPrepend(i$1, rev));
            let var$ = $2[0];
            let body$2 = $2[1];
            return [i$1, [new $ir.Lambda(var$, body$2), rev]];
          },
        );
        let exp;
        if ($1[0] === 0) {
          exp = $1[1];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/editable",
            311,
            "to_annotated",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $1,
              start: 8608,
              end: 8932,
              pattern_start: 8619,
              pattern_end: 8628
            }
          )
        }
        return exp;
      }
    }
  } else if (source instanceof Vacant) {
    return [$ir.Expression$Vacant$const, rev];
  } else if (source instanceof Integer) {
    let value = source[0];
    return [new $ir.Integer(value), rev];
  } else if (source instanceof Binary) {
    let value = source[0];
    return [new $ir.Binary(value), rev];
  } else if (source instanceof String) {
    let value = source[0];
    return [new $ir.String(value), rev];
  } else if (source instanceof List) {
    let items = source[0];
    let tail = source[1];
    let len = $list.length(items);
    let _block;
    let _pipe = tail;
    let _pipe$1 = $option.map(
      _pipe,
      (_capture) => { return to_annotated(_capture, listPrepend(len, rev)); },
    );
    _block = $option.unwrap(_pipe$1, [$ir.Expression$Tail$const, rev]);
    let tail$1 = _block;
    let $ = $list.fold_right(
      items,
      [len, tail$1],
      (acc, item) => {
        let i = acc[0];
        let acc$1 = acc[1];
        let i$1 = i - 1;
        let item$1 = to_annotated(item, listPrepend(i$1, rev));
        return [
          i$1,
          [
            new $ir.Apply(
              [new $ir.Apply([$ir.Expression$Cons$const, rev], item$1), rev],
              acc$1,
            ),
            rev,
          ],
        ];
      },
    );
    let exp;
    if ($[0] === 0) {
      exp = $[1];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/editable",
        349,
        "to_annotated",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $,
          start: 9807,
          end: 10087,
          pattern_start: 9818,
          pattern_end: 9827
        }
      )
    }
    return exp;
  } else if (source instanceof Record) {
    let fields = source[0];
    let rest = source[1];
    let len = $list.length(fields) * 2;
    let _block;
    if (rest instanceof Some) {
      let original = rest[0];
      _block = [
        (var0) => { return new $ir.Overwrite(var0); },
        to_annotated(original, listPrepend(len, rev)),
      ];
    } else {
      _block = [
        (var0) => { return new $ir.Extend(var0); },
        [$ir.Expression$Empty$const, rev],
      ];
    }
    let $ = _block;
    let build = $[0];
    let rest$1 = $[1];
    let $1 = $list.fold_right(
      fields,
      [len, rest$1],
      (acc, field) => {
        let i = acc[0];
        let acc$1 = acc[1];
        let i$1 = i - 2;
        let label = field[0];
        let value = field[1];
        let value$1 = to_annotated(value, listPrepend(i$1 + 1, rev));
        return [
          i$1,
          [
            new $ir.Apply(
              [
                new $ir.Apply([build(label), listPrepend(i$1, rev)], value$1),
                rev,
              ],
              acc$1,
            ),
            rev,
          ],
        ];
      },
    );
    let exp;
    if ($1[0] === 0) {
      exp = $1[1];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/editable",
        365,
        "to_annotated",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $1,
          start: 10354,
          end: 10821,
          pattern_start: 10365,
          pattern_end: 10374
        }
      )
    }
    return exp;
  } else if (source instanceof Select) {
    let from = source[0];
    let label = source[1];
    return [
      new $ir.Apply(
        [new $ir.Select(label), listPrepend(1, rev)],
        to_annotated(from, listPrepend(0, rev)),
      ),
      rev,
    ];
  } else if (source instanceof Tag) {
    let label = source[0];
    return [new $ir.Tag(label), rev];
  } else if (source instanceof Case) {
    let top = source.top;
    let matches = source.matches;
    let otherwise = source.otherwise;
    let len = $list.length(matches);
    let _block;
    if (otherwise instanceof Some) {
      let otherwise$1 = otherwise[0];
      _block = to_annotated(otherwise$1, listPrepend(len + 1, rev));
    } else {
      _block = [$ir.Expression$NoCases$const, listPrepend(len + 1, rev)];
    }
    let otherwise$1 = _block;
    let $ = $list.fold_right(
      matches,
      [len + 1, otherwise$1],
      (acc, match) => {
        let i = acc[0];
        let acc$1 = acc[1];
        let i$1 = i - 1;
        let label = match[0];
        let branch = match[1];
        let branch$1 = to_annotated(
          branch,
          listPrepend(0, listPrepend(i$1, rev)),
        );
        let acc$2 = [
          new $ir.Apply(
            [new $ir.Apply([new $ir.Case(label), rev], branch$1), rev],
            acc$1,
          ),
          rev,
        ];
        return [i$1, acc$2];
      },
    );
    let matches$1;
    if ($[0] === 1) {
      matches$1 = $[1];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/editable",
        400,
        "to_annotated",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $,
          start: 11264,
          end: 11675,
          pattern_start: 11275,
          pattern_end: 11288
        }
      )
    }
    let top$1 = to_annotated(top, listPrepend(0, rev));
    let exp = new $ir.Apply(matches$1, top$1);
    return [exp, rev];
  } else if (source instanceof Perform) {
    let label = source[0];
    return [new $ir.Perform(label), rev];
  } else if (source instanceof Deep) {
    let label = source[0];
    return [new $ir.Handle(label), rev];
  } else if (source instanceof Builtin) {
    let identifier = source[0];
    return [new $ir.Builtin(identifier), rev];
  } else {
    let reference = source[0];
    return [new $ir.Reference(reference), rev];
  }
}
