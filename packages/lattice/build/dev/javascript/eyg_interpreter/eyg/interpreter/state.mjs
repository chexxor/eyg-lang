import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $break from "../../eyg/interpreter/break.mjs";
import * as $cast from "../../eyg/interpreter/cast.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../../gleam.mjs";

export class E extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Control$E = ($0) => new E($0);
export const Control$isE = (value) => value instanceof E;
export const Control$E$0 = (value) => value[0];

export class V extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Control$V = ($0) => new V($0);
export const Control$isV = (value) => value instanceof V;
export const Control$V$0 = (value) => value[0];

export class Loop extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Next$Loop = ($0, $1, $2) => new Loop($0, $1, $2);
export const Next$isLoop = (value) => value instanceof Loop;
export const Next$Loop$0 = (value) => value[0];
export const Next$Loop$1 = (value) => value[1];
export const Next$Loop$2 = (value) => value[2];

export class Break extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Next$Break = ($0) => new Break($0);
export const Next$isBreak = (value) => value instanceof Break;
export const Next$Break$0 = (value) => value[0];

export class Env extends $CustomType {
  constructor(scope, builtins) {
    super();
    this.scope = scope;
    this.builtins = builtins;
  }
}
export const Env$Env = (scope, builtins) => new Env(scope, builtins);
export const Env$isEnv = (value) => value instanceof Env;
export const Env$Env$scope = (value) => value.scope;
export const Env$Env$0 = (value) => value.scope;
export const Env$Env$builtins = (value) => value.builtins;
export const Env$Env$1 = (value) => value.builtins;

export class Arity1 extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Builtin$Arity1 = ($0) => new Arity1($0);
export const Builtin$isArity1 = (value) => value instanceof Arity1;
export const Builtin$Arity1$0 = (value) => value[0];

export class Arity2 extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Builtin$Arity2 = ($0) => new Arity2($0);
export const Builtin$isArity2 = (value) => value instanceof Arity2;
export const Builtin$Arity2$0 = (value) => value[0];

export class Arity3 extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Builtin$Arity3 = ($0) => new Arity3($0);
export const Builtin$isArity3 = (value) => value instanceof Arity3;
export const Builtin$Arity3$0 = (value) => value[0];

export class Arity4 extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Builtin$Arity4 = ($0) => new Arity4($0);
export const Builtin$isArity4 = (value) => value instanceof Arity4;
export const Builtin$Arity4$0 = (value) => value[0];

export class Stack extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Stack$Stack = ($0, $1, $2) => new Stack($0, $1, $2);
export const Stack$isStack = (value) => value instanceof Stack;
export const Stack$Stack$0 = (value) => value[0];
export const Stack$Stack$1 = (value) => value[1];
export const Stack$Stack$2 = (value) => value[2];

export class Empty extends $CustomType {}
export const Stack$Empty$const = new Empty();
export const Stack$Empty = () => Stack$Empty$const;
export const Stack$isEmpty = (value) => value instanceof Empty;

export class Arg extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Kontinue$Arg = ($0, $1) => new Arg($0, $1);
export const Kontinue$isArg = (value) => value instanceof Arg;
export const Kontinue$Arg$0 = (value) => value[0];
export const Kontinue$Arg$1 = (value) => value[1];

export class Apply extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Kontinue$Apply = ($0, $1) => new Apply($0, $1);
export const Kontinue$isApply = (value) => value instanceof Apply;
export const Kontinue$Apply$0 = (value) => value[0];
export const Kontinue$Apply$1 = (value) => value[1];

export class Assign extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Kontinue$Assign = ($0, $1, $2) => new Assign($0, $1, $2);
export const Kontinue$isAssign = (value) => value instanceof Assign;
export const Kontinue$Assign$0 = (value) => value[0];
export const Kontinue$Assign$1 = (value) => value[1];
export const Kontinue$Assign$2 = (value) => value[2];

export class CallWith extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Kontinue$CallWith = ($0, $1) => new CallWith($0, $1);
export const Kontinue$isCallWith = (value) => value instanceof CallWith;
export const Kontinue$CallWith$0 = (value) => value[0];
export const Kontinue$CallWith$1 = (value) => value[1];

