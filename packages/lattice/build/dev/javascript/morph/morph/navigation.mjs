import * as $stdlib$dict from "../../gleam_stdlib/gleam/dict.mjs";
import * as $io from "../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import * as $non_empty_list from "../../non_empty_list/non_empty_list.mjs";
import { NonEmptyList } from "../../non_empty_list/non_empty_list.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  NonEmpty as $NonEmpty,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
  isEqual,
  bitArraySlice,
  bitArraySliceToInt,
  BitArray as $BitArray,
  List as $List,
  UtfCodepoint as $UtfCodepoint,
} from "../gleam.mjs";
import * as $e from "../morph/editable.mjs";
import * as $p from "../morph/projection.mjs";

const FILEPATH = "src/morph/navigation.gleam";

function do_first(loop$projection) {
  while (true) {
    let projection = loop$projection;
    let $ = projection[0];
    if ($ instanceof $p.Exp) {
      let zoom = projection[1];
      let exp = $[0];
      let $1 = $p.do_focus_at(exp, listPrepend(0, $List$Empty$const), zoom);
      if ($1 instanceof Ok) {
        let projection$1 = $1[0];
        loop$projection = projection$1;
      } else {
        return projection;
      }
    } else if ($ instanceof $p.Assign) {
      let $1 = $.focus;
      if ($1 instanceof $p.AssignStatement) {
        let zoom = projection[1];
        let value = $.value;
        let pre = $.pre;
        let post = $.post;
        let tail = $.tail;
        let p = $1[0];
        return [
          new $p.Assign(new $p.AssignPattern(p), value, pre, post, tail),
          zoom,
        ];
      } else {
        return projection;
      }
    } else if ($ instanceof $p.FnParam) {
      let $1 = $.pattern;
      if ($1 instanceof $p.AssignPattern) {
        let $2 = $1[0];
        if ($2 instanceof $e.Destructure) {
          let zoom = projection[1];
          let pre = $.pre;
          let post = $.post;
          let body = $.body;
          let ppost = $2[0].rest;
          let l = $2[0].first[0];
          let b = $2[0].first[1];
          return [
            new $p.FnParam(
              new $p.AssignField(l, b, $List$Empty$const, ppost),
              pre,
              post,
              body,
            ),
            zoom,
          ];
        } else {
          return projection;
        }
      } else {
        return projection;
      }
    } else {
      return projection;
    }
  }
}

function do_last(loop$projection) {
  while (true) {
    let projection = loop$projection;
    let focus = projection[0];
    let zoom = projection[1];
    if (focus instanceof $p.Exp) {
      let exp = focus[0];
      if (exp instanceof $e.Variable) {
        return projection;
      } else if (exp instanceof $e.Block) {
        let assigns = exp[0];
        let then$ = exp[1];
        loop$projection = [
          new $p.Exp(then$),
          listPrepend(new $p.BlockTail(assigns), zoom),
        ];
      } else if (exp instanceof $e.Call) {
        let func = exp[0];
        let args = exp[1];
        let $ = $list.reverse(args);
        let arg;
        let pre;
        if ($ instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            44,
            "do_last",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $,
              start: 1125,
              end: 1169,
              pattern_start: 1136,
              pattern_end: 1148
            }
          )
        } else {
          arg = $.head;
          pre = $.tail;
        }
        loop$projection = [
          new $p.Exp(arg),
          listPrepend(new $p.CallArg(func, pre, $List$Empty$const), zoom),
        ];
      } else if (exp instanceof $e.Function) {
        let params = exp[0];
        let body = exp[1];
        loop$projection = [
          new $p.Exp(body),
          listPrepend(new $p.Body(params), zoom),
        ];
      } else if (exp instanceof $e.Vacant) {
        return projection;
      } else if (exp instanceof $e.Integer) {
        return projection;
      } else if (exp instanceof $e.Binary) {
        return projection;
      } else if (exp instanceof $e.String) {
        return projection;
      } else if (exp instanceof $e.List) {
        let $ = exp[1];
        if ($ instanceof Some) {
          let items = exp[0];
          let tail = $[0];
          loop$projection = [
            new $p.Exp(tail),
            listPrepend(new $p.ListTail($list.reverse(items)), zoom),
          ];
        } else {
          let items = exp[0];
          let $1 = $list.reverse(items);
          if ($1 instanceof $Empty) {
            return projection;
          } else {
            let item = $1.head;
            let pre = $1.tail;
            loop$projection = [
              new $p.Exp(item),
              listPrepend(
                new $p.ListItem(pre, $List$Empty$const, Option$None$const),
                zoom,
              ),
            ];
          }
        }
      } else if (exp instanceof $e.Record) {
        let $ = exp[1];
        if ($ instanceof Some) {
          let fields = exp[0];
          let original = $[0];
          loop$projection = [
            new $p.Exp(original),
            listPrepend(new $p.OverwriteTail($list.reverse(fields)), zoom),
          ];
        } else {
          let fields = exp[0];
          let $1 = $list.reverse(fields);
          if ($1 instanceof $Empty) {
            return projection;
          } else {
            let pre = $1.tail;
            let l = $1.head[0];
            let value = $1.head[1];
            loop$projection = [
              new $p.Exp(value),
              listPrepend(
                new $p.RecordValue(
                  l,
                  pre,
                  $List$Empty$const,
                  $p.WithLabel$Record$const,
                ),
                zoom,
              ),
            ];
          }
        }
      } else if (exp instanceof $e.Select) {
        let from = exp[0];
        let label = exp[1];
        return [new $p.Select(label, from), zoom];
      } else if (exp instanceof $e.Tag) {
        return projection;
      } else if (exp instanceof $e.Case) {
        let $ = exp.otherwise;
        if ($ instanceof Some) {
          let top = exp.top;
          let matches = exp.matches;
          let otherwise = $[0];
          loop$projection = [
            new $p.Exp(otherwise),
            listPrepend(new $p.CaseTail(top, matches), zoom),
          ];
        } else {
          let top = exp.top;
          let matches = exp.matches;
          let $1 = $list.reverse(matches);
          if ($1 instanceof $Empty) {
            return projection;
          } else {
            let pre = $1.tail;
            let l = $1.head[0];
            let branch = $1.head[1];
            loop$projection = [
              new $p.Exp(branch),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  l,
                  pre,
                  $List$Empty$const,
                  Option$None$const,
                ),
                zoom,
              ),
            ];
          }
        }
      } else if (exp instanceof $e.Perform) {
        return projection;
      } else if (exp instanceof $e.Deep) {
        return projection;
      } else if (exp instanceof $e.Builtin) {
        return projection;
      } else {
        return projection;
      }
    } else if (focus instanceof $p.Assign) {
      let $ = focus.focus;
      if ($ instanceof $p.AssignStatement) {
        let value = focus.value;
        let pre = focus.pre;
        let post = focus.post;
        let tail = focus.tail;
        let p = $[0];
        return [
          new $p.Assign(new $p.AssignPattern(p), value, pre, post, tail),
          zoom,
        ];
      } else {
        let focus$1 = focus;
        return [focus$1, zoom];
      }
    } else {
      let focus$1 = focus;
      return [focus$1, zoom];
    }
  }
}

function pattern_next(pattern) {
  if (pattern instanceof $p.AssignStatement) {
    let $ = pattern[0];
    if ($ instanceof $e.Destructure) {
      let post = $[0].rest;
      let field = $[0].first[0];
      let var$ = $[0].first[1];
      return new Ok(new $p.AssignField(field, var$, $List$Empty$const, post));
    } else {
      return new Error(undefined);
    }
  } else if (pattern instanceof $p.AssignPattern) {
    let $ = pattern[0];
    if ($ instanceof $e.Destructure) {
      let post = $[0].rest;
      let field = $[0].first[0];
      let var$ = $[0].first[1];
      return new Ok(new $p.AssignField(field, var$, $List$Empty$const, post));
    } else {
      return new Error(undefined);
    }
  } else if (pattern instanceof $p.AssignField) {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(new $p.AssignBind(field, var$, pre, post));
  } else {
    let $ = pattern.post;
    if ($ instanceof $Empty) {
      return new Error(undefined);
    } else {
      let field = pattern.field;
      let var$ = pattern.var;
      let pre = pattern.pre;
      let next$1 = $.head;
      let post = $.tail;
      return new Ok(
        new $p.AssignField(
          next$1[0],
          next$1[1],
          listPrepend([field, var$], pre),
          post,
        ),
      );
    }
  }
}

