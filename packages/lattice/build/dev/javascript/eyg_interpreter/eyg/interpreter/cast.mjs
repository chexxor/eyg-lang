import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../gleam_stdlib/gleam/result.mjs";
import * as $break from "../../eyg/interpreter/break.mjs";
import * as $v from "../../eyg/interpreter/value.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
} from "../../gleam.mjs";

export function map(f, then$) {
  return (raw) => { return $result.map(f(raw), then$); };
}

export function any(term) {
  return new Ok(term);
}

export function as_integer(value) {
  if (value instanceof $v.Integer) {
    let value$1 = value.value;
    return new Ok(value$1);
  } else {
    return new Error(new $break.IncorrectTerm("Integer", value));
  }
}

export function as_string(value) {
  if (value instanceof $v.String) {
    let value$1 = value.value;
    return new Ok(value$1);
  } else {
    return new Error(new $break.IncorrectTerm("String", value));
  }
}

export function as_binary(value) {
  if (value instanceof $v.Binary) {
    let value$1 = value.value;
    return new Ok(value$1);
  } else {
    return new Error(new $break.IncorrectTerm("Binary", value));
  }
}

export function as_list(value) {
  if (value instanceof $v.LinkedList) {
    let elements = value.elements;
    return new Ok(elements);
  } else {
    return new Error(new $break.IncorrectTerm("List", value));
  }
}

export function as_list_of(value, decoder) {
  if (value instanceof $v.LinkedList) {
    let elements = value.elements;
    return $list.try_map(elements, decoder);
  } else {
    return new Error(new $break.IncorrectTerm("List", value));
  }
}

export function as_record(value) {
  if (value instanceof $v.Record) {
    let fields = value.fields;
    return new Ok(fields);
  } else {
    return new Error(new $break.IncorrectTerm("Record", value));
  }
}

export function as_unit(value, is) {
  return try$(
    as_record(value),
    (fields) => {
      let $ = $dict.size(fields);
      if ($ === 0) {
        return new Ok(is);
      } else {
        return new Error(new $break.MissingField("actually to many fields"));
      }
    },
  );
}

export function field(key, inner, value) {
  return try$(
    as_record(value),
    (fields) => {
      let $ = $dict.get(fields, key);
      if ($ instanceof Ok) {
        let value$1 = $[0];
        return inner(value$1);
      } else {
        return new Error(new $break.MissingField(key));
      }
    },
  );
}

export function as_tagged(value) {
  if (value instanceof $v.Tagged) {
    let label = value.label;
    let inner = value.value;
    return new Ok([label, inner]);
  } else {
    return new Error(new $break.IncorrectTerm("Tagged", value));
  }
}

export function as_variant(value, decoders) {
  return try$(
    as_tagged(value),
    (_use0) => {
      let tag = _use0[0];
      let inner = _use0[1];
      let $ = $list.key_find(decoders, tag);
      if ($ instanceof Ok) {
        let decoder = $[0];
        return decoder(inner);
      } else {
        return new Error(
          new $break.IncorrectTerm("Variant better error needed", value),
        );
      }
    },
  );
}

export function as_option(value, decoder) {
  return as_variant(
    value,
    listPrepend(
      [
        "Some",
        (inner) => {
          return try$(
            decoder(inner),
            (inner) => { return new Ok(new Some(inner)); },
          );
        },
      ],
      listPrepend(
        ["None", (_capture) => { return as_unit(_capture, Option$None$const); }],
        $List$Empty$const,
      ),
    ),
  );
}
