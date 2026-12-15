import * as $dict from "../../../../../gleam_stdlib/gleam/dict.mjs";
import * as $int from "../../../../../gleam_stdlib/gleam/int.mjs";
import * as $io from "../../../../../gleam_stdlib/gleam/io.mjs";
import * as $result from "../../../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../../../gleam_stdlib/gleam/result.mjs";
import * as $binding from "../../../../eyg/analysis/type_/binding.mjs";
import * as $error from "../../../../eyg/analysis/type_/binding/error.mjs";
import * as $t from "../../../../eyg/analysis/type_/isomorphic.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
} from "../../../../gleam.mjs";

const FILEPATH = "src/eyg/analysis/type_/binding/unify.gleam";

function rewrite_effect(
  loop$required,
  loop$type_,
  loop$level,
  loop$bindings,
  loop$check
) {
  while (true) {
    let required = loop$required;
    let type_ = loop$type_;
    let level = loop$level;
    let bindings = loop$bindings;
    let check = loop$check;
    if (type_ instanceof $t.Var) {
      let i = type_.key;
      let $ = $dict.get(bindings, i);
      if ($ instanceof Ok) {
        let $1 = $[0];
        if ($1 instanceof $binding.Bound) {
          let type_$1 = $1[0];
          loop$required = required;
          loop$type_ = type_$1;
          loop$level = level;
          loop$bindings = bindings;
          loop$check = check;
        } else {
          if (check instanceof $t.Var) {
            let j = check.key;
            if (i === j) {
              $io.println("same effect tails");
              return new Error(
                [
                  new $error.TypeMismatch(new $t.Var(i), new $t.Var(j)),
                  bindings,
                ],
              );
            } else {
              let $2 = $dict.get(bindings, i);
              let binding;
              if ($2 instanceof Ok) {
                binding = $2[0];
              } else {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "eyg/analysis/type_/binding/unify",
                  229,
                  "rewrite_effect",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $2,
                    start: 8649,
                    end: 8695,
                    pattern_start: 8660,
                    pattern_end: 8671
                  }
                )
              }
              if (binding instanceof $binding.Bound) {
                let type_$1 = binding[0];
                loop$required = required;
                loop$type_ = type_$1;
                loop$level = level;
                loop$bindings = bindings;
                loop$check = check;
              } else {
                let row_level = binding.level;
                let level$1 = $int.min(level, row_level);
                let $3 = $binding.mono(level$1, bindings);
                let lift = $3[0];
                let bindings$1 = $3[1];
                let $4 = $binding.mono(level$1, bindings$1);
                let reply = $4[0];
                let bindings$2 = $4[1];
                let $5 = $binding.mono(level$1, bindings$2);
                let rest = $5[0];
                let bindings$3 = $5[1];
                let type_$1 = new $t.EffectExtend(required, [lift, reply], rest);
                let bindings$4 = $dict.insert(
                  bindings$3,
                  i,
                  new $binding.Bound(type_$1),
                );
                return new Ok([[lift, reply], rest, bindings$4]);
              }
            }
          } else {
            let $2 = $dict.get(bindings, i);
            let binding;
            if ($2 instanceof Ok) {
              binding = $2[0];
            } else {
              throw makeError(
                "let_assert",
                FILEPATH,
                "eyg/analysis/type_/binding/unify",
                229,
                "rewrite_effect",
                "Pattern match failed, no pattern matched the value.",
                {
                  value: $2,
                  start: 8649,
                  end: 8695,
                  pattern_start: 8660,
                  pattern_end: 8671
                }
              )
            }
            if (binding instanceof $binding.Bound) {
              let type_$1 = binding[0];
              loop$required = required;
              loop$type_ = type_$1;
              loop$level = level;
              loop$bindings = bindings;
              loop$check = check;
            } else {
              let row_level = binding.level;
              let level$1 = $int.min(level, row_level);
              let $3 = $binding.mono(level$1, bindings);
              let lift = $3[0];
              let bindings$1 = $3[1];
              let $4 = $binding.mono(level$1, bindings$1);
              let reply = $4[0];
              let bindings$2 = $4[1];
              let $5 = $binding.mono(level$1, bindings$2);
              let rest = $5[0];
              let bindings$3 = $5[1];
              let type_$1 = new $t.EffectExtend(required, [lift, reply], rest);
              let bindings$4 = $dict.insert(
                bindings$3,
                i,
                new $binding.Bound(type_$1),
              );
              return new Ok([[lift, reply], rest, bindings$4]);
            }
          }
        }
      } else {
        if (check instanceof $t.Var) {
          let j = check.key;
          if (i === j) {
            $io.println("same effect tails");
            return new Error(
              [new $error.TypeMismatch(new $t.Var(i), new $t.Var(j)), bindings],
            );
          } else {
            let $1 = $dict.get(bindings, i);
            let binding;
            if ($1 instanceof Ok) {
              binding = $1[0];
            } else {
              throw makeError(
                "let_assert",
                FILEPATH,
                "eyg/analysis/type_/binding/unify",
                229,
                "rewrite_effect",
                "Pattern match failed, no pattern matched the value.",
                {
                  value: $1,
                  start: 8649,
                  end: 8695,
                  pattern_start: 8660,
                  pattern_end: 8671
                }
              )
            }
            if (binding instanceof $binding.Bound) {
              let type_$1 = binding[0];
              loop$required = required;
              loop$type_ = type_$1;
              loop$level = level;
              loop$bindings = bindings;
              loop$check = check;
            } else {
              let row_level = binding.level;
              let level$1 = $int.min(level, row_level);
              let $2 = $binding.mono(level$1, bindings);
              let lift = $2[0];
              let bindings$1 = $2[1];
              let $3 = $binding.mono(level$1, bindings$1);
              let reply = $3[0];
              let bindings$2 = $3[1];
              let $4 = $binding.mono(level$1, bindings$2);
              let rest = $4[0];
              let bindings$3 = $4[1];
              let type_$1 = new $t.EffectExtend(required, [lift, reply], rest);
              let bindings$4 = $dict.insert(
                bindings$3,
                i,
                new $binding.Bound(type_$1),
              );
              return new Ok([[lift, reply], rest, bindings$4]);
            }
          }
        } else {
          let $1 = $dict.get(bindings, i);
          let binding;
          if ($1 instanceof Ok) {
            binding = $1[0];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "eyg/analysis/type_/binding/unify",
              229,
              "rewrite_effect",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $1,
                start: 8649,
                end: 8695,
                pattern_start: 8660,
                pattern_end: 8671
              }
            )
          }
          if (binding instanceof $binding.Bound) {
            let type_$1 = binding[0];
            loop$required = required;
            loop$type_ = type_$1;
            loop$level = level;
            loop$bindings = bindings;
            loop$check = check;
          } else {
            let row_level = binding.level;
            let level$1 = $int.min(level, row_level);
            let $2 = $binding.mono(level$1, bindings);
            let lift = $2[0];
            let bindings$1 = $2[1];
            let $3 = $binding.mono(level$1, bindings$1);
            let reply = $3[0];
            let bindings$2 = $3[1];
            let $4 = $binding.mono(level$1, bindings$2);
            let rest = $4[0];
            let bindings$3 = $4[1];
            let type_$1 = new $t.EffectExtend(required, [lift, reply], rest);
            let bindings$4 = $dict.insert(
              bindings$3,
              i,
              new $binding.Bound(type_$1),
            );
            return new Ok([[lift, reply], rest, bindings$4]);
          }
        }
      }
    } else if (type_ instanceof $t.Empty) {
      return new Error([new $error.MissingRow(required), bindings]);
    } else if (type_ instanceof $t.EffectExtend) {
      let l = type_[0];
      if (l === required) {
        let eff = type_[1];
        let rest = type_[2];
        return new Ok([eff, rest, bindings]);
      } else {
        let l$1 = type_[0];
        let other_eff = type_[1];
        let rest$1 = type_[2];
        return try$(
          rewrite_effect(required, rest$1, level, bindings, check),
          (_use0) => {
            let eff$1 = _use0[0];
            let new_tail = _use0[1];
            let bindings$1 = _use0[2];
            let rest$2 = new $t.EffectExtend(l$1, other_eff, new_tail);
            return new Ok([eff$1, rest$2, bindings$1]);
          },
        );
      }
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "eyg/analysis/type_/binding/unify",
        251,
        "rewrite_effect",
        "bad effect",
        {}
      )
    }
  }
}

