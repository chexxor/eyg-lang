import * as $atom from "../../gleam_erlang/gleam/erlang/atom.mjs";
import * as $bit_array from "../../gleam_stdlib/gleam/bit_array.mjs";
import * as $bool from "../../gleam_stdlib/gleam/bool.mjs";
import * as $dynamic from "../../gleam_stdlib/gleam/dynamic.mjs";
import * as $gdd from "../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $i from "../../ieee_float/ieee_float.mjs";
import * as $g from "../gbor.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  bitArraySlice,
  bitArraySliceToInt,
} from "../gleam.mjs";

export class DynamicDecodeError extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CborDecodeError$DynamicDecodeError = ($0) =>
  new DynamicDecodeError($0);
export const CborDecodeError$isDynamicDecodeError = (value) =>
  value instanceof DynamicDecodeError;
export const CborDecodeError$DynamicDecodeError$0 = (value) => value[0];

export class MajorTypeError extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CborDecodeError$MajorTypeError = ($0) => new MajorTypeError($0);
export const CborDecodeError$isMajorTypeError = (value) =>
  value instanceof MajorTypeError;
export const CborDecodeError$MajorTypeError$0 = (value) => value[0];

export class ReservedError extends $CustomType {}
export const CborDecodeError$ReservedError$const = new ReservedError();
export const CborDecodeError$ReservedError = () =>
  CborDecodeError$ReservedError$const;
export const CborDecodeError$isReservedError = (value) =>
  value instanceof ReservedError;

export class UnimplementedError extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const CborDecodeError$UnimplementedError = ($0) =>
  new UnimplementedError($0);
export const CborDecodeError$isUnimplementedError = (value) =>
  value instanceof UnimplementedError;
export const CborDecodeError$UnimplementedError$0 = (value) => value[0];

export class UnassignedError extends $CustomType {}
export const CborDecodeError$UnassignedError$const = new UnassignedError();
export const CborDecodeError$UnassignedError = () =>
  CborDecodeError$UnassignedError$const;
export const CborDecodeError$isUnassignedError = (value) =>
  value instanceof UnassignedError;

