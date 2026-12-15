import * as $infer from "../../eyg_analysis/eyg/analysis/inference/levels_j/contextual.mjs";
import * as $error from "../../eyg_analysis/eyg/analysis/type_/binding/error.mjs";
import * as $iso from "../../eyg_analysis/eyg/analysis/type_/isomorphic.mjs";
import * as $dag_json from "../../eyg_ir/eyg/ir/dag_json.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  toBitArray,
} from "../gleam.mjs";
import * as $action from "../morph/action.mjs";
import * as $analysis from "../morph/analysis.mjs";
import * as $e from "../morph/editable.mjs";
import * as $navigation from "../morph/navigation.mjs";
import * as $p from "../morph/projection.mjs";
import * as $t from "../morph/transformation.mjs";

export class Buffer extends $CustomType {
  constructor(history, projection, analysis) {
    super();
    this.history = history;
    this.projection = projection;
    this.analysis = analysis;
  }
}
export const Buffer$Buffer = (history, projection, analysis) =>
  new Buffer(history, projection, analysis);
export const Buffer$isBuffer = (value) => value instanceof Buffer;
export const Buffer$Buffer$history = (value) => value.history;
export const Buffer$Buffer$0 = (value) => value.history;
export const Buffer$Buffer$projection = (value) => value.projection;
export const Buffer$Buffer$1 = (value) => value.projection;
export const Buffer$Buffer$analysis = (value) => value.analysis;
export const Buffer$Buffer$2 = (value) => value.analysis;

export class History extends $CustomType {
  constructor(undo, redo) {
    super();
    this.undo = undo;
    this.redo = redo;
  }
}
export const History$History = (undo, redo) => new History(undo, redo);
export const History$isHistory = (value) => value instanceof History;
export const History$History$undo = (value) => value.undo;
export const History$History$0 = (value) => value.undo;
export const History$History$redo = (value) => value.redo;
export const History$History$1 = (value) => value.redo;

export class Done extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Continue$Done = ($0) => new Done($0);
export const Continue$isDone = (value) => value instanceof Done;
export const Continue$Done$0 = (value) => value[0];

export class WithString extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Continue$WithString = ($0) => new WithString($0);
export const Continue$isWithString = (value) => value instanceof WithString;
export const Continue$WithString$0 = (value) => value[0];

export const empty_history = /* @__PURE__ */ new History(
  $List$Empty$const,
  $List$Empty$const,
);

function history_new_entry(old, history) {
  let undo$1 = history.undo;
  let undo$2 = listPrepend(old, undo$1);
  return new History(undo$2, $List$Empty$const);
}

/**
 * Restoring code invalidates its analysis; dependencies and scope may differ.
 */
export function undo(buffer) {
  let history = buffer.history;
  let projection = buffer.projection;
  let $ = history.undo;
  if ($ instanceof $Empty) {
    return new Error(undefined);
  } else {
    let first = $.head;
    let rest = $.tail;
    let redo$1 = listPrepend(projection, history.redo);
    let history$1 = new History(rest, redo$1);
    return new Ok(new Buffer(history$1, first, Option$None$const));
  }
}

export function redo(buffer) {
  let history = buffer.history;
  let projection = buffer.projection;
  let $ = history.redo;
  if ($ instanceof $Empty) {
    return new Error(undefined);
  } else {
    let first = $.head;
    let rest = $.tail;
    let undo$1 = listPrepend(projection, history.undo);
    let history$1 = new History(undo$1, rest);
    return new Ok(new Buffer(history$1, first, Option$None$const));
  }
}

export function source(buffer) {
  let _pipe = buffer.projection;
  let _pipe$1 = $p.rebuild(_pipe);
  return $e.to_annotated(_pipe$1, $List$Empty$const);
}

/**
 * Check the current code. The caller resolves each reference and drives the
 * steps to completion, including when a reference is not available yet.
 */
export function check(buffer, context) {
  return $infer.bind(
    $infer.check(context, source(buffer)),
    (analysis) => {
      return new $infer.Done(
        new Buffer(buffer.history, buffer.projection, new Some(analysis)),
      );
    },
  );
}

/**
 * Invalidate analysis when the caller's scope or dependencies change.
 */
export function invalidate(buffer) {
  return new Buffer(buffer.history, buffer.projection, Option$None$const);
}

export function from_projection(projection) {
  return new Buffer(empty_history, projection, Option$None$const);
}

