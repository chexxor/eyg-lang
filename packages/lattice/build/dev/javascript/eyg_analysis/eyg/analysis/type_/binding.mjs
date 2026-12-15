import * as $dict from "../../../../gleam_stdlib/gleam/dict.mjs";
import * as $t from "../../../eyg/analysis/type_/isomorphic.mjs";
import { Ok, CustomType as $CustomType, makeError } from "../../../gleam.mjs";

const FILEPATH = "src/eyg/analysis/type_/binding.gleam";

export class Bound extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Binding$Bound = ($0) => new Bound($0);
export const Binding$isBound = (value) => value instanceof Bound;
export const Binding$Bound$0 = (value) => value[0];

export class Unbound extends $CustomType {
  constructor(level) {
    super();
    this.level = level;
  }
}
export const Binding$Unbound = (level) => new Unbound(level);
export const Binding$isUnbound = (value) => value instanceof Unbound;
export const Binding$Unbound$level = (value) => value.level;
export const Binding$Unbound$0 = (value) => value.level;

function new$(level, bindings) {
  let i = $dict.size(bindings);
  let bindings$1 = $dict.insert(bindings, i, new Unbound(level));
  return [i, bindings$1];
}

export function mono(level, bindings) {
  let $ = new$(level, bindings);
  let i = $[0];
  let bindings$1 = $[1];
  return [new $t.Var(i), bindings$1];
}

export function resolve(loop$type_, loop$bindings) {
  while (true) {
    let type_ = loop$type_;
    let bindings = loop$bindings;
    if (type_ instanceof $t.Var) {
      let i = type_.key;
      let $ = $dict.get(bindings, i);
      let binding;
      if ($ instanceof Ok) {
        binding = $[0];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "eyg/analysis/type_/binding",
          30,
          "resolve",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $,
            start: 537,
            end: 583,
            pattern_start: 548,
            pattern_end: 559
          }
        )
      }
      if (binding instanceof Bound) {
        let type_$1 = binding[0];
        loop$type_ = type_$1;
        loop$bindings = bindings;
      } else {
        return type_;
      }
    } else if (type_ instanceof $t.Fun) {
      let arg = type_[0];
      let eff = type_[1];
      let ret = type_[2];
      return new $t.Fun(
        resolve(arg, bindings),
        resolve(eff, bindings),
        resolve(ret, bindings),
      );
    } else if (type_ instanceof $t.Binary) {
      return type_;
    } else if (type_ instanceof $t.Integer) {
      return type_;
    } else if (type_ instanceof $t.String) {
      return type_;
    } else if (type_ instanceof $t.List) {
      let el = type_[0];
      return new $t.List(resolve(el, bindings));
    } else if (type_ instanceof $t.Record) {
      let rows = type_[0];
      return new $t.Record(resolve(rows, bindings));
    } else if (type_ instanceof $t.Union) {
      let rows = type_[0];
      return new $t.Union(resolve(rows, bindings));
    } else if (type_ instanceof $t.Empty) {
      return type_;
    } else if (type_ instanceof $t.RowExtend) {
      let label = type_[0];
      let field = type_[1];
      let rest = type_[2];
      return new $t.RowExtend(
        label,
        resolve(field, bindings),
        resolve(rest, bindings),
      );
    } else if (type_ instanceof $t.EffectExtend) {
      let label = type_[0];
      let rest = type_[2];
      let lift = type_[1][0];
      let reply = type_[1][1];
      return new $t.EffectExtend(
        label,
        [resolve(lift, bindings), resolve(reply, bindings)],
        resolve(rest, bindings),
      );
    } else if (type_ instanceof $t.Never) {
      return type_;
    } else {
      let inner = type_[0];
      return new $t.Promise(resolve(inner, bindings));
    }
  }
}

export function poly(level, bindings) {
  let $ = new$(level, bindings);
  let i = $[0];
  let bindings$1 = $[1];
  return [new $t.Var([false, i]), bindings$1];
}

export function gen(loop$type_, loop$level, loop$bindings) {
  while (true) {
    let type_ = loop$type_;
    let level = loop$level;
    let bindings = loop$bindings;
    if (type_ instanceof $t.Var) {
      let i = type_.key;
      let $ = $dict.get(bindings, i);
      let binding;
      if ($ instanceof Ok) {
        binding = $[0];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "eyg/analysis/type_/binding",
          70,
          "gen",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $,
            start: 1674,
            end: 1720,
            pattern_start: 1685,
            pattern_end: 1696
          }
        )
      }
      if (binding instanceof Bound) {
        let t = binding[0];
        loop$type_ = t;
        loop$level = level;
        loop$bindings = bindings;
      } else {
        let l = binding.level;
        let $1 = l > level;
        if ($1) {
          return new $t.Var([true, i]);
        } else {
          return new $t.Var([false, i]);
        }
      }
    } else if (type_ instanceof $t.Fun) {
      let arg = type_[0];
      let eff = type_[1];
      let ret = type_[2];
      let arg$1 = gen(arg, level, bindings);
      let eff$1 = gen(eff, level, bindings);
      let ret$1 = gen(ret, level, bindings);
      return new $t.Fun(arg$1, eff$1, ret$1);
    } else if (type_ instanceof $t.Binary) {
      return type_;
    } else if (type_ instanceof $t.Integer) {
      return type_;
    } else if (type_ instanceof $t.String) {
      return type_;
    } else if (type_ instanceof $t.List) {
      let el = type_[0];
      return new $t.List(gen(el, level, bindings));
    } else if (type_ instanceof $t.Record) {
      let rows = type_[0];
      return new $t.Record(gen(rows, level, bindings));
    } else if (type_ instanceof $t.Union) {
      let rows = type_[0];
      return new $t.Union(gen(rows, level, bindings));
    } else if (type_ instanceof $t.Empty) {
      return type_;
    } else if (type_ instanceof $t.RowExtend) {
      let label = type_[0];
      let field = type_[1];
      let rest = type_[2];
      let field$1 = gen(field, level, bindings);
      let rest$1 = gen(rest, level, bindings);
      return new $t.RowExtend(label, field$1, rest$1);
    } else if (type_ instanceof $t.EffectExtend) {
      let label = type_[0];
      let rest = type_[2];
      let lift = type_[1][0];
      let reply = type_[1][1];
      let lift$1 = gen(lift, level, bindings);
      let reply$1 = gen(reply, level, bindings);
      let rest$1 = gen(rest, level, bindings);
      return new $t.EffectExtend(label, [lift$1, reply$1], rest$1);
    } else if (type_ instanceof $t.Never) {
      return type_;
    } else {
      let inner = type_[0];
      return new $t.Promise(gen(inner, level, bindings));
    }
  }
}