function decode_float(data, rest) {
  return $result.try$(
    (() => {
      let $ = $bit_array.bit_size(data);
      if ($ === 16) {
        return new Ok($i.from_bytes_16_be(data));
      } else if ($ === 32) {
        return new Ok($i.from_bytes_32_be(data));
      } else if ($ === 64) {
        return new Ok($i.from_bytes_64_be(data));
      } else {
        let n = $;
        let _pipe = $gdd.decode_error(
          "Did not find a valid float size",
          $dynamic.int(n),
        );
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    })(),
    (v) => {
      let $ = $i.to_finite(v);
      if ($ instanceof Ok) {
        let v$1 = $[0];
        return new Ok([new $g.CBFloat(v$1), rest]);
      } else {
        let _pipe = $gdd.decode_error(
          "Valid float, but got NaN/Inf",
          $dynamic.nil(),
        );
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    },
  );
}

function decode_float_or_simple_value(min, data) {
  if (min === 20) {
    let rest = bitArraySlice(data, 0);
    return new Ok([new $g.CBBool(false), rest]);
  } else if (min === 21) {
    let rest = bitArraySlice(data, 0);
    return new Ok([new $g.CBBool(true), rest]);
  } else if (min === 22) {
    let rest = bitArraySlice(data, 0);
    return new Ok([$g.CBOR$CBNull$const, rest]);
  } else if (min === 23) {
    let rest = bitArraySlice(data, 0);
    return new Ok([$g.CBOR$CBUndefined$const, rest]);
  } else if (min === 25 && data.bitSize >= 16) {
    let v = bitArraySlice(data, 0, 16);
    let rest = bitArraySlice(data, 16);
    return decode_float(v, rest);
  } else if (min === 26 && data.bitSize >= 32) {
    let v = bitArraySlice(data, 0, 32);
    let rest = bitArraySlice(data, 32);
    return decode_float(v, rest);
  } else if (min === 27 && data.bitSize >= 64) {
    let v = bitArraySlice(data, 0, 64);
    let rest = bitArraySlice(data, 64);
    return decode_float(v, rest);
  } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
    let n = min;
    if (n <= 19) {
      return new Error(CborDecodeError$UnassignedError$const);
    } else {
      let n$1 = min;
      if ((n$1 >= 24) && (n$1 <= 31)) {
        return new Error(CborDecodeError$ReservedError$const);
      } else {
        let n$2 = min;
        if (n$2 >= 32) {
          return new Error(CborDecodeError$UnassignedError$const);
        } else {
          let n$3 = min;
          let v = data;
          let err = "Did not find a valid float or simple value, min: " + $string.inspect(
            n$3,
          );
          let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
          let _pipe$1 = new DynamicDecodeError(_pipe);
          return new Error(_pipe$1);
        }
      }
    }
  } else {
    let n = min;
    if ((n >= 24) && (n <= 31)) {
      return new Error(CborDecodeError$ReservedError$const);
    } else {
      let n$1 = min;
      if (n$1 >= 32) {
        return new Error(CborDecodeError$UnassignedError$const);
      } else {
        let n$2 = min;
        let v = data;
        let err = "Did not find a valid float or simple value, min: " + $string.inspect(
          n$2,
        );
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    }
  }
}

function decode_bytes_helper(min, data) {
  if (min === 24 && data.bitSize >= 8) {
    let n = data.byteAt(0);
    if (data.bitSize >= 8 + n * 8) {
      let n$1 = n;
      let v = bitArraySlice(data, 8, 8 + n$1 * 8);
      let rest = bitArraySlice(data, 8 + n * 8);
      return new Ok([v, rest]);
    } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
      let n = min;
      if (n < 24) {
        let v = bitArraySlice(data, 0, min * 8);
        let rest = bitArraySlice(data, min * 8);
        return new Ok([v, rest]);
      } else {
        let n$1 = min;
        let v$1 = data;
        let err = "For byte/strings, handling minor: " + $string.inspect(n$1);
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v$1));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    } else {
      let n = min;
      let v = data;
      let err = "For byte/strings, handling minor: " + $string.inspect(n);
      let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
      let _pipe$1 = new DynamicDecodeError(_pipe);
      return new Error(_pipe$1);
    }
  } else if (min === 25 && data.bitSize >= 16) {
    let n = bitArraySliceToInt(data, 0, 16, true, false);
    if (data.bitSize >= 16 + n * 8) {
      let n$1 = n;
      let v = bitArraySlice(data, 16, 16 + n$1 * 8);
      let rest = bitArraySlice(data, 16 + n * 8);
      return new Ok([v, rest]);
    } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
      let n = min;
      if (n < 24) {
        let v = bitArraySlice(data, 0, min * 8);
        let rest = bitArraySlice(data, min * 8);
        return new Ok([v, rest]);
      } else {
        let n$1 = min;
        let v$1 = data;
        let err = "For byte/strings, handling minor: " + $string.inspect(n$1);
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v$1));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    } else {
      let n = min;
      let v = data;
      let err = "For byte/strings, handling minor: " + $string.inspect(n);
      let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
      let _pipe$1 = new DynamicDecodeError(_pipe);
      return new Error(_pipe$1);
    }
  } else if (min === 26 && data.bitSize >= 32) {
    let n = bitArraySliceToInt(data, 0, 32, true, false);
    if (data.bitSize >= 32 + n * 8) {
      let n$1 = n;
      let v = bitArraySlice(data, 32, 32 + n$1 * 8);
      let rest = bitArraySlice(data, 32 + n * 8);
      return new Ok([v, rest]);
    } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
      let n = min;
      if (n < 24) {
        let v = bitArraySlice(data, 0, min * 8);
        let rest = bitArraySlice(data, min * 8);
        return new Ok([v, rest]);
      } else {
        let n$1 = min;
        let v$1 = data;
        let err = "For byte/strings, handling minor: " + $string.inspect(n$1);
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v$1));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    } else {
      let n = min;
      let v = data;
      let err = "For byte/strings, handling minor: " + $string.inspect(n);
      let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
      let _pipe$1 = new DynamicDecodeError(_pipe);
      return new Error(_pipe$1);
    }
  } else if (min === 27 && data.bitSize >= 64) {
    let n = bitArraySliceToInt(data, 0, 64, true, false);
    if (data.bitSize >= 64 + n * 8) {
      let n$1 = n;
      let v = bitArraySlice(data, 64, 64 + n$1 * 8);
      let rest = bitArraySlice(data, 64 + n * 8);
      return new Ok([v, rest]);
    } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
      let n = min;
      if (n < 24) {
        let v = bitArraySlice(data, 0, min * 8);
        let rest = bitArraySlice(data, min * 8);
        return new Ok([v, rest]);
      } else {
        let n$1 = min;
        let v$1 = data;
        let err = "For byte/strings, handling minor: " + $string.inspect(n$1);
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v$1));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    } else {
      let n = min;
      let v = data;
      let err = "For byte/strings, handling minor: " + $string.inspect(n);
      let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
      let _pipe$1 = new DynamicDecodeError(_pipe);
      return new Error(_pipe$1);
    }
  } else if (min === 31) {
    if (min * 8 >= 0 && data.bitSize >= min * 8) {
      let n = min;
      if (n < 24) {
        let v = bitArraySlice(data, 0, min * 8);
        let rest = bitArraySlice(data, min * 8);
        return new Ok([v, rest]);
      } else {
        return new Error(
          new UnimplementedError("Indeterminate sizes not supported yet."),
        );
      }
    } else {
      return new Error(
        new UnimplementedError("Indeterminate sizes not supported yet."),
      );
    }
  } else if (min * 8 >= 0 && data.bitSize >= min * 8) {
    let n = min;
    if (n < 24) {
      let v = bitArraySlice(data, 0, min * 8);
      let rest = bitArraySlice(data, min * 8);
      return new Ok([v, rest]);
    } else {
      let n$1 = min;
      let v$1 = data;
      let err = "For byte/strings, handling minor: " + $string.inspect(n$1);
      let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v$1));
      let _pipe$1 = new DynamicDecodeError(_pipe);
      return new Error(_pipe$1);
    }
  } else {
    let n = min;
    let v = data;
    let err = "For byte/strings, handling minor: " + $string.inspect(n);
    let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
    let _pipe$1 = new DynamicDecodeError(_pipe);
    return new Error(_pipe$1);
  }
}

