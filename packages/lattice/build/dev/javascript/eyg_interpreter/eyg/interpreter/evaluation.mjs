import * as $state from "../../eyg/interpreter/state.mjs";
import { Ok, CustomType as $CustomType } from "../../gleam.mjs";

export class Done extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Evaluation$Done = ($0) => new Done($0);
export const Evaluation$isDone = (value) => value instanceof Done;
export const Evaluation$Done$0 = (value) => value[0];

export class Conclude extends $CustomType {
  constructor(break$, resume) {
    super();
    this.break = break$;
    this.resume = resume;
  }
}
export const Evaluation$Conclude = (break$, resume) =>
  new Conclude(break$, resume);
export const Evaluation$isConclude = (value) => value instanceof Conclude;
export const Evaluation$Conclude$break = (value) => value.break;
export const Evaluation$Conclude$0 = (value) => value.break;
export const Evaluation$Conclude$resume = (value) => value.resume;
export const Evaluation$Conclude$1 = (value) => value.resume;

/**
 * Ask the host to finish an expression or block evaluation.
 */
export function await$(returned) {
  if (returned instanceof Ok) {
    let value = returned[0];
    return new Done(new Ok(value));
  } else {
    let debug = returned[0];
    return new Conclude(debug, (var0) => { return new Done(var0); });
  }
}

export function then$(evaluation, next) {
  if (evaluation instanceof Done) {
    let value = evaluation[0];
    return next(value);
  } else {
    let returned = evaluation.break;
    let resume = evaluation.resume;
    return new Conclude(
      returned,
      (outcome) => { return then$(resume(outcome), next); },
    );
  }
}

export function map(evaluation, transform) {
  return then$(evaluation, (value) => { return new Done(transform(value)); });
}