export function empty() {
  return from_projection($p.empty);
}

export function from_source(source) {
  let _pipe = source;
  let _pipe$1 = $e.from_annotated(_pipe);
  let _pipe$2 = $p.all(_pipe$1);
  return from_projection(_pipe$2);
}

export function update_code(buffer, new$) {
  let history = buffer.history;
  let old = buffer.projection;
  let history$1 = history_new_entry(old, history);
  return new Buffer(history$1, new$, Option$None$const);
}

export function update_position(buffer, projection) {
  return new Buffer(buffer.history, projection, buffer.analysis);
}

/**
 * Returns information for the selection, if checked and its annotation exists.
 */
export function target_info(buffer) {
  let projection = buffer.projection;
  let analysis = buffer.analysis;
  let path = $p.path(projection);
  return $result.try$(
    $option.to_result(analysis, undefined),
    (analysis) => { return $infer.info_at(analysis, $list.reverse(path)); },
  );
}

export function target_type(buffer) {
  return $result.map(target_info(buffer), (info) => { return info.type_; });
}

function row_type(loop$rows, loop$label) {
  while (true) {
    let rows = loop$rows;
    let label = loop$label;
    if (rows instanceof $iso.RowExtend) {
      let field = rows[0];
      if (field === label) {
        let value = rows[1];
        return new Ok(value);
      } else {
        let rest = rows[2];
        loop$rows = rest;
        loop$label = label;
      }
    } else {
      return new Error(undefined);
    }
  }
}

function pattern_type(pattern, type_) {
  if (pattern instanceof $p.AssignStatement) {
    return new Ok(type_);
  } else if (pattern instanceof $p.AssignPattern) {
    return new Ok(type_);
  } else if (pattern instanceof $p.AssignField) {
    let label = pattern.field;
    if (type_ instanceof $iso.Record) {
      let rows = type_[0];
      return row_type(rows, label);
    } else {
      return new Error(undefined);
    }
  } else {
    let label = pattern.field;
    if (type_ instanceof $iso.Record) {
      let rows = type_[0];
      return row_type(rows, label);
    } else {
      return new Error(undefined);
    }
  }
}

function argument_type(loop$type_, loop$index) {
  while (true) {
    let type_ = loop$type_;
    let index = loop$index;
    if (type_ instanceof $iso.Fun) {
      if (index === 0) {
        let argument = type_[0];
        return new Ok(argument);
      } else if (index > 0) {
        let returned = type_[2];
        loop$type_ = returned;
        loop$index = index - 1;
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  }
}

/**
 * Return the type under the selection
 * This approach is a bit heavy and doesn't handle match/select
 */
export function selection_type(buffer) {
  let $ = buffer.projection;
  let $1 = $[0];
  if ($1 instanceof $p.Exp) {
    return target_type(buffer);
  } else if ($1 instanceof $p.Assign) {
    let zoom = $[1];
    let pattern = $1.focus;
    let value = $1.value;
    let pre = $1.pre;
    let post = $1.post;
    let tail = $1.tail;
    let definition = [
      new $p.Exp(value),
      listPrepend(
        new $p.BlockValue($p.assigned_pattern(pattern), pre, post, tail),
        zoom,
      ),
    ];
    return $result.try$(
      target_type(new Buffer(buffer.history, definition, buffer.analysis)),
      (type_) => { return pattern_type(pattern, type_); },
    );
  } else if ($1 instanceof $p.FnParam) {
    let zoom = $[1];
    let pattern = $1.pattern;
    let pre = $1.pre;
    let post = $1.post;
    let body = $1.body;
    let params = $list.append(
      $list.reverse(pre),
      listPrepend($p.assigned_pattern(pattern), post),
    );
    let function$ = [new $p.Exp(new $e.Function(params, body)), zoom];
    return $result.try$(
      target_type(new Buffer(buffer.history, function$, buffer.analysis)),
      (type_) => {
        return $result.try$(
          argument_type(type_, $list.length(pre)),
          (argument) => { return pattern_type(pattern, argument); },
        );
      },
    );
  } else {
    return new Error(undefined);
  }
}

/**
 * Diagnostics available so far. An unchecked buffer has no diagnostics;
 * callers must inspect `analysis` before treating the code as checked.
 */
export function errors(buffer) {
  let $ = buffer.analysis;
  if ($ instanceof Some) {
    let analysis = $[0];
    return $infer.all_errors(analysis);
  } else {
    return $List$Empty$const;
  }
}

export function block_errors(buffer) {
  let _pipe = errors(buffer);
  return $list.filter(
    _pipe,
    (error) => {
      let path = error[0];
      let reason = error[1];
      let is_vacant = reason instanceof $error.Todo;
      let _block;
      if (path instanceof $Empty) {
        _block = true;
      } else if (path.tail instanceof $Empty) {
        _block = true;
      } else {
        _block = false;
      }
      let last = _block;
      return !(last && is_vacant);
    },
  );
}

export function fields(buffer) {
  let $ = target_type(buffer);
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 instanceof $iso.Record) {
      let rows = $1[0];
      return $analysis.rows(rows);
    } else {
      return $List$Empty$const;
    }
  } else {
    return $List$Empty$const;
  }
}

