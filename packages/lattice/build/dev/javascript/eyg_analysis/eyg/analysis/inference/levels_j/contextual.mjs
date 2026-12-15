import * as $ir from "../../../../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../../../../gleam_stdlib/gleam/dict.mjs";
import * as $list from "../../../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../../../gleam_stdlib/gleam/result.mjs";
import * as $set from "../../../../../gleam_stdlib/gleam/set.mjs";
import * as $binding from "../../../../eyg/analysis/type_/binding.mjs";
import * as $error from "../../../../eyg/analysis/type_/binding/error.mjs";
import * as $unify from "../../../../eyg/analysis/type_/binding/unify.mjs";
import * as $t from "../../../../eyg/analysis/type_/isomorphic.mjs";
import {
  Ok,
  Error,
  toList,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
  isEqual,
} from "../../../../gleam.mjs";

const FILEPATH = "src/eyg/analysis/inference/levels_j/contextual.gleam";

export class Context extends $CustomType {
  constructor(env, eff, level, bindings, expected_type) {
    super();
    this.env = env;
    this.eff = eff;
    this.level = level;
    this.bindings = bindings;
    this.expected_type = expected_type;
  }
}
export const Context$Context = (env, eff, level, bindings, expected_type) =>
  new Context(env, eff, level, bindings, expected_type);
export const Context$isContext = (value) => value instanceof Context;
export const Context$Context$env = (value) => value.env;
export const Context$Context$0 = (value) => value.env;
export const Context$Context$eff = (value) => value.eff;
export const Context$Context$1 = (value) => value.eff;
export const Context$Context$level = (value) => value.level;
export const Context$Context$2 = (value) => value.level;
export const Context$Context$bindings = (value) => value.bindings;
export const Context$Context$3 = (value) => value.bindings;
export const Context$Context$expected_type = (value) => value.expected_type;
export const Context$Context$4 = (value) => value.expected_type;

export class Analysis extends $CustomType {
  constructor(bindings, tree, original) {
    super();
    this.bindings = bindings;
    this.tree = tree;
    this.original = original;
  }
}
export const Analysis$Analysis = (bindings, tree, original) =>
  new Analysis(bindings, tree, original);
export const Analysis$isAnalysis = (value) => value instanceof Analysis;
export const Analysis$Analysis$bindings = (value) => value.bindings;
export const Analysis$Analysis$0 = (value) => value.bindings;
export const Analysis$Analysis$tree = (value) => value.tree;
export const Analysis$Analysis$1 = (value) => value.tree;
export const Analysis$Analysis$original = (value) => value.original;
export const Analysis$Analysis$2 = (value) => value.original;

export class NodeInfo extends $CustomType {
  constructor(status, type_, effect, scope) {
    super();
    this.status = status;
    this.type_ = type_;
    this.effect = effect;
    this.scope = scope;
  }
}
export const NodeInfo$NodeInfo = (status, type_, effect, scope) =>
  new NodeInfo(status, type_, effect, scope);
export const NodeInfo$isNodeInfo = (value) => value instanceof NodeInfo;
export const NodeInfo$NodeInfo$status = (value) => value.status;
export const NodeInfo$NodeInfo$0 = (value) => value.status;
export const NodeInfo$NodeInfo$type_ = (value) => value.type_;
export const NodeInfo$NodeInfo$1 = (value) => value.type_;
export const NodeInfo$NodeInfo$effect = (value) => value.effect;
export const NodeInfo$NodeInfo$2 = (value) => value.effect;
export const NodeInfo$NodeInfo$scope = (value) => value.scope;
export const NodeInfo$NodeInfo$3 = (value) => value.scope;

export class Done extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Step$Done = ($0) => new Done($0);
export const Step$isDone = (value) => value instanceof Done;
export const Step$Done$0 = (value) => value[0];

export class Lookup extends $CustomType {
  constructor(reference, resume) {
    super();
    this.reference = reference;
    this.resume = resume;
  }
}
export const Step$Lookup = (reference, resume) => new Lookup(reference, resume);
export const Step$isLookup = (value) => value instanceof Lookup;
export const Step$Lookup$reference = (value) => value.reference;
export const Step$Lookup$0 = (value) => value.reference;
export const Step$Lookup$resume = (value) => value.resume;
export const Step$Lookup$1 = (value) => value.resume;

/**
 * pure creates a new inference context to infer an expression with no effects.
 * Any effect from the expression will be a type error
 */
export function pure() {
  let bindings = $dict.new$();
  return new Context(
    $List$Empty$const,
    $t.Type$Empty$const,
    1,
    bindings,
    Option$None$const,
  );
}

/**
 * unpure creates a new inference context which accepts any effect.
 */