function rewrite_row(
  loop$required,
  loop$type_,
  loop$level,
  loop$bindings,
  loop$check
) {
  while (true) {
    let required = loop$required;
    let type_ = loop$type_;
    let level = loop$level;
    let bindings = loop$bindings;
    let check = loop$check;
    if (type_ instanceof $t.Var) {
      let i = type_.key;
      let $ = $dict.get(bindings, i);
      if ($ instanceof Ok) {
        let $1 = $[0];
        if ($1 instanceof $binding.Bound) {
          let type_$1 = $1[0];
          loop$required = required;
          loop$type_ = type_$1;
          loop$level = level;
          loop$bindings = bindings;
          loop$check = check;
        } else {
          let row_level = $1.level;
          if (check instanceof $t.Var) {
            let j = check.key;
            if (i === j) {
              $io.println("same tails");
              return new Error(
                [new $error.SameTail(new $t.Var(i), new $t.Var(j)), bindings],
              );
            } else {
              let level$1 = $int.min(level, row_level);
              let $2 = $binding.mono(level$1, bindings);
              let field = $2[0];
              let bindings$1 = $2[1];
              let $3 = $binding.mono(level$1, bindings$1);
              let rest = $3[0];
              let bindings$2 = $3[1];
              let type_$1 = new $t.RowExtend(required, field, rest);
              return new Ok(
                [
                  field,
                  rest,
                  $dict.insert(bindings$2, i, new $binding.Bound(type_$1)),
                ],
              );
            }
          } else {
            let level$1 = $int.min(level, row_level);
            let $2 = $binding.mono(level$1, bindings);
            let field = $2[0];
            let bindings$1 = $2[1];
            let $3 = $binding.mono(level$1, bindings$1);
            let rest = $3[0];
            let bindings$2 = $3[1];
            let type_$1 = new $t.RowExtend(required, field, rest);
            return new Ok(
              [
                field,
                rest,
                $dict.insert(bindings$2, i, new $binding.Bound(type_$1)),
              ],
            );
          }
        }
      } else {
        throw makeError(
          "panic",
          FILEPATH,
          "eyg/analysis/type_/binding/unify",
          194,
          "rewrite_row",
          "missing row binding",
          {}
        )
      }
    } else if (type_ instanceof $t.Empty) {
      return new Error([new $error.MissingRow(required), bindings]);
    } else if (type_ instanceof $t.RowExtend) {
      let l = type_[0];
      if (l === required) {
        let field = type_[1];
        let rest = type_[2];
        return new Ok([field, rest, bindings]);
      } else {
        let l$1 = type_[0];
        let other_field = type_[1];
        let rest$1 = type_[2];
        return try$(
          rewrite_row(required, rest$1, level, bindings, check),
          (_use0) => {
            let field$1 = _use0[0];
            let new_tail = _use0[1];
            let bindings$1 = _use0[2];
            let rest$2 = new $t.RowExtend(l$1, other_field, new_tail);
            return new Ok([field$1, rest$2, bindings$1]);
          },
        );
      }
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "eyg/analysis/type_/binding/unify",
        197,
        "rewrite_row",
        "bad row",
        {}
      )
    }
  }
}

