import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../gleam_stdlib/gleam/result.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import * as $non_empty_list from "../../non_empty_list/non_empty_list.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "../gleam.mjs";
import * as $e from "../morph/editable.mjs";

const FILEPATH = "src/morph/projection.gleam";

export class AssignStatement extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const AssignFocus$AssignStatement = ($0) => new AssignStatement($0);
export const AssignFocus$isAssignStatement = (value) =>
  value instanceof AssignStatement;
export const AssignFocus$AssignStatement$0 = (value) => value[0];

export class AssignPattern extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const AssignFocus$AssignPattern = ($0) => new AssignPattern($0);
export const AssignFocus$isAssignPattern = (value) =>
  value instanceof AssignPattern;
export const AssignFocus$AssignPattern$0 = (value) => value[0];

export class AssignField extends $CustomType {
  constructor(field, var$, pre, post) {
    super();
    this.field = field;
    this.var = var$;
    this.pre = pre;
    this.post = post;
  }
}
export const AssignFocus$AssignField = (field, var$, pre, post) =>
  new AssignField(field, var$, pre, post);
export const AssignFocus$isAssignField = (value) =>
  value instanceof AssignField;
export const AssignFocus$AssignField$field = (value) => value.field;
export const AssignFocus$AssignField$0 = (value) => value.field;
export const AssignFocus$AssignField$var = (value) => value.var;
export const AssignFocus$AssignField$1 = (value) => value.var;
export const AssignFocus$AssignField$pre = (value) => value.pre;
export const AssignFocus$AssignField$2 = (value) => value.pre;
export const AssignFocus$AssignField$post = (value) => value.post;
export const AssignFocus$AssignField$3 = (value) => value.post;

export class AssignBind extends $CustomType {
  constructor(field, var$, pre, post) {
    super();
    this.field = field;
    this.var = var$;
    this.pre = pre;
    this.post = post;
  }
}
export const AssignFocus$AssignBind = (field, var$, pre, post) =>
  new AssignBind(field, var$, pre, post);
export const AssignFocus$isAssignBind = (value) => value instanceof AssignBind;
export const AssignFocus$AssignBind$field = (value) => value.field;
export const AssignFocus$AssignBind$0 = (value) => value.field;
export const AssignFocus$AssignBind$var = (value) => value.var;
export const AssignFocus$AssignBind$1 = (value) => value.var;
export const AssignFocus$AssignBind$pre = (value) => value.pre;
export const AssignFocus$AssignBind$2 = (value) => value.pre;
export const AssignFocus$AssignBind$post = (value) => value.post;
export const AssignFocus$AssignBind$3 = (value) => value.post;

export class Exp extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Focus$Exp = ($0) => new Exp($0);
export const Focus$isExp = (value) => value instanceof Exp;
export const Focus$Exp$0 = (value) => value[0];

export class Assign extends $CustomType {
  constructor(focus, value, pre, post, tail) {
    super();
    this.focus = focus;
    this.value = value;
    this.pre = pre;
    this.post = post;
    this.tail = tail;
  }
}
export const Focus$Assign = (focus, value, pre, post, tail) =>
  new Assign(focus, value, pre, post, tail);
export const Focus$isAssign = (value) => value instanceof Assign;
export const Focus$Assign$focus = (value) => value.focus;
export const Focus$Assign$0 = (value) => value.focus;
export const Focus$Assign$value = (value) => value.value;
export const Focus$Assign$1 = (value) => value.value;
export const Focus$Assign$pre = (value) => value.pre;
export const Focus$Assign$2 = (value) => value.pre;
export const Focus$Assign$post = (value) => value.post;
export const Focus$Assign$3 = (value) => value.post;
export const Focus$Assign$tail = (value) => value.tail;
export const Focus$Assign$4 = (value) => value.tail;

export class FnParam extends $CustomType {
  constructor(pattern, pre, post, body) {
    super();
    this.pattern = pattern;
    this.pre = pre;
    this.post = post;
    this.body = body;
  }
}
export const Focus$FnParam = (pattern, pre, post, body) =>
  new FnParam(pattern, pre, post, body);
export const Focus$isFnParam = (value) => value instanceof FnParam;
export const Focus$FnParam$pattern = (value) => value.pattern;
export const Focus$FnParam$0 = (value) => value.pattern;
export const Focus$FnParam$pre = (value) => value.pre;
export const Focus$FnParam$1 = (value) => value.pre;
export const Focus$FnParam$post = (value) => value.post;
export const Focus$FnParam$2 = (value) => value.post;
export const Focus$FnParam$body = (value) => value.body;
export const Focus$FnParam$3 = (value) => value.body;

export class Label extends $CustomType {
  constructor(label, value, pre, post, for$) {
    super();
    this.label = label;
    this.value = value;
    this.pre = pre;
    this.post = post;
    this.for = for$;
  }
}
export const Focus$Label = (label, value, pre, post, for$) =>
  new Label(label, value, pre, post, for$);
export const Focus$isLabel = (value) => value instanceof Label;
export const Focus$Label$label = (value) => value.label;
export const Focus$Label$0 = (value) => value.label;
export const Focus$Label$value = (value) => value.value;
export const Focus$Label$1 = (value) => value.value;
export const Focus$Label$pre = (value) => value.pre;
export const Focus$Label$2 = (value) => value.pre;
export const Focus$Label$post = (value) => value.post;
export const Focus$Label$3 = (value) => value.post;
export const Focus$Label$for = (value) => value.for;
export const Focus$Label$4 = (value) => value.for;

