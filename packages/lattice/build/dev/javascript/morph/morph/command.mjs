import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import {
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";

export class NoKeyBinding extends $CustomType {
  constructor(key) {
    super();
    this.key = key;
  }
}
export const Failure$NoKeyBinding = (key) => new NoKeyBinding(key);
export const Failure$isNoKeyBinding = (value) => value instanceof NoKeyBinding;
export const Failure$NoKeyBinding$key = (value) => value.key;
export const Failure$NoKeyBinding$0 = (value) => value.key;

export class ActionFailed extends $CustomType {
  constructor(action) {
    super();
    this.action = action;
  }
}
export const Failure$ActionFailed = (action) => new ActionFailed(action);
export const Failure$isActionFailed = (value) => value instanceof ActionFailed;
export const Failure$ActionFailed$action = (value) => value.action;
export const Failure$ActionFailed$0 = (value) => value.action;

export function fail_message(reason) {
  if (reason instanceof NoKeyBinding) {
    let key = reason.key;
    return $string.concat(
      listPrepend(
        "No action bound for key '",
        listPrepend(key, listPrepend("'", $List$Empty$const)),
      ),
    );
  } else {
    let action = reason.action;
    return $string.concat(
      listPrepend(
        "Action ",
        listPrepend(
          action,
          listPrepend(" not possible at this position", $List$Empty$const),
        ),
      ),
    );
  }
}