function decode_string(min, data) {
  return $result.try$(
    decode_bytes_helper(min, data),
    (_use0) => {
      let v = _use0[0];
      let rest = _use0[1];
      let _block;
      let _pipe = $bit_array.to_string(v);
      let _pipe$1 = $result.map(_pipe, (s) => { return new $g.CBString(s); });
      _block = $result.map_error(
        _pipe$1,
        (_) => {
          return new DynamicDecodeError(
            $gdd.decode_error("Expected a string", $dynamic.bit_array(v)),
          );
        },
      );
      let v$1 = _block;
      return $result.try$(v$1, (v) => { return new Ok([v, rest]); });
    },
  );
}

function decode_bytes(min, data) {
  return $result.try$(
    decode_bytes_helper(min, data),
    (_use0) => {
      let v = _use0[0];
      let rest = _use0[1];
      return new Ok([new $g.CBBinary(v), rest]);
    },
  );
}

function decode_int(min, data) {
  return $result.try$(
    (() => {
      if (min === 24 && data.bitSize >= 8) {
        let val = data.byteAt(0);
        let rest = bitArraySlice(data, 8);
        return new Ok([val, rest]);
      } else if (min === 25 && data.bitSize >= 16) {
        let val = bitArraySliceToInt(data, 0, 16, true, false);
        let rest = bitArraySlice(data, 16);
        return new Ok([val, rest]);
      } else if (min === 26 && data.bitSize >= 32) {
        let val = bitArraySliceToInt(data, 0, 32, true, false);
        let rest = bitArraySlice(data, 32);
        return new Ok([val, rest]);
      } else if (min === 27 && data.bitSize >= 64) {
        let val = bitArraySliceToInt(data, 0, 64, true, false);
        let rest = bitArraySlice(data, 64);
        return new Ok([val, rest]);
      } else {
        let val = min;
        if (val < 24) {
          let rest = bitArraySlice(data, 0);
          return new Ok([val, rest]);
        } else {
          let val$1 = min;
          if ((30 >= val$1) && (val$1 >= 28)) {
            return new Error(CborDecodeError$ReservedError$const);
          } else {
            let val$2 = min;
            let v = data;
            let err = "Did not find a valid int, min: " + $string.inspect(val$2);
            let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
            let _pipe$1 = new DynamicDecodeError(_pipe);
            return new Error(_pipe$1);
          }
        }
      }
    })(),
    (_use0) => {
      let v = _use0[0];
      let rest = _use0[1];
      return new Ok([new $g.CBInt(-1 - v), rest]);
    },
  );
}