export class Select extends $CustomType {
  constructor(label, from) {
    super();
    this.label = label;
    this.from = from;
  }
}
export const Focus$Select = (label, from) => new Select(label, from);
export const Focus$isSelect = (value) => value instanceof Select;
export const Focus$Select$label = (value) => value.label;
export const Focus$Select$0 = (value) => value.label;
export const Focus$Select$from = (value) => value.from;
export const Focus$Select$1 = (value) => value.from;

export class Match extends $CustomType {
  constructor(top, label, branch, pre, post, otherwise) {
    super();
    this.top = top;
    this.label = label;
    this.branch = branch;
    this.pre = pre;
    this.post = post;
    this.otherwise = otherwise;
  }
}
export const Focus$Match = (top, label, branch, pre, post, otherwise) =>
  new Match(top, label, branch, pre, post, otherwise);
export const Focus$isMatch = (value) => value instanceof Match;
export const Focus$Match$top = (value) => value.top;
export const Focus$Match$0 = (value) => value.top;
export const Focus$Match$label = (value) => value.label;
export const Focus$Match$1 = (value) => value.label;
export const Focus$Match$branch = (value) => value.branch;
export const Focus$Match$2 = (value) => value.branch;
export const Focus$Match$pre = (value) => value.pre;
export const Focus$Match$3 = (value) => value.pre;
export const Focus$Match$post = (value) => value.post;
export const Focus$Match$4 = (value) => value.post;
export const Focus$Match$otherwise = (value) => value.otherwise;
export const Focus$Match$5 = (value) => value.otherwise;

export class Record extends $CustomType {}
export const WithLabel$Record$const = new Record();
export const WithLabel$Record = () => WithLabel$Record$const;
export const WithLabel$isRecord = (value) => value instanceof Record;

export class Overwrite extends $CustomType {
  constructor(original) {
    super();
    this.original = original;
  }
}
export const WithLabel$Overwrite = (original) => new Overwrite(original);
export const WithLabel$isOverwrite = (value) => value instanceof Overwrite;
export const WithLabel$Overwrite$original = (value) => value.original;
export const WithLabel$Overwrite$0 = (value) => value.original;

export class BlockValue extends $CustomType {
  constructor(pattern, pre, post, then$) {
    super();
    this.pattern = pattern;
    this.pre = pre;
    this.post = post;
    this.then$ = then$;
  }
}
export const Break$BlockValue = (pattern, pre, post, then$) =>
  new BlockValue(pattern, pre, post, then$);
export const Break$isBlockValue = (value) => value instanceof BlockValue;
export const Break$BlockValue$pattern = (value) => value.pattern;
export const Break$BlockValue$0 = (value) => value.pattern;
export const Break$BlockValue$pre = (value) => value.pre;
export const Break$BlockValue$1 = (value) => value.pre;
export const Break$BlockValue$post = (value) => value.post;
export const Break$BlockValue$2 = (value) => value.post;
export const Break$BlockValue$then = (value) => value.then$;
export const Break$BlockValue$3 = (value) => value.then$;

export class BlockTail extends $CustomType {
  constructor(assignments) {
    super();
    this.assignments = assignments;
  }
}
export const Break$BlockTail = (assignments) => new BlockTail(assignments);
export const Break$isBlockTail = (value) => value instanceof BlockTail;
export const Break$BlockTail$assignments = (value) => value.assignments;
export const Break$BlockTail$0 = (value) => value.assignments;

export class CallFn extends $CustomType {
  constructor(args) {
    super();
    this.args = args;
  }
}
export const Break$CallFn = (args) => new CallFn(args);
export const Break$isCallFn = (value) => value instanceof CallFn;
export const Break$CallFn$args = (value) => value.args;
export const Break$CallFn$0 = (value) => value.args;

export class CallArg extends $CustomType {
  constructor(func, pre, post) {
    super();
    this.func = func;
    this.pre = pre;
    this.post = post;
  }
}
export const Break$CallArg = (func, pre, post) => new CallArg(func, pre, post);
export const Break$isCallArg = (value) => value instanceof CallArg;
export const Break$CallArg$func = (value) => value.func;
export const Break$CallArg$0 = (value) => value.func;
export const Break$CallArg$pre = (value) => value.pre;
export const Break$CallArg$1 = (value) => value.pre;
export const Break$CallArg$post = (value) => value.post;
export const Break$CallArg$2 = (value) => value.post;

export class Body extends $CustomType {
  constructor(args) {
    super();
    this.args = args;
  }
}
export const Break$Body = (args) => new Body(args);
export const Break$isBody = (value) => value instanceof Body;
export const Break$Body$args = (value) => value.args;
export const Break$Body$0 = (value) => value.args;

export class ListItem extends $CustomType {
  constructor(pre, post, tail) {
    super();
    this.pre = pre;
    this.post = post;
    this.tail = tail;
  }
}
export const Break$ListItem = (pre, post, tail) =>
  new ListItem(pre, post, tail);
export const Break$isListItem = (value) => value instanceof ListItem;
export const Break$ListItem$pre = (value) => value.pre;
export const Break$ListItem$0 = (value) => value.pre;
export const Break$ListItem$post = (value) => value.post;
export const Break$ListItem$1 = (value) => value.post;
export const Break$ListItem$tail = (value) => value.tail;
export const Break$ListItem$2 = (value) => value.tail;

export class ListTail extends $CustomType {
  constructor(items) {
    super();
    this.items = items;
  }
}
export const Break$ListTail = (items) => new ListTail(items);
export const Break$isListTail = (value) => value instanceof ListTail;
export const Break$ListTail$items = (value) => value.items;
export const Break$ListTail$0 = (value) => value.items;

export class RecordValue extends $CustomType {
  constructor(label, pre, post, for$) {
    super();
    this.label = label;
    this.pre = pre;
    this.post = post;
    this.for = for$;
  }
}
export const Break$RecordValue = (label, pre, post, for$) =>
  new RecordValue(label, pre, post, for$);