export function unpure() {
  let bindings = $dict.new$();
  let $ = $binding.mono(1, bindings);
  let t = $[0];
  let bindings$1 = $[1];
  return new Context($List$Empty$const, t, 1, bindings$1, Option$None$const);
}

export function with_effect(context, label, lift, lower) {
  let eff = context.eff;
  let eff$1 = new $t.EffectExtend(label, [lift, lower], eff);
  return new Context(
    context.env,
    eff$1,
    context.level,
    context.bindings,
    context.expected_type,
  );
}

export function with_effects(context, effects) {
  return $list.fold_right(
    effects,
    context,
    (context, effect) => {
      let label;
      let lift;
      let lower;
      label = effect[0];
      lift = effect[1][0];
      lower = effect[1][1];
      return with_effect(context, label, lift, lower);
    },
  );
}

/**
 * Require the expression's result to match this monotype. The caller must
 * register its variables in the context's bindings, as with scope and effect
 * types. Calling this again replaces the previous expectation.
 */
export function with_expected_type(context, expected) {
  return new Context(
    context.env,
    context.eff,
    context.level,
    context.bindings,
    new Some(expected),
  );
}

function check_expected_type(analysis, expected, level) {
  let bindings = analysis.bindings;
  let tree = analysis.tree;
  let expression;
  let result;
  let type_$1;
  let eff;
  let env;
  expression = tree[0];
  result = tree[1][0];
  type_$1 = tree[1][1];
  eff = tree[1][2];
  env = tree[1][3];
  let $ = $unify.unify_with_bindings(type_$1, expected, level, bindings);
  if ($ instanceof Ok) {
    let bindings$1 = $[0];
    return new Analysis(bindings$1, analysis.tree, analysis.original);
  } else {
    let reason = $[0][0];
    let bindings$1 = $[0][1];
    let _block;
    if (result instanceof Ok) {
      _block = new Error(reason);
    } else {
      _block = result;
    }
    let result$1 = _block;
    let tree$1 = [expression, [result$1, type_$1, eff, env]];
    return new Analysis(bindings$1, tree$1, analysis.original);
  }
}

function open_effect(eff, level, bindings) {
  if (eff instanceof $t.Empty) {
    return $binding.mono(level, bindings);
  } else if (eff instanceof $t.EffectExtend) {
    let label = eff[0];
    let type_$1 = eff[1];
    let eff$1 = eff[2];
    let $ = open_effect(eff$1, level, bindings);
    let eff$2 = $[0];
    let bindings$1 = $[1];
    return [new $t.EffectExtend(label, type_$1, eff$2), bindings$1];
  } else {
    let other = eff;
    return [other, bindings];
  }
}

function open(type_, level, bindings) {
  if (type_ instanceof $t.Fun) {
    let args = type_[0];
    let eff = type_[1];
    let ret = type_[2];
    let $ = open_effect(eff, level, bindings);
    let eff$1 = $[0];
    let bindings$1 = $[1];
    let $1 = open(ret, level, bindings$1);
    let ret$1 = $1[0];
    let bindings$2 = $1[1];
    return [new $t.Fun(args, eff$1, ret$1), bindings$2];
  } else {
    let other = type_;
    return [other, bindings];
  }
}

function prim(scheme, env, eff, level, bindings, exp) {
  let $ = $binding.instantiate(scheme, level, bindings);
  let type_$1 = $[0];
  let bindings$1 = $[1];
  let $1 = open(type_$1, level, bindings$1);
  let t = $1[0];
  let bindings$2 = $1[1];
  let meta = [new Ok(undefined), type_$1, $t.Type$Empty$const, env];
  return new Done([bindings$2, t, eff, [exp, meta]]);
}

function lookup_ref(reference, env, eff, level, bindings) {
  return new Lookup(
    reference,
    (result) => {
      if (result instanceof Ok) {
        let poly = result[0];
        return prim(
          poly,
          env,
          eff,
          level,
          bindings,
          new $ir.Reference(reference),
        );
      } else {
        let $ = $binding.mono(level, bindings);
        let type_$1 = $[0];
        let bindings$1 = $[1];
        let meta = [
          new Error(new $error.MissingReference(reference)),
          type_$1,
          $t.Type$Empty$const,
          env,
        ];
        return new Done(
          [bindings$1, type_$1, eff, [new $ir.Reference(reference), meta]],
        );
      }
    },
  );
}

function pure2(arg1, arg2, ret) {
  return new $t.Fun(
    arg1,
    $t.Type$Empty$const,
    new $t.Fun(arg2, $t.Type$Empty$const, ret),
  );
}

export function q(i) {
  return new $t.Var([true, i]);
}