function decode_uint(min, data) {
  if (min === 24 && data.bitSize >= 8) {
    let val = data.byteAt(0);
    let rest = bitArraySlice(data, 8);
    return new Ok([new $g.CBInt(val), rest]);
  } else if (min === 25 && data.bitSize >= 16) {
    let val = bitArraySliceToInt(data, 0, 16, true, false);
    let rest = bitArraySlice(data, 16);
    return new Ok([new $g.CBInt(val), rest]);
  } else if (min === 26 && data.bitSize >= 32) {
    let val = bitArraySliceToInt(data, 0, 32, true, false);
    let rest = bitArraySlice(data, 32);
    return new Ok([new $g.CBInt(val), rest]);
  } else if (min === 27 && data.bitSize >= 64) {
    let val = bitArraySliceToInt(data, 0, 64, true, false);
    let rest = bitArraySlice(data, 64);
    return new Ok([new $g.CBInt(val), rest]);
  } else {
    let min$1 = min;
    if (min$1 <= 23) {
      let rest = bitArraySlice(data, 0);
      return new Ok([new $g.CBInt(min$1), rest]);
    } else {
      let min$2 = min;
      if ((30 >= min$2) && (min$2 >= 28)) {
        return new Error(CborDecodeError$ReservedError$const);
      } else {
        let min$3 = min;
        let v = data;
        let err = "Did not find a valid uint, min: " + $string.inspect(min$3);
        let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
        let _pipe$1 = new DynamicDecodeError(_pipe);
        return new Error(_pipe$1);
      }
    }
  }
}

function decode_tagged(min, data) {
  return $result.try$(
    (() => {
      if (min === 24 && data.bitSize >= 8) {
        let val = data.byteAt(0);
        let rest = bitArraySlice(data, 8);
        return new Ok([val, rest]);
      } else if (min === 25 && data.bitSize >= 16) {
        let val = bitArraySliceToInt(data, 0, 16, true, false);
        let rest = bitArraySlice(data, 16);
        return new Ok([val, rest]);
      } else if (min === 26 && data.bitSize >= 32) {
        let val = bitArraySliceToInt(data, 0, 32, true, false);
        let rest = bitArraySlice(data, 32);
        return new Ok([val, rest]);
      } else if (min === 27 && data.bitSize >= 64) {
        let val = bitArraySliceToInt(data, 0, 64, true, false);
        let rest = bitArraySlice(data, 64);
        return new Ok([val, rest]);
      } else {
        let min$1 = min;
        if (min$1 <= 23) {
          let rest = bitArraySlice(data, 0);
          return new Ok([min$1, rest]);
        } else {
          let min$2 = min;
          if ((30 >= min$2) && (min$2 >= 28)) {
            return new Error(CborDecodeError$ReservedError$const);
          } else {
            let min$3 = min;
            let v = data;
            let err = "Did not find a valid uint, min: " + $string.inspect(
              min$3,
            );
            let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
            let _pipe$1 = new DynamicDecodeError(_pipe);
            return new Error(_pipe$1);
          }
        }
      }
    })(),
    (_use0) => {
      let tag_num = _use0[0];
      let rest = _use0[1];
      return $result.try$(
        decode_helper(rest),
        (_use0) => {
          let tag_value = _use0[0];
          let rest$1 = _use0[1];
          return new Ok([new $g.CBTagged(tag_num, tag_value), rest$1]);
        },
      );
    },
  );
}