export function variants(buffer) {
  let $ = target_type(buffer);
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 instanceof $iso.Union) {
      let rows = $1[0];
      return $analysis.rows(rows);
    } else {
      return $List$Empty$const;
    }
  } else {
    return $List$Empty$const;
  }
}

export function target_scope(buffer) {
  return $result.map(target_info(buffer), (info) => { return info.scope; });
}

export function target_arity(buffer) {
  return $result.try$(
    target_type(buffer),
    (type_) => { return $infer.count_args(type_); },
  );
}

function navigate(buffer, navigation) {
  return $result.map(
    navigation(buffer.projection),
    (projection) => { return update_position(buffer, projection); },
  );
}

function always_navigate(state, navigation) {
  return navigate(state, (p) => { return new Ok(navigation(p)); });
}

export function next(state) {
  return always_navigate(state, $navigation.next);
}

export function previous(state) {
  return always_navigate(state, $navigation.previous);
}

export function up(state) {
  return navigate(state, $navigation.move_up);
}

export function down(state) {
  return navigate(state, $navigation.move_down);
}

export function increase(buffer) {
  return navigate(buffer, $navigation.increase);
}

export function next_vacant(buffer) {
  return navigate(buffer, $navigation.next_vacant);
}

export function toggle_open(buffer) {
  return navigate(buffer, $navigation.toggle_open);
}

function navigate_focus_at(projection, path) {
  return new Ok($p.focus_at($p.rebuild(projection), path));
}

export function focus_at(buffer, path) {
  return navigate(
    buffer,
    (_capture) => { return navigate_focus_at(_capture, path); },
  );
}

export function focus_at_reversed(buffer, reversed) {
  return focus_at(buffer, $list.reverse(reversed));
}

export function set_expression(buffer) {
  let $ = buffer.projection;
  if ($[0] instanceof $p.Exp) {
    let zoom = $[1];
    return new Ok(
      (new$) => { return update_code(buffer, [new $p.Exp(new$), zoom]); },
    );
  } else {
    return new Error(undefined);
  }
}

export function insert(buffer) {
  return $result.map(
    (() => {
      let $ = buffer.projection;
      let $1 = $[0];
      if ($1 instanceof $p.Exp) {
        let $2 = $1[0];
        if ($2 instanceof $e.String) {
          let zoom = $[1];
          let value = $2[0];
          return new Ok(
            [
              value,
              (value) => { return [new $p.Exp(new $e.String(value)), zoom]; },
            ],
          );
        } else {
          return $p.text(buffer.projection);
        }
      } else {
        return $p.text(buffer.projection);
      }
    })(),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return [value, (new$) => { return update_code(buffer, rebuild(new$)); }];
    },
  );
}

export function insert_before(buffer) {
  return $result.map(
    $action.extend_before(buffer.projection),
    (new$) => {
      if (new$ instanceof $action.Choose) {
        let rebuild = new$.rebuild;
        return new WithString(
          (label) => { return update_code(buffer, rebuild(label)); },
        );
      } else {
        let new$1 = new$.projection;
        return new Done(update_code(buffer, new$1));
      }
    },
  );
}

export function insert_after(buffer) {
  return $result.map(
    $action.extend_after(buffer.projection),
    (new$) => {
      if (new$ instanceof $action.Choose) {
        let rebuild = new$.rebuild;
        return new WithString(
          (label) => { return update_code(buffer, rebuild(label)); },
        );
      } else {
        let new$1 = new$.projection;
        return new Done(update_code(buffer, new$1));
      }
    },
  );
}