function pure1(arg1, ret) {
  return new $t.Fun(arg1, $t.Type$Empty$const, ret);
}

function pure3(arg1, arg2, arg3, ret) {
  return new $t.Fun(
    arg1,
    $t.Type$Empty$const,
    new $t.Fun(
      arg2,
      $t.Type$Empty$const,
      new $t.Fun(arg3, $t.Type$Empty$const, ret),
    ),
  );
}

export function fix() {
  let self = new $t.Fun(q(0), q(1), q(2));
  return new $t.Fun(
    new $t.Fun(self, $t.Type$Empty$const, self),
    $t.Type$Empty$const,
    self,
  );
}

export function builtins() {
  return toList([
    ["equal", pure2(q(0), q(0), $t.boolean)],
    ["fix", fix()],
    ["never", pure1($t.Type$Never$const, q(1))],
    [
      "int_compare",
      (() => {
        let return$ = $t.union(
          listPrepend(
            ["Lt", $t.unit],
            listPrepend(
              ["Eq", $t.unit],
              listPrepend(["Gt", $t.unit], $List$Empty$const),
            ),
          ),
        );
        return pure2($t.Type$Integer$const, $t.Type$Integer$const, return$);
      })(),
    ],
    [
      "int_add",
      pure2($t.Type$Integer$const, $t.Type$Integer$const, $t.Type$Integer$const),
    ],
    [
      "int_subtract",
      pure2($t.Type$Integer$const, $t.Type$Integer$const, $t.Type$Integer$const),
    ],
    [
      "int_multiply",
      pure2($t.Type$Integer$const, $t.Type$Integer$const, $t.Type$Integer$const),
    ],
    [
      "int_divide",
      pure2(
        $t.Type$Integer$const,
        $t.Type$Integer$const,
        $t.result($t.Type$Integer$const, $t.unit),
      ),
    ],
    ["int_absolute", pure1($t.Type$Integer$const, $t.Type$Integer$const)],
    [
      "int_parse",
      pure1($t.Type$String$const, $t.result($t.Type$Integer$const, $t.unit)),
    ],
    ["int_to_string", pure1($t.Type$Integer$const, $t.Type$String$const)],
    [
      "string_append",
      pure2($t.Type$String$const, $t.Type$String$const, $t.Type$String$const),
    ],
    [
      "string_split",
      (() => {
        let return$ = $t.record(
          listPrepend(
            ["head", $t.Type$String$const],
            listPrepend(
              ["tail", new $t.List($t.Type$String$const)],
              $List$Empty$const,
            ),
          ),
        );
        return pure2($t.Type$String$const, $t.Type$String$const, return$);
      })(),
    ],
    [
      "string_split_once",
      (() => {
        let return$ = $t.record(
          listPrepend(
            ["pre", $t.Type$String$const],
            listPrepend(["post", $t.Type$String$const], $List$Empty$const),
          ),
        );
        return pure2(
          $t.Type$String$const,
          $t.Type$String$const,
          $t.result(return$, $t.unit),
        );
      })(),
    ],
    [
      "string_replace",
      pure3(
        $t.Type$String$const,
        $t.Type$String$const,
        $t.Type$String$const,
        $t.Type$String$const,
      ),
    ],
    ["string_uppercase", pure1($t.Type$String$const, $t.Type$String$const)],
    ["string_lowercase", pure1($t.Type$String$const, $t.Type$String$const)],
    [
      "string_starts_with",
      pure2($t.Type$String$const, $t.Type$String$const, $t.boolean),
    ],
    [
      "string_ends_with",
      pure2($t.Type$String$const, $t.Type$String$const, $t.boolean),
    ],
    ["string_length", pure1($t.Type$String$const, $t.Type$Integer$const)],
    ["string_to_binary", pure1($t.Type$String$const, $t.Type$Binary$const)],
    [
      "string_from_binary",
      pure1($t.Type$Binary$const, $t.result($t.Type$String$const, $t.unit)),
    ],
    [
      "binary_from_integers",
      pure1(new $t.List($t.Type$Integer$const), $t.Type$Binary$const),
    ],
    ["binary_size", pure1($t.Type$Binary$const, $t.Type$Integer$const)],
    [
      "binary_concat",
      pure2($t.Type$Binary$const, $t.Type$Binary$const, $t.Type$Binary$const),
    ],
    [
      "binary_compare",
      (() => {
        let return$ = $t.union(
          listPrepend(
            ["Lt", $t.unit],
            listPrepend(
              ["Eq", $t.unit],
              listPrepend(["Gt", $t.unit], $List$Empty$const),
            ),
          ),
        );
        return pure2($t.Type$Binary$const, $t.Type$Binary$const, return$);
      })(),
    ],
    [
      "binary_fold",
      (() => {
        let acc = q(1);
        let eff = q(2);
        let reducer = new $t.Fun(
          $t.Type$Integer$const,
          eff,
          new $t.Fun(acc, eff, acc),
        );
        return pure2($t.Type$Binary$const, acc, new $t.Fun(reducer, eff, acc));
      })(),
    ],
    [
      "list_pop",
      (() => {
        let return$ = $t.record(
          listPrepend(
            ["head", q(0)],
            listPrepend(["tail", new $t.List(q(0))], $List$Empty$const),
          ),
        );
        return pure1(new $t.List(q(0)), $t.result(return$, $t.unit));
      })(),
    ],
    [
      "list_fold",
      (() => {
        let el = q(0);
        let acc = q(1);
        let eff = q(2);
        let reducer = new $t.Fun(el, eff, new $t.Fun(acc, eff, acc));
        return pure2(new $t.List(el), acc, new $t.Fun(reducer, eff, acc));
      })(),
    ],
  ]);
}

