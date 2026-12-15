import * as $infer from "../../eyg_analysis/eyg/analysis/inference/levels_j/contextual.mjs";
import * as $binding from "../../eyg_analysis/eyg/analysis/type_/binding.mjs";
import * as $debug from "../../eyg_analysis/eyg/analysis/type_/binding/debug.mjs";
import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $dict from "../../gleam_stdlib/gleam/dict.mjs";
import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { None, Some } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import * as $v1 from "../../multiformats/multiformats/cid/v1.mjs";
import {
  Ok,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";
import * as $buffer from "../morph/buffer.mjs";
import * as $picker from "../morph/picker.mjs";

export class Operation extends $CustomType {
  constructor(name, apply) {
    super();
    this.name = name;
    this.apply = apply;
  }
}
export const Operation$Operation = (name, apply) => new Operation(name, apply);
export const Operation$isOperation = (value) => value instanceof Operation;
export const Operation$Operation$name = (value) => value.name;
export const Operation$Operation$0 = (value) => value.name;
export const Operation$Operation$apply = (value) => value.apply;
export const Operation$Operation$1 = (value) => value.apply;

export class Resolved extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Continue$Resolved = ($0) => new Resolved($0);
export const Continue$isResolved = (value) => value instanceof Resolved;
export const Continue$Resolved$0 = (value) => value[0];

export class UserInput extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Continue$UserInput = ($0) => new UserInput($0);
export const Continue$isUserInput = (value) => value instanceof UserInput;
export const Continue$UserInput$0 = (value) => value[0];

export class PickSingle extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const UserInput$PickSingle = ($0, $1) => new PickSingle($0, $1);
export const UserInput$isPickSingle = (value) => value instanceof PickSingle;
export const UserInput$PickSingle$0 = (value) => value[0];
export const UserInput$PickSingle$1 = (value) => value[1];

export class PickCid extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const UserInput$PickCid = ($0, $1) => new PickCid($0, $1);
export const UserInput$isPickCid = (value) => value instanceof PickCid;
export const UserInput$PickCid$0 = (value) => value[0];
export const UserInput$PickCid$1 = (value) => value[1];

export class PickRelease extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const UserInput$PickRelease = ($0, $1) => new PickRelease($0, $1);
export const UserInput$isPickRelease = (value) => value instanceof PickRelease;
export const UserInput$PickRelease$0 = (value) => value[0];
export const UserInput$PickRelease$1 = (value) => value[1];

export class EnterText extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const UserInput$EnterText = ($0, $1) => new EnterText($0, $1);
export const UserInput$isEnterText = (value) => value instanceof EnterText;
export const UserInput$EnterText$0 = (value) => value[0];
export const UserInput$EnterText$1 = (value) => value[1];

export class EnterInteger extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const UserInput$EnterInteger = ($0, $1) => new EnterInteger($0, $1);
export const UserInput$isEnterInteger = (value) =>
  value instanceof EnterInteger;
export const UserInput$EnterInteger$0 = (value) => value[0];
export const UserInput$EnterInteger$1 = (value) => value[1];

/**
 * create an operation from better actions that always resolve
 * 
 * @ignore
 */
function transform(name, func) {
  let apply = (buffer) => {
    return $result.map(func(buffer), (var0) => { return new Resolved(var0); });
  };
  return new Operation(name, apply);
}

export function delete$() {
  return transform("delete", $buffer.delete$);
}

export function redo() {
  return transform("redo", $buffer.redo);
}

export function undo() {
  return transform("undo", $buffer.undo);
}

function do_insert(buffer) {
  return $result.map(
    $buffer.insert(buffer),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return new UserInput(
        new PickSingle($picker.new$(value, $List$Empty$const), rebuild),
      );
    },
  );
}

export function insert() {
  return new Operation("insert", do_insert);
}

export function insert_binary() {
  return transform("create list", $buffer.insert_binary);
}

function do_insert_string(buffer) {
  return $result.map(
    $buffer.insert_string(buffer),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return new UserInput(new EnterText(value, rebuild));
    },
  );
}

export function insert_string() {
  return new Operation("insert string", do_insert_string);
}

function do_insert_integer(buffer) {
  return $result.map(
    $buffer.insert_integer(buffer),
    (_use0) => {
      let value = _use0[0];
      let rebuild = _use0[1];
      return new UserInput(new EnterInteger(value, rebuild));
    },
  );
}

export function insert_integer() {
  return new Operation("insert integer", do_insert_integer);
}