function decode_array_helper(data, n, acc) {
  if (n === 0) {
    return new Ok([acc, data]);
  } else {
    return $result.try$(
      decode_helper(data),
      (_use0) => {
        let v = _use0[0];
        let rest_data = _use0[1];
        return decode_array_helper(rest_data, n - 1, listPrepend(v, acc));
      },
    );
  }
}

function decode_map(min, data) {
  return $result.try$(
    (() => {
      if (min === 24 && data.bitSize >= 8) {
        let n = data.byteAt(0);
        let rest = bitArraySlice(data, 8);
        return new Ok([n, rest]);
      } else if (min === 25 && data.bitSize >= 16) {
        let n = bitArraySliceToInt(data, 0, 16, true, false);
        let rest = bitArraySlice(data, 16);
        return new Ok([n, rest]);
      } else if (min === 26 && data.bitSize >= 32) {
        let n = bitArraySliceToInt(data, 0, 32, true, false);
        let rest = bitArraySlice(data, 32);
        return new Ok([n, rest]);
      } else if (min === 27 && data.bitSize >= 64) {
        let n = bitArraySliceToInt(data, 0, 64, true, false);
        let rest = bitArraySlice(data, 64);
        return new Ok([n, rest]);
      } else if (min === 31) {
        let n = min;
        if (n < 24) {
          let rest = bitArraySlice(data, 0);
          return new Ok([n, rest]);
        } else {
          return new Error(
            new UnimplementedError("Indeterminate lengths not supported yet."),
          );
        }
      } else {
        let n = min;
        if (n < 24) {
          let rest = bitArraySlice(data, 0);
          return new Ok([n, rest]);
        } else {
          let n$1 = min;
          let v = data;
          let err = (("Didn't know how to handle parsing a map from data: " + $string.inspect(
            v,
          )) + " with min: ") + $string.inspect(n$1);
          let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
          let _pipe$1 = new DynamicDecodeError(_pipe);
          return new Error(_pipe$1);
        }
      }
    })(),
    (_use0) => {
      let n = _use0[0];
      let rest = _use0[1];
      return $result.try$(
        decode_array_helper(rest, n * 2, $List$Empty$const),
        (_use0) => {
          let values = _use0[0];
          let rest$1 = _use0[1];
          let _block;
          let _pipe = $list.reverse(values);
          let _pipe$1 = $list.sized_chunk(_pipe, 2);
          let _pipe$2 = $list.try_map(
            _pipe$1,
            (x) => {
              if (x instanceof $Empty) {
                return new Error(
                  new DynamicDecodeError(
                    $gdd.decode_error(
                      "Expected even number of values",
                      $dynamic.nil(),
                    ),
                  ),
                );
              } else {
                let $ = x.tail;
                if ($ instanceof $Empty) {
                  return new Error(
                    new DynamicDecodeError(
                      $gdd.decode_error(
                        "Expected even number of values",
                        $dynamic.nil(),
                      ),
                    ),
                  );
                } else if ($.tail instanceof $Empty) {
                  let k = x.head;
                  let v = $.head;
                  return new Ok([k, v]);
                } else {
                  return new Error(
                    new DynamicDecodeError(
                      $gdd.decode_error(
                        "Expected even number of values",
                        $dynamic.nil(),
                      ),
                    ),
                  );
                }
              }
            },
          );
          _block = $result.map(
            _pipe$2,
            (var0) => { return new $g.CBMap(var0); },
          );
          let map = _block;
          return $result.try$(map, (map) => { return new Ok([map, rest$1]); });
        },
      );
    },
  );
}