export const Break$isRecordValue = (value) => value instanceof RecordValue;
export const Break$RecordValue$label = (value) => value.label;
export const Break$RecordValue$0 = (value) => value.label;
export const Break$RecordValue$pre = (value) => value.pre;
export const Break$RecordValue$1 = (value) => value.pre;
export const Break$RecordValue$post = (value) => value.post;
export const Break$RecordValue$2 = (value) => value.post;
export const Break$RecordValue$for = (value) => value.for;
export const Break$RecordValue$3 = (value) => value.for;

export class SelectValue extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Break$SelectValue = (label) => new SelectValue(label);
export const Break$isSelectValue = (value) => value instanceof SelectValue;
export const Break$SelectValue$label = (value) => value.label;
export const Break$SelectValue$0 = (value) => value.label;

export class OverwriteTail extends $CustomType {
  constructor(fields) {
    super();
    this.fields = fields;
  }
}
export const Break$OverwriteTail = (fields) => new OverwriteTail(fields);
export const Break$isOverwriteTail = (value) => value instanceof OverwriteTail;
export const Break$OverwriteTail$fields = (value) => value.fields;
export const Break$OverwriteTail$0 = (value) => value.fields;

export class CaseTop extends $CustomType {
  constructor(branches, otherwise) {
    super();
    this.branches = branches;
    this.otherwise = otherwise;
  }
}
export const Break$CaseTop = (branches, otherwise) =>
  new CaseTop(branches, otherwise);
export const Break$isCaseTop = (value) => value instanceof CaseTop;
export const Break$CaseTop$branches = (value) => value.branches;
export const Break$CaseTop$0 = (value) => value.branches;
export const Break$CaseTop$otherwise = (value) => value.otherwise;
export const Break$CaseTop$1 = (value) => value.otherwise;

export class CaseMatch extends $CustomType {
  constructor(top, label, pre, post, otherwise) {
    super();
    this.top = top;
    this.label = label;
    this.pre = pre;
    this.post = post;
    this.otherwise = otherwise;
  }
}
export const Break$CaseMatch = (top, label, pre, post, otherwise) =>
  new CaseMatch(top, label, pre, post, otherwise);
export const Break$isCaseMatch = (value) => value instanceof CaseMatch;
export const Break$CaseMatch$top = (value) => value.top;
export const Break$CaseMatch$0 = (value) => value.top;
export const Break$CaseMatch$label = (value) => value.label;
export const Break$CaseMatch$1 = (value) => value.label;
export const Break$CaseMatch$pre = (value) => value.pre;
export const Break$CaseMatch$2 = (value) => value.pre;
export const Break$CaseMatch$post = (value) => value.post;
export const Break$CaseMatch$3 = (value) => value.post;
export const Break$CaseMatch$otherwise = (value) => value.otherwise;
export const Break$CaseMatch$4 = (value) => value.otherwise;

export class CaseTail extends $CustomType {
  constructor(top, branches) {
    super();
    this.top = top;
    this.branches = branches;
  }
}
export const Break$CaseTail = (top, branches) => new CaseTail(top, branches);
export const Break$isCaseTail = (value) => value instanceof CaseTail;
export const Break$CaseTail$top = (value) => value.top;
export const Break$CaseTail$0 = (value) => value.top;
export const Break$CaseTail$branches = (value) => value.branches;
export const Break$CaseTail$1 = (value) => value.branches;

export const empty = [
  /* @__PURE__ */ new Exp($e.Expression$Vacant$const),
  $List$Empty$const,
];

/**
 * return a projection with everything selected
 */
export function all(source) {
  return [new Exp(source), $List$Empty$const];
}

export function path_to_zoom(loop$zoom, loop$acc) {
  while (true) {
    let zoom = loop$zoom;
    let acc = loop$acc;
    if (zoom instanceof $Empty) {
      return acc;
    } else {
      let z = zoom.head;
      let rest = zoom.tail;
      let _block;
      if (z instanceof BlockValue) {
        let pre = z.pre;
        _block = listPrepend($list.length(pre), listPrepend(1, acc));
      } else if (z instanceof BlockTail) {
        let assigns = z.assignments;
        _block = listPrepend($list.length(assigns), acc);
      } else if (z instanceof CallFn) {
        _block = listPrepend(0, acc);
      } else if (z instanceof CallArg) {
        let pre = z.pre;
        _block = listPrepend($list.length(pre) + 1, acc);
      } else if (z instanceof Body) {
        let args = z.args;
        _block = listPrepend($list.length(args), acc);
      } else if (z instanceof ListItem) {
        let pre = z.pre;
        _block = listPrepend($list.length(pre), acc);
      } else if (z instanceof ListTail) {
        let items = z.items;
        _block = listPrepend($list.length(items), acc);
      } else if (z instanceof RecordValue) {
        let pre = z.pre;
        _block = listPrepend($list.length(pre) * 2 + 1, acc);
      } else if (z instanceof SelectValue) {
        _block = listPrepend(0, acc);
      } else if (z instanceof OverwriteTail) {
        let fields = z.fields;
        _block = listPrepend($list.length(fields) * 2, acc);
      } else if (z instanceof CaseTop) {
        _block = listPrepend(0, acc);
      } else if (z instanceof CaseMatch) {
        let pre = z.pre;
        _block = listPrepend($list.length(pre) + 1, listPrepend(0, acc));
      } else {
        let branches = z.branches;
        _block = listPrepend($list.length(branches) + 1, acc);
      }
      let acc$1 = _block;
      loop$zoom = rest;
      loop$acc = acc$1;
    }
  }
}