function pattern_previous(pattern) {
  if (pattern instanceof $p.AssignStatement) {
    let $ = pattern[0];
    if ($ instanceof $e.Destructure) {
      let parts = $[0];
      let $1 = $non_empty_list.reverse(parts);
      let field;
      let var$;
      let pre;
      pre = $1.rest;
      field = $1.first[0];
      var$ = $1.first[1];
      return new Ok(new $p.AssignField(field, var$, pre, $List$Empty$const));
    } else {
      return new Error(undefined);
    }
  } else if (pattern instanceof $p.AssignPattern) {
    let $ = pattern[0];
    if ($ instanceof $e.Destructure) {
      let parts = $[0];
      let $1 = $non_empty_list.reverse(parts);
      let field;
      let var$;
      let pre;
      pre = $1.rest;
      field = $1.first[0];
      var$ = $1.first[1];
      return new Ok(new $p.AssignField(field, var$, pre, $List$Empty$const));
    } else {
      return new Error(undefined);
    }
  } else if (pattern instanceof $p.AssignField) {
    let $ = pattern.pre;
    if ($ instanceof $Empty) {
      return new Error(undefined);
    } else {
      let field = pattern.field;
      let var$ = pattern.var;
      let post = pattern.post;
      let next$1 = $.head;
      let pre = $.tail;
      return new Ok(
        new $p.AssignBind(
          next$1[0],
          next$1[1],
          pre,
          listPrepend([field, var$], post),
        ),
      );
    }
  } else {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(new $p.AssignField(field, var$, pre, post));
  }
}

function pattern_first(pattern) {
  if (pattern instanceof $e.Bind) {
    return new $p.AssignPattern(pattern);
  } else {
    let post = pattern[0].rest;
    let label = pattern[0].first[0];
    let var$ = pattern[0].first[1];
    return new $p.AssignField(label, var$, $List$Empty$const, post);
  }
}

function pattern_last(pattern) {
  if (pattern instanceof $e.Bind) {
    return new $p.AssignPattern(pattern);
  } else {
    let bindings = pattern[0];
    let $ = $non_empty_list.reverse(bindings);
    let label;
    let var$;
    let pre;
    pre = $.rest;
    label = $.first[0];
    var$ = $.first[1];
    return new $p.AssignBind(label, var$, pre, $List$Empty$const);
  }
}

export function zoom_next(loop$exp, loop$zoom) {
  while (true) {
    let exp = loop$exp;
    let zoom = loop$zoom;
    if (zoom instanceof $Empty) {
      return do_first([new $p.Exp(exp), $List$Empty$const]);
    } else {
      let break$ = zoom.head;
      let rest = zoom.tail;
      if (break$ instanceof $p.BlockValue) {
        let $ = break$.post;
        if ($ instanceof $Empty) {
          let pattern = break$.pattern;
          let pre = break$.pre;
          let then$ = break$.then$;
          let assignments = $list.reverse(listPrepend([pattern, exp], pre));
          let zoom$1 = listPrepend(new $p.BlockTail(assignments), rest);
          return do_first([new $p.Exp(then$), zoom$1]);
        } else {
          let pattern = break$.pattern;
          let pre = break$.pre;
          let then$ = break$.then$;
          let next$1 = $.head;
          let post = $.tail;
          let pre$1 = listPrepend([pattern, exp], pre);
          let focus = pattern_first(next$1[0]);
          return [new $p.Assign(focus, next$1[1], pre$1, post, then$), rest];
        }
      } else if (break$ instanceof $p.BlockTail) {
        let assignments = break$.assignments;
        loop$exp = new $e.Block(assignments, exp, true);
        loop$zoom = rest;
      } else if (break$ instanceof $p.CallFn) {
        let $ = break$.args;
        if ($ instanceof $Empty) {
          loop$exp = new $e.Call(exp, $List$Empty$const);
          loop$zoom = rest;
        } else {
          let arg = $.head;
          let post = $.tail;
          return do_first(
            [
              new $p.Exp(arg),
              listPrepend(new $p.CallArg(exp, $List$Empty$const, post), rest),
            ],
          );
        }
      } else if (break$ instanceof $p.CallArg) {
        let $ = break$.post;
        if ($ instanceof $Empty) {
          let func = break$.func;
          let pre = break$.pre;
          loop$exp = new $e.Call(func, $list.reverse(listPrepend(exp, pre)));
          loop$zoom = rest;
        } else {
          let func = break$.func;
          let pre = break$.pre;
          let next$1 = $.head;
          let post = $.tail;
          return do_first(
            [
              new $p.Exp(next$1),
              listPrepend(
                new $p.CallArg(func, listPrepend(exp, pre), post),
                rest,
              ),
            ],
          );
        }
      } else if (break$ instanceof $p.Body) {
        let args = break$.args;
        loop$exp = new $e.Function(args, exp);
        loop$zoom = rest;
      } else if (break$ instanceof $p.ListItem) {
        let $ = break$.post;
        if ($ instanceof $Empty) {
          let $1 = break$.tail;
          if ($1 instanceof Some) {
            let pre = break$.pre;
            let tail = $1[0];
            let zoom$1 = listPrepend(
              new $p.ListTail(listPrepend(exp, pre)),
              rest,
            );
            return do_first([new $p.Exp(tail), zoom$1]);
          } else {
            let pre = break$.pre;
            let exp$1 = new $e.List(
              $list.reverse(listPrepend(exp, pre)),
              Option$None$const,
            );
            loop$exp = exp$1;
            loop$zoom = rest;
          }
        } else {
          let pre = break$.pre;
          let tail = break$.tail;
          let next$1 = $.head;
          let post = $.tail;
          let zoom$1 = listPrepend(
            new $p.ListItem(listPrepend(exp, pre), post, tail),
            rest,
          );
          return do_first([new $p.Exp(next$1), zoom$1]);
        }
      } else if (break$ instanceof $p.ListTail) {
        let pre = break$.items;
        let exp$1 = new $e.List($list.reverse(pre), new Some(exp));
        loop$exp = exp$1;
        loop$zoom = rest;
      } else if (break$ instanceof $p.RecordValue) {
        let $ = break$.post;
        if ($ instanceof $Empty) {
          let $1 = break$.for;
          if ($1 instanceof $p.Record) {
            let label = break$.label;
            let pre = break$.pre;
            let fields = $list.reverse(listPrepend([label, exp], pre));
            let exp$1 = new $e.Record(fields, Option$None$const);
            loop$exp = exp$1;
            loop$zoom = rest;
          } else {
            let label = break$.label;
            let pre = break$.pre;
            let original = $1.original;
            let zoom$1 = listPrepend(
              new $p.OverwriteTail(listPrepend([label, exp], pre)),
              rest,
            );
            return do_first([new $p.Exp(original), zoom$1]);
          }
        } else {
          let label = break$.label;
          let pre = break$.pre;
          let for$ = break$.for;
          let next$1 = $.head;
          let post = $.tail;
          let pre$1 = listPrepend([label, exp], pre);
          return [new $p.Label(next$1[0], next$1[1], pre$1, post, for$), rest];
        }
      } else if (break$ instanceof $p.SelectValue) {
        let label = break$.label;
        return [new $p.Select(label, exp), rest];
      } else if (break$ instanceof $p.OverwriteTail) {
        let fields = break$.fields;
        let exp$1 = new $e.Record($list.reverse(fields), new Some(exp));
        loop$exp = exp$1;
        loop$zoom = rest;
      } else if (break$ instanceof $p.CaseTop) {
        let $ = break$.branches;
        if ($ instanceof $Empty) {
          let $1 = break$.otherwise;
          if ($1 instanceof Some) {
            let otherwise = $1[0];
            let zoom$1 = listPrepend(
              new $p.CaseTail(exp, $List$Empty$const),
              rest,
            );
            return do_first([new $p.Exp(otherwise), zoom$1]);
          } else {
            let exp$1 = new $e.Case(exp, $List$Empty$const, Option$None$const);
            loop$exp = exp$1;
            loop$zoom = rest;
          }
        } else {
          let otherwise = break$.otherwise;
          let post = $.tail;
          let label = $.head[0];
          let branch = $.head[1];
          return [
            new $p.Match(exp, label, branch, $List$Empty$const, post, otherwise),
            rest,
          ];
        }
      } else if (break$ instanceof $p.CaseMatch) {
        let top = break$.top;
        let label = break$.label;
        let pre = break$.pre;
        let post = break$.post;
        let otherwise = break$.otherwise;
        let pre$1 = listPrepend([label, exp], pre);
        if (post instanceof $Empty) {
          if (otherwise instanceof Some) {
            let otherwise$1 = otherwise[0];
            let zoom$1 = listPrepend(
              new $p.CaseTail(top, $list.reverse(pre$1)),
              rest,
            );
            return do_first([new $p.Exp(otherwise$1), zoom$1]);
          } else {
            let exp$1 = new $e.Case(
              top,
              $list.reverse(pre$1),
              Option$None$const,
            );
            loop$exp = exp$1;
            loop$zoom = rest;
          }
        } else {
          let next$1 = post.head;
          let post$1 = post.tail;
          return [
            new $p.Match(top, next$1[0], next$1[1], pre$1, post$1, otherwise),
            rest,
          ];
        }
      } else {
        let top = break$.top;
        let matches = break$.branches;
        let exp$1 = new $e.Case(top, matches, new Some(exp));
        loop$exp = exp$1;
        loop$zoom = rest;
      }
    }
  }
}

export function first(exp) {
  return zoom_next(exp, $List$Empty$const);
}