function builtin(name) {
  return $list.key_find(builtins(), name);
}

export function handle(label) {
  let lift = q(0);
  let reply = q(1);
  let tail = q(2);
  let return$ = q(3);
  let kont = new $t.Fun(reply, tail, return$);
  let handler = new $t.Fun(
    lift,
    $t.Type$Empty$const,
    new $t.Fun(kont, tail, return$),
  );
  let exec = new $t.Fun(
    new $t.Record($t.Type$Empty$const),
    new $t.EffectExtend(label, [lift, reply], tail),
    return$,
  );
  return new $t.Fun(
    handler,
    $t.Type$Empty$const,
    new $t.Fun(exec, tail, return$),
  );
}

function perform(l) {
  return new $t.Fun(
    q(0),
    new $t.EffectExtend(l, [q(0), q(1)], $t.Type$Empty$const),
    q(1),
  );
}

export function nocases() {
  return pure1(new $t.Union($t.Type$Empty$const), q(0));
}

export function case_(label) {
  let inner = q(0);
  let eff = q(1);
  let return$ = q(2);
  let tail = q(3);
  let input = new $t.Union(new $t.RowExtend(label, inner, tail));
  let branch = new $t.Fun(inner, eff, return$);
  let otherwise = new $t.Fun(new $t.Union(tail), eff, return$);
  let exec = new $t.Fun(input, eff, return$);
  return pure2(branch, otherwise, exec);
}

function tag(l) {
  return pure1(q(0), new $t.Union(new $t.RowExtend(l, q(0), q(1))));
}

function select(l) {
  return pure1(new $t.Record(new $t.RowExtend(l, q(0), q(1))), q(0));
}

function overwrite(l) {
  return pure2(
    q(0),
    new $t.Record(new $t.RowExtend(l, q(1), q(2))),
    new $t.Record(new $t.RowExtend(l, q(0), q(2))),
  );
}

function extend(l) {
  return pure2(
    q(0),
    new $t.Record(q(1)),
    new $t.Record(new $t.RowExtend(l, q(0), q(1))),
  );
}

function cons() {
  return pure2(q(0), new $t.List(q(0)), new $t.List(q(0)));
}

export function bind(step, f) {
  if (step instanceof Done) {
    let value = step[0];
    return f(value);
  } else {
    let reference = step.reference;
    let resume = step.resume;
    return new Lookup(
      reference,
      (answer) => { return bind(resume(answer), f); },
    );
  }
}

export function ftv(loop$type_) {
  while (true) {
    let type_ = loop$type_;
    if (type_ instanceof $t.Var) {
      let x = type_.key;
      return $set.from_list(listPrepend(x, $List$Empty$const));
    } else if (type_ instanceof $t.Fun) {
      let arg = type_[0];
      let eff = type_[1];
      let ret = type_[2];
      return $set.union(ftv(arg), $set.union(ftv(eff), ftv(ret)));
    } else if (type_ instanceof $t.Binary) {
      return $set.new$();
    } else if (type_ instanceof $t.Integer) {
      return $set.new$();
    } else if (type_ instanceof $t.String) {
      return $set.new$();
    } else if (type_ instanceof $t.List) {
      let el = type_[0];
      loop$type_ = el;
    } else if (type_ instanceof $t.Record) {
      let rows = type_[0];
      loop$type_ = rows;
    } else if (type_ instanceof $t.Union) {
      let inner = type_[0];
      loop$type_ = inner;
    } else if (type_ instanceof $t.Empty) {
      return $set.new$();
    } else if (type_ instanceof $t.RowExtend) {
      let field = type_[1];
      let tail = type_[2];
      return $set.union(ftv(field), ftv(tail));
    } else if (type_ instanceof $t.EffectExtend) {
      let tail = type_[2];
      let lift = type_[1][0];
      let reply = type_[1][1];
      return $set.union(ftv(lift), $set.union(ftv(reply), ftv(tail)));
    } else if (type_ instanceof $t.Never) {
      return $set.new$();
    } else {
      let inner = type_[0];
      loop$type_ = inner;
    }
  }
}

