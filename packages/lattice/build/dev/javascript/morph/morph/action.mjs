import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../gleam_stdlib/gleam/result.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";
import * as $analysis from "../morph/analysis.mjs";
import * as $e from "../morph/editable.mjs";
import * as $p from "../morph/projection.mjs";

export class Choose extends $CustomType {
  constructor(filter, hints, rebuild) {
    super();
    this.filter = filter;
    this.hints = hints;
    this.rebuild = rebuild;
  }
}
export const Outcome$Choose = (filter, hints, rebuild) =>
  new Choose(filter, hints, rebuild);
export const Outcome$isChoose = (value) => value instanceof Choose;
export const Outcome$Choose$filter = (value) => value.filter;
export const Outcome$Choose$0 = (value) => value.filter;
export const Outcome$Choose$hints = (value) => value.hints;
export const Outcome$Choose$1 = (value) => value.hints;
export const Outcome$Choose$rebuild = (value) => value.rebuild;
export const Outcome$Choose$2 = (value) => value.rebuild;

export class Updated extends $CustomType {
  constructor(projection) {
    super();
    this.projection = projection;
  }
}
export const Outcome$Updated = (projection) => new Updated(projection);
export const Outcome$isUpdated = (value) => value instanceof Updated;
export const Outcome$Updated$projection = (value) => value.projection;
export const Outcome$Updated$0 = (value) => value.projection;

export function insert_variable(source, analysis) {
  let focus = source[0];
  let zoom = source[1];
  return try$(
    (() => {
      if (focus instanceof $p.Exp) {
        let $ = focus[0];
        if ($ instanceof $e.Variable) {
          let var$ = $[0];
          return new Ok(var$);
        } else {
          return new Ok("");
        }
      } else {
        return new Error(undefined);
      }
    })(),
    (filter) => {
      let _block;
      if (analysis instanceof Some) {
        let analysis$1 = analysis[0];
        let _pipe = $analysis.scope_vars(source, analysis$1);
        let _pipe$1 = $listx.key_unique(_pipe);
        let _pipe$2 = $listx.key_reject(_pipe$1, "_");
        _block = $listx.key_reject(_pipe$2, "$");
      } else {
        _block = $List$Empty$const;
      }
      let vars = _block;
      let rebuild = (var$) => {
        return [new $p.Exp(new $e.Variable(var$)), zoom];
      };
      return new Ok([filter, vars, rebuild]);
    },
  );
}

export function call_function(source, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    let _pipe = $analysis.count_args(source, analysis$1);
    _block = $result.unwrap(_pipe, 1);
  } else {
    _block = 1;
  }
  let args = _block;
  let $ = source[0];
  if ($ instanceof $p.Exp) {
    let $1 = $[0];
    if ($1 instanceof $e.Call) {
      let zoom = source[1];
      let func = $1[0];
      let args$1 = $1[1];
      let zoom$1 = listPrepend(
        new $p.CallArg(func, $list.reverse(args$1), $List$Empty$const),
        zoom,
      );
      return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom$1]);
    } else {
      let zoom = source[1];
      let f = $1;
      let post = $list.repeat($e.Expression$Vacant$const, args - 1);
      let zoom$1 = listPrepend(new $p.CallArg(f, $List$Empty$const, post), zoom);
      return new Ok([new $p.Exp($e.Expression$Vacant$const), zoom$1]);
    }
  } else {
    return new Error(undefined);
  }
}