export function zoom_previous(loop$exp, loop$zoom) {
  while (true) {
    let exp = loop$exp;
    let zoom = loop$zoom;
    if (zoom instanceof $Empty) {
      return do_last([new $p.Exp(exp), $List$Empty$const]);
    } else {
      let break$ = zoom.head;
      let rest = zoom.tail;
      if (break$ instanceof $p.BlockValue) {
        let pattern = break$.pattern;
        let pre = break$.pre;
        let post = break$.post;
        let then$ = break$.then$;
        return [
          new $p.Assign(pattern_last(pattern), exp, pre, post, then$),
          rest,
        ];
      } else if (break$ instanceof $p.BlockTail) {
        let assignments = break$.assignments;
        let $ = $list.reverse(assignments);
        if ($ instanceof $Empty) {
          loop$exp = new $e.Block($List$Empty$const, exp, true);
          loop$zoom = rest;
        } else {
          let pre = $.tail;
          let pattern = $.head[0];
          let value = $.head[1];
          return do_last(
            [
              new $p.Exp(value),
              listPrepend(
                new $p.BlockValue(pattern, pre, $List$Empty$const, exp),
                rest,
              ),
            ],
          );
        }
      } else if (break$ instanceof $p.CallFn) {
        let args = break$.args;
        loop$exp = new $e.Call(exp, args);
        loop$zoom = rest;
      } else if (break$ instanceof $p.CallArg) {
        let $ = break$.pre;
        if ($ instanceof $Empty) {
          let func = break$.func;
          let post = break$.post;
          return do_last(
            [
              new $p.Exp(func),
              listPrepend(new $p.CallFn(listPrepend(exp, post)), rest),
            ],
          );
        } else {
          let func = break$.func;
          let post = break$.post;
          let next$1 = $.head;
          let pre = $.tail;
          return do_last(
            [
              new $p.Exp(next$1),
              listPrepend(
                new $p.CallArg(func, pre, listPrepend(exp, post)),
                rest,
              ),
            ],
          );
        }
      } else if (break$ instanceof $p.Body) {
        let params = break$.args;
        let $ = $list.reverse(params);
        let pattern;
        let pre;
        if ($ instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            274,
            "zoom_previous",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $,
              start: 9322,
              end: 9372,
              pattern_start: 9333,
              pattern_end: 9349
            }
          )
        } else {
          pattern = $.head;
          pre = $.tail;
        }
        return [
          new $p.FnParam(pattern_last(pattern), pre, $List$Empty$const, exp),
          rest,
        ];
      } else if (break$ instanceof $p.ListItem) {
        let $ = break$.pre;
        if ($ instanceof $Empty) {
          let post = break$.post;
          let tail = break$.tail;
          let exp$1 = new $e.List(listPrepend(exp, post), tail);
          loop$exp = exp$1;
          loop$zoom = rest;
        } else {
          let post = break$.post;
          let tail = break$.tail;
          let next$1 = $.head;
          let pre = $.tail;
          let zoom$1 = listPrepend(
            new $p.ListItem(pre, listPrepend(exp, post), tail),
            rest,
          );
          return do_last([new $p.Exp(next$1), zoom$1]);
        }
      } else if (break$ instanceof $p.ListTail) {
        let pre = break$.items;
        if (pre instanceof $Empty) {
          let exp$1 = new $e.List($List$Empty$const, new Some(exp));
          loop$exp = exp$1;
          loop$zoom = rest;
        } else {
          let item = pre.head;
          let pre$1 = pre.tail;
          return do_last(
            [
              new $p.Exp(item),
              listPrepend(
                new $p.ListItem(pre$1, $List$Empty$const, new Some(exp)),
                rest,
              ),
            ],
          );
        }
      } else if (break$ instanceof $p.RecordValue) {
        let label = break$.label;
        let pre = break$.pre;
        let post = break$.post;
        let for$ = break$.for;
        return [new $p.Label(label, exp, pre, post, for$), rest];
      } else if (break$ instanceof $p.SelectValue) {
        let label = break$.label;
        loop$exp = new $e.Select(exp, label);
        loop$zoom = rest;
      } else if (break$ instanceof $p.OverwriteTail) {
        let fields = break$.fields;
        if (fields instanceof $Empty) {
          let exp$1 = new $e.Record($List$Empty$const, new Some(exp));
          loop$exp = exp$1;
          loop$zoom = rest;
        } else {
          let pre = fields.tail;
          let label = fields.head[0];
          let value = fields.head[1];
          return do_last(
            [
              new $p.Exp(value),
              listPrepend(
                new $p.RecordValue(
                  label,
                  pre,
                  $List$Empty$const,
                  new $p.Overwrite(exp),
                ),
                rest,
              ),
            ],
          );
        }
      } else if (break$ instanceof $p.CaseTop) {
        let matches = break$.branches;
        let otherwise = break$.otherwise;
        let exp$1 = new $e.Case(exp, matches, otherwise);
        loop$exp = exp$1;
        loop$zoom = rest;
      } else if (break$ instanceof $p.CaseMatch) {
        let top = break$.top;
        let label = break$.label;
        let pre = break$.pre;
        let post = break$.post;
        let otherwise = break$.otherwise;
        return [new $p.Match(top, label, exp, pre, post, otherwise), rest];
      } else {
        let top = break$.top;
        let matches = break$.branches;
        let $ = $list.reverse(matches);
        if ($ instanceof $Empty) {
          return [
            new $p.Exp(top),
            listPrepend(
              new $p.CaseTop($List$Empty$const, new Some(exp)),
              $List$Empty$const,
            ),
          ];
        } else {
          let pre = $.tail;
          let label = $.head[0];
          let branch = $.head[1];
          return do_last(
            [
              new $p.Exp(branch),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  label,
                  pre,
                  $List$Empty$const,
                  new Some(exp),
                ),
                rest,
              ),
            ],
          );
        }
      }
    }
  }
}

export function next(projection) {
  let $ = do_first(projection);
  let p = $;
  if (isEqual(p, projection)) {
    let $1 = p[0];
    if ($1 instanceof $p.Exp) {
      let zoom = p[1];
      let exp = $1[0];
      return zoom_next(exp, zoom);
    } else if ($1 instanceof $p.Assign) {
      let zoom = p[1];
      let focus = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let tail = $1.tail;
      let $2 = pattern_next(focus);
      if ($2 instanceof Ok) {
        let focus$1 = $2[0];
        return [new $p.Assign(focus$1, value, pre, post, tail), zoom];
      } else {
        let break$ = new $p.BlockValue(
          $p.assigned_pattern(focus),
          pre,
          post,
          tail,
        );
        let zoom$1 = listPrepend(break$, zoom);
        return do_first([new $p.Exp(value), zoom$1]);
      }
    } else if ($1 instanceof $p.FnParam) {
      let zoom = p[1];
      let pattern = $1.pattern;
      let pre = $1.pre;
      let post = $1.post;
      let body = $1.body;
      let $2 = pattern_next(pattern);
      if ($2 instanceof Ok) {
        let pattern$1 = $2[0];
        return [new $p.FnParam(pattern$1, pre, post, body), zoom];
      } else {
        let pattern$1 = $p.assigned_pattern(pattern);
        if (post instanceof $Empty) {
          let break$ = new $p.Body($listx.gather_around(pre, pattern$1, post));
          let zoom$1 = listPrepend(break$, zoom);
          return do_first([new $p.Exp(body), zoom$1]);
        } else {
          let param = post.head;
          let post$1 = post.tail;
          let pre$1 = listPrepend(pattern$1, pre);
          return [
            new $p.FnParam(pattern_first(param), pre$1, post$1, body),
            zoom,
          ];
        }
      }
    } else if ($1 instanceof $p.Label) {
      let zoom = p[1];
      let label = $1.label;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      let break$ = new $p.RecordValue(label, pre, post, for$);
      let zoom$1 = listPrepend(break$, zoom);
      return do_first([new $p.Exp(value), zoom$1]);
    } else if ($1 instanceof $p.Select) {
      let zoom = p[1];
      let label = $1.label;
      let from = $1.from;
      let exp = new $e.Select(from, label);
      return zoom_next(exp, zoom);
    } else {
      let zoom = p[1];
      let top = $1.top;
      let label = $1.label;
      let branch = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let break$ = new $p.CaseMatch(top, label, pre, post, otherwise);
      let zoom$1 = listPrepend(break$, zoom);
      return do_first([new $p.Exp(branch), zoom$1]);
    }
  } else {
    return $;
  }
}

