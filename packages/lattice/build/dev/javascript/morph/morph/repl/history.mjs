import * as $state from "../../../eyg_interpreter/eyg/interpreter/state.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { CustomType as $CustomType } from "../../gleam.mjs";
import * as $buffer from "../../morph/buffer.mjs";

export class Entry extends $CustomType {
  constructor(outcome, effects, buffer) {
    super();
    this.outcome = outcome;
    this.effects = effects;
    this.buffer = buffer;
  }
}
export const Entry$Entry = (outcome, effects, buffer) =>
  new Entry(outcome, effects, buffer);
export const Entry$isEntry = (value) => value instanceof Entry;
export const Entry$Entry$outcome = (value) => value.outcome;
export const Entry$Entry$0 = (value) => value.outcome;
export const Entry$Entry$effects = (value) => value.effects;
export const Entry$Entry$1 = (value) => value.effects;
export const Entry$Entry$buffer = (value) => value.buffer;
export const Entry$Entry$2 = (value) => value.buffer;

export class Success extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Outcome$Success = ($0) => new Success($0);
export const Outcome$isSuccess = (value) => value instanceof Success;
export const Outcome$Success$0 = (value) => value[0];

export class Aborted extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Outcome$Aborted = ($0) => new Aborted($0);
export const Outcome$isAborted = (value) => value instanceof Aborted;
export const Outcome$Aborted$0 = (value) => value[0];

export class Exception extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Outcome$Exception = ($0) => new Exception($0);
export const Outcome$isException = (value) => value instanceof Exception;
export const Outcome$Exception$0 = (value) => value[0];