export function assign(buffer) {
  return $result.map(
    $t.assign(buffer.projection),
    (rebuild) => {
      return (new$) => {
        return update_code(buffer, rebuild(new $e.Bind(new$)));
      };
    },
  );
}

export function assign_before(buffer) {
  return $result.map(
    $t.assign_before(buffer.projection),
    (rebuild) => {
      return (new$) => {
        return update_code(buffer, rebuild(new $e.Bind(new$)));
      };
    },
  );
}

export function insert_variable(buffer) {
  return $result.map(
    $t.variable(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_function(buffer) {
  return $result.map(
    $t.function$(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function call_once(buffer) {
  return $result.map(
    $t.call(buffer.projection),
    (new$) => { return update_code(buffer, new$); },
  );
}

export function call_many(buffer) {
  return $result.map(
    $t.call_many(buffer.projection),
    (rebuild) => {
      return (count) => { return update_code(buffer, rebuild(count)); };
    },
  );
}

export function call_with(buffer) {
  return $result.map(
    $t.call_with(buffer.projection),
    (new$) => { return update_code(buffer, new$); },
  );
}

export function copy_source(buffer) {
  let $ = buffer.projection;
  let $1 = $[0];
  if ($1 instanceof $p.Exp) {
    let expression = $1[0];
    let _pipe = $e.to_annotated(expression, $List$Empty$const);
    let _pipe$1 = $dag_json.to_string(_pipe);
    return new Ok(_pipe$1);
  } else {
    return new Error(undefined);
  }
}

export function insert_integer(buffer) {
  return $result.map(
    $t.integer(buffer.projection),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return [value, (new$) => { return update_code(buffer, rebuild(new$)); }];
    },
  );
}

export function insert_string(buffer) {
  return $result.map(
    $t.string(buffer.projection),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return [value, (new$) => { return update_code(buffer, rebuild(new$)); }];
    },
  );
}

export function insert_binary(buffer) {
  return $result.map(
    set_expression(buffer),
    (rebuild) => { return rebuild(new $e.Binary(toBitArray([]))); },
  );
}

export function create_list(buffer) {
  return $result.map(
    $t.list(buffer.projection),
    (new$) => { return update_code(buffer, new$); },
  );
}

export function create_empty_list(buffer) {
  let $ = buffer.projection;
  if ($[0] instanceof $p.Exp) {
    let zoom = $[1];
    let new$ = [
      new $p.Exp(new $e.List($List$Empty$const, Option$None$const)),
      zoom,
    ];
    return new Ok(update_code(buffer, new$));
  } else {
    return new Error(undefined);
  }
}

export function spread(buffer) {
  return $result.map(
    $t.make_extensible(buffer.projection),
    (new$) => { return update_code(buffer, new$); },
  );
}

export function create_record(buffer) {
  return $result.map(
    $t.record(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function create_empty_record(buffer) {
  return $result.map(
    set_expression(buffer),
    (rebuild) => {
      return rebuild(new $e.Record($List$Empty$const, Option$None$const));
    },
  );
}

export function overwrite(buffer) {
  return $result.map(
    $t.overwrite(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function select_field(buffer) {
  return $result.map(
    $t.select_field(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function tag(buffer) {
  return $result.map(
    $t.tag(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function match(buffer) {
  return $result.map(
    $t.insert_match(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function perform(buffer) {
  return $result.map(
    $t.perform(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_handle(buffer) {
  return $result.map(
    $t.handle(buffer.projection),
    (rebuild) => {
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_builtin(buffer) {
  return $result.map(
    $t.builtin(buffer.projection),
    (_use0) => {
      let rebuild = _use0[1];
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_reference(buffer) {
  return $result.map(
    $t.insert_reference(buffer.projection),
    (_use0) => {
      let rebuild = _use0[1];
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_release(buffer) {
  return $result.map(
    $t.insert_release(buffer.projection),
    (_use0) => {
      let rebuild = _use0[1];
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function insert_explicit_reference(buffer) {
  return $result.map(
    $t.insert_explicit_reference(buffer.projection),
    (_use0) => {
      let rebuild = _use0[1];
      return (new$) => { return update_code(buffer, rebuild(new$)); };
    },
  );
}

export function delete$(buffer) {
  return $result.map(
    $t.delete$(buffer.projection),
    (new$) => { return update_code(buffer, new$); },
  );
}