export class Delimit extends $CustomType {
  constructor($0, $1, $2, $3) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
    this[3] = $3;
  }
}
export const Kontinue$Delimit = ($0, $1, $2, $3) => new Delimit($0, $1, $2, $3);
export const Kontinue$isDelimit = (value) => value instanceof Delimit;
export const Kontinue$Delimit$0 = (value) => value[0];
export const Kontinue$Delimit$1 = (value) => value[1];
export const Kontinue$Delimit$2 = (value) => value[2];
export const Kontinue$Delimit$3 = (value) => value[3];

/**
 * Restore the caller's environment when a closure or continuation returns,
 * including after an effect resumes. The argument is used in stack traces.
 */
export class Trace extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Kontinue$Trace = ($0, $1) => new Trace($0, $1);
export const Kontinue$isTrace = (value) => value instanceof Trace;
export const Kontinue$Trace$0 = (value) => value[0];
export const Kontinue$Trace$1 = (value) => value[1];

function call_builtin(key, applied, meta, env, kont) {
  let $ = $dict.get(env.builtins, key);
  if ($ instanceof Ok) {
    let func = $[0];
    if (applied instanceof $Empty) {
      return new Ok(
        [new V(new $v.Partial(new $v.Builtin(key), applied)), env, kont],
      );
    } else {
      let $1 = applied.tail;
      if ($1 instanceof $Empty) {
        if (func instanceof Arity1) {
          let x = applied.head;
          let impl = func[0];
          return impl(x, meta, env, kont);
        } else {
          return new Ok(
            [new V(new $v.Partial(new $v.Builtin(key), applied)), env, kont],
          );
        }
      } else {
        let $2 = $1.tail;
        if ($2 instanceof $Empty) {
          if (func instanceof Arity2) {
            let x = applied.head;
            let y = $1.head;
            let impl = func[0];
            return impl(x, y, meta, env, kont);
          } else {
            return new Ok(
              [new V(new $v.Partial(new $v.Builtin(key), applied)), env, kont],
            );
          }
        } else {
          let $3 = $2.tail;
          if ($3 instanceof $Empty) {
            if (func instanceof Arity3) {
              let x = applied.head;
              let y = $1.head;
              let z = $2.head;
              let impl = func[0];
              return impl(x, y, z, meta, env, kont);
            } else {
              return new Ok(
                [new V(new $v.Partial(new $v.Builtin(key), applied)), env, kont],
              );
            }
          } else if ($3.tail instanceof $Empty && func instanceof Arity4) {
            let x = applied.head;
            let y = $1.head;
            let z = $2.head;
            let a = $3.head;
            let impl = func[0];
            return impl(x, y, z, a, meta, env, kont);
          } else {
            return new Ok(
              [new V(new $v.Partial(new $v.Builtin(key), applied)), env, kont],
            );
          }
        }
      }
    }
  } else {
    return new Error(new $break.UndefinedBuiltin(key));
  }
}

function move(loop$delimited, loop$acc) {
  while (true) {
    let delimited = loop$delimited;
    let acc = loop$acc;
    if (delimited instanceof $Empty) {
      return acc;
    } else {
      let rest = delimited.tail;
      let step$1 = delimited.head[0];
      let meta = delimited.head[1];
      loop$delimited = rest;
      loop$acc = new Stack(step$1, meta, acc);
    }
  }
}

function trace(arg, meta, env, k) {
  if (k instanceof Stack) {
    let $ = k[0];
    if ($ instanceof Trace) {
      let rest = k[2];
      let caller = $[1];
      return new Stack(new Trace(arg, caller), meta, rest);
    } else {
      return new Stack(new Trace(arg, env), meta, k);
    }
  } else {
    return new Stack(new Trace(arg, env), meta, k);
  }
}

