import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import { CustomType as $CustomType } from "../../gleam.mjs";

export class NotAFunction extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Reason$NotAFunction = (value) => new NotAFunction(value);
export const Reason$isNotAFunction = (value) => value instanceof NotAFunction;
export const Reason$NotAFunction$value = (value) => value.value;
export const Reason$NotAFunction$0 = (value) => value.value;

export class UndefinedVariable extends $CustomType {
  constructor(variable) {
    super();
    this.variable = variable;
  }
}
export const Reason$UndefinedVariable = (variable) =>
  new UndefinedVariable(variable);
export const Reason$isUndefinedVariable = (value) =>
  value instanceof UndefinedVariable;
export const Reason$UndefinedVariable$variable = (value) => value.variable;
export const Reason$UndefinedVariable$0 = (value) => value.variable;

export class UndefinedBuiltin extends $CustomType {
  constructor(identifier) {
    super();
    this.identifier = identifier;
  }
}
export const Reason$UndefinedBuiltin = (identifier) =>
  new UndefinedBuiltin(identifier);
export const Reason$isUndefinedBuiltin = (value) =>
  value instanceof UndefinedBuiltin;
export const Reason$UndefinedBuiltin$identifier = (value) => value.identifier;
export const Reason$UndefinedBuiltin$0 = (value) => value.identifier;

export class UndefinedReference extends $CustomType {
  constructor(reference) {
    super();
    this.reference = reference;
  }
}
export const Reason$UndefinedReference = (reference) =>
  new UndefinedReference(reference);
export const Reason$isUndefinedReference = (value) =>
  value instanceof UndefinedReference;
export const Reason$UndefinedReference$reference = (value) => value.reference;
export const Reason$UndefinedReference$0 = (value) => value.reference;

export class Vacant extends $CustomType {}
export const Reason$Vacant$const = new Vacant();
export const Reason$Vacant = () => Reason$Vacant$const;
export const Reason$isVacant = (value) => value instanceof Vacant;

export class NoMatch extends $CustomType {
  constructor(term) {
    super();
    this.term = term;
  }
}
export const Reason$NoMatch = (term) => new NoMatch(term);
export const Reason$isNoMatch = (value) => value instanceof NoMatch;
export const Reason$NoMatch$term = (value) => value.term;
export const Reason$NoMatch$0 = (value) => value.term;

export class UnhandledEffect extends $CustomType {
  constructor(label, value) {
    super();
    this.label = label;
    this.value = value;
  }
}
export const Reason$UnhandledEffect = (label, value) =>
  new UnhandledEffect(label, value);
export const Reason$isUnhandledEffect = (value) =>
  value instanceof UnhandledEffect;
export const Reason$UnhandledEffect$label = (value) => value.label;
export const Reason$UnhandledEffect$0 = (value) => value.label;
export const Reason$UnhandledEffect$value = (value) => value.value;
export const Reason$UnhandledEffect$1 = (value) => value.value;

export class IncorrectTerm extends $CustomType {
  constructor(expected, got) {
    super();
    this.expected = expected;
    this.got = got;
  }
}
export const Reason$IncorrectTerm = (expected, got) =>
  new IncorrectTerm(expected, got);
export const Reason$isIncorrectTerm = (value) => value instanceof IncorrectTerm;
export const Reason$IncorrectTerm$expected = (value) => value.expected;
export const Reason$IncorrectTerm$0 = (value) => value.expected;
export const Reason$IncorrectTerm$got = (value) => value.got;
export const Reason$IncorrectTerm$1 = (value) => value.got;

export class MissingField extends $CustomType {
  constructor(label) {
    super();
    this.label = label;
  }
}
export const Reason$MissingField = (label) => new MissingField(label);
export const Reason$isMissingField = (value) => value instanceof MissingField;
export const Reason$MissingField$label = (value) => value.label;
export const Reason$MissingField$0 = (value) => value.label;

export class Unrepresentable extends $CustomType {
  constructor(builtin, args) {
    super();
    this.builtin = builtin;
    this.args = args;
  }
}
export const Reason$Unrepresentable = (builtin, args) =>
  new Unrepresentable(builtin, args);
export const Reason$isUnrepresentable = (value) =>
  value instanceof Unrepresentable;
export const Reason$Unrepresentable$builtin = (value) => value.builtin;
export const Reason$Unrepresentable$0 = (value) => value.builtin;
export const Reason$Unrepresentable$args = (value) => value.args;
export const Reason$Unrepresentable$1 = (value) => value.args;