function do_occurs_and_levels(loop$i, loop$level, loop$types, loop$bindings) {
  while (true) {
    let i = loop$i;
    let level = loop$level;
    let types = loop$types;
    let bindings = loop$bindings;
    if (types instanceof $Empty) {
      return new Ok(bindings);
    } else {
      let type_ = types.head;
      let types$1 = types.tail;
      if (type_ instanceof $t.Var) {
        let j = type_.key;
        if (i === j) {
          return new Error([$error.Reason$Recursive$const, bindings]);
        } else {
          let j$1 = type_.key;
          let $ = $dict.get(bindings, j$1);
          let binding;
          if ($ instanceof Ok) {
            binding = $[0];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "eyg/analysis/type_/binding/unify",
              119,
              "do_occurs_and_levels",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $,
                start: 4518,
                end: 4564,
                pattern_start: 4529,
                pattern_end: 4540
              }
            )
          }
          if (binding instanceof $binding.Bound) {
            let type_$1 = binding[0];
            loop$i = i;
            loop$level = level;
            loop$types = listPrepend(type_$1, types$1);
            loop$bindings = bindings;
          } else {
            let l = binding.level;
            let l$1 = $int.min(l, level);
            let bindings$1 = $dict.insert(
              bindings,
              j$1,
              new $binding.Unbound(l$1),
            );
            loop$i = i;
            loop$level = level;
            loop$types = types$1;
            loop$bindings = bindings$1;
          }
        }
      } else if (type_ instanceof $t.Fun) {
        let arg = type_[0];
        let eff = type_[1];
        let ret = type_[2];
        let types$2 = listPrepend(
          arg,
          listPrepend(eff, listPrepend(ret, types$1)),
        );
        loop$i = i;
        loop$level = level;
        loop$types = types$2;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Binary) {
        loop$i = i;
        loop$level = level;
        loop$types = types$1;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Integer) {
        loop$i = i;
        loop$level = level;
        loop$types = types$1;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.String) {
        loop$i = i;
        loop$level = level;
        loop$types = types$1;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.List) {
        let el = type_[0];
        loop$i = i;
        loop$level = level;
        loop$types = listPrepend(el, types$1);
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Record) {
        let row = type_[0];
        loop$i = i;
        loop$level = level;
        loop$types = listPrepend(row, types$1);
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Union) {
        let row = type_[0];
        loop$i = i;
        loop$level = level;
        loop$types = listPrepend(row, types$1);
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Empty) {
        loop$i = i;
        loop$level = level;
        loop$types = types$1;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.RowExtend) {
        let field = type_[1];
        let rest = type_[2];
        let types$2 = listPrepend(field, listPrepend(rest, types$1));
        loop$i = i;
        loop$level = level;
        loop$types = types$2;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.EffectExtend) {
        let rest = type_[2];
        let lift = type_[1][0];
        let reply = type_[1][1];
        let types$2 = listPrepend(
          lift,
          listPrepend(reply, listPrepend(rest, types$1)),
        );
        loop$i = i;
        loop$level = level;
        loop$types = types$2;
        loop$bindings = bindings;
      } else if (type_ instanceof $t.Never) {
        loop$i = i;
        loop$level = level;
        loop$types = types$1;
        loop$bindings = bindings;
      } else {
        let inner = type_[0];
        loop$i = i;
        loop$level = level;
        loop$types = listPrepend(inner, types$1);
        loop$bindings = bindings;
      }
    }
  }
}