function do_perform(loop$label, loop$arg, loop$i_env, loop$k, loop$acc) {
  while (true) {
    let label = loop$label;
    let arg = loop$arg;
    let i_env = loop$i_env;
    let k = loop$k;
    let acc = loop$acc;
    if (k instanceof Stack) {
      let $ = k[0];
      if ($ instanceof Delimit) {
        let l = $[0];
        if (l === label) {
          let meta = k[1];
          let rest = k[2];
          let h = $[1];
          let e = $[2];
          let shallow = $[3];
          let _block;
          if (shallow) {
            _block = acc;
          } else {
            _block = listPrepend([new Delimit(label, h, e, false), meta], acc);
          }
          let acc$1 = _block;
          let resume = new $v.Partial(
            new $v.Resume([acc$1, i_env]),
            $List$Empty$const,
          );
          let k$1 = new Stack(
            new CallWith(arg, e),
            meta,
            new Stack(new CallWith(resume, e), meta, rest),
          );
          return new Ok([new V(h), e, k$1]);
        } else {
          let kontinue = $;
          let meta$1 = k[1];
          let rest$1 = k[2];
          loop$label = label;
          loop$arg = arg;
          loop$i_env = i_env;
          loop$k = rest$1;
          loop$acc = listPrepend([kontinue, meta$1], acc);
        }
      } else {
        let kontinue = $;
        let meta = k[1];
        let rest = k[2];
        loop$label = label;
        loop$arg = arg;
        loop$i_env = i_env;
        loop$k = rest;
        loop$acc = listPrepend([kontinue, meta], acc);
      }
    } else {
      return new Error(new $break.UnhandledEffect(label, arg));
    }
  }
}

export function perform(label, arg, i_env, k) {
  return do_perform(label, arg, i_env, k, $List$Empty$const);
}

export function deep(label, handle, exec, meta, env, k) {
  let k$1 = new Stack(new Delimit(label, handle, env, false), meta, k);
  return call(exec, $v.unit(), meta, env, k$1);
}