export function path(projection) {
  let focus = projection[0];
  let zoom = projection[1];
  let rev = $list.reverse(path_to_zoom(zoom, $List$Empty$const));
  let _block;
  if (focus instanceof Exp) {
    _block = rev;
  } else if (focus instanceof Assign) {
    let $ = focus.focus;
    if ($ instanceof AssignStatement) {
      let pre = focus.pre;
      _block = listPrepend($list.length(pre), rev);
    } else if ($ instanceof AssignPattern) {
      let pre = focus.pre;
      _block = listPrepend(0, listPrepend($list.length(pre), rev));
    } else if ($ instanceof AssignField) {
      let pre = focus.pre;
      let ppre = $.pre;
      _block = listPrepend(
        $list.length(ppre) * 2,
        listPrepend(0, listPrepend($list.length(pre), rev)),
      );
    } else {
      let pre = focus.pre;
      let ppre = $.pre;
      _block = listPrepend(
        $list.length(ppre) * 2 + 1,
        listPrepend(0, listPrepend($list.length(pre), rev)),
      );
    }
  } else if (focus instanceof FnParam) {
    let $ = focus.pattern;
    if ($ instanceof AssignStatement) {
      throw makeError(
        "panic",
        FILEPATH,
        "morph/projection",
        51,
        "path",
        "fnparams dont have a statement focus",
        {}
      )
    } else if ($ instanceof AssignPattern) {
      let pre = focus.pre;
      _block = listPrepend($list.length(pre), rev);
    } else if ($ instanceof AssignField) {
      let pre = focus.pre;
      let ppre = $.pre;
      _block = listPrepend(
        $list.length(ppre) * 2,
        listPrepend($list.length(pre), rev),
      );
    } else {
      let pre = focus.pre;
      let ppre = $.pre;
      _block = listPrepend(
        $list.length(ppre) * 2 + 1,
        listPrepend($list.length(pre), rev),
      );
    }
  } else if (focus instanceof Label) {
    let pre = focus.pre;
    _block = listPrepend($list.length(pre) * 2, rev);
  } else if (focus instanceof Select) {
    _block = listPrepend(1, rev);
  } else {
    let pre = focus.pre;
    _block = listPrepend($list.length(pre) + 1, rev);
  }
  let _pipe = _block;
  return $list.reverse(_pipe);
}

export function focus_in_block(assigns, then$, path, acc) {
  let i;
  let rest;
  if (path instanceof $Empty) {
    throw makeError(
      "let_assert",
      FILEPATH,
      "morph/projection",
      89,
      "focus_in_block",
      "Pattern match failed, no pattern matched the value.",
      {
        value: path,
        start: 3075,
        end: 3104,
        pattern_start: 3086,
        pattern_end: 3097
      }
    )
  } else {
    i = path.head;
    rest = path.tail;
  }
  let $ = i === $list.length(assigns);
  if ($) {
    return do_focus_at(then$, rest, listPrepend(new BlockTail(assigns), acc));
  } else {
    let $1 = $listx.split_around(assigns, i);
    let pre;
    let pattern;
    let value;
    let post;
    if ($1 instanceof Ok) {
      pre = $1[0][0];
      post = $1[0][2];
      pattern = $1[0][1][0];
      value = $1[0][1][1];
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "morph/projection",
        93,
        "focus_in_block",
        "Pattern match failed, no pattern matched the value.",
        {
          value: $1,
          start: 3226,
          end: 3313,
          pattern_start: 3237,
          pattern_end: 3272
        }
      )
    }
    if (rest instanceof $Empty) {
      return new Ok(
        [new Assign(new AssignStatement(pattern), value, pre, post, then$), acc],
      );
    } else {
      let $2 = rest.tail;
      if ($2 instanceof $Empty) {
        let $3 = rest.head;
        if ($3 === 0) {
          return new Ok(
            [
              new Assign(new AssignPattern(pattern), value, pre, post, then$),
              acc,
            ],
          );
        } else if ($3 === 1) {
          let rest$1 = $2;
          return do_focus_at(
            value,
            rest$1,
            listPrepend(new BlockValue(pattern, pre, post, then$), acc),
          );
        } else {
          return new Error("bad sub in block");
        }
      } else if ($2.tail instanceof $Empty) {
        let $3 = rest.head;
        if ($3 === 0) {
          let i$1 = $2.head;
          if (pattern instanceof $e.Destructure) {
            let fields = pattern[0];
            let _block;
            {
              let $5 = $listx.split_around(
                $non_empty_list.to_list(fields),
                globalThis.Math.trunc(i$1 / 2),
              );
              let pre$1;
              let label;
              let var$;
              let post$1;
              if ($5 instanceof Ok) {
                pre$1 = $5[0][0];
                post$1 = $5[0][2];
                label = $5[0][1][0];
                var$ = $5[0][1][1];
              } else {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "morph/projection",
                  104,
                  "focus_in_block",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $5,
                    start: 3657,
                    end: 3777,
                    pattern_start: 3668,
                    pattern_end: 3699
                  }
                )
              }
              let $6 = i$1 % 2;
              if ($6 === 0) {
                _block = new Ok(new AssignField(label, var$, pre$1, post$1));
              } else if ($6 === 1) {
                _block = new Ok(new AssignBind(label, var$, pre$1, post$1));
              } else {
                _block = new Error("impossible result");
              }
            }
            let $4 = _block;
            let detail;
            if ($4 instanceof Ok) {
              detail = $4[0];
            } else {
              throw makeError(
                "let_assert",
                FILEPATH,
                "morph/projection",
                103,
                "focus_in_block",
                "Pattern match failed, no pattern matched the value.",
                {
                  value: $4,
                  start: 3615,
                  end: 4014,
                  pattern_start: 3626,
                  pattern_end: 3636
                }
              )
            }
            return new Ok([new Assign(detail, value, pre, post, then$), acc]);
          } else {
            return new Error("bad pattern path");
          }
        } else if ($3 === 1) {
          let rest$1 = $2;
          return do_focus_at(
            value,
            rest$1,
            listPrepend(new BlockValue(pattern, pre, post, then$), acc),
          );
        } else {
          return new Error("bad sub in block");
        }
      } else if (rest.head === 1) {
        let rest$1 = $2;
        return do_focus_at(
          value,
          rest$1,
          listPrepend(new BlockValue(pattern, pre, post, then$), acc),
        );
      } else {
        return new Error("bad sub in block");
      }
    }
  }
}