function eff_tail(eff) {
  if (eff instanceof $t.Var) {
    let x = eff.key;
    return [new Ok(x), $t.Type$Empty$const];
  } else if (eff instanceof $t.EffectExtend) {
    let l = eff[0];
    let f = eff[1];
    let tail = eff[2];
    let $ = eff_tail(tail);
    let result = $[0];
    let tail$1 = $[1];
    return [result, new $t.EffectExtend(l, f, tail$1)];
  } else {
    return [new Error(undefined), eff];
  }
}

function close_eff(arg, eff, ret, level, bindings) {
  let $ = eff_tail(eff);
  let last = $[0];
  let mapped = $[1];
  if (last instanceof Ok) {
    let i = last[0];
    let $1 = $dict.get(bindings, i);
    let l;
    if ($1 instanceof Ok) {
      let $2 = $1[0];
      if ($2 instanceof $binding.Unbound) {
        l = $2.level;
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "eyg/analysis/inference/levels_j/contextual",
          279,
          "close_eff",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $1,
            start: 7821,
            end: 7878,
            pattern_start: 7832,
            pattern_end: 7854
          }
        )
      }
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "eyg/analysis/inference/levels_j/contextual",
        279,
        "close_eff",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $1,
          start: 7821,
          end: 7878,
          pattern_start: 7832,
          pattern_end: 7854
        }
      )
    }
    let $3 = !$set.contains($set.union(ftv(arg), ftv(ret)), i) && (l > level);
    if ($3) {
      return mapped;
    } else {
      return eff;
    }
  } else {
    return eff;
  }
}

function close(type_, level, bindings) {
  let $ = $binding.resolve(type_, bindings);
  if ($ instanceof $t.Fun) {
    let arg = $[0];
    let eff = $[1];
    let ret = $[2];
    let eff$1 = close_eff(arg, eff, ret, level, bindings);
    return new $t.Fun(arg, eff$1, close(ret, level, bindings));
  } else {
    return type_;
  }
}