export function call(f, arg, meta, env, k) {
  if (f instanceof $v.Closure) {
    let param = f.param;
    let body = f.body;
    let captured = f.env;
    let k$1 = trace(arg, meta, env, k);
    let env$1 = new Env(listPrepend([param, arg], captured), env.builtins);
    return new Ok([new E(body), env$1, k$1]);
  } else if (f instanceof $v.Partial) {
    let switch$ = f.switch;
    let applied = f.arguments;
    if (applied instanceof $Empty) {
      if (switch$ instanceof $v.Select) {
        let label = switch$.label;
        return $result.try$(
          $cast.as_record(arg),
          (fields) => {
            return $result.try$(
              (() => {
                let _pipe = $dict.get(fields, label);
                return $result.replace_error(
                  _pipe,
                  new $break.MissingField(label),
                );
              })(),
              (value) => { return new Ok([new V(value), env, k]); },
            );
          },
        );
      } else if (switch$ instanceof $v.Tag) {
        let label = switch$.label;
        return new Ok([new V(new $v.Tagged(label, arg)), env, k]);
      } else if (switch$ instanceof $v.NoCases) {
        return new Error(new $break.NoMatch(arg));
      } else if (switch$ instanceof $v.Perform) {
        let label = switch$.label;
        return perform(label, arg, env, k);
      } else if (switch$ instanceof $v.Resume) {
        let popped = switch$[0][0];
        let captured = switch$[0][1];
        let k$1 = trace(arg, meta, env, k);
        return new Ok([new V(arg), captured, move(popped, k$1)]);
      } else if (switch$ instanceof $v.Builtin) {
        let applied$1 = applied;
        let key = switch$.identifier;
        return call_builtin(
          key,
          $list.append(applied$1, listPrepend(arg, $List$Empty$const)),
          meta,
          env,
          k,
        );
      } else {
        let switch$1 = switch$;
        let applied$1 = $list.append(
          applied,
          listPrepend(arg, $List$Empty$const),
        );
        return new Ok([new V(new $v.Partial(switch$1, applied$1)), env, k]);
      }
    } else {
      let $ = applied.tail;
      if ($ instanceof $Empty) {
        if (switch$ instanceof $v.Cons) {
          let item = applied.head;
          return $result.try$(
            $cast.as_list(arg),
            (elements) => {
              return new Ok(
                [new V(new $v.LinkedList(listPrepend(item, elements))), env, k],
              );
            },
          );
        } else if (switch$ instanceof $v.Extend) {
          let value = applied.head;
          let label = switch$.label;
          return $result.try$(
            $cast.as_record(arg),
            (fields) => {
              let fields$1 = $dict.insert(fields, label, value);
              return new Ok([new V(new $v.Record(fields$1)), env, k]);
            },
          );
        } else if (switch$ instanceof $v.Overwrite) {
          let value = applied.head;
          let label = switch$.label;
          return $result.try$(
            $cast.as_record(arg),
            (fields) => {
              return $result.try$(
                (() => {
                  let _pipe = $dict.get(fields, label);
                  return $result.replace_error(
                    _pipe,
                    new $break.MissingField(label),
                  );
                })(),
                (_) => {
                  let fields$1 = $dict.insert(fields, label, value);
                  return new Ok([new V(new $v.Record(fields$1)), env, k]);
                },
              );
            },
          );
        } else if (switch$ instanceof $v.Handle) {
          let handler = applied.head;
          let label = switch$.label;
          return deep(label, handler, arg, meta, env, k);
        } else if (switch$ instanceof $v.Builtin) {
          let applied$1 = applied;
          let key = switch$.identifier;
          return call_builtin(
            key,
            $list.append(applied$1, listPrepend(arg, $List$Empty$const)),
            meta,
            env,
            k,
          );
        } else {
          let switch$1 = switch$;
          let applied$1 = $list.append(
            applied,
            listPrepend(arg, $List$Empty$const),
          );
          return new Ok([new V(new $v.Partial(switch$1, applied$1)), env, k]);
        }
      } else if ($.tail instanceof $Empty) {
        if (switch$ instanceof $v.Match) {
          let branch = applied.head;
          let otherwise = $.head;
          let label = switch$.label;
          return $result.try$(
            $cast.as_tagged(arg),
            (_use0) => {
              let l = _use0[0];
              let inner = _use0[1];
              let $1 = l === label;
              if ($1) {
                return call(branch, inner, meta, env, k);
              } else {
                return call(otherwise, arg, meta, env, k);
              }
            },
          );
        } else if (switch$ instanceof $v.Builtin) {
          let applied$1 = applied;
          let key = switch$.identifier;
          return call_builtin(
            key,
            $list.append(applied$1, listPrepend(arg, $List$Empty$const)),
            meta,
            env,
            k,
          );
        } else {
          let switch$1 = switch$;
          let applied$1 = $list.append(
            applied,
            listPrepend(arg, $List$Empty$const),
          );
          return new Ok([new V(new $v.Partial(switch$1, applied$1)), env, k]);
        }
      } else if (switch$ instanceof $v.Builtin) {
        let applied$1 = applied;
        let key = switch$.identifier;
        return call_builtin(
          key,
          $list.append(applied$1, listPrepend(arg, $List$Empty$const)),
          meta,
          env,
          k,
        );
      } else {
        let switch$1 = switch$;
        let applied$1 = $list.append(
          applied,
          listPrepend(arg, $List$Empty$const),
        );
        return new Ok([new V(new $v.Partial(switch$1, applied$1)), env, k]);
      }
    }
  } else {
    let term = f;
    return new Error(new $break.NotAFunction(term));
  }
}

export function apply(value, env, k, meta, rest) {
  let _block;
  if (k instanceof Arg) {
    let arg = k[0];
    let env$1 = k[1];
    _block = new Ok(
      [new E(arg), env$1, new Stack(new Apply(value, env$1), meta, rest)],
    );
  } else if (k instanceof Apply) {
    let f = k[0];
    let env$1 = k[1];
    _block = call(f, value, meta, env$1, rest);
  } else if (k instanceof Assign) {
    let label = k[0];
    let then$ = k[1];
    let env$1 = k[2];
    let env$2 = new Env(
      listPrepend([label, value], env$1.scope),
      env$1.builtins,
    );
    _block = new Ok([new E(then$), env$2, rest]);
  } else if (k instanceof CallWith) {
    let arg = k[0];
    let env$1 = k[1];
    _block = call(value, arg, meta, env$1, rest);
  } else if (k instanceof Delimit) {
    let env$1 = k[2];
    _block = new Ok([new V(value), env$1, rest]);
  } else {
    let env$1 = k[1];
    _block = new Ok([new V(value), env$1, rest]);
  }
  let _pipe = _block;
  return $result.map_error(
    _pipe,
    (reason) => { return [reason, meta, env, rest]; },
  );
}