function do_insert_variable(buffer) {
  return $result.map(
    $buffer.insert_variable(buffer),
    (rebuild) => {
      let _block;
      let _pipe = $buffer.target_scope(buffer);
      let _pipe$1 = $result.unwrap(_pipe, $List$Empty$const);
      let _pipe$2 = $listx.key_unique(_pipe$1);
      _block = $listx.key_filter_fn(
        _pipe$2,
        (var$) => {
          return !$string.starts_with(var$, "_") && !$string.starts_with(
            var$,
            "$",
          );
        },
      );
      let scope = _block;
      let _block$1;
      let $ = buffer.analysis;
      if ($ instanceof Some) {
        let analysis = $[0];
        _block$1 = $listx.value_map(
          scope,
          (scheme) => {
            let $1 = $binding.instantiate(scheme, 0, analysis.bindings);
            let type_ = $1[0];
            let bindings = $1[1];
            let _pipe$3 = $binding.resolve(type_, bindings);
            return $debug.mono(_pipe$3);
          },
        );
      } else {
        _block$1 = $List$Empty$const;
      }
      let hints = _block$1;
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function insert_variable() {
  return new Operation("insert variable", do_insert_variable);
}

function do_insert_function(buffer) {
  return $result.map(
    $buffer.insert_function(buffer),
    (rebuild) => {
      return new UserInput(
        new PickSingle($picker.new$("", $List$Empty$const), rebuild),
      );
    },
  );
}

export function insert_function() {
  return new Operation("create function", do_insert_function);
}

export function call_once() {
  return transform("call", $buffer.call_once);
}

function do_call_function(buffer) {
  return $result.map(
    $buffer.call_many(buffer),
    (rebuild) => {
      let _block;
      let _pipe = $buffer.target_arity(buffer);
      _block = $result.unwrap(_pipe, 1);
      let arity = _block;
      return new Resolved(rebuild(arity));
    },
  );
}

export function call_function() {
  return new Operation("call function", do_call_function);
}

export function call_with() {
  return transform("call", $buffer.call_with);
}

export function create_empty_list() {
  return transform("create list", $buffer.create_empty_list);
}

export function create_list() {
  return transform("create list", $buffer.create_list);
}

export function spread() {
  return transform("spread", $buffer.spread);
}

function do_create_record(buffer) {
  return $result.map(
    $buffer.create_record(buffer),
    (rebuild) => {
      let hints = $buffer.fields(buffer);
      if (hints instanceof $Empty) {
        let rebuild$1 = (label) => {
          return rebuild(listPrepend(label, $List$Empty$const));
        };
        return new UserInput(
          new PickSingle($picker.new$("", $List$Empty$const), rebuild$1),
        );
      } else {
        return new Resolved(rebuild($listx.keys(hints)));
      }
    },
  );
}

export function create_record() {
  return new Operation("create record", do_create_record);
}

export function create_empty_record() {
  return transform("create empty record", $buffer.create_empty_record);
}

function do_select_field(buffer) {
  return $result.map(
    $buffer.select_field(buffer),
    (rebuild) => {
      let hints = $listx.value_map($buffer.fields(buffer), $debug.mono);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function select_field() {
  return new Operation("select field", do_select_field);
}

function do_overwrite(buffer) {
  return $result.map(
    $buffer.overwrite(buffer),
    (rebuild) => {
      let hints = $listx.value_map($buffer.fields(buffer), $debug.mono);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function overwrite() {
  return new Operation("overwrite", do_overwrite);
}

function do_insert_tag(buffer) {
  return $result.map(
    $buffer.tag(buffer),
    (rebuild) => {
      let hints = $listx.value_map($buffer.variants(buffer), $debug.mono);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function insert_tag() {
  return new Operation("tag", do_insert_tag);
}

function do_insert_case(buffer) {
  return $result.map(
    $buffer.match(buffer),
    (rebuild) => {
      let hints = $listx.value_map($buffer.variants(buffer), $debug.mono);
      if (hints instanceof $Empty) {
        let rebuild$1 = (label) => {
          return rebuild(listPrepend(label, $List$Empty$const));
        };
        return new UserInput(
          new PickSingle($picker.new$("", $List$Empty$const), rebuild$1),
        );
      } else {
        return new Resolved(rebuild($listx.keys(hints)));
      }
    },
  );
}

export function insert_case() {
  return new Operation("insert match", do_insert_case);
}

function do_insert_before(buffer) {
  return $result.map(
    $buffer.insert_before(buffer),
    (choice) => {
      if (choice instanceof $buffer.Done) {
        let rebuild = choice[0];
        return new Resolved(rebuild);
      } else {
        let rebuild = choice[0];
        return new UserInput(
          new PickSingle($picker.new$("", $List$Empty$const), rebuild),
        );
      }
    },
  );
}

export function insert_before() {
  return new Operation("insert before", do_insert_before);
}

function do_insert_after(buffer) {
  return $result.map(
    $buffer.insert_after(buffer),
    (choice) => {
      if (choice instanceof $buffer.Done) {
        let rebuild = choice[0];
        return new Resolved(rebuild);
      } else {
        let rebuild = choice[0];
        return new UserInput(
          new PickSingle($picker.new$("", $List$Empty$const), rebuild),
        );
      }
    },
  );
}

export function insert_after() {
  return new Operation("insert after", do_insert_after);
}

function do_assign(buffer) {
  return $result.map(
    $buffer.assign(buffer),
    (rebuild) => {
      return new UserInput(
        new PickSingle($picker.new$("", $List$Empty$const), rebuild),
      );
    },
  );
}

export function assign() {
  return new Operation("assign", do_assign);
}

function do_assign_before(buffer) {
  return $result.map(
    $buffer.assign_before(buffer),
    (rebuild) => {
      return new UserInput(
        new PickSingle($picker.new$("", $List$Empty$const), rebuild),
      );
    },
  );
}

export function assign_before() {
  return new Operation("assign before", do_assign_before);
}

function render_effect(eff) {
  let lift = eff[0];
  let reply = eff[1];
  return $string.concat(
    listPrepend(
      $debug.mono(lift),
      listPrepend(" : ", listPrepend($debug.mono(reply), $List$Empty$const)),
    ),
  );
}

function effect_hints(effects) {
  return $list.map(
    effects,
    (effect) => {
      let key = effect[0];
      let types = effect[1];
      return [key, render_effect(types)];
    },
  );
}

function do_perform(buffer, effects) {
  return $result.map(
    $buffer.perform(buffer),
    (rebuild) => {
      let hints = effect_hints(effects);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function perform(effects) {
  return new Operation(
    "perform",
    (_capture) => { return do_perform(_capture, effects); },
  );
}

function do_insert_handle(buffer, effects) {
  return $result.map(
    $buffer.insert_handle(buffer),
    (rebuild) => {
      let hints = effect_hints(effects);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function insert_handle(effects) {
  return new Operation(
    "insert handle",
    (_capture) => { return do_insert_handle(_capture, effects); },
  );
}

export function poly(poly) {
  let $ = $binding.instantiate(poly, 0, $dict.new$());
  let type_ = $[0];
  return $debug.mono(type_);
}

function do_insert_builtin(buffer) {
  return $result.map(
    $buffer.insert_builtin(buffer),
    (rebuild) => {
      let hints = $listx.value_map($infer.builtins(), poly);
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function insert_builtin() {
  return new Operation("insert builtin", do_insert_builtin);
}

function do_insert_reference(buffer) {
  return $result.map(
    $buffer.insert_reference(buffer),
    (rebuild) => {
      return new UserInput(
        new PickCid($picker.new$("", $List$Empty$const), rebuild),
      );
    },
  );
}

export function insert_reference() {
  return new Operation("insert reference", do_insert_reference);
}

function do_choose_module(buffer, modules) {
  return $result.map(
    $buffer.insert_explicit_reference(buffer),
    (insert) => {
      let _block;
      let _pipe = modules;
      let _pipe$1 = $dict.to_list(_pipe);
      let _pipe$2 = $list.map(
        _pipe$1,
        (module) => {
          let name;
          name = module[0][0];
          return [name, new $ir.Relative(("/" + name) + ".eyg.json")];
        },
      );
      _block = $dict.from_list(_pipe$2);
      let choices = _block;
      let rebuild = (name) => {
        let $ = $dict.get(choices, name);
        if ($ instanceof Ok) {
          let reference = $[0];
          return insert(reference);
        } else {
          return buffer;
        }
      };
      let hints = $list.map(
        $dict.to_list(modules),
        (module) => {
          let name;
          let buffer$1;
          buffer$1 = module[1];
          name = module[0][0];
          let _block$1;
          let $ = buffer$1.analysis;
          if ($ instanceof Some) {
            let analysis = $[0];
            _block$1 = poly($infer.poly_type(analysis));
          } else {
            _block$1 = "unchecked";
          }
          let hint = _block$1;
          return [name, hint];
        },
      );
      return new UserInput(new PickSingle($picker.new$("", hints), rebuild));
    },
  );
}

export function choose_module(modules) {
  return new Operation(
    "choose module",
    (_capture) => { return do_choose_module(_capture, modules); },
  );
}

function do_choose_release(buffer, packages) {
  return $result.map(
    $buffer.insert_release(buffer),
    (rebuild) => {
      let hints = $list.map(
        packages,
        (release) => {
          let package$ = release[0];
          let version = release[1];
          return [package$, $int.to_string(version)];
        },
      );
      return new UserInput(new PickRelease($picker.new$("", hints), rebuild));
    },
  );
}

export function choose_release(packages) {
  return new Operation(
    "choose release",
    (_capture) => { return do_choose_release(_capture, packages); },
  );
}