export function do_infer(source, env, eff, level, bindings) {
  let exp = source[0];
  if (exp instanceof $ir.Variable) {
    let x = exp.label;
    let $ = $list.key_find(env, x);
    if ($ instanceof Ok) {
      let scheme = $[0];
      let $1 = $binding.instantiate(scheme, level, bindings);
      let type_$1 = $1[0];
      let bindings$1 = $1[1];
      let $2 = open(type_$1, level, bindings$1);
      let type_$2 = $2[0];
      let bindings$2 = $2[1];
      let meta = [new Ok(undefined), type_$2, $t.Type$Empty$const, env];
      return new Done([bindings$2, type_$2, eff, [new $ir.Variable(x), meta]]);
    } else {
      let $1 = $binding.mono(level, bindings);
      let type_$1 = $1[0];
      let bindings$1 = $1[1];
      let meta = [
        new Error(new $error.MissingVariable(x)),
        type_$1,
        $t.Type$Empty$const,
        env,
      ];
      return new Done([bindings$1, type_$1, eff, [new $ir.Variable(x), meta]]);
    }
  } else if (exp instanceof $ir.Lambda) {
    let x = exp.label;
    let body = exp.body;
    let $ = $binding.mono(level, bindings);
    let type_x = $[0];
    let bindings$1 = $[1];
    let i;
    if (type_x instanceof $t.Var) {
      i = type_x.key;
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "eyg/analysis/inference/levels_j/contextual",
        338,
        "do_infer",
        "Pattern match failed, no pattern matched the value.",
        {
          value: type_x,
          start: 9469,
          end: 9497,
          pattern_start: 9480,
          pattern_end: 9488
        }
      )
    }
    let scheme_x = new $t.Var([false, i]);
    let level$1 = level + 1;
    let $1 = $binding.mono(level$1, bindings$1);
    let type_eff = $1[0];
    let bindings$2 = $1[1];
    return bind(
      do_infer(
        body,
        listPrepend([x, scheme_x], env),
        type_eff,
        level$1,
        bindings$2,
      ),
      (_use0) => {
        let bindings$3 = _use0[0];
        let type_r = _use0[1];
        let type_eff$1 = _use0[2];
        let inner = _use0[3];
        let type_$1 = new $t.Fun(type_x, type_eff$1, type_r);
        let level$2 = level$1 - 1;
        let record = close(type_$1, level$2, bindings$3);
        let meta = [new Ok(undefined), record, $t.Type$Empty$const, env];
        return new Done(
          [bindings$3, type_$1, eff, [new $ir.Lambda(x, inner), meta]],
        );
      },
    );
  } else if (exp instanceof $ir.Apply) {
    let fun = exp.func;
    let arg = exp.argument;
    let level$1 = level + 1;
    return bind(
      do_infer(fun, env, eff, level$1, bindings),
      (_use0) => {
        let bindings$1 = _use0[0];
        let ty_fun = _use0[1];
        let eff$1 = _use0[2];
        let fun$1 = _use0[3];
        return bind(
          do_infer(arg, env, eff$1, level$1, bindings$1),
          (_use0) => {
            let bindings$2 = _use0[0];
            let ty_arg = _use0[1];
            let eff$2 = _use0[2];
            let arg$1 = _use0[3];
            let $ = $binding.mono(level$1, bindings$2);
            let ty_ret = $[0];
            let bindings$3 = $[1];
            let $1 = $binding.mono(level$1, bindings$3);
            let test_eff = $1[0];
            let bindings$4 = $1[1];
            let _block;
            let $3 = $unify.unify_with_bindings(
              new $t.Fun(ty_arg, test_eff, ty_ret),
              ty_fun,
              level$1,
              bindings$4,
            );
            if ($3 instanceof Ok) {
              let bindings$5 = $3[0];
              _block = [bindings$5, new Ok(undefined)];
            } else {
              let reason = $3[0][0];
              let bindings$5 = $3[0][1];
              _block = [bindings$5, new Error(reason)];
            }
            let $2 = _block;
            let bindings$5 = $2[0];
            let result = $2[1];
            let level$2 = level$1 - 1;
            let $4 = eff_tail($binding.resolve(test_eff, bindings$5));
            let last = $4[0];
            let mapped = $4[1];
            let _block$1;
            if (last instanceof Ok) {
              let i = last[0];
              let $5 = $dict.get(bindings$5, i);
              let binding;
              if ($5 instanceof Ok) {
                binding = $5[0];
              } else {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "eyg/analysis/inference/levels_j/contextual",
                  399,
                  "do_infer",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $5,
                    start: 11381,
                    end: 11427,
                    pattern_start: 11392,
                    pattern_end: 11403
                  }
                )
              }
              let level$3 = level$2 - 1;
              if (binding instanceof $binding.Unbound) {
                let l = binding.level;
                if (l > level$3) {
                  _block$1 = mapped;
                } else {
                  _block$1 = test_eff;
                }
              } else {
                _block$1 = test_eff;
              }
            } else {
              _block$1 = test_eff;
            }
            let raised = _block$1;
            let _block$2;
            let $6 = $unify.unify_with_bindings(
              test_eff,
              eff$2,
              level$2,
              bindings$5,
            );
            if ($6 instanceof Ok) {
              let bindings$6 = $6[0];
              _block$2 = [bindings$6, result];
            } else {
              let reason = $6[0][0];
              let bindings$6 = $6[0][1];
              _block$2 = [
                bindings$6,
                (() => {
                  if (result instanceof Ok) {
                    return new Error(reason);
                  } else {
                    return result;
                  }
                })(),
              ];
            }
            let $5 = _block$2;
            let bindings$6 = $5[0];
            let result$1 = $5[1];
            let record = close(ty_ret, level$2, bindings$6);
            let meta = [result$1, record, raised, env];
            return new Done(
              [bindings$6, ty_ret, eff$2, [new $ir.Apply(fun$1, arg$1), meta]],
            );
          },
        );
      },
    );
  } else if (exp instanceof $ir.Let) {
    let label = exp.label;
    let value = exp.definition;
    let then$ = exp.body;
    let level$1 = level + 1;
    return bind(
      do_infer(value, env, eff, level$1, bindings),
      (_use0) => {
        let bindings$1 = _use0[0];
        let ty_value = _use0[1];
        let eff$1 = _use0[2];
        let value$1 = _use0[3];
        let level$2 = level$1 - 1;
        let sch_value = $binding.gen(
          close(ty_value, level$2, bindings$1),
          level$2,
          bindings$1,
        );
        return bind(
          do_infer(
            then$,
            listPrepend([label, sch_value], env),
            eff$1,
            level$2,
            bindings$1,
          ),
          (_use0) => {
            let bindings$2 = _use0[0];
            let ty_then = _use0[1];
            let eff$2 = _use0[2];
            let then$1 = _use0[3];
            let meta = [new Ok(undefined), ty_then, $t.Type$Empty$const, env];
            return new Done(
              [
                bindings$2,
                ty_then,
                eff$2,
                [new $ir.Let(label, value$1, then$1), meta],
              ],
            );
          },
        );
      },
    );
  } else if (exp instanceof $ir.Binary) {
    let value = exp.value;
    return prim(
      $t.Type$Binary$const,
      env,
      eff,
      level,
      bindings,
      new $ir.Binary(value),
    );
  } else if (exp instanceof $ir.Integer) {
    let value = exp.value;
    return prim(
      $t.Type$Integer$const,
      env,
      eff,
      level,
      bindings,
      new $ir.Integer(value),
    );
  } else if (exp instanceof $ir.String) {
    let value = exp.value;
    return prim(
      $t.Type$String$const,
      env,
      eff,
      level,
      bindings,
      new $ir.String(value),
    );
  } else if (exp instanceof $ir.Tail) {
    return prim(
      new $t.List(q(0)),
      env,
      eff,
      level,
      bindings,
      $ir.Expression$Tail$const,
    );
  } else if (exp instanceof $ir.Cons) {
    return prim(cons(), env, eff, level, bindings, $ir.Expression$Cons$const);
  } else if (exp instanceof $ir.Vacant) {
    let $ = $binding.mono(level, bindings);
    let type_$1 = $[0];
    let bindings$1 = $[1];
    let meta = [
      new Error($error.Reason$Todo$const),
      type_$1,
      $t.Type$Empty$const,
      env,
    ];
    return new Done(
      [bindings$1, type_$1, eff, [$ir.Expression$Vacant$const, meta]],
    );
  } else if (exp instanceof $ir.Empty) {
    return prim(
      new $t.Record($t.Type$Empty$const),
      env,
      eff,
      level,
      bindings,
      $ir.Expression$Empty$const,
    );
  } else if (exp instanceof $ir.Extend) {
    let label = exp.label;
    return prim(extend(label), env, eff, level, bindings, new $ir.Extend(label));
  } else if (exp instanceof $ir.Select) {
    let label = exp.label;
    return prim(select(label), env, eff, level, bindings, new $ir.Select(label));
  } else if (exp instanceof $ir.Overwrite) {
    let label = exp.label;
    return prim(
      overwrite(label),
      env,
      eff,
      level,
      bindings,
      new $ir.Overwrite(label),
    );
  } else if (exp instanceof $ir.Tag) {
    let label = exp.label;
    return prim(tag(label), env, eff, level, bindings, new $ir.Tag(label));
  } else if (exp instanceof $ir.Case) {
    let label = exp.label;
    return prim(case_(label), env, eff, level, bindings, new $ir.Case(label));
  } else if (exp instanceof $ir.NoCases) {
    return prim(
      nocases(),
      env,
      eff,
      level,
      bindings,
      $ir.Expression$NoCases$const,
    );
  } else if (exp instanceof $ir.Perform) {
    let label = exp.label;
    return prim(
      perform(label),
      env,
      eff,
      level,
      bindings,
      new $ir.Perform(label),
    );
  } else if (exp instanceof $ir.Handle) {
    let label = exp.label;
    return prim(handle(label), env, eff, level, bindings, new $ir.Handle(label));
  } else if (exp instanceof $ir.Builtin) {
    let id = exp.identifier;
    let $ = builtin(id);
    if ($ instanceof Ok) {
      let poly = $[0];
      return prim(poly, env, eff, level, bindings, new $ir.Builtin(id));
    } else {
      let $1 = $binding.mono(level, bindings);
      let type_$1 = $1[0];
      let bindings$1 = $1[1];
      let meta = [
        new Error(new $error.MissingBuiltin(id)),
        type_$1,
        $t.Type$Empty$const,
        env,
      ];
      return new Done([bindings$1, type_$1, eff, [new $ir.Builtin(id), meta]]);
    }
  } else {
    let reference = exp.reference;
    return lookup_ref(reference, env, eff, level, bindings);
  }
}