function find(type_, bindings) {
  if (type_ instanceof $t.Var) {
    let i = type_.key;
    return $dict.get(bindings, i);
  } else {
    return new Error(undefined);
  }
}

function do_unify(loop$ts, loop$level, loop$bindings) {
  while (true) {
    let ts = loop$ts;
    let level = loop$level;
    let bindings = loop$bindings;
    if (ts instanceof $Empty) {
      return new Ok(bindings);
    } else {
      let ts$1 = ts.tail;
      let t1 = ts.head[0];
      let t2 = ts.head[1];
      let $ = find(t1, bindings);
      let $1 = find(t2, bindings);
      if (t1 instanceof $t.Var) {
        if (t2 instanceof $t.Var) {
          let i = t1.key;
          let j = t2.key;
          if (i === j) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if ($ instanceof Ok) {
            let $2 = $[0];
            if ($2 instanceof $binding.Bound) {
              let t1$1 = $2[0];
              loop$ts = listPrepend([t1$1, t2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if ($1 instanceof Ok) {
              let $3 = $1[0];
              if ($3 instanceof $binding.Bound) {
                let t2$1 = $3[0];
                loop$ts = listPrepend([t1, t2$1], ts$1);
                loop$level = level;
                loop$bindings = bindings;
              } else {
                let other = t2;
                let i$1 = t1.key;
                let level$1 = $2.level;
                let $4 = do_occurs_and_levels(
                  i$1,
                  level$1,
                  listPrepend(other, $List$Empty$const),
                  bindings,
                );
                if ($4 instanceof Ok) {
                  let bindings$1 = $4[0];
                  let bindings$2 = $dict.insert(
                    bindings$1,
                    i$1,
                    new $binding.Bound(other),
                  );
                  loop$ts = ts$1;
                  loop$level = level$1;
                  loop$bindings = bindings$2;
                } else {
                  return $4;
                }
              }
            } else {
              let other = t2;
              let i$1 = t1.key;
              let level$1 = $2.level;
              let $3 = do_occurs_and_levels(
                i$1,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($3 instanceof Ok) {
                let bindings$1 = $3[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i$1,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $3;
              }
            }
          } else if ($1 instanceof Ok) {
            let $2 = $1[0];
            if ($2 instanceof $binding.Bound) {
              let t2$1 = $2[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else {
              let other = t1;
              let i$1 = t2.key;
              let level$1 = $2.level;
              let $3 = do_occurs_and_levels(
                i$1,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($3 instanceof Ok) {
                let bindings$1 = $3[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i$1,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $3;
              }
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.RowExtend) {
          if ($ instanceof Ok) {
            let $2 = $[0];
            if ($2 instanceof $binding.Bound) {
              let t1$1 = $2[0];
              loop$ts = listPrepend([t1$1, t2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if ($1 instanceof Ok) {
              let $3 = $1[0];
              if ($3 instanceof $binding.Bound) {
                let t2$1 = $3[0];
                loop$ts = listPrepend([t1, t2$1], ts$1);
                loop$level = level;
                loop$bindings = bindings;
              } else {
                let other = t2;
                let i = t1.key;
                let level$1 = $2.level;
                let $4 = do_occurs_and_levels(
                  i,
                  level$1,
                  listPrepend(other, $List$Empty$const),
                  bindings,
                );
                if ($4 instanceof Ok) {
                  let bindings$1 = $4[0];
                  let bindings$2 = $dict.insert(
                    bindings$1,
                    i,
                    new $binding.Bound(other),
                  );
                  loop$ts = ts$1;
                  loop$level = level$1;
                  loop$bindings = bindings$2;
                } else {
                  return $4;
                }
              }
            } else {
              let other = t2;
              let i = t1.key;
              let level$1 = $2.level;
              let $3 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($3 instanceof Ok) {
                let bindings$1 = $3[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $3;
              }
            }
          } else if ($1 instanceof Ok) {
            let $2 = $1[0];
            if ($2 instanceof $binding.Bound) {
              let t2$1 = $2[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $3 = rewrite_row(l1, other, level, bindings, rest1);
              if ($3 instanceof Ok) {
                let field2 = $3[0][0];
                let rest2 = $3[0][1];
                let bindings$1 = $3[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $3;
              }
            }
          } else {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $2 = rewrite_row(l1, other, level, bindings, rest1);
            if ($2 instanceof Ok) {
              let field2 = $2[0][0];
              let rest2 = $2[0][1];
              let bindings$1 = $2[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $2;
            }
          }
        } else if (t2 instanceof $t.EffectExtend) {
          if ($ instanceof Ok) {
            let $2 = $[0];
            if ($2 instanceof $binding.Bound) {
              let t1$1 = $2[0];
              loop$ts = listPrepend([t1$1, t2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if ($1 instanceof Ok) {
              let $3 = $1[0];
              if ($3 instanceof $binding.Bound) {
                let t2$1 = $3[0];
                loop$ts = listPrepend([t1, t2$1], ts$1);
                loop$level = level;
                loop$bindings = bindings;
              } else {
                let other = t2;
                let i = t1.key;
                let level$1 = $2.level;
                let $4 = do_occurs_and_levels(
                  i,
                  level$1,
                  listPrepend(other, $List$Empty$const),
                  bindings,
                );
                if ($4 instanceof Ok) {
                  let bindings$1 = $4[0];
                  let bindings$2 = $dict.insert(
                    bindings$1,
                    i,
                    new $binding.Bound(other),
                  );
                  loop$ts = ts$1;
                  loop$level = level$1;
                  loop$bindings = bindings$2;
                } else {
                  return $4;
                }
              }
            } else {
              let other = t2;
              let i = t1.key;
              let level$1 = $2.level;
              let $3 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($3 instanceof Ok) {
                let bindings$1 = $3[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $3;
              }
            }
          } else if ($1 instanceof Ok) {
            let $2 = $1[0];
            if ($2 instanceof $binding.Bound) {
              let t2$1 = $2[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $3 = rewrite_effect(l1, other, level, bindings, r1);
              if ($3 instanceof Ok) {
                let r2 = $3[0][1];
                let bindings$1 = $3[0][2];
                let lift2 = $3[0][0][0];
                let reply2 = $3[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $3;
              }
            }
          } else {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $2 = rewrite_effect(l1, other, level, bindings, r1);
            if ($2 instanceof Ok) {
              let r2 = $2[0][1];
              let bindings$1 = $2[0][2];
              let lift2 = $2[0][0][0];
              let reply2 = $2[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $2;
            }
          }
        } else if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else {
              let other = t2;
              let i = t1.key;
              let level$1 = $2.level;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            }
          } else {
            let other = t2;
            let i = t1.key;
            let level$1 = $2.level;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Fun) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Fun) {
              let arg1 = t1[0];
              let eff1 = t1[1];
              let ret1 = t1[2];
              let arg2 = t2[0];
              let eff2 = t2[1];
              let ret2 = t2[2];
              let ts$2 = listPrepend(
                [arg1, arg2],
                listPrepend([eff1, eff2], listPrepend([ret1, ret2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Fun) {
            let arg1 = t1[0];
            let eff1 = t1[1];
            let ret1 = t1[2];
            let arg2 = t2[0];
            let eff2 = t2[1];
            let ret2 = t2[2];
            let ts$2 = listPrepend(
              [arg1, arg2],
              listPrepend([eff1, eff2], listPrepend([ret1, ret2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Fun) {
            let arg1 = t1[0];
            let eff1 = t1[1];
            let ret1 = t1[2];
            let arg2 = t2[0];
            let eff2 = t2[1];
            let ret2 = t2[2];
            let ts$2 = listPrepend(
              [arg1, arg2],
              listPrepend([eff1, eff2], listPrepend([ret1, ret2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Fun) {
          let arg1 = t1[0];
          let eff1 = t1[1];
          let ret1 = t1[2];
          let arg2 = t2[0];
          let eff2 = t2[1];
          let ret2 = t2[2];
          let ts$2 = listPrepend(
            [arg1, arg2],
            listPrepend([eff1, eff2], listPrepend([ret1, ret2], ts$1)),
          );
          loop$ts = ts$2;
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Binary) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Binary) {
              loop$ts = ts$1;
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Binary) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Binary) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Binary) {
          loop$ts = ts$1;
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Integer) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Integer) {
              loop$ts = ts$1;
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Integer) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Integer) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Integer) {
          loop$ts = ts$1;
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.String) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.String) {
              loop$ts = ts$1;
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.String) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.String) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.String) {
          loop$ts = ts$1;
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.List) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.List) {
              let el1 = t1[0];
              let el2 = t2[0];
              loop$ts = listPrepend([el1, el2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.List) {
            let el1 = t1[0];
            let el2 = t2[0];
            loop$ts = listPrepend([el1, el2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.List) {
            let el1 = t1[0];
            let el2 = t2[0];
            loop$ts = listPrepend([el1, el2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.List) {
          let el1 = t1[0];
          let el2 = t2[0];
          loop$ts = listPrepend([el1, el2], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Record) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Record) {
              let rows1 = t1[0];
              let rows2 = t2[0];
              loop$ts = listPrepend([rows1, rows2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Record) {
            let rows1 = t1[0];
            let rows2 = t2[0];
            loop$ts = listPrepend([rows1, rows2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Record) {
            let rows1 = t1[0];
            let rows2 = t2[0];
            loop$ts = listPrepend([rows1, rows2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Record) {
          let rows1 = t1[0];
          let rows2 = t2[0];
          loop$ts = listPrepend([rows1, rows2], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Union) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Union) {
              let rows1 = t1[0];
              let rows2 = t2[0];
              loop$ts = listPrepend([rows1, rows2], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Union) {
            let rows1 = t1[0];
            let rows2 = t2[0];
            loop$ts = listPrepend([rows1, rows2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Union) {
            let rows1 = t1[0];
            let rows2 = t2[0];
            loop$ts = listPrepend([rows1, rows2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Union) {
          let rows1 = t1[0];
          let rows2 = t2[0];
          loop$ts = listPrepend([rows1, rows2], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.Empty) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Empty) {
              loop$ts = ts$1;
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.Empty) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Empty) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.Empty) {
          loop$ts = ts$1;
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t1 instanceof $t.RowExtend) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.RowExtend) {
              let other = t2;
              let l1 = t1[0];
              let field1 = t1[1];
              let rest1 = t1[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t2;
              let l1 = t1[0];
              let field1 = t1[1];
              let rest1 = t1[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              let other = t2;
              let l1 = t1[0];
              let field1 = t1[1];
              let rest1 = t1[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            }
          } else {
            let other = t2;
            let l1 = t1[0];
            let field1 = t1[1];
            let rest1 = t1[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t2;
            let l1 = t1[0];
            let field1 = t1[1];
            let rest1 = t1[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t2;
            let l1 = t1[0];
            let field1 = t1[1];
            let rest1 = t1[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            let other = t2;
            let l1 = t1[0];
            let field1 = t1[1];
            let rest1 = t1[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          }
        } else {
          let other = t2;
          let l1 = t1[0];
          let field1 = t1[1];
          let rest1 = t1[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        }
      } else if (t1 instanceof $t.EffectExtend) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t2;
              let l1 = t1[0];
              let r1 = t1[2];
              let lift1 = t1[1][0];
              let reply1 = t1[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else {
              let other = t2;
              let l1 = t1[0];
              let r1 = t1[2];
              let lift1 = t1[1][0];
              let reply1 = t1[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t2;
            let l1 = t1[0];
            let r1 = t1[2];
            let lift1 = t1[1][0];
            let reply1 = t1[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            let other = t2;
            let l1 = t1[0];
            let r1 = t1[2];
            let lift1 = t1[1][0];
            let reply1 = t1[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t2;
            let l1 = t1[0];
            let r1 = t1[2];
            let lift1 = t1[1][0];
            let reply1 = t1[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else {
            let other = t2;
            let l1 = t1[0];
            let r1 = t1[2];
            let lift1 = t1[1][0];
            let reply1 = t1[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          }
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t2;
          let l1 = t1[0];
          let r1 = t1[2];
          let lift1 = t1[1][0];
          let reply1 = t1[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else {
          let other = t2;
          let l1 = t1[0];
          let r1 = t1[2];
          let lift1 = t1[1][0];
          let reply1 = t1[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        }
      } else if (t1 instanceof $t.Never) {
        if ($ instanceof Ok) {
          let $2 = $[0];
          if ($2 instanceof $binding.Bound) {
            let t1$1 = $2[0];
            loop$ts = listPrepend([t1$1, t2], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if ($1 instanceof Ok) {
            let $3 = $1[0];
            if ($3 instanceof $binding.Bound) {
              let t2$1 = $3[0];
              loop$ts = listPrepend([t1, t2$1], ts$1);
              loop$level = level;
              loop$bindings = bindings;
            } else if (t2 instanceof $t.Var) {
              let other = t1;
              let level$1 = $3.level;
              let i = t2.key;
              let $4 = do_occurs_and_levels(
                i,
                level$1,
                listPrepend(other, $List$Empty$const),
                bindings,
              );
              if ($4 instanceof Ok) {
                let bindings$1 = $4[0];
                let bindings$2 = $dict.insert(
                  bindings$1,
                  i,
                  new $binding.Bound(other),
                );
                loop$ts = ts$1;
                loop$level = level$1;
                loop$bindings = bindings$2;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.RowExtend) {
              let other = t1;
              let l1 = t2[0];
              let field1 = t2[1];
              let rest1 = t2[2];
              let $4 = rewrite_row(l1, other, level, bindings, rest1);
              if ($4 instanceof Ok) {
                let field2 = $4[0][0];
                let rest2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let ts$2 = listPrepend(
                  [field1, field2],
                  listPrepend([rest1, rest2], ts$1),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.EffectExtend) {
              let other = t1;
              let l1 = t2[0];
              let r1 = t2[2];
              let lift1 = t2[1][0];
              let reply1 = t2[1][1];
              let $4 = rewrite_effect(l1, other, level, bindings, r1);
              if ($4 instanceof Ok) {
                let r2 = $4[0][1];
                let bindings$1 = $4[0][2];
                let lift2 = $4[0][0][0];
                let reply2 = $4[0][0][1];
                let ts$2 = listPrepend(
                  [lift1, lift2],
                  listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
                );
                loop$ts = ts$2;
                loop$level = level;
                loop$bindings = bindings$1;
              } else {
                return $4;
              }
            } else if (t2 instanceof $t.Never) {
              loop$ts = ts$1;
              loop$level = level;
              loop$bindings = bindings;
            } else {
              return new Error([new $error.TypeMismatch(t1, t2), bindings]);
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Never) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if ($1 instanceof Ok) {
          let $2 = $1[0];
          if ($2 instanceof $binding.Bound) {
            let t2$1 = $2[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $2.level;
            let i = t2.key;
            let $3 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($3 instanceof Ok) {
              let bindings$1 = $3[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $3 = rewrite_row(l1, other, level, bindings, rest1);
            if ($3 instanceof Ok) {
              let field2 = $3[0][0];
              let rest2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $3 = rewrite_effect(l1, other, level, bindings, r1);
            if ($3 instanceof Ok) {
              let r2 = $3[0][1];
              let bindings$1 = $3[0][2];
              let lift2 = $3[0][0][0];
              let reply2 = $3[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $3;
            }
          } else if (t2 instanceof $t.Never) {
            loop$ts = ts$1;
            loop$level = level;
            loop$bindings = bindings;
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $2 = rewrite_row(l1, other, level, bindings, rest1);
          if ($2 instanceof Ok) {
            let field2 = $2[0][0];
            let rest2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $2 = rewrite_effect(l1, other, level, bindings, r1);
          if ($2 instanceof Ok) {
            let r2 = $2[0][1];
            let bindings$1 = $2[0][2];
            let lift2 = $2[0][0][0];
            let reply2 = $2[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $2;
          }
        } else if (t2 instanceof $t.Never) {
          loop$ts = ts$1;
          loop$level = level;
          loop$bindings = bindings;
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if ($ instanceof Ok) {
        let $2 = $[0];
        if ($2 instanceof $binding.Bound) {
          let t1$1 = $2[0];
          loop$ts = listPrepend([t1$1, t2], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else if ($1 instanceof Ok) {
          let $3 = $1[0];
          if ($3 instanceof $binding.Bound) {
            let t2$1 = $3[0];
            loop$ts = listPrepend([t1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else if (t2 instanceof $t.Var) {
            let other = t1;
            let level$1 = $3.level;
            let i = t2.key;
            let $4 = do_occurs_and_levels(
              i,
              level$1,
              listPrepend(other, $List$Empty$const),
              bindings,
            );
            if ($4 instanceof Ok) {
              let bindings$1 = $4[0];
              let bindings$2 = $dict.insert(
                bindings$1,
                i,
                new $binding.Bound(other),
              );
              loop$ts = ts$1;
              loop$level = level$1;
              loop$bindings = bindings$2;
            } else {
              return $4;
            }
          } else if (t2 instanceof $t.RowExtend) {
            let other = t1;
            let l1 = t2[0];
            let field1 = t2[1];
            let rest1 = t2[2];
            let $4 = rewrite_row(l1, other, level, bindings, rest1);
            if ($4 instanceof Ok) {
              let field2 = $4[0][0];
              let rest2 = $4[0][1];
              let bindings$1 = $4[0][2];
              let ts$2 = listPrepend(
                [field1, field2],
                listPrepend([rest1, rest2], ts$1),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $4;
            }
          } else if (t2 instanceof $t.EffectExtend) {
            let other = t1;
            let l1 = t2[0];
            let r1 = t2[2];
            let lift1 = t2[1][0];
            let reply1 = t2[1][1];
            let $4 = rewrite_effect(l1, other, level, bindings, r1);
            if ($4 instanceof Ok) {
              let r2 = $4[0][1];
              let bindings$1 = $4[0][2];
              let lift2 = $4[0][0][0];
              let reply2 = $4[0][0][1];
              let ts$2 = listPrepend(
                [lift1, lift2],
                listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
              );
              loop$ts = ts$2;
              loop$level = level;
              loop$bindings = bindings$1;
            } else {
              return $4;
            }
          } else if (t2 instanceof $t.Promise) {
            let t1$1 = t1[0];
            let t2$1 = t2[0];
            loop$ts = listPrepend([t1$1, t2$1], ts$1);
            loop$level = level;
            loop$bindings = bindings;
          } else {
            return new Error([new $error.TypeMismatch(t1, t2), bindings]);
          }
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $3 = rewrite_row(l1, other, level, bindings, rest1);
          if ($3 instanceof Ok) {
            let field2 = $3[0][0];
            let rest2 = $3[0][1];
            let bindings$1 = $3[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $3;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $3 = rewrite_effect(l1, other, level, bindings, r1);
          if ($3 instanceof Ok) {
            let r2 = $3[0][1];
            let bindings$1 = $3[0][2];
            let lift2 = $3[0][0][0];
            let reply2 = $3[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $3;
          }
        } else if (t2 instanceof $t.Promise) {
          let t1$1 = t1[0];
          let t2$1 = t2[0];
          loop$ts = listPrepend([t1$1, t2$1], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if ($1 instanceof Ok) {
        let $2 = $1[0];
        if ($2 instanceof $binding.Bound) {
          let t2$1 = $2[0];
          loop$ts = listPrepend([t1, t2$1], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else if (t2 instanceof $t.Var) {
          let other = t1;
          let level$1 = $2.level;
          let i = t2.key;
          let $3 = do_occurs_and_levels(
            i,
            level$1,
            listPrepend(other, $List$Empty$const),
            bindings,
          );
          if ($3 instanceof Ok) {
            let bindings$1 = $3[0];
            let bindings$2 = $dict.insert(
              bindings$1,
              i,
              new $binding.Bound(other),
            );
            loop$ts = ts$1;
            loop$level = level$1;
            loop$bindings = bindings$2;
          } else {
            return $3;
          }
        } else if (t2 instanceof $t.RowExtend) {
          let other = t1;
          let l1 = t2[0];
          let field1 = t2[1];
          let rest1 = t2[2];
          let $3 = rewrite_row(l1, other, level, bindings, rest1);
          if ($3 instanceof Ok) {
            let field2 = $3[0][0];
            let rest2 = $3[0][1];
            let bindings$1 = $3[0][2];
            let ts$2 = listPrepend(
              [field1, field2],
              listPrepend([rest1, rest2], ts$1),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $3;
          }
        } else if (t2 instanceof $t.EffectExtend) {
          let other = t1;
          let l1 = t2[0];
          let r1 = t2[2];
          let lift1 = t2[1][0];
          let reply1 = t2[1][1];
          let $3 = rewrite_effect(l1, other, level, bindings, r1);
          if ($3 instanceof Ok) {
            let r2 = $3[0][1];
            let bindings$1 = $3[0][2];
            let lift2 = $3[0][0][0];
            let reply2 = $3[0][0][1];
            let ts$2 = listPrepend(
              [lift1, lift2],
              listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
            );
            loop$ts = ts$2;
            loop$level = level;
            loop$bindings = bindings$1;
          } else {
            return $3;
          }
        } else if (t2 instanceof $t.Promise) {
          let t1$1 = t1[0];
          let t2$1 = t2[0];
          loop$ts = listPrepend([t1$1, t2$1], ts$1);
          loop$level = level;
          loop$bindings = bindings;
        } else {
          return new Error([new $error.TypeMismatch(t1, t2), bindings]);
        }
      } else if (t2 instanceof $t.RowExtend) {
        let other = t1;
        let l1 = t2[0];
        let field1 = t2[1];
        let rest1 = t2[2];
        let $2 = rewrite_row(l1, other, level, bindings, rest1);
        if ($2 instanceof Ok) {
          let field2 = $2[0][0];
          let rest2 = $2[0][1];
          let bindings$1 = $2[0][2];
          let ts$2 = listPrepend(
            [field1, field2],
            listPrepend([rest1, rest2], ts$1),
          );
          loop$ts = ts$2;
          loop$level = level;
          loop$bindings = bindings$1;
        } else {
          return $2;
        }
      } else if (t2 instanceof $t.EffectExtend) {
        let other = t1;
        let l1 = t2[0];
        let r1 = t2[2];
        let lift1 = t2[1][0];
        let reply1 = t2[1][1];
        let $2 = rewrite_effect(l1, other, level, bindings, r1);
        if ($2 instanceof Ok) {
          let r2 = $2[0][1];
          let bindings$1 = $2[0][2];
          let lift2 = $2[0][0][0];
          let reply2 = $2[0][0][1];
          let ts$2 = listPrepend(
            [lift1, lift2],
            listPrepend([reply1, reply2], listPrepend([r1, r2], ts$1)),
          );
          loop$ts = ts$2;
          loop$level = level;
          loop$bindings = bindings$1;
        } else {
          return $2;
        }
      } else if (t2 instanceof $t.Promise) {
        let t1$1 = t1[0];
        let t2$1 = t2[0];
        loop$ts = listPrepend([t1$1, t2$1], ts$1);
        loop$level = level;
        loop$bindings = bindings;
      } else {
        return new Error([new $error.TypeMismatch(t1, t2), bindings]);
      }
    }
  }
}

export function unify_with_bindings(t1, t2, level, bindings) {
  let $ = do_unify(listPrepend([t1, t2], $List$Empty$const), level, bindings);
  if ($ instanceof Error) {
    let $1 = $[0][0];
    if (
      $1 instanceof $error.TypeMismatch &&
      $1[0] instanceof $t.Var &&
      $1[1] instanceof $t.Var
    ) {
      let bindings$1 = $[0][1];
      return new Error(
        [
          new $error.TypeMismatch(
            $binding.resolve(t1, bindings$1),
            $binding.resolve(t2, bindings$1),
          ),
          bindings$1,
        ],
      );
    } else {
      return $;
    }
  } else {
    return $;
  }
}

export function unify(t1, t2, level, bindings) {
  let _pipe = unify_with_bindings(t1, t2, level, bindings);
  return $result.map_error(_pipe, (failure) => { return failure[0]; });
}