export function do_focus_at(loop$ast, loop$path, loop$acc) {
  while (true) {
    let ast = loop$ast;
    let path = loop$path;
    let acc = loop$acc;
    if (path instanceof $Empty) {
      let exp = ast;
      return new Ok([new Exp(exp), acc]);
    } else if (ast instanceof $e.Block) {
      let assigns = ast[0];
      let then$ = ast[1];
      return focus_in_block(assigns, then$, path, acc);
    } else if (ast instanceof $e.Call) {
      let $ = path.head;
      if ($ === 0) {
        let rest = path.tail;
        let func = ast[0];
        let args = ast[1];
        loop$ast = func;
        loop$path = rest;
        loop$acc = listPrepend(new CallFn(args), acc);
      } else {
        let i = $;
        let rest = path.tail;
        let func = ast[0];
        let args = ast[1];
        let $1 = $listx.split_around(args, i - 1);
        let pre;
        let value;
        let post;
        if ($1 instanceof Ok) {
          pre = $1[0][0];
          value = $1[0][1];
          post = $1[0][2];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/projection",
            183,
            "do_focus_at",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $1,
              start: 6140,
              end: 6208,
              pattern_start: 6151,
              pattern_end: 6174
            }
          )
        }
        loop$ast = value;
        loop$path = rest;
        loop$acc = listPrepend(new CallArg(func, pre, post), acc);
      }
    } else if (ast instanceof $e.Function) {
      let i = path.head;
      let rest = path.tail;
      let params = ast[0];
      let body = ast[1];
      let $ = i === $list.length(params);
      if ($) {
        loop$ast = body;
        loop$path = rest;
        loop$acc = listPrepend(new Body(params), acc);
      } else {
        let $1 = $listx.split_around(params, i);
        let pre;
        let p;
        let post;
        if ($1 instanceof Ok) {
          pre = $1[0][0];
          p = $1[0][1];
          post = $1[0][2];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/projection",
            153,
            "do_focus_at",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $1,
              start: 5057,
              end: 5119,
              pattern_start: 5068,
              pattern_end: 5087
            }
          )
        }
        let _block;
        if (rest instanceof $Empty) {
          _block = new Ok(new AssignPattern(p));
        } else if (rest.tail instanceof $Empty) {
          let i$1 = rest.head;
          if (p instanceof $e.Destructure) {
            let fields = p[0];
            let _block$1;
            {
              let $4 = $listx.split_around(
                $non_empty_list.to_list(fields),
                globalThis.Math.trunc(i$1 / 2),
              );
              let pre$1;
              let label;
              let var$;
              let post$1;
              if ($4 instanceof Ok) {
                pre$1 = $4[0][0];
                post$1 = $4[0][2];
                label = $4[0][1][0];
                var$ = $4[0][1][1];
              } else {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "morph/projection",
                  160,
                  "do_focus_at",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $4,
                    start: 5356,
                    end: 5480,
                    pattern_start: 5367,
                    pattern_end: 5398
                  }
                )
              }
              let $5 = i$1 % 2;
              if ($5 === 0) {
                _block$1 = new Ok(new AssignField(label, var$, pre$1, post$1));
              } else if ($5 === 1) {
                _block$1 = new Ok(new AssignBind(label, var$, pre$1, post$1));
              } else {
                _block$1 = new Error("impossible result");
              }
            }
            let $3 = _block$1;
            let detail;
            if ($3 instanceof Ok) {
              detail = $3[0];
            } else {
              throw makeError(
                "let_assert",
                FILEPATH,
                "morph/projection",
                159,
                "do_focus_at",
                "Pattern match failed, no pattern matched the value.",
                {
                  value: $3,
                  start: 5310,
                  end: 5741,
                  pattern_start: 5321,
                  pattern_end: 5331
                }
              )
            }
            _block = new Ok(detail);
          } else {
            _block = new Error("bad pattern path");
          }
        } else {
          _block = new Error("bad function path");
        }
        let $2 = _block;
        let detail;
        if ($2 instanceof Ok) {
          detail = $2[0];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/projection",
            154,
            "do_focus_at",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $2,
              start: 5130,
              end: 5921,
              pattern_start: 5141,
              pattern_end: 5151
            }
          )
        }
        return new Ok([new FnParam(detail, pre, post, body), acc]);
      }
    } else if (ast instanceof $e.List) {
      let i = path.head;
      let rest = path.tail;
      let items = ast[0];
      let tail = ast[1];
      let $ = i === $list.length(items);
      if ($) {
        if (tail instanceof Some) {
          let tail$1 = tail[0];
          loop$ast = tail$1;
          loop$path = rest;
          loop$acc = listPrepend(new ListTail($list.reverse(items)), acc);
        } else {
          return new Error("bad list");
        }
      } else {
        let $1 = $listx.split_around(items, i);
        let pre;
        let value;
        let post;
        if ($1 instanceof Ok) {
          pre = $1[0][0];
          value = $1[0][1];
          post = $1[0][2];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/projection",
            191,
            "do_focus_at",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $1,
              start: 6500,
              end: 6565,
              pattern_start: 6511,
              pattern_end: 6534
            }
          )
        }
        loop$ast = value;
        loop$path = rest;
        loop$acc = listPrepend(new ListItem(pre, post, tail), acc);
      }
    } else if (ast instanceof $e.Record) {
      let i = path.head;
      let rest = path.tail;
      let fields = ast[0];
      let original = ast[1];
      let field_index = globalThis.Math.trunc(i / 2);
      let $ = field_index === $list.length(fields);
      if ($) {
        if (original instanceof Some) {
          let original$1 = original[0];
          loop$ast = original$1;
          loop$path = rest;
          loop$acc = listPrepend(new OverwriteTail($list.reverse(fields)), acc);
        } else {
          return new Error("invalid record");
        }
      } else {
        let $1 = $listx.split_around(fields, field_index);
        let pre;
        let label;
        let value;
        let post;
        if ($1 instanceof Ok) {
          pre = $1[0][0];
          post = $1[0][2];
          label = $1[0][1][0];
          value = $1[0][1][1];
        } else {
          throw makeError(
            "let_assert",
            FILEPATH,
            "morph/projection",
            206,
            "do_focus_at",
            "Pattern match failed, no pattern matched the value.",
            {
              value: $1,
              start: 7016,
              end: 7114,
              pattern_start: 7027,
              pattern_end: 7060
            }
          )
        }
        let _block;
        if (original instanceof Some) {
          let original$1 = original[0];
          _block = new Overwrite(original$1);
        } else {
          _block = WithLabel$Record$const;
        }
        let for$ = _block;
        let $2 = (i % 2) === 0;
        if ($2) {
          if (rest instanceof $Empty) {
            return new Ok([new Label(label, value, pre, post, for$), acc]);
          } else {
            return new Error("cant focus within label");
          }
        } else {
          loop$ast = value;
          loop$path = rest;
          loop$acc = listPrepend(new RecordValue(label, pre, post, for$), acc);
        }
      }
    } else if (ast instanceof $e.Select) {
      let $ = path.head;
      if ($ === 0) {
        let rest = path.tail;
        let from = ast[0];
        let label = ast[1];
        let acc$1 = listPrepend(new SelectValue(label), acc);
        loop$ast = from;
        loop$path = rest;
        loop$acc = acc$1;
      } else if ($ === 1 && path.tail instanceof $Empty) {
        let from = ast[0];
        let label = ast[1];
        return new Ok([new Select(label, from), acc]);
      } else {
        return new Error("bad path into projection");
      }
    } else if (ast instanceof $e.Case) {
      let $ = path.head;
      if ($ === 0) {
        let rest = path.tail;
        let top = ast.top;
        let matches = ast.matches;
        let otherwise = ast.otherwise;
        let acc$1 = listPrepend(new CaseTop(matches, otherwise), acc);
        loop$ast = top;
        loop$path = rest;
        loop$acc = acc$1;
      } else {
        let i = $;
        let rest = path.tail;
        let top = ast.top;
        let matches = ast.matches;
        let otherwise = ast.otherwise;
        let i$1 = i - 1;
        let $1 = i$1 === $list.length(matches);
        if ($1) {
          if (otherwise instanceof Some) {
            let tail = otherwise[0];
            loop$ast = tail;
            loop$path = rest;
            loop$acc = listPrepend(new CaseTail(top, matches), acc);
          } else {
            return new Error("bad case");
          }
        } else {
          let $2 = $listx.split_around(matches, i$1);
          let pre;
          let label;
          let branch;
          let post;
          if ($2 instanceof Ok) {
            pre = $2[0][0];
            post = $2[0][2];
            label = $2[0][1][0];
            branch = $2[0][1][1];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "morph/projection",
              243,
              "do_focus_at",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $2,
                start: 8276,
                end: 8366,
                pattern_start: 8287,
                pattern_end: 8321
              }
            )
          }
          if (rest instanceof $Empty) {
            return new Ok(
              [new Match(top, label, branch, pre, post, otherwise), acc],
            );
          } else if (rest.head === 0) {
            let rest$1 = rest.tail;
            loop$ast = branch;
            loop$path = rest$1;
            loop$acc = listPrepend(
              new CaseMatch(top, label, pre, post, otherwise),
              acc,
            );
          } else {
            return new Error("bad branch");
          }
        }
      }
    } else {
      return new Error("bad path into projection");
    }
  }
}