function decode_array(min, data) {
  return $result.try$(
    (() => {
      if (min === 24 && data.bitSize >= 8) {
        let n = data.byteAt(0);
        let rest = bitArraySlice(data, 8);
        return new Ok([n, rest]);
      } else if (min === 25 && data.bitSize >= 16) {
        let n = bitArraySliceToInt(data, 0, 16, true, false);
        let rest = bitArraySlice(data, 16);
        return new Ok([n, rest]);
      } else if (min === 26 && data.bitSize >= 32) {
        let n = bitArraySliceToInt(data, 0, 32, true, false);
        let rest = bitArraySlice(data, 32);
        return new Ok([n, rest]);
      } else if (min === 27 && data.bitSize >= 64) {
        let n = bitArraySliceToInt(data, 0, 64, true, false);
        let rest = bitArraySlice(data, 64);
        return new Ok([n, rest]);
      } else if (min === 31) {
        let n = min;
        if (n < 24) {
          let rest = bitArraySlice(data, 0);
          return new Ok([n, rest]);
        } else {
          return new Error(
            new UnimplementedError("Indeterminate lengths not supported yet."),
          );
        }
      } else {
        let n = min;
        if (n < 24) {
          let rest = bitArraySlice(data, 0);
          return new Ok([n, rest]);
        } else {
          let n$1 = min;
          let v = data;
          let err = (("Didn't know how to handle parsing an array from data: " + $string.inspect(
            v,
          )) + " with min: ") + $string.inspect(n$1);
          let _pipe = $gdd.decode_error(err, $dynamic.bit_array(v));
          let _pipe$1 = new DynamicDecodeError(_pipe);
          return new Error(_pipe$1);
        }
      }
    })(),
    (_use0) => {
      let n = _use0[0];
      let rest = _use0[1];
      return $result.try$(
        decode_array_helper(rest, n, $List$Empty$const),
        (_use0) => {
          let values = _use0[0];
          let rest$1 = _use0[1];
          return new Ok([new $g.CBArray($list.reverse(values)), rest$1]);
        },
      );
    },
  );
}

function decode_helper(data) {
  if (data.bitSize >= 3) {
    if (bitArraySliceToInt(data, 0, 3, true, false) === 0) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_uint(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 1) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_int(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 2) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_bytes(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 3) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_string(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 4) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_array(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 5) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_map(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (bitArraySliceToInt(data, 0, 3, true, false) === 6) {
      if (data.bitSize >= 8) {
        let min = bitArraySliceToInt(data, 3, 8, true, false);
        let rest = bitArraySlice(data, 8);
        return decode_tagged(min, rest);
      } else {
        let n = bitArraySliceToInt(data, 0, 3, true, false);
        return new Error(new MajorTypeError(n));
      }
    } else if (
      bitArraySliceToInt(data, 0, 3, true, false) === 7 &&
      data.bitSize >= 8
    ) {
      let min = bitArraySliceToInt(data, 3, 8, true, false);
      let rest = bitArraySlice(data, 8);
      return decode_float_or_simple_value(min, rest);
    } else {
      let n = bitArraySliceToInt(data, 0, 3, true, false);
      return new Error(new MajorTypeError(n));
    }
  } else if (data.bitSize === 0) {
    return new Error(
      new DynamicDecodeError(
        $gdd.decode_error("Expected data, but got none", $dynamic.nil()),
      ),
    );
  } else {
    let v = data;
    return new Error(
      new UnimplementedError(
        "Didn't know how to handle parsing from data: " + $string.inspect(v),
      ),
    );
  }
}

/**
 * Decode a CBOR value from a bit array
 * 
 * This function is the main entry point for decoding CBOR data into Gleam types.
 * 
 * It takes a bit array and returns a result containing the decoded CBOR value
 */
export function from_bit_array(data) {
  let $ = decode_helper(data);
  if ($ instanceof Ok) {
    let $1 = $[0][1];
    if ($1.bitSize === 0) {
      let v = $[0][0];
      return new Ok(v);
    } else {
      let rest = $1;
      return new Error(
        new DynamicDecodeError(
          $gdd.decode_error(
            "Expected data, but got more",
            $dynamic.bit_array(rest),
          ),
        ),
      );
    }
  } else {
    return $;
  }
}