export function previous(projection) {
  let $ = do_last(projection);
  let p = $;
  if (isEqual(p, projection)) {
    let $1 = p[0];
    if ($1 instanceof $p.Exp) {
      let zoom = p[1];
      let exp = $1[0];
      return zoom_previous(exp, zoom);
    } else if ($1 instanceof $p.Assign) {
      let zoom = p[1];
      let focus = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      let $2 = pattern_previous(focus);
      if ($2 instanceof Ok) {
        let focus$1 = $2[0];
        return [new $p.Assign(focus$1, value, pre, post, then$), zoom];
      } else {
        let post$1 = listPrepend([$p.assigned_pattern(focus), value], post);
        if (pre instanceof $Empty) {
          let exp = new $e.Block(post$1, then$, true);
          return zoom_previous(exp, zoom);
        } else {
          let pre$1 = pre.tail;
          let pattern = pre.head[0];
          let value$1 = pre.head[1];
          let break$ = new $p.BlockValue(pattern, pre$1, post$1, then$);
          let zoom$1 = listPrepend(break$, zoom);
          return do_last([new $p.Exp(value$1), zoom$1]);
        }
      }
    } else if ($1 instanceof $p.FnParam) {
      let zoom = p[1];
      let pattern = $1.pattern;
      let pre = $1.pre;
      let post = $1.post;
      let body = $1.body;
      let $2 = pattern_previous(pattern);
      if ($2 instanceof Ok) {
        let pattern$1 = $2[0];
        return [new $p.FnParam(pattern$1, pre, post, body), zoom];
      } else {
        let pattern$1 = $p.assigned_pattern(pattern);
        if (pre instanceof $Empty) {
          let params = $listx.gather_around(pre, pattern$1, post);
          let exp = new $e.Function(params, body);
          return zoom_previous(exp, zoom);
        } else {
          let param = pre.head;
          let pre$1 = pre.tail;
          let post$1 = listPrepend(pattern$1, post);
          return [
            new $p.FnParam(pattern_last(param), pre$1, post$1, body),
            zoom,
          ];
        }
      }
    } else if ($1 instanceof $p.Label) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        let zoom = p[1];
        let label = $1.label;
        let value = $1.value;
        let post = $1.post;
        let for$ = $1.for;
        let fields = listPrepend([label, value], post);
        let _block;
        if (for$ instanceof $p.Record) {
          _block = new $e.Record(fields, Option$None$const);
        } else {
          let original = for$.original;
          _block = new $e.Record(fields, new Some(original));
        }
        let exp = _block;
        return zoom_previous(exp, zoom);
      } else {
        let zoom = p[1];
        let label = $1.label;
        let value = $1.value;
        let post = $1.post;
        let for$ = $1.for;
        let next$1 = $2.head;
        let pre = $2.tail;
        let post$1 = listPrepend([label, value], post);
        let break$ = new $p.RecordValue(next$1[0], pre, post$1, for$);
        let zoom$1 = listPrepend(break$, zoom);
        return do_last([new $p.Exp(next$1[1]), zoom$1]);
      }
    } else if ($1 instanceof $p.Select) {
      let zoom = p[1];
      let label = $1.label;
      let from = $1.from;
      return do_last(
        [new $p.Exp(from), listPrepend(new $p.SelectValue(label), zoom)],
      );
    } else {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        let zoom = p[1];
        let top = $1.top;
        let label = $1.label;
        let value = $1.branch;
        let post = $1.post;
        let otherwise = $1.otherwise;
        let matches = listPrepend([label, value], post);
        let break$ = new $p.CaseTop(matches, otherwise);
        let zoom$1 = listPrepend(break$, zoom);
        return do_last([new $p.Exp(top), zoom$1]);
      } else {
        let zoom = p[1];
        let top = $1.top;
        let label = $1.label;
        let value = $1.branch;
        let post = $1.post;
        let otherwise = $1.otherwise;
        let next$1 = $2.head;
        let pre = $2.tail;
        let post$1 = listPrepend([label, value], post);
        let break$ = new $p.CaseMatch(top, next$1[0], pre, post$1, otherwise);
        let zoom$1 = listPrepend(break$, zoom);
        return do_last([new $p.Exp(next$1[1]), zoom$1]);
      }
    }
  } else {
    return $;
  }
}

export function move_up(zip) {
  let $ = zip[1];
  if ($ instanceof $Empty) {
    let $1 = zip[0];
    if ($1 instanceof $p.Assign) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        return try$($p.step(zip), (zip) => { return move_up(zip); });
      } else {
        let $3 = $1.focus;
        if ($3 instanceof $p.AssignStatement) {
          let rest = $;
          let value = $1.value;
          let post = $1.post;
          let then$ = $1.tail;
          let pre = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          let label = $3[0];
          return new Ok(
            [
              new $p.Assign(
                new $p.AssignStatement(l),
                v,
                pre,
                listPrepend([label, value], post),
                then$,
              ),
              rest,
            ],
          );
        } else {
          return try$($p.step(zip), (zip) => { return move_up(zip); });
        }
      }
    } else if ($1 instanceof $p.Match) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        return try$($p.step(zip), (zip) => { return move_up(zip); });
      } else {
        let rest = $;
        let top = $1.top;
        let label = $1.label;
        let branch = $1.branch;
        let post = $1.post;
        let otherwise = $1.otherwise;
        let new$ = $2.head;
        let pre = $2.tail;
        return new Ok(
          [
            new $p.Match(
              top,
              new$[0],
              new$[1],
              pre,
              listPrepend([label, branch], post),
              otherwise,
            ),
            rest,
          ],
        );
      }
    } else {
      return try$($p.step(zip), (zip) => { return move_up(zip); });
    }
  } else {
    let $1 = zip[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.BlockTail) {
        let rest = $.tail;
        let then$ = $1[0];
        let assigns = $2.assignments;
        let $3 = $list.reverse(assigns);
        let pattern;
        let last;
        let pre;
        if ($3 instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            470,
            "move_up",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $3,
              start: 16278,
              end: 16338,
              pattern_start: 16289,
              pattern_end: 16314
            }
          )
        } else {
          pre = $3.tail;
          pattern = $3.head[0];
          last = $3.head[1];
        }
        return new Ok(
          [
            new $p.Assign(
              new $p.AssignStatement(pattern),
              last,
              pre,
              $List$Empty$const,
              then$,
            ),
            rest,
          ],
        );
      } else if ($2 instanceof $p.CaseTail) {
        let $3 = $2.branches;
        if ($3 instanceof $Empty) {
          return try$($p.step(zip), (zip) => { return move_up(zip); });
        } else {
          let rest = $.tail;
          let otherwise = $1[0];
          let top = $2.top;
          let matches = $3;
          let $4 = $list.reverse(matches);
          let label;
          let branch;
          let pre;
          if ($4 instanceof $Empty) {
            throw makeError(
              "let_assert",
              FILEPATH,
              "morph/navigation",
              489,
              "move_up",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $4,
                start: 16958,
                end: 17018,
                pattern_start: 16969,
                pattern_end: 16994
              }
            )
          } else {
            pre = $4.tail;
            label = $4.head[0];
            branch = $4.head[1];
          }
          return new Ok(
            [
              new $p.Match(
                top,
                label,
                branch,
                pre,
                $List$Empty$const,
                new Some(otherwise),
              ),
              rest,
            ],
          );
        }
      } else {
        return try$($p.step(zip), (zip) => { return move_up(zip); });
      }
    } else if ($1 instanceof $p.Assign) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        return try$($p.step(zip), (zip) => { return move_up(zip); });
      } else {
        let $3 = $1.focus;
        if ($3 instanceof $p.AssignStatement) {
          let rest = $;
          let value = $1.value;
          let post = $1.post;
          let then$ = $1.tail;
          let pre = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          let label = $3[0];
          return new Ok(
            [
              new $p.Assign(
                new $p.AssignStatement(l),
                v,
                pre,
                listPrepend([label, value], post),
                then$,
              ),
              rest,
            ],
          );
        } else {
          return try$($p.step(zip), (zip) => { return move_up(zip); });
        }
      }
    } else if ($1 instanceof $p.Match) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        return try$($p.step(zip), (zip) => { return move_up(zip); });
      } else {
        let rest = $;
        let top = $1.top;
        let label = $1.label;
        let branch = $1.branch;
        let post = $1.post;
        let otherwise = $1.otherwise;
        let new$ = $2.head;
        let pre = $2.tail;
        return new Ok(
          [
            new $p.Match(
              top,
              new$[0],
              new$[1],
              pre,
              listPrepend([label, branch], post),
              otherwise,
            ),
            rest,
          ],
        );
      }
    } else {
      return try$($p.step(zip), (zip) => { return move_up(zip); });
    }
  }
}