export function focus_at(ast, path) {
  let $ = do_focus_at(ast, path, $List$Empty$const);
  let projection;
  if ($ instanceof Ok) {
    projection = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "morph/projection",
      84,
      "focus_at",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 2952,
        end: 3006,
        pattern_start: 2963,
        pattern_end: 2977
      }
    )
  }
  return projection;
}

function do_zoom_in(loop$focus, loop$zoom) {
  while (true) {
    let focus = loop$focus;
    let zoom = loop$zoom;
    if (focus instanceof Exp) {
      let ast = focus[0];
      let $ = do_focus_at(ast, listPrepend(0, $List$Empty$const), zoom);
      if ($ instanceof Ok) {
        let focus$1 = $[0][0];
        let zoom$1 = $[0][1];
        loop$focus = focus$1;
        loop$zoom = zoom$1;
      } else {
        return [focus, zoom];
      }
    } else {
      return [focus, zoom];
    }
  }
}

export function zoom_in(proj) {
  let focus = proj[0];
  let zoom = proj[1];
  return do_zoom_in(focus, zoom);
}

export function assigned_pattern(focus) {
  if (focus instanceof AssignStatement) {
    let p = focus[0];
    return p;
  } else if (focus instanceof AssignPattern) {
    let p = focus[0];
    return p;
  } else if (focus instanceof AssignField) {
    let l = focus.field;
    let v = focus.var;
    let pre = focus.pre;
    let post = focus.post;
    return new $e.Destructure(
      $list.fold(
        pre,
        $non_empty_list.new$([l, v], post),
        $non_empty_list.prepend,
      ),
    );
  } else {
    let l = focus.field;
    let v = focus.var;
    let pre = focus.pre;
    let post = focus.post;
    return new $e.Destructure(
      $list.fold(
        pre,
        $non_empty_list.new$([l, v], post),
        $non_empty_list.prepend,
      ),
    );
  }
}