export function try$(return$) {
  if (return$ instanceof Ok) {
    let c = return$[0][0];
    let e = return$[0][1];
    let k = return$[0][2];
    return new Loop(c, e, k);
  } else {
    let info = return$[0];
    return new Break(new Error(info));
  }
}

export function eval$(exp, env, k) {
  let exp$1 = exp[0];
  let meta = exp[1];
  let value = (value) => { return new Ok([new V(value), env, k]); };
  let _block;
  if (exp$1 instanceof $ir.Variable) {
    let x = exp$1.label;
    let $ = $list.key_find(env.scope, x);
    if ($ instanceof Ok) {
      let term = $[0];
      _block = new Ok([new V(term), env, k]);
    } else {
      _block = new Error(new $break.UndefinedVariable(x));
    }
  } else if (exp$1 instanceof $ir.Lambda) {
    let param = exp$1.label;
    let body = exp$1.body;
    _block = new Ok([new V(new $v.Closure(param, body, env.scope)), env, k]);
  } else if (exp$1 instanceof $ir.Apply) {
    let f = exp$1.func;
    let arg = exp$1.argument;
    _block = new Ok([new E(f), env, new Stack(new Arg(arg, env), meta, k)]);
  } else if (exp$1 instanceof $ir.Let) {
    let var$ = exp$1.label;
    let value$1 = exp$1.definition;
    let then$ = exp$1.body;
    _block = new Ok(
      [new E(value$1), env, new Stack(new Assign(var$, then$, env), meta, k)],
    );
  } else if (exp$1 instanceof $ir.Binary) {
    let data = exp$1.value;
    _block = value(new $v.Binary(data));
  } else if (exp$1 instanceof $ir.Integer) {
    let data = exp$1.value;
    _block = value(new $v.Integer(data));
  } else if (exp$1 instanceof $ir.String) {
    let data = exp$1.value;
    _block = value(new $v.String(data));
  } else if (exp$1 instanceof $ir.Tail) {
    _block = value(new $v.LinkedList($List$Empty$const));
  } else if (exp$1 instanceof $ir.Cons) {
    _block = value(new $v.Partial($v.Switch$Cons$const, $List$Empty$const));
  } else if (exp$1 instanceof $ir.Vacant) {
    _block = new Error($break.Reason$Vacant$const);
  } else if (exp$1 instanceof $ir.Empty) {
    _block = value($v.unit());
  } else if (exp$1 instanceof $ir.Extend) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Extend(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Select) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Select(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Overwrite) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Overwrite(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Tag) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Tag(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Case) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Match(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.NoCases) {
    _block = value(new $v.Partial($v.Switch$NoCases$const, $List$Empty$const));
  } else if (exp$1 instanceof $ir.Perform) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Perform(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Handle) {
    let label = exp$1.label;
    _block = value(new $v.Partial(new $v.Handle(label), $List$Empty$const));
  } else if (exp$1 instanceof $ir.Builtin) {
    let identifier = exp$1.identifier;
    let $ = $dict.get(env.builtins, identifier);
    if ($ instanceof Ok) {
      _block = value(
        new $v.Partial(new $v.Builtin(identifier), $List$Empty$const),
      );
    } else {
      _block = new Error(new $break.UndefinedBuiltin(identifier));
    }
  } else {
    let reference = exp$1.reference;
    _block = new Error(new $break.UndefinedReference(reference));
  }
  let _pipe = _block;
  return $result.map_error(
    _pipe,
    (reason) => { return [reason, meta, env, k]; },
  );
}

export function step(c, env, k) {
  if (c instanceof E) {
    let k$1 = k;
    let exp = c[0];
    return try$(eval$(exp, env, k$1));
  } else if (k instanceof Stack) {
    let value = c[0];
    let k$1 = k[0];
    let meta = k[1];
    let rest = k[2];
    return try$(apply(value, env, k$1, meta, rest));
  } else {
    let value = c[0];
    return new Break(new Ok(value));
  }
}