export function check(context, source) {
  let env = context.env;
  let eff = context.eff;
  let level = context.level;
  let bindings = context.bindings;
  let expected_type = context.expected_type;
  return bind(
    do_infer(source, env, eff, level, bindings),
    (_use0) => {
      let bindings$1 = _use0[0];
      let tree = _use0[3];
      let analysis = new Analysis(bindings$1, tree, source);
      return new Done(
        (() => {
          if (expected_type instanceof Some) {
            let expected = expected_type[0];
            return check_expected_type(analysis, expected, level);
          } else {
            return analysis;
          }
        })(),
      );
    },
  );
}

function loop_with_references(loop$step, loop$refs) {
  while (true) {
    let step = loop$step;
    let refs = loop$refs;
    if (step instanceof Done) {
      let analysis = step[0];
      return analysis;
    } else {
      let reference = step.reference;
      let resume = step.resume;
      let _block;
      if (reference instanceof $ir.Content) {
        let cid = reference.cid;
        _block = $dict.get(refs, cid);
      } else if (reference instanceof $ir.Pinned) {
        let cid = reference.release.module;
        _block = $dict.get(refs, cid);
      } else {
        _block = new Error(undefined);
      }
      let result = _block;
      loop$step = resume(result);
      loop$refs = refs;
    }
  }
}