function text_from_pattern(detail) {
  if (detail instanceof AssignStatement) {
    return new Error(undefined);
  } else if (detail instanceof AssignPattern) {
    let $ = detail[0];
    if ($ instanceof $e.Bind) {
      let var$ = $[0];
      return new Ok(
        [var$, (new$) => { return new AssignPattern(new $e.Bind(new$)); }],
      );
    } else {
      return new Error(undefined);
    }
  } else if (detail instanceof AssignField) {
    let label = detail.field;
    let var$ = detail.var;
    let pre = detail.pre;
    let post = detail.post;
    return new Ok(
      [label, (new$) => { return new AssignField(new$, var$, pre, post); }],
    );
  } else {
    let label = detail.field;
    let var$ = detail.var;
    let pre = detail.pre;
    let post = detail.post;
    return new Ok(
      [var$, (new$) => { return new AssignBind(label, new$, pre, post); }],
    );
  }
}

export function text(scope) {
  let focus = scope[0];
  let zoom = scope[1];
  if (focus instanceof Exp) {
    let exp = focus[0];
    return try$(
      (() => {
        if (exp instanceof $e.Variable) {
          let x = exp[0];
          return new Ok([x, (var0) => { return new $e.Variable(var0); }]);
        } else if (exp instanceof $e.String) {
          let content = exp[0];
          return new Ok([content, (var0) => { return new $e.String(var0); }]);
        } else if (exp instanceof $e.Select) {
          let inner = exp[0];
          let label = exp[1];
          return new Ok(
            [label, (_capture) => { return new $e.Select(inner, _capture); }],
          );
        } else if (exp instanceof $e.Tag) {
          let content = exp[0];
          return new Ok([content, (var0) => { return new $e.Tag(var0); }]);
        } else if (exp instanceof $e.Perform) {
          let label = exp[0];
          return new Ok([label, (var0) => { return new $e.Perform(var0); }]);
        } else if (exp instanceof $e.Deep) {
          let label = exp[0];
          return new Ok([label, (var0) => { return new $e.Deep(var0); }]);
        } else if (exp instanceof $e.Builtin) {
          let identifier = exp[0];
          return new Ok(
            [identifier, (var0) => { return new $e.Builtin(var0); }],
          );
        } else {
          return new Error(undefined);
        }
      })(),
      (_use0) => {
        let content = _use0[0];
        let build = _use0[1];
        return new Ok(
          [content, (new$) => { return [new Exp(build(new$)), zoom]; }],
        );
      },
    );
  } else if (focus instanceof Assign) {
    let detail = focus.focus;
    let value = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let then$ = focus.tail;
    return try$(
      text_from_pattern(detail),
      (_use0) => {
        let content = _use0[0];
        let build = _use0[1];
        return new Ok(
          [
            content,
            (new$) => {
              return [new Assign(build(new$), value, pre, post, then$), zoom];
            },
          ],
        );
      },
    );
  } else if (focus instanceof FnParam) {
    let detail = focus.pattern;
    let pre = focus.pre;
    let post = focus.post;
    let body = focus.body;
    return try$(
      text_from_pattern(detail),
      (_use0) => {
        let content = _use0[0];
        let build = _use0[1];
        return new Ok(
          [
            content,
            (new$) => {
              return [new FnParam(build(new$), pre, post, body), zoom];
            },
          ],
        );
      },
    );
  } else if (focus instanceof Label) {
    let label = focus.label;
    let value = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let for$ = focus.for;
    return new Ok(
      [
        label,
        (new$) => { return [new Label(new$, value, pre, post, for$), zoom]; },
      ],
    );
  } else if (focus instanceof Select) {
    let label = focus.label;
    let from = focus.from;
    return new Ok([label, (new$) => { return [new Select(new$, from), zoom]; }]);
  } else {
    let top = focus.top;
    let label = focus.label;
    let branch = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let otherwise = focus.otherwise;
    return new Ok(
      [
        label,
        (new$) => {
          return [new Match(top, new$, branch, pre, post, otherwise), zoom];
        },
      ],
    );
  }
}