export function make_record(projection, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    _block = $analysis.type_fields(projection, analysis$1);
  } else {
    _block = $List$Empty$const;
  }
  let fields = _block;
  if (fields instanceof $Empty) {
    let $ = projection[0];
    if ($ instanceof $p.Exp) {
      let zoom = projection[1];
      let value = $[0];
      return new Ok(
        new Choose(
          "",
          $List$Empty$const,
          (label) => {
            let zoom$1 = listPrepend(
              new $p.RecordValue(
                label,
                $List$Empty$const,
                $List$Empty$const,
                $p.WithLabel$Record$const,
              ),
              zoom,
            );
            return [new $p.Exp(value), zoom$1];
          },
        ),
      );
    } else if ($ instanceof $p.Assign) {
      let zoom = projection[1];
      let pattern = $.focus;
      let value = $.value;
      let pre = $.pre;
      let post = $.post;
      let tail = $.tail;
      if (pattern instanceof $p.AssignPattern) {
        let $1 = pattern[0];
        if ($1 instanceof $e.Bind) {
          let var$ = $1[0];
          let pattern$1 = new $p.AssignField(
            var$,
            var$,
            $List$Empty$const,
            $List$Empty$const,
          );
          let source = [new $p.Assign(pattern$1, value, pre, post, tail), zoom];
          return new Ok(new Updated(source));
        } else {
          return new Error(undefined);
        }
      } else {
        return new Error(undefined);
      }
    } else if ($ instanceof $p.FnParam) {
      let zoom = projection[1];
      let pattern = $.pattern;
      let pre = $.pre;
      let post = $.post;
      let body = $.body;
      if (pattern instanceof $p.AssignPattern) {
        let $1 = pattern[0];
        if ($1 instanceof $e.Bind) {
          let var$ = $1[0];
          let pattern$1 = new $p.AssignField(
            var$,
            var$,
            $List$Empty$const,
            $List$Empty$const,
          );
          let source = [new $p.FnParam(pattern$1, pre, post, body), zoom];
          return new Ok(new Updated(source));
        } else {
          return new Error(undefined);
        }
      } else {
        return new Error(undefined);
      }
    } else if ($ instanceof $p.Label) {
      return new Error(undefined);
    } else if ($ instanceof $p.Select) {
      return new Error(undefined);
    } else {
      return new Error(undefined);
    }
  } else {
    let $ = projection[0];
    if ($ instanceof $p.Exp) {
      let zoom = projection[1];
      let rest = fields.tail;
      let first = fields.head[0];
      let rest$1 = $list.map(
        rest,
        (field) => {
          let label = field[0];
          return [label, $e.Expression$Vacant$const];
        },
      );
      let zoom$1 = listPrepend(
        new $p.RecordValue(
          first,
          $List$Empty$const,
          rest$1,
          $p.WithLabel$Record$const,
        ),
        zoom,
      );
      return new Ok(
        new Updated([new $p.Exp($e.Expression$Vacant$const), zoom$1]),
      );
    } else if ($ instanceof $p.Assign) {
      let zoom = projection[1];
      let pattern = $.focus;
      let value = $.value;
      let pre = $.pre;
      let post = $.post;
      let tail = $.tail;
      if (pattern instanceof $p.AssignPattern) {
        let $1 = pattern[0];
        if ($1 instanceof $e.Bind) {
          let var$ = $1[0];
          let pattern$1 = new $p.AssignField(
            var$,
            var$,
            $List$Empty$const,
            $List$Empty$const,
          );
          let source = [new $p.Assign(pattern$1, value, pre, post, tail), zoom];
          return new Ok(new Updated(source));
        } else {
          return new Error(undefined);
        }
      } else {
        return new Error(undefined);
      }
    } else if ($ instanceof $p.FnParam) {
      let zoom = projection[1];
      let pattern = $.pattern;
      let pre = $.pre;
      let post = $.post;
      let body = $.body;
      if (pattern instanceof $p.AssignPattern) {
        let $1 = pattern[0];
        if ($1 instanceof $e.Bind) {
          let var$ = $1[0];
          let pattern$1 = new $p.AssignField(
            var$,
            var$,
            $List$Empty$const,
            $List$Empty$const,
          );
          let source = [new $p.FnParam(pattern$1, pre, post, body), zoom];
          return new Ok(new Updated(source));
        } else {
          return new Error(undefined);
        }
      } else {
        return new Error(undefined);
      }
    } else if ($ instanceof $p.Label) {
      return new Error(undefined);
    } else if ($ instanceof $p.Select) {
      return new Error(undefined);
    } else {
      return new Error(undefined);
    }
  }
}

export function make_empty_record(projection) {
  if (projection[0] instanceof $p.Exp) {
    let zoom = projection[1];
    return new Ok(
      [new $p.Exp(new $e.Record($List$Empty$const, Option$None$const)), zoom],
    );
  } else {
    return new Error(undefined);
  }
}