export function check_with_references(context, refs, source) {
  return loop_with_references(check(context, source), refs);
}

export function all_errors(inference) {
  let bindings = inference.bindings;
  let acc = inference.tree;
  let source = inference.original;
  let meta = $ir.get_annotation(source);
  let info = $ir.get_annotation(acc);
  let $ = $list.strict_zip(meta, info);
  let info$1;
  if ($ instanceof Ok) {
    info$1 = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "eyg/analysis/inference/levels_j/contextual",
      131,
      "all_errors",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 3691,
        end: 3740,
        pattern_start: 3702,
        pattern_end: 3710
      }
    )
  }
  let _pipe = info$1;
  return $list.filter_map(
    _pipe,
    (pair) => {
      let meta$1;
      let result;
      meta$1 = pair[0];
      result = pair[1][0];
      if (result instanceof Ok) {
        return new Error(undefined);
      } else {
        let reason = result[0];
        return new Ok([meta$1, $error.resolve(reason, bindings)]);
      }
    },
  );
}

export function missing_references(inference) {
  return $error.missing_references(all_errors(inference));
}

/**
 * Looks up a node by its original annotation. An erroneous node still returns
 * `Ok(NodeInfo(...))` with its error in `status` and its best-effort type.
 * `Error(Nil)` means no matching annotation was found.
 */
export function info_at(inference, desired) {
  let bindings = inference.bindings;
  let acc = inference.tree;
  let source = inference.original;
  let meta = $ir.get_annotation(source);
  let info = $ir.get_annotation(acc);
  let $ = $list.strict_zip(meta, info);
  let info$1;
  if ($ instanceof Ok) {
    info$1 = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "eyg/analysis/inference/levels_j/contextual",
      161,
      "info_at",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 4708,
        end: 4757,
        pattern_start: 4719,
        pattern_end: 4727
      }
    )
  }
  let _pipe = info$1;
  return $list.find_map(
    _pipe,
    (pair) => {
      let meta$1 = pair[0];
      let info$2 = pair[1];
      let $1 = isEqual(meta$1, desired);
      if ($1) {
        let status = info$2[0];
        let type_$1 = info$2[1];
        let effect = info$2[2];
        let scope = info$2[3];
        return new Ok(
          new NodeInfo(
            $result.map_error(
              status,
              (_capture) => { return $error.resolve(_capture, bindings); },
            ),
            $binding.resolve(type_$1, bindings),
            $binding.resolve(effect, bindings),
            scope,
          ),
        );
      } else {
        return new Error(undefined);
      }
    },
  );
}

export function type_at(inference, desired) {
  return try$(
    info_at(inference, desired),
    (info) => { return new Ok(info.type_); },
  );
}

export function scope_at(inference, desired) {
  return try$(
    info_at(inference, desired),
    (info) => { return new Ok(info.scope); },
  );
}

function do_count_args(loop$type_, loop$acc) {
  while (true) {
    let type_ = loop$type_;
    let acc = loop$acc;
    if (type_ instanceof $t.Fun) {
      let return$ = type_[2];
      loop$type_ = return$;
      loop$acc = acc + 1;
    } else {
      return acc;
    }
  }
}

export function count_args(type_) {
  if (type_ instanceof $t.Fun) {
    let return$ = type_[2];
    return new Ok(do_count_args(return$, 1));
  } else {
    return new Error(undefined);
  }
}

export function arity_at(inference, desired) {
  return try$(
    type_at(inference, desired),
    (type_) => { return count_args(type_); },
  );
}

/**
 * Returns the top type from the analysis over an expression
 */
export function type_(inference) {
  let bindings = inference.bindings;
  let acc = inference.tree;
  let type_$1;
  type_$1 = acc[1][1];
  return $binding.resolve(type_$1, bindings);
}

export function poly_type(inference) {
  let bindings = inference.bindings;
  let acc = inference.tree;
  let type_$1;
  type_$1 = acc[1][1];
  let mono = $binding.resolve(type_$1, bindings);
  return $binding.gen(mono, 0, bindings);
}