function unbreak(exp, break$) {
  if (break$ instanceof BlockValue) {
    let var$ = break$.pattern;
    let pre = break$.pre;
    let post = break$.post;
    let then$ = break$.then$;
    return new $e.Block(
      $listx.gather_around(pre, [var$, exp], post),
      then$,
      true,
    );
  } else if (break$ instanceof BlockTail) {
    let assigments = break$.assignments;
    return new $e.Block(assigments, exp, true);
  } else if (break$ instanceof CallFn) {
    let args = break$.args;
    return new $e.Call(exp, args);
  } else if (break$ instanceof CallArg) {
    let f = break$.func;
    let pre = break$.pre;
    let post = break$.post;
    return new $e.Call(f, $listx.gather_around(pre, exp, post));
  } else if (break$ instanceof Body) {
    let args = break$.args;
    return new $e.Function(args, exp);
  } else if (break$ instanceof ListItem) {
    let pre = break$.pre;
    let post = break$.post;
    let tail = break$.tail;
    return new $e.List($listx.gather_around(pre, exp, post), tail);
  } else if (break$ instanceof ListTail) {
    let items = break$.items;
    return new $e.List($list.reverse(items), new Some(exp));
  } else if (break$ instanceof RecordValue) {
    let $ = break$.for;
    if ($ instanceof Record) {
      let label = break$.label;
      let pre = break$.pre;
      let post = break$.post;
      return new $e.Record(
        $listx.gather_around(pre, [label, exp], post),
        Option$None$const,
      );
    } else {
      let label = break$.label;
      let pre = break$.pre;
      let post = break$.post;
      let original = $.original;
      return new $e.Record(
        $listx.gather_around(pre, [label, exp], post),
        new Some(original),
      );
    }
  } else if (break$ instanceof SelectValue) {
    let label = break$.label;
    return new $e.Select(exp, label);
  } else if (break$ instanceof OverwriteTail) {
    let fields = break$.fields;
    return new $e.Record($list.reverse(fields), new Some(exp));
  } else if (break$ instanceof CaseTop) {
    let matches = break$.branches;
    let otherwise = break$.otherwise;
    return new $e.Case(exp, matches, otherwise);
  } else if (break$ instanceof CaseMatch) {
    let top = break$.top;
    let label = break$.label;
    let pre = break$.pre;
    let post = break$.post;
    let otherwise = break$.otherwise;
    let branches = $listx.gather_around(pre, [label, exp], post);
    return new $e.Case(top, branches, otherwise);
  } else {
    let top = break$.top;
    let branches = break$.branches;
    return new $e.Case(top, branches, new Some(exp));
  }
}

export function step(zip) {
  let focus = zip[0];
  let zoom = zip[1];
  if (focus instanceof Exp) {
    let exp = focus[0];
    if (zoom instanceof $Empty) {
      return new Error(undefined);
    } else {
      let break$ = zoom.head;
      let rest = zoom.tail;
      if (break$ instanceof BlockValue) {
        let p = break$.pattern;
        let pre = break$.pre;
        let post = break$.post;
        let then$ = break$.then$;
        return new Ok(
          [new Assign(new AssignStatement(p), exp, pre, post, then$), rest],
        );
      } else {
        return new Ok([new Exp(unbreak(exp, break$)), rest]);
      }
    }
  } else if (focus instanceof Assign) {
    let $ = focus.focus;
    if ($ instanceof AssignStatement) {
      let value = focus.value;
      let pre = focus.pre;
      let post = focus.post;
      let then$ = focus.tail;
      let p = $[0];
      return new Ok(
        [
          new Exp(
            new $e.Block(
              $listx.gather_around(pre, [p, value], post),
              then$,
              true,
            ),
          ),
          zoom,
        ],
      );
    } else if ($ instanceof AssignPattern) {
      let value = focus.value;
      let pre = focus.pre;
      let post = focus.post;
      let then$ = focus.tail;
      let p = $[0];
      return new Ok(
        [new Assign(new AssignStatement(p), value, pre, post, then$), zoom],
      );
    } else {
      let detail = $;
      let value = focus.value;
      let pre = focus.pre;
      let post = focus.post;
      let then$ = focus.tail;
      return new Ok(
        [
          new Assign(
            new AssignPattern(assigned_pattern(detail)),
            value,
            pre,
            post,
            then$,
          ),
          zoom,
        ],
      );
    }
  } else if (focus instanceof FnParam) {
    let $ = focus.pattern;
    if ($ instanceof AssignPattern) {
      let pre = focus.pre;
      let post = focus.post;
      let body = focus.body;
      let p = $[0];
      return new Ok(
        [
          new Exp(new $e.Function($listx.gather_around(pre, p, post), body)),
          zoom,
        ],
      );
    } else {
      let detail = $;
      let pre = focus.pre;
      let post = focus.post;
      let body = focus.body;
      return new Ok(
        [
          new FnParam(
            new AssignPattern(assigned_pattern(detail)),
            pre,
            post,
            body,
          ),
          zoom,
        ],
      );
    }
  } else if (focus instanceof Label) {
    let l = focus.label;
    let value = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let for$ = focus.for;
    let _block;
    if (for$ instanceof Record) {
      _block = Option$None$const;
    } else {
      let original = for$.original;
      _block = new Some(original);
    }
    let original = _block;
    return new Ok(
      [
        new Exp(
          new $e.Record($listx.gather_around(pre, [l, value], post), original),
        ),
        zoom,
      ],
    );
  } else if (focus instanceof Select) {
    let label = focus.label;
    let from = focus.from;
    return new Ok([new Exp(new $e.Select(from, label)), zoom]);
  } else {
    let top = focus.top;
    let label = focus.label;
    let branch = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let otherwise = focus.otherwise;
    let matches = $listx.gather_around(pre, [label, branch], post);
    return new Ok([new Exp(new $e.Case(top, matches, otherwise)), zoom]);
  }
}

export function rebuild(loop$zip) {
  while (true) {
    let zip = loop$zip;
    let focus = zip[0];
    let zoom = zip[1];
    if (zoom instanceof $Empty && focus instanceof Exp) {
      let e = focus[0];
      return e;
    } else {
      let $ = step(zip);
      let zip$1;
      if ($ instanceof Ok) {
        zip$1 = $[0];
      } else {
        throw makeError(
          "let_assert",
          FILEPATH,
          "morph/projection",
          436,
          "rebuild",
          "Pattern match failed, no pattern matched the value.",
          {
            value: $,
            start: 13507,
            end: 13537,
            pattern_start: 13518,
            pattern_end: 13525
          }
        )
      }
      loop$zip = zip$1;
    }
  }
}

export function blank(projection) {
  if (projection[1] instanceof $Empty) {
    let $ = projection[0];
    if ($ instanceof Exp && $[0] instanceof $e.Vacant) {
      return true;
    } else {
      return false;
    }
  } else {
    return false;
  }
}