export function overwrite_record(projection, analysis) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (analysis instanceof Some) {
      let analysis$1 = analysis[0];
      _block = $analysis.type_fields(projection, analysis$1);
    } else {
      _block = $List$Empty$const;
    }
    let fields = _block;
    return new Ok(
      [
        fields,
        (label) => {
          return [
            new $p.Exp($e.Expression$Vacant$const),
            listPrepend(
              new $p.RecordValue(
                label,
                $List$Empty$const,
                $List$Empty$const,
                new $p.Overwrite(exp),
              ),
              zoom,
            ),
          ];
        },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function select_field(projection, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    _block = $analysis.type_fields(projection, analysis$1);
  } else {
    _block = $List$Empty$const;
  }
  let fields = _block;
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let fields$1 = fields;
    let zoom = projection[1];
    let inner = $[0];
    return new Ok(
      [
        fields$1,
        (label) => { return [new $p.Exp(new $e.Select(inner, label)), zoom]; },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function make_tagged(projection, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    _block = $analysis.type_variants(projection, analysis$1);
  } else {
    _block = $List$Empty$const;
  }
  let variants = _block;
  let $ = projection[1];
  if ($ instanceof $Empty) {
    let $1 = projection[0];
    if ($1 instanceof $p.Exp) {
      let variants$1 = variants;
      let zoom = $;
      let inner = $1[0];
      return new Ok(
        new Choose(
          "",
          variants$1,
          (label) => {
            let zoom$1 = listPrepend(
              new $p.CallArg(
                new $e.Tag(label),
                $List$Empty$const,
                $List$Empty$const,
              ),
              zoom,
            );
            return [new $p.Exp(inner), zoom$1];
          },
        ),
      );
    } else {
      return new Error(undefined);
    }
  } else {
    let $1 = projection[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.CallFn) {
        let $3 = $1[0];
        if ($3 instanceof $e.Tag) {
          let variants$1 = variants;
          let zoom = $.tail;
          let args = $2.args;
          let label = $3[0];
          return new Ok(
            new Choose(
              label,
              variants$1,
              (label) => {
                let zoom$1 = listPrepend(new $p.CallFn(args), zoom);
                return [new $p.Exp(new $e.Tag(label)), zoom$1];
              },
            ),
          );
        } else {
          let variants$1 = variants;
          let zoom = $;
          let inner = $3;
          return new Ok(
            new Choose(
              "",
              variants$1,
              (label) => {
                let zoom$1 = listPrepend(
                  new $p.CallArg(
                    new $e.Tag(label),
                    $List$Empty$const,
                    $List$Empty$const,
                  ),
                  zoom,
                );
                return [new $p.Exp(inner), zoom$1];
              },
            ),
          );
        }
      } else {
        let variants$1 = variants;
        let zoom = $;
        let inner = $1[0];
        return new Ok(
          new Choose(
            "",
            variants$1,
            (label) => {
              let zoom$1 = listPrepend(
                new $p.CallArg(
                  new $e.Tag(label),
                  $List$Empty$const,
                  $List$Empty$const,
                ),
                zoom,
              );
              return [new $p.Exp(inner), zoom$1];
            },
          ),
        );
      }
    } else {
      return new Error(undefined);
    }
  }
}

export function make_case(projection, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    _block = $analysis.type_variants(projection, analysis$1);
  } else {
    _block = $List$Empty$const;
  }
  let variants = _block;
  if (variants instanceof $Empty) {
    let $ = projection[0];
    if ($ instanceof $p.Exp) {
      let zoom = projection[1];
      let top = $[0];
      return new Ok(
        new Choose(
          "",
          $List$Empty$const,
          (label) => {
            let zoom$1 = listPrepend(
              new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  label,
                  $List$Empty$const,
                  $List$Empty$const,
                  Option$None$const,
                ),
                zoom,
              ),
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        ),
      );
    } else if ($ instanceof $p.Match) {
      let variants$1 = variants;
      let zoom = projection[1];
      let top = $.top;
      let label = $.label;
      let branch = $.branch;
      let pre = $.pre;
      let post = $.post;
      let otherwise = $.otherwise;
      let used = $list.flatten(
        listPrepend(
          $listx.keys(pre),
          listPrepend(
            listPrepend(label, $List$Empty$const),
            listPrepend($listx.keys(post), $List$Empty$const),
          ),
        ),
      );
      let others = $list.filter(
        variants$1,
        (v) => { return !$list.contains(used, v[0]); },
      );
      return new Ok(
        new Choose(
          "",
          others,
          (new$) => {
            let zoom$1 = listPrepend(
              new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  new$,
                  listPrepend([label, branch], pre),
                  post,
                  otherwise,
                ),
                zoom,
              ),
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        ),
      );
    } else {
      return new Error(undefined);
    }
  } else {
    let $ = projection[0];
    if ($ instanceof $p.Exp) {
      let zoom = projection[1];
      let rest = variants.tail;
      let first = variants.head[0];
      let top = $[0];
      let rest$1 = $list.map(
        rest,
        (match) => {
          let label = match[0];
          return [
            label,
            new $e.Function(
              listPrepend(new $e.Bind("_"), $List$Empty$const),
              $e.Expression$Vacant$const,
            ),
          ];
        },
      );
      let focus = new $p.Exp($e.Expression$Vacant$const);
      return new Ok(
        new Updated(
          [
            focus,
            listPrepend(
              new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  first,
                  $List$Empty$const,
                  rest$1,
                  Option$None$const,
                ),
                zoom,
              ),
            ),
          ],
        ),
      );
    } else if ($ instanceof $p.Match) {
      let variants$1 = variants;
      let zoom = projection[1];
      let top = $.top;
      let label = $.label;
      let branch = $.branch;
      let pre = $.pre;
      let post = $.post;
      let otherwise = $.otherwise;
      let used = $list.flatten(
        listPrepend(
          $listx.keys(pre),
          listPrepend(
            listPrepend(label, $List$Empty$const),
            listPrepend($listx.keys(post), $List$Empty$const),
          ),
        ),
      );
      let others = $list.filter(
        variants$1,
        (v) => { return !$list.contains(used, v[0]); },
      );
      return new Ok(
        new Choose(
          "",
          others,
          (new$) => {
            let zoom$1 = listPrepend(
              new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
              listPrepend(
                new $p.CaseMatch(
                  top,
                  new$,
                  listPrepend([label, branch], pre),
                  post,
                  otherwise,
                ),
                zoom,
              ),
            );
            return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
          },
        ),
      );
    } else {
      return new Error(undefined);
    }
  }
}

