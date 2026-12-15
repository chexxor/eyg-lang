import * as $cache from "../../eyg_hub/eyg/hub/cache.mjs";
import * as $istate from "../../eyg_interpreter/eyg/interpreter/state.mjs";
import { CustomType as $CustomType } from "../gleam.mjs";

export class Exception extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Run$Exception = ($0) => new Exception($0);
export const Run$isException = (value) => value instanceof Exception;
export const Run$Exception$0 = (value) => value[0];

export class Aborted extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Run$Aborted = ($0) => new Aborted($0);
export const Run$isAborted = (value) => value instanceof Aborted;
export const Run$Aborted$0 = (value) => value[0];

export class Handling extends $CustomType {
  constructor(task_id, env, k) {
    super();
    this.task_id = task_id;
    this.env = env;
    this.k = k;
  }
}
export const Run$Handling = (task_id, env, k) => new Handling(task_id, env, k);
export const Run$isHandling = (value) => value instanceof Handling;
export const Run$Handling$task_id = (value) => value.task_id;
export const Run$Handling$0 = (value) => value.task_id;
export const Run$Handling$env = (value) => value.env;
export const Run$Handling$1 = (value) => value.env;
export const Run$Handling$k = (value) => value.k;
export const Run$Handling$2 = (value) => value.k;

export class Blocked extends $CustomType {
  constructor(dep, env, k) {
    super();
    this.dep = dep;
    this.env = env;
    this.k = k;
  }
}
export const Run$Blocked = (dep, env, k) => new Blocked(dep, env, k);
export const Run$isBlocked = (value) => value instanceof Blocked;
export const Run$Blocked$dep = (value) => value.dep;
export const Run$Blocked$0 = (value) => value.dep;
export const Run$Blocked$env = (value) => value.env;
export const Run$Blocked$1 = (value) => value.env;
export const Run$Blocked$k = (value) => value.k;
export const Run$Blocked$2 = (value) => value.k;