export function move_down(zip) {
  let $ = zip[0];
  if ($ instanceof $p.Assign) {
    let $1 = $.post;
    if ($1 instanceof $Empty) {
      let rest = zip[1];
      let detail = $.focus;
      let value = $.value;
      let pre = $.pre;
      let then$ = $.tail;
      let p = $p.assigned_pattern(detail);
      let assigns = $listx.gather_around(pre, [p, value], $List$Empty$const);
      return new Ok(
        [new $p.Exp(then$), listPrepend(new $p.BlockTail(assigns), rest)],
      );
    } else {
      let rest = zip[1];
      let detail = $.focus;
      let value = $.value;
      let pre = $.pre;
      let then$ = $.tail;
      let new$ = $1.head;
      let post = $1.tail;
      let p = $p.assigned_pattern(detail);
      let pre$1 = listPrepend([p, value], pre);
      return new Ok(
        [
          new $p.Assign(
            new $p.AssignStatement(new$[0]),
            new$[1],
            pre$1,
            post,
            then$,
          ),
          rest,
        ],
      );
    }
  } else if ($ instanceof $p.Match) {
    let $1 = $.post;
    if ($1 instanceof $Empty) {
      let $2 = $.otherwise;
      if ($2 instanceof Some) {
        let rest = zip[1];
        let top = $.top;
        let label = $.label;
        let branch = $.branch;
        let pre = $.pre;
        let otherwise = $2[0];
        let matches = $list.reverse(listPrepend([label, branch], pre));
        return new Ok(
          [
            new $p.Exp(otherwise),
            listPrepend(new $p.CaseTail(top, matches), rest),
          ],
        );
      } else {
        return try$($p.step(zip), (zip) => { return move_down(zip); });
      }
    } else {
      let rest = zip[1];
      let top = $.top;
      let label = $.label;
      let branch = $.branch;
      let pre = $.pre;
      let otherwise = $.otherwise;
      let new$ = $1.head;
      let post = $1.tail;
      return new Ok(
        [
          new $p.Match(
            top,
            new$[0],
            new$[1],
            listPrepend([label, branch], pre),
            post,
            otherwise,
          ),
          rest,
        ],
      );
    }
  } else {
    return try$($p.step(zip), (zip) => { return move_down(zip); });
  }
}