export function make_open_case(projection, analysis) {
  let _block;
  if (analysis instanceof Some) {
    let analysis$1 = analysis[0];
    _block = $analysis.type_variants(projection, analysis$1);
  } else {
    _block = $List$Empty$const;
  }
  let variants = _block;
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let top = $[0];
    return new Ok(
      [
        "",
        variants,
        (label) => {
          let zoom$1 = listPrepend(
            new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
            listPrepend(
              new $p.CaseMatch(
                top,
                label,
                $List$Empty$const,
                $List$Empty$const,
                new Some(
                  new $e.Function(
                    listPrepend(new $e.Bind("_"), $List$Empty$const),
                    $e.Expression$Vacant$const,
                  ),
                ),
              ),
              zoom,
            ),
          );
          return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
        },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function perform(source, analysis) {
  let focus = source[0];
  let zoom = source[1];
  let _block;
  if (analysis instanceof Some) {
    let context = analysis[0].context;
    _block = context.effects;
  } else {
    _block = $List$Empty$const;
  }
  let hints = _block;
  if (focus instanceof $p.Exp) {
    let lift = focus[0];
    let rebuild = (label) => {
      let zoom$1 = listPrepend(
        new $p.CallArg(
          new $e.Perform(label),
          $List$Empty$const,
          $List$Empty$const,
        ),
        zoom,
      );
      return [new $p.Exp(lift), zoom$1];
    };
    return new Ok(["", hints, rebuild]);
  } else {
    return new Error(undefined);
  }
}

export function insert_builtin(projection, builtins) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (exp instanceof $e.Builtin) {
      let id = exp[0];
      _block = id;
    } else {
      _block = "";
    }
    let filter = _block;
    return new Ok(
      [
        filter,
        builtins,
        (id) => { return [new $p.Exp(new $e.Builtin(id)), zoom]; },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

export function insert_named_reference(projection) {
  let $ = projection[0];
  if ($ instanceof $p.Exp) {
    let zoom = projection[1];
    let exp = $[0];
    let _block;
    if (exp instanceof $e.Reference) {
      let $1 = exp[0];
      if ($1 instanceof $ir.Pinned) {
        let release = $1.release;
        _block = new Some(release);
      } else {
        _block = Option$None$const;
      }
    } else {
      _block = Option$None$const;
    }
    let current = _block;
    return new Ok(
      [
        current,
        (release) => {
          return [new $p.Exp(new $e.Reference(new $ir.Pinned(release))), zoom];
        },
      ],
    );
  } else {
    return new Error(undefined);
  }
}

function extend_pattern_before(pattern) {
  if (pattern instanceof $p.AssignField) {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(
      (label) => {
        return new $p.AssignBind(
          label,
          label,
          pre,
          listPrepend([field, var$], post),
        );
      },
    );
  } else if (pattern instanceof $p.AssignBind) {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(
      (label) => {
        return new $p.AssignBind(
          label,
          label,
          pre,
          listPrepend([field, var$], post),
        );
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function extend_before(source) {
  let $ = source[1];
  if ($ instanceof $Empty) {
    let $1 = source[0];
    if ($1 instanceof $p.Assign) {
      let zoom = $;
      let pattern = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      return try$(
        extend_pattern_before(pattern),
        (rebuild) => {
          let rebuild$1 = (label) => {
            return [
              new $p.Assign(rebuild(label), value, pre, post, then$),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild$1));
        },
      );
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pattern;
      if ($2 instanceof $p.AssignPattern) {
        let $3 = $2[0];
        if ($3 instanceof $e.Bind) {
          let zoom = $;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          let pattern = $3;
          let post$1 = listPrepend(pattern, post);
          let rebuild = (label) => {
            return [
              new $p.FnParam(
                new $p.AssignPattern(new $e.Bind(label)),
                pre,
                post$1,
                body,
              ),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild));
        } else {
          let zoom = $;
          let pattern = $2;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          return try$(
            extend_pattern_before(pattern),
            (rebuild) => {
              let rebuild$1 = (label) => {
                return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
              };
              return new Ok(new Choose("", $List$Empty$const, rebuild$1));
            },
          );
        }
      } else {
        let zoom = $;
        let pattern = $2;
        let pre = $1.pre;
        let post = $1.post;
        let body = $1.body;
        return try$(
          extend_pattern_before(pattern),
          (rebuild) => {
            let rebuild$1 = (label) => {
              return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild$1));
          },
        );
      }
    } else if ($1 instanceof $p.Label) {
      let zoom = $;
      let label = $1.label;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      let post$1 = listPrepend([label, value], post);
      let rebuild = (label) => {
        let zoom$1 = listPrepend(
          new $p.RecordValue(label, pre, post$1, for$),
          zoom,
        );
        return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let branch = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let post$1 = listPrepend([label, branch], post);
      let rebuild = (label) => {
        let branch$1 = new $e.Function(
          listPrepend(new $e.Bind("_"), $List$Empty$const),
          $e.Expression$Vacant$const,
        );
        let focus = new $p.Match(top, label, branch$1, pre, post$1, otherwise);
        return [focus, zoom];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else {
      return new Error(undefined);
    }
  } else {
    let $1 = source[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.CallArg) {
        let rest = $.tail;
        let item = $1[0];
        let func = $2.func;
        let pre = $2.pre;
        let post = $2.post;
        let zoom = listPrepend(
          new $p.CallArg(func, pre, listPrepend(item, post)),
          rest,
        );
        return new Ok(
          new Updated([new $p.Exp($e.Expression$Vacant$const), zoom]),
        );
      } else if ($2 instanceof $p.Body) {
        let $3 = $.tail;
        if ($3 instanceof $Empty) {
          return new Error(undefined);
        } else {
          let $4 = $3.head;
          if ($4 instanceof $p.CaseMatch) {
            let branch = $1[0];
            let args = $2.args;
            let zoom = $3.tail;
            let top = $4.top;
            let label = $4.label;
            let pre = $4.pre;
            let post = $4.post;
            let otherwise = $4.otherwise;
            let post$1 = listPrepend(
              [label, new $e.Function(args, branch)],
              post,
            );
            let rebuild = (label) => {
              let zoom$1 = listPrepend(
                new $p.Body(args),
                listPrepend(
                  new $p.CaseMatch(top, label, pre, post$1, otherwise),
                  zoom,
                ),
              );
              return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild));
          } else {
            return new Error(undefined);
          }
        }
      } else if ($2 instanceof $p.ListItem) {
        let rest = $.tail;
        let item = $1[0];
        let pre = $2.pre;
        let post = $2.post;
        let tail = $2.tail;
        let zoom = listPrepend(
          new $p.ListItem(pre, listPrepend(item, post), tail),
          rest,
        );
        return new Ok(
          new Updated([new $p.Exp($e.Expression$Vacant$const), zoom]),
        );
      } else if ($2 instanceof $p.ListTail) {
        let rest = $.tail;
        let tail = $1[0];
        let pre = $2.items;
        let zoom = listPrepend(
          new $p.ListItem(pre, $List$Empty$const, new Some(tail)),
          rest,
        );
        return new Ok(
          new Updated([new $p.Exp($e.Expression$Vacant$const), zoom]),
        );
      } else if ($2 instanceof $p.CaseMatch) {
        let zoom = $.tail;
        let branch = $1[0];
        let top = $2.top;
        let label = $2.label;
        let pre = $2.pre;
        let post = $2.post;
        let otherwise = $2.otherwise;
        let post$1 = listPrepend([label, branch], post);
        let rebuild = (label) => {
          let zoom$1 = listPrepend(
            new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
            listPrepend(
              new $p.CaseMatch(top, label, pre, post$1, otherwise),
              zoom,
            ),
          );
          return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
        };
        return new Ok(new Choose("", $List$Empty$const, rebuild));
      } else {
        return new Error(undefined);
      }
    } else if ($1 instanceof $p.Assign) {
      let zoom = $;
      let pattern = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      return try$(
        extend_pattern_before(pattern),
        (rebuild) => {
          let rebuild$1 = (label) => {
            return [
              new $p.Assign(rebuild(label), value, pre, post, then$),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild$1));
        },
      );
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pattern;
      if ($2 instanceof $p.AssignPattern) {
        let $3 = $2[0];
        if ($3 instanceof $e.Bind) {
          let zoom = $;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          let pattern = $3;
          let post$1 = listPrepend(pattern, post);
          let rebuild = (label) => {
            return [
              new $p.FnParam(
                new $p.AssignPattern(new $e.Bind(label)),
                pre,
                post$1,
                body,
              ),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild));
        } else {
          let zoom = $;
          let pattern = $2;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          return try$(
            extend_pattern_before(pattern),
            (rebuild) => {
              let rebuild$1 = (label) => {
                return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
              };
              return new Ok(new Choose("", $List$Empty$const, rebuild$1));
            },
          );
        }
      } else {
        let zoom = $;
        let pattern = $2;
        let pre = $1.pre;
        let post = $1.post;
        let body = $1.body;
        return try$(
          extend_pattern_before(pattern),
          (rebuild) => {
            let rebuild$1 = (label) => {
              return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild$1));
          },
        );
      }
    } else if ($1 instanceof $p.Label) {
      let zoom = $;
      let label = $1.label;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      let post$1 = listPrepend([label, value], post);
      let rebuild = (label) => {
        let zoom$1 = listPrepend(
          new $p.RecordValue(label, pre, post$1, for$),
          zoom,
        );
        return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let branch = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let post$1 = listPrepend([label, branch], post);
      let rebuild = (label) => {
        let branch$1 = new $e.Function(
          listPrepend(new $e.Bind("_"), $List$Empty$const),
          $e.Expression$Vacant$const,
        );
        let focus = new $p.Match(top, label, branch$1, pre, post$1, otherwise);
        return [focus, zoom];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else {
      return new Error(undefined);
    }
  }
}

function extend_pattern_after(pattern) {
  if (pattern instanceof $p.AssignField) {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(
      (label) => {
        return new $p.AssignBind(
          label,
          label,
          listPrepend([field, var$], pre),
          post,
        );
      },
    );
  } else if (pattern instanceof $p.AssignBind) {
    let field = pattern.field;
    let var$ = pattern.var;
    let pre = pattern.pre;
    let post = pattern.post;
    return new Ok(
      (label) => {
        return new $p.AssignBind(
          label,
          label,
          listPrepend([field, var$], pre),
          post,
        );
      },
    );
  } else {
    return new Error(undefined);
  }
}

export function extend_after(source) {
  let $ = source[1];
  if ($ instanceof $Empty) {
    let $1 = source[0];
    if ($1 instanceof $p.Assign) {
      let zoom = $;
      let pattern = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      return try$(
        extend_pattern_after(pattern),
        (rebuild) => {
          let rebuild$1 = (label) => {
            return [
              new $p.Assign(rebuild(label), value, pre, post, then$),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild$1));
        },
      );
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pattern;
      if ($2 instanceof $p.AssignPattern) {
        let $3 = $2[0];
        if ($3 instanceof $e.Bind) {
          let zoom = $;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          let pattern = $3;
          let pre$1 = listPrepend(pattern, pre);
          let rebuild = (label) => {
            return [
              new $p.FnParam(
                new $p.AssignPattern(new $e.Bind(label)),
                pre$1,
                post,
                body,
              ),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild));
        } else {
          let zoom = $;
          let pattern = $2;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          return try$(
            extend_pattern_after(pattern),
            (rebuild) => {
              let rebuild$1 = (label) => {
                return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
              };
              return new Ok(new Choose("", $List$Empty$const, rebuild$1));
            },
          );
        }
      } else {
        let zoom = $;
        let pattern = $2;
        let pre = $1.pre;
        let post = $1.post;
        let body = $1.body;
        return try$(
          extend_pattern_after(pattern),
          (rebuild) => {
            let rebuild$1 = (label) => {
              return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild$1));
          },
        );
      }
    } else if ($1 instanceof $p.Label) {
      let zoom = $;
      let label = $1.label;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      let pre$1 = listPrepend([label, value], pre);
      let rebuild = (label) => {
        let zoom$1 = listPrepend(
          new $p.RecordValue(label, pre$1, post, for$),
          zoom,
        );
        return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let branch = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let pre$1 = listPrepend([label, branch], pre);
      let rebuild = (label) => {
        let branch$1 = new $e.Function(
          listPrepend(new $e.Bind("_"), $List$Empty$const),
          $e.Expression$Vacant$const,
        );
        let focus = new $p.Match(top, label, branch$1, pre$1, post, otherwise);
        return [focus, zoom];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else {
      return new Error(undefined);
    }
  } else {
    let $1 = source[0];
    if ($1 instanceof $p.Exp) {
      let $2 = $.head;
      if ($2 instanceof $p.CallArg) {
        let rest = $.tail;
        let item = $1[0];
        let func = $2.func;
        let pre = $2.pre;
        let post = $2.post;
        let zoom = listPrepend(
          new $p.CallArg(func, listPrepend(item, pre), post),
          rest,
        );
        return new Ok(
          new Updated([new $p.Exp($e.Expression$Vacant$const), zoom]),
        );
      } else if ($2 instanceof $p.Body) {
        let $3 = $.tail;
        if ($3 instanceof $Empty) {
          return new Error(undefined);
        } else {
          let $4 = $3.head;
          if ($4 instanceof $p.CaseMatch) {
            let branch = $1[0];
            let args = $2.args;
            let zoom = $3.tail;
            let top = $4.top;
            let label = $4.label;
            let pre = $4.pre;
            let post = $4.post;
            let otherwise = $4.otherwise;
            let pre$1 = listPrepend([label, new $e.Function(args, branch)], pre);
            let rebuild = (label) => {
              let zoom$1 = listPrepend(
                new $p.Body(args),
                listPrepend(
                  new $p.CaseMatch(top, label, pre$1, post, otherwise),
                  zoom,
                ),
              );
              return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild));
          } else {
            return new Error(undefined);
          }
        }
      } else if ($2 instanceof $p.ListItem) {
        let rest = $.tail;
        let item = $1[0];
        let pre = $2.pre;
        let post = $2.post;
        let tail = $2.tail;
        let zoom = listPrepend(
          new $p.ListItem(listPrepend(item, pre), post, tail),
          rest,
        );
        return new Ok(
          new Updated([new $p.Exp($e.Expression$Vacant$const), zoom]),
        );
      } else if ($2 instanceof $p.CaseMatch) {
        let zoom = $.tail;
        let branch = $1[0];
        let top = $2.top;
        let label = $2.label;
        let pre = $2.pre;
        let post = $2.post;
        let otherwise = $2.otherwise;
        let pre$1 = listPrepend([label, branch], pre);
        let rebuild = (label) => {
          let zoom$1 = listPrepend(
            new $p.Body(listPrepend(new $e.Bind("_"), $List$Empty$const)),
            listPrepend(
              new $p.CaseMatch(top, label, pre$1, post, otherwise),
              zoom,
            ),
          );
          return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
        };
        return new Ok(new Choose("", $List$Empty$const, rebuild));
      } else {
        return new Error(undefined);
      }
    } else if ($1 instanceof $p.Assign) {
      let zoom = $;
      let pattern = $1.focus;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let then$ = $1.tail;
      return try$(
        extend_pattern_after(pattern),
        (rebuild) => {
          let rebuild$1 = (label) => {
            return [
              new $p.Assign(rebuild(label), value, pre, post, then$),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild$1));
        },
      );
    } else if ($1 instanceof $p.FnParam) {
      let $2 = $1.pattern;
      if ($2 instanceof $p.AssignPattern) {
        let $3 = $2[0];
        if ($3 instanceof $e.Bind) {
          let zoom = $;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          let pattern = $3;
          let pre$1 = listPrepend(pattern, pre);
          let rebuild = (label) => {
            return [
              new $p.FnParam(
                new $p.AssignPattern(new $e.Bind(label)),
                pre$1,
                post,
                body,
              ),
              zoom,
            ];
          };
          return new Ok(new Choose("", $List$Empty$const, rebuild));
        } else {
          let zoom = $;
          let pattern = $2;
          let pre = $1.pre;
          let post = $1.post;
          let body = $1.body;
          return try$(
            extend_pattern_after(pattern),
            (rebuild) => {
              let rebuild$1 = (label) => {
                return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
              };
              return new Ok(new Choose("", $List$Empty$const, rebuild$1));
            },
          );
        }
      } else {
        let zoom = $;
        let pattern = $2;
        let pre = $1.pre;
        let post = $1.post;
        let body = $1.body;
        return try$(
          extend_pattern_after(pattern),
          (rebuild) => {
            let rebuild$1 = (label) => {
              return [new $p.FnParam(rebuild(label), pre, post, body), zoom];
            };
            return new Ok(new Choose("", $List$Empty$const, rebuild$1));
          },
        );
      }
    } else if ($1 instanceof $p.Label) {
      let zoom = $;
      let label = $1.label;
      let value = $1.value;
      let pre = $1.pre;
      let post = $1.post;
      let for$ = $1.for;
      let pre$1 = listPrepend([label, value], pre);
      let rebuild = (label) => {
        let zoom$1 = listPrepend(
          new $p.RecordValue(label, pre$1, post, for$),
          zoom,
        );
        return [new $p.Exp($e.Expression$Vacant$const), zoom$1];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else if ($1 instanceof $p.Match) {
      let zoom = $;
      let top = $1.top;
      let label = $1.label;
      let branch = $1.branch;
      let pre = $1.pre;
      let post = $1.post;
      let otherwise = $1.otherwise;
      let pre$1 = listPrepend([label, branch], pre);
      let rebuild = (label) => {
        let branch$1 = new $e.Function(
          listPrepend(new $e.Bind("_"), $List$Empty$const),
          $e.Expression$Vacant$const,
        );
        let focus = new $p.Match(top, label, branch$1, pre$1, post, otherwise);
        return [focus, zoom];
      };
      return new Ok(new Choose("", $List$Empty$const, rebuild));
    } else {
      return new Error(undefined);
    }
  }
}
