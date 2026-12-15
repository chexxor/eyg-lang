import { CustomType as $CustomType } from "./gleam.mjs";

export class CBInt extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBInt = ($0) => new CBInt($0);
export const CBOR$isCBInt = (value) => value instanceof CBInt;
export const CBOR$CBInt$0 = (value) => value[0];

export class CBString extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBString = ($0) => new CBString($0);
export const CBOR$isCBString = (value) => value instanceof CBString;
export const CBOR$CBString$0 = (value) => value[0];

export class CBFloat extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBFloat = ($0) => new CBFloat($0);
export const CBOR$isCBFloat = (value) => value instanceof CBFloat;
export const CBOR$CBFloat$0 = (value) => value[0];

export class CBMap extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBMap = ($0) => new CBMap($0);
export const CBOR$isCBMap = (value) => value instanceof CBMap;
export const CBOR$CBMap$0 = (value) => value[0];

export class CBArray extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBArray = ($0) => new CBArray($0);
export const CBOR$isCBArray = (value) => value instanceof CBArray;
export const CBOR$CBArray$0 = (value) => value[0];

export class CBBool extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBBool = ($0) => new CBBool($0);
export const CBOR$isCBBool = (value) => value instanceof CBBool;
export const CBOR$CBBool$0 = (value) => value[0];

export class CBNull extends $CustomType {}
export const CBOR$CBNull$const = new CBNull();
export const CBOR$CBNull = () => CBOR$CBNull$const;
export const CBOR$isCBNull = (value) => value instanceof CBNull;

export class CBUndefined extends $CustomType {}
export const CBOR$CBUndefined$const = new CBUndefined();
export const CBOR$CBUndefined = () => CBOR$CBUndefined$const;
export const CBOR$isCBUndefined = (value) => value instanceof CBUndefined;

export class CBBinary extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CBOR$CBBinary = ($0) => new CBBinary($0);
export const CBOR$isCBBinary = (value) => value instanceof CBBinary;
export const CBOR$CBBinary$0 = (value) => value[0];

export class CBTagged extends $CustomType {
  constructor($0, $1) {
    super();
    this[0] = $0;
    this[1] = $1;
  }
}
export const CBOR$CBTagged = ($0, $1) => new CBTagged($0, $1);
export const CBOR$isCBTagged = (value) => value instanceof CBTagged;
export const CBOR$CBTagged$0 = (value) => value[0];
export const CBOR$CBTagged$1 = (value) => value[1];

export const a = undefined;