export function move_right(zip) {
  let _block;
  let $ = zip[1];
  if ($ instanceof $Empty) {
    let $1 = zip[0];
    if ($1 instanceof $p.Assign) {
      let zoom = $;
      let detail = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      let same = (_capture) => {
        return new $p.Assign(_capture, value, pre, post, then$);
      };
      if (detail instanceof $p.AssignStatement) {
        echo(
          ["too high to move right", zip],
          undefined,
          "src/morph/navigation.gleam",
          542,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignPattern) {
        let pattern = detail[0];
        _block = [
          new $p.Exp(value),
          listPrepend(new $p.BlockValue(pattern, pre, post, then$), zoom),
        ];
      } else if (detail instanceof $p.AssignField) {
        let label = detail.field;
        let var$ = detail.var;
        let pre$1 = detail.pre;
        let post$1 = detail.post;
        _block = [same(new $p.AssignBind(label, var$, pre$1, post$1)), zoom];
      } else {
        let $2 = detail.post;
        if ($2 instanceof $Empty) {
          let label = detail.field;
          let var$ = detail.var;
          let pre_p = detail.pre;
          let pattern = new $e.Destructure(
            $non_empty_list.reverse(new NonEmptyList([label, var$], pre_p)),
          );
          _block = [
            new $p.Exp(value),
            listPrepend(new $p.BlockValue(pattern, pre, post, then$), zoom),
          ];
        } else {
          let label = detail.field;
          let var$ = detail.var;
          let pre$1 = detail.pre;
          let post$1 = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          _block = [
            same(
              new $p.AssignField(
                l,
                v,
                listPrepend([label, var$], pre$1),
                post$1,
              ),
            ),
            zoom,
          ];
        }
      }
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.post;
      if ($2 instanceof $Empty) {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let pre = $1.pre;
          let body = $1.body;
          let p = $3[0];
          let args = $list.reverse(listPrepend(p, pre));
          _block = [new $p.Exp(body), listPrepend(new $p.Body(args), rest)];
        } else if ($3 instanceof $p.AssignField) {
          let rest = $;
          let pre = $1.pre;
          let post = $2;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignBind(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignBind) {
          let $4 = $3.post;
          if ($4 instanceof $Empty) {
            let rest = $;
            let pre = $1.pre;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let pattern = new $e.Destructure(
              $non_empty_list.reverse(new NonEmptyList([l, x], pre_p)),
            );
            _block = [
              new $p.Exp(body),
              listPrepend(
                new $p.Body(
                  $listx.gather_around(pre, pattern, $List$Empty$const),
                ),
                rest,
              ),
            ];
          } else {
            let rest = $;
            let pre = $1.pre;
            let post = $2;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let post_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignField(l2, x2, listPrepend([l, x], pre_p), post_p),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        }
      } else {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let pre = $1.pre;
          let body = $1.body;
          let next$1 = $2.head;
          let post = $2.tail;
          let p = $3[0];
          _block = [
            new $p.FnParam(
              new $p.AssignPattern(next$1),
              listPrepend(p, pre),
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignField) {
          let rest = $;
          let pre = $1.pre;
          let post = $2;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignBind(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignBind) {
          let $4 = $3.post;
          if ($4 instanceof $Empty) {
            $io.println($string.inspect(["cant move right", zip]));
            _block = zip;
          } else {
            let rest = $;
            let pre = $1.pre;
            let post = $2;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let post_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignField(l2, x2, listPrepend([l, x], pre_p), post_p),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        }
      }
    } else if ($1 instanceof $p.Label) {
      let rest = $;
      let l = $1.label;
      let v = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      _block = [
        new $p.Exp(v),
        listPrepend(new $p.RecordValue(l, pre, post, for$), rest),
      ];
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let value = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let zoom$1 = listPrepend(
        new $p.CaseMatch(top, label, pre, post, otherwise),
        zoom,
      );
      _block = [new $p.Exp(value), zoom$1];
    } else {
      $io.println($string.inspect(["cant move right", zip]));
      _block = zip;
    }
  } else {
    let $1 = zip[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.CallFn) {
        let rest = $.tail;
        let f = $1[0];
        let args = $2.args;
        let first$1;
        let args$1;
        if (args instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            532,
            "move_right",
            "Pattern match failed, no pattern matched the value.",
            {
              value: args,
              start: 18238,
              end: 18271,
              pattern_start: 18249,
              pattern_end: 18264
            }
          )
        } else {
          first$1 = args.head;
          args$1 = args.tail;
        }
        _block = [
          new $p.Exp(first$1),
          listPrepend(new $p.CallArg(f, $List$Empty$const, args$1), rest),
        ];
      } else if ($2 instanceof $p.CallArg) {
        let $3 = $2.post;
        if ($3 instanceof $Empty) {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        } else {
          let rest = $.tail;
          let a = $1[0];
          let f = $2.func;
          let pre = $2.pre;
          let n = $3.head;
          let post = $3.tail;
          _block = [
            new $p.Exp(n),
            listPrepend(new $p.CallArg(f, listPrepend(a, pre), post), rest),
          ];
        }
      } else if ($2 instanceof $p.ListItem) {
        let $3 = $2.post;
        if ($3 instanceof $Empty) {
          let $4 = $2.tail;
          if ($4 instanceof Some) {
            let rest = $.tail;
            let exp = $1[0];
            let pre = $2.pre;
            let next$1 = $4[0];
            _block = [
              new $p.Exp(next$1),
              listPrepend(new $p.ListTail(listPrepend(exp, pre)), rest),
            ];
          } else {
            $io.println($string.inspect(["cant move right", zip]));
            _block = zip;
          }
        } else {
          let rest = $.tail;
          let exp = $1[0];
          let pre = $2.pre;
          let tail = $2.tail;
          let next$1 = $3.head;
          let post = $3.tail;
          _block = [
            new $p.Exp(next$1),
            listPrepend(
              new $p.ListItem(listPrepend(exp, pre), post, tail),
              rest,
            ),
          ];
        }
      } else if ($2 instanceof $p.RecordValue) {
        let $3 = $2.post;
        if ($3 instanceof $Empty) {
          let $4 = $2.for;
          if ($4 instanceof $p.Overwrite) {
            let rest = $.tail;
            let exp = $1[0];
            let l = $2.label;
            let pre = $2.pre;
            let new$ = $4.original;
            _block = [
              new $p.Exp(new$),
              listPrepend(
                new $p.OverwriteTail(listPrepend([l, exp], pre)),
                rest,
              ),
            ];
          } else {
            $io.println($string.inspect(["cant move right", zip]));
            _block = zip;
          }
        } else {
          let rest = $.tail;
          let v = $1[0];
          let l = $2.label;
          let pre = $2.pre;
          let for$ = $2.for;
          let post = $3.tail;
          let l2 = $3.head[0];
          let v2 = $3.head[1];
          _block = [
            new $p.Label(l2, v2, listPrepend([l, v], pre), post, for$),
            rest,
          ];
        }
      } else if ($2 instanceof $p.SelectValue) {
        let rest = $.tail;
        let inner = $1[0];
        let label = $2.label;
        _block = [new $p.Exp(new $e.Select(inner, label)), rest];
      } else if ($2 instanceof $p.CaseTop) {
        let $3 = $2.branches;
        if ($3 instanceof $Empty) {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        } else {
          let rest = $.tail;
          let top = $1[0];
          let otherwise = $2.otherwise;
          let post = $3.tail;
          let label = $3.head[0];
          let branch = $3.head[1];
          _block = [
            new $p.Match(top, label, branch, $List$Empty$const, post, otherwise),
            rest,
          ];
        }
      } else {
        $io.println($string.inspect(["cant move right", zip]));
        _block = zip;
      }
    } else if ($1 instanceof $p.Assign) {
      let zoom = $;
      let detail = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      let same = (_capture) => {
        return new $p.Assign(_capture, value, pre, post, then$);
      };
      if (detail instanceof $p.AssignStatement) {
        echo(
          ["too high to move right", zip],
          undefined,
          "src/morph/navigation.gleam",
          542,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignPattern) {
        let pattern = detail[0];
        _block = [
          new $p.Exp(value),
          listPrepend(new $p.BlockValue(pattern, pre, post, then$), zoom),
        ];
      } else if (detail instanceof $p.AssignField) {
        let label = detail.field;
        let var$ = detail.var;
        let pre$1 = detail.pre;
        let post$1 = detail.post;
        _block = [same(new $p.AssignBind(label, var$, pre$1, post$1)), zoom];
      } else {
        let $2 = detail.post;
        if ($2 instanceof $Empty) {
          let label = detail.field;
          let var$ = detail.var;
          let pre_p = detail.pre;
          let pattern = new $e.Destructure(
            $non_empty_list.reverse(new NonEmptyList([label, var$], pre_p)),
          );
          _block = [
            new $p.Exp(value),
            listPrepend(new $p.BlockValue(pattern, pre, post, then$), zoom),
          ];
        } else {
          let label = detail.field;
          let var$ = detail.var;
          let pre$1 = detail.pre;
          let post$1 = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          _block = [
            same(
              new $p.AssignField(
                l,
                v,
                listPrepend([label, var$], pre$1),
                post$1,
              ),
            ),
            zoom,
          ];
        }
      }
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.post;
      if ($2 instanceof $Empty) {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let pre = $1.pre;
          let body = $1.body;
          let p = $3[0];
          let args = $list.reverse(listPrepend(p, pre));
          _block = [new $p.Exp(body), listPrepend(new $p.Body(args), rest)];
        } else if ($3 instanceof $p.AssignField) {
          let rest = $;
          let pre = $1.pre;
          let post = $2;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignBind(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignBind) {
          let $4 = $3.post;
          if ($4 instanceof $Empty) {
            let rest = $;
            let pre = $1.pre;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let pattern = new $e.Destructure(
              $non_empty_list.reverse(new NonEmptyList([l, x], pre_p)),
            );
            _block = [
              new $p.Exp(body),
              listPrepend(
                new $p.Body(
                  $listx.gather_around(pre, pattern, $List$Empty$const),
                ),
                rest,
              ),
            ];
          } else {
            let rest = $;
            let pre = $1.pre;
            let post = $2;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let post_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignField(l2, x2, listPrepend([l, x], pre_p), post_p),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        }
      } else {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let pre = $1.pre;
          let body = $1.body;
          let next$1 = $2.head;
          let post = $2.tail;
          let p = $3[0];
          _block = [
            new $p.FnParam(
              new $p.AssignPattern(next$1),
              listPrepend(p, pre),
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignField) {
          let rest = $;
          let pre = $1.pre;
          let post = $2;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignBind(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignBind) {
          let $4 = $3.post;
          if ($4 instanceof $Empty) {
            $io.println($string.inspect(["cant move right", zip]));
            _block = zip;
          } else {
            let rest = $;
            let pre = $1.pre;
            let post = $2;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let pre_p = $3.pre;
            let post_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignField(l2, x2, listPrepend([l, x], pre_p), post_p),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else {
          $io.println($string.inspect(["cant move right", zip]));
          _block = zip;
        }
      }
    } else if ($1 instanceof $p.Label) {
      let rest = $;
      let l = $1.label;
      let v = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      _block = [
        new $p.Exp(v),
        listPrepend(new $p.RecordValue(l, pre, post, for$), rest),
      ];
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let value = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let zoom$1 = listPrepend(
        new $p.CaseMatch(top, label, pre, post, otherwise),
        zoom,
      );
      _block = [new $p.Exp(value), zoom$1];
    } else {
      $io.println($string.inspect(["cant move right", zip]));
      _block = zip;
    }
  }
  let _pipe = _block;
  return new Ok(_pipe);
}

export function move_left(zip) {
  let _block;
  let $ = zip[1];
  if ($ instanceof $Empty) {
    let $1 = zip[0];
    if ($1 instanceof $p.Assign) {
      let zoom = $;
      let detail = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      let same = (_capture) => {
        return new $p.Assign(_capture, value, pre, post, then$);
      };
      if (detail instanceof $p.AssignStatement) {
        echo(
          ["too high to move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          656,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignPattern) {
        echo(
          ["too high to move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          656,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignField) {
        let $2 = detail.pre;
        if ($2 instanceof $Empty) {
          echo(
            ["all ready left", zip],
            undefined,
            "src/morph/navigation.gleam",
            668,
          );
          _block = zip;
        } else {
          let label = detail.field;
          let var$ = detail.var;
          let post$1 = detail.post;
          let pre$1 = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          _block = [
            same(
              new $p.AssignBind(l, v, pre$1, listPrepend([label, var$], post$1)),
            ),
            zoom,
          ];
        }
      } else {
        let label = detail.field;
        let var$ = detail.var;
        let pre$1 = detail.pre;
        let post$1 = detail.post;
        _block = [same(new $p.AssignField(label, var$, pre$1, post$1)), zoom];
      }
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignField) {
          let $4 = $3.pre;
          if ($4 instanceof $Empty) {
            echo(
              ["cant move left", zip],
              undefined,
              "src/morph/navigation.gleam",
              729,
            );
            _block = zip;
          } else {
            let rest = $;
            let pre = $2;
            let post = $1.post;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let post_p = $3.post;
            let pre_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignBind(l2, x2, pre_p, listPrepend([l, x], post_p)),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else if ($3 instanceof $p.AssignBind) {
          let rest = $;
          let pre = $2;
          let post = $1.post;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignField(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        }
      } else {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let post = $1.post;
          let body = $1.body;
          let next$1 = $2.head;
          let pre = $2.tail;
          let p = $3[0];
          _block = [
            new $p.FnParam(
              new $p.AssignPattern(next$1),
              pre,
              listPrepend(p, post),
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignField) {
          let $4 = $3.pre;
          if ($4 instanceof $Empty) {
            echo(
              ["cant move left", zip],
              undefined,
              "src/morph/navigation.gleam",
              729,
            );
            _block = zip;
          } else {
            let rest = $;
            let pre = $2;
            let post = $1.post;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let post_p = $3.post;
            let pre_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignBind(l2, x2, pre_p, listPrepend([l, x], post_p)),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else if ($3 instanceof $p.AssignBind) {
          let rest = $;
          let pre = $2;
          let post = $1.post;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignField(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        }
      }
    } else if ($1 instanceof $p.Label) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        echo(
          ["cant move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          729,
        );
        _block = zip;
      } else {
        let zoom = $;
        let l = $1.label;
        let v = $1.value;
        let post = $1.post;
        let for$ = $1.for;
        let next$1 = $2.head;
        let pre = $2.tail;
        _block = [
          new $p.Exp(next$1[1]),
          listPrepend(
            new $p.RecordValue(next$1[0], pre, listPrepend([l, v], post), for$),
            zoom,
          ),
        ];
      }
    } else {
      echo(
        ["cant move left", zip],
        undefined,
        "src/morph/navigation.gleam",
        729,
      );
      _block = zip;
    }
  } else {
    let $1 = zip[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.BlockValue) {
        let rest = $.tail;
        let value = $1[0];
        let pattern = $2.pattern;
        let pre = $2.pre;
        let post = $2.post;
        let then$ = $2.then$;
        let _block$1;
        if (pattern instanceof $e.Bind) {
          _block$1 = new $p.AssignPattern(pattern);
        } else {
          let bindings = pattern[0];
          let $3 = $non_empty_list.reverse(bindings);
          let label;
          let var$;
          let pre$1;
          pre$1 = $3.rest;
          label = $3.first[0];
          var$ = $3.first[1];
          _block$1 = new $p.AssignBind(label, var$, pre$1, $List$Empty$const);
        }
        let detail = _block$1;
        _block = [new $p.Assign(detail, value, pre, post, then$), rest];
      } else if ($2 instanceof $p.CallArg) {
        let $3 = $2.pre;
        if ($3 instanceof $Empty) {
          let rest = $.tail;
          let a = $1[0];
          let f = $2.func;
          let post = $2.post;
          _block = [
            new $p.Exp(f),
            listPrepend(new $p.CallFn(listPrepend(a, post)), rest),
          ];
        } else {
          let rest = $.tail;
          let a = $1[0];
          let f = $2.func;
          let post = $2.post;
          let n = $3.head;
          let pre = $3.tail;
          _block = [
            new $p.Exp(n),
            listPrepend(new $p.CallArg(f, pre, listPrepend(a, post)), rest),
          ];
        }
      } else if ($2 instanceof $p.Body) {
        let rest = $.tail;
        let body = $1[0];
        let args = $2.args;
        let $3 = $list.reverse(args);
        let last;
        let pre;
        if ($3 instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            680,
            "move_left",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $3,
              start: 23134,
              end: 23179,
              pattern_start: 23145,
              pattern_end: 23158
            }
          )
        } else {
          last = $3.head;
          pre = $3.tail;
        }
        _block = [
          new $p.FnParam(
            new $p.AssignPattern(last),
            pre,
            $List$Empty$const,
            body,
          ),
          rest,
        ];
      } else if ($2 instanceof $p.ListItem) {
        let $3 = $2.pre;
        if ($3 instanceof $Empty) {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        } else {
          let rest = $.tail;
          let exp = $1[0];
          let post = $2.post;
          let tail = $2.tail;
          let next$1 = $3.head;
          let pre = $3.tail;
          _block = [
            new $p.Exp(next$1),
            listPrepend(
              new $p.ListItem(pre, listPrepend(exp, post), tail),
              rest,
            ),
          ];
        }
      } else if ($2 instanceof $p.ListTail) {
        let rest = $.tail;
        let exp = $1[0];
        let pre = $2.items;
        let next$1;
        let pre$1;
        if (pre instanceof $Empty) {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/navigation",
            688,
            "move_left",
            "Pattern match failed, no pattern matched the value.",
            {
              value: pre,
              start: 23457,
              end: 23487,
              pattern_start: 23468,
              pattern_end: 23481
            }
          )
        } else {
          next$1 = pre.head;
          pre$1 = pre.tail;
        }
        _block = [
          new $p.Exp(next$1),
          listPrepend(
            new $p.ListItem(pre$1, $List$Empty$const, new Some(exp)),
            rest,
          ),
        ];
      } else if ($2 instanceof $p.RecordValue) {
        let rest = $.tail;
        let exp = $1[0];
        let l = $2.label;
        let pre = $2.pre;
        let post = $2.post;
        let for$ = $2.for;
        _block = [new $p.Label(l, exp, pre, post, for$), rest];
      } else if ($2 instanceof $p.OverwriteTail) {
        let $3 = $2.fields;
        if ($3 instanceof $Empty) {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        } else {
          let rest = $.tail;
          let original = $1[0];
          let pre = $3.tail;
          let l = $3.head[0];
          let next$1 = $3.head[1];
          _block = [
            new $p.Exp(next$1),
            listPrepend(
              new $p.RecordValue(
                l,
                pre,
                $List$Empty$const,
                new $p.Overwrite(original),
              ),
              rest,
            ),
          ];
        }
      } else if ($2 instanceof $p.CaseMatch) {
        let rest = $.tail;
        let branch = $1[0];
        let top = $2.top;
        let l = $2.label;
        let pre = $2.pre;
        let post = $2.post;
        let otherwise = $2.otherwise;
        _block = [new $p.Match(top, l, branch, pre, post, otherwise), rest];
      } else {
        echo(
          ["cant move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          729,
        );
        _block = zip;
      }
    } else if ($1 instanceof $p.Assign) {
      let zoom = $;
      let detail = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      let same = (_capture) => {
        return new $p.Assign(_capture, value, pre, post, then$);
      };
      if (detail instanceof $p.AssignStatement) {
        echo(
          ["too high to move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          656,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignPattern) {
        echo(
          ["too high to move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          656,
        );
        _block = zip;
      } else if (detail instanceof $p.AssignField) {
        let $2 = detail.pre;
        if ($2 instanceof $Empty) {
          echo(
            ["all ready left", zip],
            undefined,
            "src/morph/navigation.gleam",
            668,
          );
          _block = zip;
        } else {
          let label = detail.field;
          let var$ = detail.var;
          let post$1 = detail.post;
          let pre$1 = $2.tail;
          let l = $2.head[0];
          let v = $2.head[1];
          _block = [
            same(
              new $p.AssignBind(l, v, pre$1, listPrepend([label, var$], post$1)),
            ),
            zoom,
          ];
        }
      } else {
        let label = detail.field;
        let var$ = detail.var;
        let pre$1 = detail.pre;
        let post$1 = detail.post;
        _block = [same(new $p.AssignField(label, var$, pre$1, post$1)), zoom];
      }
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignField) {
          let $4 = $3.pre;
          if ($4 instanceof $Empty) {
            echo(
              ["cant move left", zip],
              undefined,
              "src/morph/navigation.gleam",
              729,
            );
            _block = zip;
          } else {
            let rest = $;
            let pre = $2;
            let post = $1.post;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let post_p = $3.post;
            let pre_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignBind(l2, x2, pre_p, listPrepend([l, x], post_p)),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else if ($3 instanceof $p.AssignBind) {
          let rest = $;
          let pre = $2;
          let post = $1.post;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignField(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        }
      } else {
        let $3 = $1.pattern;
        if ($3 instanceof $p.AssignPattern) {
          let rest = $;
          let post = $1.post;
          let body = $1.body;
          let next$1 = $2.head;
          let pre = $2.tail;
          let p = $3[0];
          _block = [
            new $p.FnParam(
              new $p.AssignPattern(next$1),
              pre,
              listPrepend(p, post),
              body,
            ),
            rest,
          ];
        } else if ($3 instanceof $p.AssignField) {
          let $4 = $3.pre;
          if ($4 instanceof $Empty) {
            echo(
              ["cant move left", zip],
              undefined,
              "src/morph/navigation.gleam",
              729,
            );
            _block = zip;
          } else {
            let rest = $;
            let pre = $2;
            let post = $1.post;
            let body = $1.body;
            let l = $3.field;
            let x = $3.var;
            let post_p = $3.post;
            let pre_p = $4.tail;
            let l2 = $4.head[0];
            let x2 = $4.head[1];
            _block = [
              new $p.FnParam(
                new $p.AssignBind(l2, x2, pre_p, listPrepend([l, x], post_p)),
                pre,
                post,
                body,
              ),
              rest,
            ];
          }
        } else if ($3 instanceof $p.AssignBind) {
          let rest = $;
          let pre = $2;
          let post = $1.post;
          let body = $1.body;
          let l = $3.field;
          let x = $3.var;
          let pre_p = $3.pre;
          let post_p = $3.post;
          _block = [
            new $p.FnParam(
              new $p.AssignField(l, x, pre_p, post_p),
              pre,
              post,
              body,
            ),
            rest,
          ];
        } else {
          echo(
            ["cant move left", zip],
            undefined,
            "src/morph/navigation.gleam",
            729,
          );
          _block = zip;
        }
      }
    } else if ($1 instanceof $p.Label) {
      let $2 = $1.pre;
      if ($2 instanceof $Empty) {
        echo(
          ["cant move left", zip],
          undefined,
          "src/morph/navigation.gleam",
          729,
        );
        _block = zip;
      } else {
        let zoom = $;
        let l = $1.label;
        let v = $1.value;
        let post = $1.post;
        let for$ = $1.for;
        let next$1 = $2.head;
        let pre = $2.tail;
        _block = [
          new $p.Exp(next$1[1]),
          listPrepend(
            new $p.RecordValue(next$1[0], pre, listPrepend([l, v], post), for$),
            zoom,
          ),
        ];
      }
    } else {
      echo(
        ["cant move left", zip],
        undefined,
        "src/morph/navigation.gleam",
        729,
      );
      _block = zip;
    }
  }
  let _pipe = _block;
  return new Ok(_pipe);
}

export function increase(zip) {
  return $p.step(zip);
}

function decrease_assign(detail) {
  if (detail instanceof $p.AssignStatement) {
    let pattern = detail[0];
    return new $p.AssignPattern(pattern);
  } else if (detail instanceof $p.AssignPattern) {
    let $ = detail[0];
    if ($ instanceof $e.Destructure) {
      let rest = $[0].rest;
      let label = $[0].first[0];
      let var$ = $[0].first[1];
      return new $p.AssignField(label, var$, $List$Empty$const, rest);
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "morph/navigation",
        766,
        "decrease_assign",
        "can't decrease into assign",
        {}
      )
    }
  } else {
    throw makeError(
      "panic",
      FILEPATH,
      "morph/navigation",
      766,
      "decrease_assign",
      "can't decrease into assign",
      {}
    )
  }
}

export function decrease(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof $p.Exp) {
    let exp = focus[0];
    let $ = $p.do_focus_at(exp, listPrepend(0, $List$Empty$const), zoom);
    let p;
    if ($ instanceof Ok) {
      p = $[0];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/navigation",
        747,
        "decrease",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $,
          start: 25091,
          end: 25139,
          pattern_start: 25102,
          pattern_end: 25107
        }
      )
    }
    return p;
  } else if (focus instanceof $p.Assign) {
    let detail = focus.focus;
    let v = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let then$ = focus.tail;
    return [new $p.Assign(decrease_assign(detail), v, pre, post, then$), zoom];
  } else if (focus instanceof $p.FnParam) {
    let detail = focus.pattern;
    let pre = focus.pre;
    let post = focus.post;
    let body = focus.body;
    return [new $p.FnParam(decrease_assign(detail), pre, post, body), zoom];
  } else {
    echo(zip, undefined, "src/morph/navigation.gleam", 755);
    throw makeError(
      "panic",
      FILEPATH,
      "morph/navigation",
      756,
      "decrease",
      "decrease",
      {}
    )
  }
}

export function toggle_open(proj) {
  let focus = proj[0];
  let zoom = proj[1];
  if (focus instanceof $p.Exp) {
    let $ = focus[0];
    if ($ instanceof $e.Block) {
      let assigns = $[0];
      let then$ = $[1];
      let open = $.open;
      return new Ok([new $p.Exp(new $e.Block(assigns, then$, !open)), zoom]);
    } else {
      return new Error(undefined);
    }
  } else if (focus instanceof $p.Assign) {
    let $ = focus.value;
    if ($ instanceof $e.Block) {
      let label = focus.focus;
      let pre = focus.pre;
      let post = focus.post;
      let final = focus.tail;
      let assigns = $[0];
      let inner = $[1];
      let open = $.open;
      return new Ok(
        [
          new $p.Assign(
            label,
            new $e.Block(assigns, inner, !open),
            pre,
            post,
            final,
          ),
          zoom,
        ],
      );
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

function do_next_vacant(loop$proj, loop$initial) {
  while (true) {
    let proj = loop$proj;
    let initial = loop$initial;
    let next$1 = next(proj);
    let $ = isEqual($p.path(next$1), initial);
    if ($) {
      return new Error(undefined);
    } else {
      let $1 = next$1[0];
      if ($1 instanceof $p.Exp) {
        if ($1[0] instanceof $e.Vacant) {
          return new Ok(next$1);
        } else if (next$1[1] instanceof $Empty) {
          return new Error(undefined);
        } else {
          loop$proj = next$1;
          loop$initial = initial;
        }
      } else {
        loop$proj = next$1;
        loop$initial = initial;
      }
    }
  }
}

export function next_vacant(projection) {
  let bottom = $p.zoom_in(projection);
  let initial = $p.path(bottom);
  return do_next_vacant(bottom, initial);
}

function echo(value, message, file, line) {
  const grey = "\u001b[90m";
  const reset_color = "\u001b[39m";
  const file_line = `${file}:${line}`;
  const inspector = new Echo$Inspector();
  const string_value = inspector.inspect(value);
  const string_message = message === undefined ? "" : " " + message;

  if (globalThis.process?.stderr?.write) {
    // If we're in Node.js, use `stderr`
    const string = `${grey}${file_line}${reset_color}${string_message}\n${string_value}\n`;
    globalThis.process.stderr.write(string);
  } else if (globalThis.Deno) {
    // If we're in Deno, use `stderr`
    const string = `${grey}${file_line}${reset_color}${string_message}\n${string_value}\n`;
    globalThis.Deno.stderr.writeSync(new TextEncoder().encode(string));
  } else {
    // Otherwise, use `console.log`
    // The browser's console.log doesn't support ansi escape codes
    const string = `${file_line}${string_message}\n${string_value}`;
    globalThis.console.log(string);
  }

  return value;
}

class Echo$Inspector {
  #references = new globalThis.Set();

  #isDict(value) {
    try {
      // We can only check if an object is a stdlib Dict if it is one of the
      // project's dependencies.
      // We import the public gleam/dict module, so to check if something is a
      // dict we compare the `constructor` field on the object with that of a
      // new dict.
      const empty_dict = $stdlib$dict.new$();
      const dict_class = empty_dict.constructor;
      return value instanceof dict_class;
    } catch {
      // If stdlib is not one of the project's dependencies then `$stdlib$dict`
      // will not have been imported and the check will throw an exception meaning
      // we can't check if something is actually a `Dict`.
      return false;
    }
  }

  #float(float) {
    const string = float.toString().replace("+", "");
    if (string.indexOf(".") >= 0) {
      return string;
    } else {
      const index = string.indexOf("e");
      if (index >= 0) {
        return string.slice(0, index) + ".0" + string.slice(index);
      } else if (globalThis.Number.isInteger(float)) {
        return string + ".0"
      } else {
        // For NaN and Infinity we return it as JS representation.
        return "//js(" + string + ")";
      }
    }
  }

  inspect(v) {
    const t = typeof v;
    if (v === true) return "True";
    if (v === false) return "False";
    if (v === null) return "//js(null)";
    if (v === undefined) return "Nil";
    if (t === "string") return this.#string(v);
    if (t === "bigint" || globalThis.Number.isSafeInteger(v)) return v.toString();
    if (t === "number") return this.#float(v);
    if (v instanceof $UtfCodepoint) return this.#utfCodepoint(v);
    if (v instanceof $BitArray) return this.#bit_array(v);
    if (v instanceof globalThis.RegExp) return `//js(${v})`;
    if (v instanceof globalThis.Date) return `//js(Date("${v.toISOString()}"))`;
    if (v instanceof globalThis.Error) return `//js(${v.toString()})`;
    if (v instanceof globalThis.Function) {
      const args = [];
      for (const i of globalThis.Array(v.length).keys())
        args.push(globalThis.String.fromCharCode(i + 97));
      return `//fn(${args.join(", ")}) { ... }`;
    }

    if (this.#references.size === this.#references.add(v).size) {
      return "//js(circular reference)";
    }

    let printed;
    if (globalThis.Array.isArray(v)) {
      printed = `#(${v.map((v) => this.inspect(v)).join(", ")})`;
    } else if (v instanceof $List) {
      printed = this.#list(v);
    } else if (v instanceof $CustomType) {
      printed = this.#customType(v);
    } else if (this.#isDict(v)) {
      printed = this.#dict(v);
    } else if (v instanceof Set) {
      return `//js(Set(${[...v].map((v) => this.inspect(v)).join(", ")}))`;
    } else {
      printed = this.#object(v);
    }
    this.#references.delete(v);
    return printed;
  }

  #object(v) {
    const name =
      globalThis.Object.getPrototypeOf(v)?.constructor?.name || "Object";
    const props = [];
    for (const k of globalThis.Object.keys(v)) {
      props.push(`${this.inspect(k)}: ${this.inspect(v[k])}`);
    }
    const body = props.length ? " " + props.join(", ") + " " : "";
    const head = name === "Object" ? "" : name + " ";
    return `//js(${head}{${body}})`;
  }

  #dict(map) {
    let body = "dict.from_list([";
    let first = true;

    let key_value_pairs = $stdlib$dict.fold(map, [], (pairs, key, value) => {
      pairs.push([key, value]);
      return pairs;
    });

    key_value_pairs.sort();
    key_value_pairs.forEach(([key, value]) => {
      if (!first) body = body + ", ";
      body = body + "#(" + this.inspect(key) + ", " + this.inspect(value) + ")";
      first = false;
    });
    return body + "])";
  }

  #customType(record) {
    const props = globalThis.Object.keys(record)
      .map((label) => {
        const value = this.inspect(record[label]);
        return isNaN(parseInt(label)) ? `${label}: ${value}` : value;
      })
      .join(", ");
    return props
      ? `${record.constructor.name}(${props})`
      : record.constructor.name;
  }

  #list(list) {
    if (list instanceof $Empty) {
      return "[]";
    }

    let char_out = 'charlist.from_string("';
    let list_out = "[";

    let current = list;
    while (current instanceof $NonEmpty) {
      let element = current.head;
      current = current.tail;

      if (list_out !== "[") {
        list_out += ", ";
      }
      list_out += this.inspect(element);

      if (char_out) {
        if (
          globalThis.Number.isInteger(element) &&
          element >= 32 &&
          element <= 126
        ) {
          char_out += globalThis.String.fromCharCode(element);
        } else {
          char_out = null;
        }
      }
    }

    if (char_out) {
      return char_out + '")';
    } else {
      return list_out + "]";
    }
  }

  #string(str) {
    let new_str = '"';
    for (let i = 0; i < str.length; i++) {
      const char = str[i];
      switch (char) {
        case "\n":
          new_str += "\\n";
          break;
        case "\r":
          new_str += "\\r";
          break;
        case "\t":
          new_str += "\\t";
          break;
        case "\f":
          new_str += "\\f";
          break;
        case "\\":
          new_str += "\\\\";
          break;
        case '"':
          new_str += '\\"';
          break;
        default:
          if (char < " " || (char > "~" && char < "\u{00A0}")) {
            new_str +=
              "\\u{" +
              char.charCodeAt(0).toString(16).toUpperCase().padStart(4, "0") +
              "}";
          } else {
            new_str += char;
          }
      }
    }
    new_str += '"';
    return new_str;
  }

  #utfCodepoint(codepoint) {
    return `//utfcodepoint(${globalThis.String.fromCodePoint(codepoint.value)})`;
  }

  #bit_array(bits) {
    if (bits.bitSize === 0) {
      return "<<>>";
    }

    let acc = "<<";

    for (let i = 0; i < bits.byteSize - 1; i++) {
      acc += bits.byteAt(i).toString();
      acc += ", ";
    }

    if (bits.byteSize * 8 === bits.bitSize) {
      acc += bits.byteAt(bits.byteSize - 1).toString();
    } else {
      const trailingBitsCount = bits.bitSize % 8;
      acc += bits.byteAt(bits.byteSize - 1) >> (8 - trailingBitsCount);
      acc += `:size(${trailingBitsCount})`;
    }

    acc += ">>";
    return acc;
  }
}

