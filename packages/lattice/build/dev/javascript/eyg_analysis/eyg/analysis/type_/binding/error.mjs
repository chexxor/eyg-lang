import * as $ir from "../../../../../eyg_ir/eyg/ir/tree.mjs";
import * as $list from "../../../../../gleam_stdlib/gleam/list.mjs";
import * as $binding from "../../../../eyg/analysis/type_/binding.mjs";
import { Ok, Error, CustomType as $CustomType } from "../../../../gleam.mjs";

export class Todo extends $CustomType {}
export const Reason$Todo$const = new Todo();
export const Reason$Todo = () => Reason$Todo$const;
export const Reason$isTodo = (value) => value instanceof Todo;

export class MissingVariable extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Reason$MissingVariable = ($0) => new MissingVariable($0);
export const Reason$isMissingVariable = (value) =>
  value instanceof MissingVariable;
export const Reason$MissingVariable$0 = (value) => value[0];

export class MissingBuiltin extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Reason$MissingBuiltin = ($0) => new MissingBuiltin($0);
export const Reason$isMissingBuiltin = (value) =>
  value instanceof MissingBuiltin;
export const Reason$MissingBuiltin$0 = (value) => value[0];

export class MissingReference extends $CustomType {
  constructor(reference) {
    super();
    this.reference = reference;
  }
}
export const Reason$MissingReference = (reference) =>
  new MissingReference(reference);
export const Reason$isMissingReference = (value) =>
  value instanceof MissingReference;
export const Reason$MissingReference$reference = (value) => value.reference;
export const Reason$MissingReference$0 = (value) => value.reference;

export class TypeMismatch extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Reason$TypeMismatch = ($0, $1) => new TypeMismatch($0, $1);
export const Reason$isTypeMismatch = (value) => value instanceof TypeMismatch;
export const Reason$TypeMismatch$0 = (value) => value[0];
export const Reason$TypeMismatch$1 = (value) => value[1];

export class MissingRow extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Reason$MissingRow = ($0) => new MissingRow($0);
export const Reason$isMissingRow = (value) => value instanceof MissingRow;
export const Reason$MissingRow$0 = (value) => value[0];

export class Recursive extends $CustomType {}
export const Reason$Recursive$const = new Recursive();
export const Reason$Recursive = () => Reason$Recursive$const;
export const Reason$isRecursive = (value) => value instanceof Recursive;

export class SameTail extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const Reason$SameTail = ($0, $1) => new SameTail($0, $1);
export const Reason$isSameTail = (value) => value instanceof SameTail;
export const Reason$SameTail$0 = (value) => value[0];
export const Reason$SameTail$1 = (value) => value[1];

/**
 * Resolves the types embedded in a diagnostic using the retained bindings.
 */
export function resolve(reason, bindings) {
  if (reason instanceof TypeMismatch) {
    let expected = reason[0];
    let given = reason[1];
    return new TypeMismatch(
      $binding.resolve(expected, bindings),
      $binding.resolve(given, bindings),
    );
  } else if (reason instanceof SameTail) {
    let expected = reason[0];
    let given = reason[1];
    return new SameTail(
      $binding.resolve(expected, bindings),
      $binding.resolve(given, bindings),
    );
  } else {
    return reason;
  }
}

export function missing_references(errors) {
  let _pipe = $list.filter_map(
    errors,
    (error) => {
      let reason = error[1];
      if (reason instanceof MissingReference) {
        let ref = reason.reference;
        return new Ok(ref);
      } else {
        return new Error(undefined);
      }
    },
  );
  return $list.unique(_pipe);
}