function do_inst(poly, level, bindings, subs) {
  if (poly instanceof $t.Var) {
    if (poly.key[0]) {
      let i = poly.key[1];
      let $ = $dict.get(subs, i);
      if ($ instanceof Ok) {
        let tv = $[0];
        return [tv, bindings, subs];
      } else {
        let $1 = mono(level, bindings);
        let tv = $1[0];
        let bindings$1 = $1[1];
        let subs$1 = $dict.insert(subs, i, tv);
        return [tv, bindings$1, subs$1];
      }
    } else {
      let i = poly.key[1];
      return [new $t.Var(i), bindings, subs];
    }
  } else if (poly instanceof $t.Fun) {
    let arg = poly[0];
    let eff = poly[1];
    let ret = poly[2];
    let $ = do_inst(arg, level, bindings, subs);
    let arg$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    let $1 = do_inst(eff, level, bindings$1, subs$1);
    let eff$1 = $1[0];
    let bindings$2 = $1[1];
    let subs$2 = $1[2];
    let $2 = do_inst(ret, level, bindings$2, subs$2);
    let ret$1 = $2[0];
    let bindings$3 = $2[1];
    let subs$3 = $2[2];
    return [new $t.Fun(arg$1, eff$1, ret$1), bindings$3, subs$3];
  } else if (poly instanceof $t.Binary) {
    return [$t.Type$Binary$const, bindings, subs];
  } else if (poly instanceof $t.Integer) {
    return [$t.Type$Integer$const, bindings, subs];
  } else if (poly instanceof $t.String) {
    return [$t.Type$String$const, bindings, subs];
  } else if (poly instanceof $t.List) {
    let el = poly[0];
    let $ = do_inst(el, level, bindings, subs);
    let el$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    return [new $t.List(el$1), bindings$1, subs$1];
  } else if (poly instanceof $t.Record) {
    let rows = poly[0];
    let $ = do_inst(rows, level, bindings, subs);
    let rows$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    return [new $t.Record(rows$1), bindings$1, subs$1];
  } else if (poly instanceof $t.Union) {
    let rows = poly[0];
    let $ = do_inst(rows, level, bindings, subs);
    let rows$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    return [new $t.Union(rows$1), bindings$1, subs$1];
  } else if (poly instanceof $t.Empty) {
    return [$t.Type$Empty$const, bindings, subs];
  } else if (poly instanceof $t.RowExtend) {
    let label = poly[0];
    let field = poly[1];
    let rest = poly[2];
    let $ = do_inst(field, level, bindings, subs);
    let field$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    let $1 = do_inst(rest, level, bindings$1, subs$1);
    let rest$1 = $1[0];
    let bindings$2 = $1[1];
    let subs$2 = $1[2];
    return [new $t.RowExtend(label, field$1, rest$1), bindings$2, subs$2];
  } else if (poly instanceof $t.EffectExtend) {
    let label = poly[0];
    let rest = poly[2];
    let lift = poly[1][0];
    let reply = poly[1][1];
    let $ = do_inst(lift, level, bindings, subs);
    let lift$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    let $1 = do_inst(reply, level, bindings$1, subs$1);
    let reply$1 = $1[0];
    let bindings$2 = $1[1];
    let subs$2 = $1[2];
    let $2 = do_inst(rest, level, bindings$2, subs$2);
    let rest$1 = $2[0];
    let bindings$3 = $2[1];
    let subs$3 = $2[2];
    return [
      new $t.EffectExtend(label, [lift$1, reply$1], rest$1),
      bindings$3,
      subs$3,
    ];
  } else if (poly instanceof $t.Never) {
    return [$t.Type$Never$const, bindings, subs];
  } else {
    let inner = poly[0];
    let $ = do_inst(inner, level, bindings, subs);
    let inner$1 = $[0];
    let bindings$1 = $[1];
    let subs$1 = $[2];
    return [new $t.Promise(inner$1), bindings$1, subs$1];
  }
}

export function instantiate(poly, level, bindings) {
  let $ = do_inst(poly, level, bindings, $dict.new$());
  let mono$1 = $[0];
  let bindings$1 = $[1];
  return [mono$1, bindings$1];
}
