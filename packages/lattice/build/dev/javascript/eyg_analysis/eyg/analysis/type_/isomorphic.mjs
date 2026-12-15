import * as $list from "../../../../gleam_stdlib/gleam/list.mjs";
import {
  toList,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../../../gleam.mjs";

export class Var extends $CustomType {
  constructor(key) {
    super();
    this.key = key;
  }
}
export const Type$Var = (key) => new Var(key);
export const Type$isVar = (value) => value instanceof Var;
export const Type$Var$key = (value) => value.key;
export const Type$Var$0 = (value) => value.key;

export class Fun extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Type$Fun = ($0, $1, $2) => new Fun($0, $1, $2);
export const Type$isFun = (value) => value instanceof Fun;
export const Type$Fun$0 = (value) => value[0];
export const Type$Fun$1 = (value) => value[1];
export const Type$Fun$2 = (value) => value[2];

export class Binary extends $CustomType {}
export const Type$Binary$const = new Binary();
export const Type$Binary = () => Type$Binary$const;
export const Type$isBinary = (value) => value instanceof Binary;

export class Integer extends $CustomType {}
export const Type$Integer$const = new Integer();
export const Type$Integer = () => Type$Integer$const;
export const Type$isInteger = (value) => value instanceof Integer;

export class String extends $CustomType {}
export const Type$String$const = new String();
export const Type$String = () => Type$String$const;
export const Type$isString = (value) => value instanceof String;

export class List extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Type$List = ($0) => new List($0);
export const Type$isList = (value) => value instanceof List;
export const Type$List$0 = (value) => value[0];

export class Record extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Type$Record = ($0) => new Record($0);
export const Type$isRecord = (value) => value instanceof Record;
export const Type$Record$0 = (value) => value[0];

export class Union extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Type$Union = ($0) => new Union($0);
export const Type$isUnion = (value) => value instanceof Union;
export const Type$Union$0 = (value) => value[0];

export class Empty extends $CustomType {}
export const Type$Empty$const = new Empty();
export const Type$Empty = () => Type$Empty$const;
export const Type$isEmpty = (value) => value instanceof Empty;

export class RowExtend extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Type$RowExtend = ($0, $1, $2) => new RowExtend($0, $1, $2);
export const Type$isRowExtend = (value) => value instanceof RowExtend;
export const Type$RowExtend$0 = (value) => value[0];
export const Type$RowExtend$1 = (value) => value[1];
export const Type$RowExtend$2 = (value) => value[2];

export class EffectExtend extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Type$EffectExtend = ($0, $1, $2) => new EffectExtend($0, $1, $2);
export const Type$isEffectExtend = (value) => value instanceof EffectExtend;
export const Type$EffectExtend$0 = (value) => value[0];
export const Type$EffectExtend$1 = (value) => value[1];
export const Type$EffectExtend$2 = (value) => value[2];

export class Never extends $CustomType {}
export const Type$Never$const = new Never();
export const Type$Never = () => Type$Never$const;
export const Type$isNever = (value) => value instanceof Never;

export class Promise extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Type$Promise = ($0) => new Promise($0);
export const Type$isPromise = (value) => value instanceof Promise;
export const Type$Promise$0 = (value) => value[0];

export const unit = /* @__PURE__ */ new Record(Type$Empty$const);

export const boolean = /* @__PURE__ */ new Union(
  /* @__PURE__ */ new RowExtend(
    "True",
    unit,
    /* @__PURE__ */ new RowExtend("False", unit, Type$Empty$const),
  ),
);

export const file = /* @__PURE__ */ new Record(
  /* @__PURE__ */ new RowExtend(
    "name",
    Type$String$const,
    /* @__PURE__ */ new RowExtend(
      "content",
      Type$Binary$const,
      Type$Empty$const,
    ),
  ),
);

export function do_rows(rows, tail) {
  return $list.fold(
    $list.reverse(rows),
    tail,
    (tail, row) => {
      let label = row[0];
      let value = row[1];
      return new RowExtend(label, value, tail);
    },
  );
}

export function rows(rows) {
  return do_rows(rows, Type$Empty$const);
}

export function record(fields) {
  return new Record(rows(fields));
}

export function union(fields) {
  return new Union(rows(fields));
}

export function result(value, reason) {
  return new Union(
    new RowExtend("Ok", value, new RowExtend("Error", reason, Type$Empty$const)),
  );
}

export function option(value) {
  return new Union(
    new RowExtend("Some", value, new RowExtend("None", unit, Type$Empty$const)),
  );
}

export function key_value_list(inner) {
  return new List(
    record(
      listPrepend(
        ["key", Type$String$const],
        listPrepend(["value", inner], $List$Empty$const),
      ),
    ),
  );
}

export function reference() {
  return union(
    listPrepend(
      ["Content", Type$String$const],
      listPrepend(
        ["Package", Type$String$const],
        listPrepend(
          [
            "Version",
            record(
              listPrepend(
                ["package", Type$String$const],
                listPrepend(["version", Type$Integer$const], $List$Empty$const),
              ),
            ),
          ],
          listPrepend(
            [
              "Pinned",
              record(
                listPrepend(
                  ["package", Type$String$const],
                  listPrepend(
                    ["version", Type$Integer$const],
                    listPrepend(["cid", Type$String$const], $List$Empty$const),
                  ),
                ),
              ),
            ],
            listPrepend(["Relative", Type$String$const], $List$Empty$const),
          ),
        ),
      ),
    ),
  );
}

export function ast() {
  return new List(
    union(
      toList([
        ["Variable", Type$String$const],
        ["Lambda", Type$String$const],
        ["Apply", unit],
        ["Let", Type$String$const],
        ["Binary", Type$Binary$const],
        ["Integer", Type$Integer$const],
        ["String", Type$String$const],
        ["Tail", unit],
        ["Cons", unit],
        ["Vacant", unit],
        ["Empty", unit],
        ["Extend", Type$String$const],
        ["Select", Type$String$const],
        ["Overwrite", Type$String$const],
        ["Tag", Type$String$const],
        ["Case", Type$String$const],
        ["NoCases", unit],
        ["Perform", Type$String$const],
        ["Handle", Type$String$const],
        ["Builtin", Type$String$const],
        ["Reference", reference()],
      ]),
    ),
  );
}
