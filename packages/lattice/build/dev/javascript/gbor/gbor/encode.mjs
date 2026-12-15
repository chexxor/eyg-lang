import * as $bit_array from "../../gleam_stdlib/gleam/bit_array.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $i from "../../ieee_float/ieee_float.mjs";
import * as $g from "../gbor.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  toBitArray,
  sizedInt,
} from "../gleam.mjs";

export class EncodeError extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const EncodeError$EncodeError = ($0) => new EncodeError($0);
export const EncodeError$isEncodeError = (value) =>
  value instanceof EncodeError;
export const EncodeError$EncodeError$0 = (value) => value[0];

class BinaryEncoding extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class StringEncoding extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

function undefined_encode() {
  return toBitArray([247]);
}

function null_encode() {
  return toBitArray([246]);
}

function bool_encode(value) {
  if (value) {
    return toBitArray([245]);
  } else {
    return toBitArray([244]);
  }
}

function binary_encode(value) {
  let _block;
  if (value instanceof BinaryEncoding) {
    let v = value[0];
    _block = [$bit_array.pad_to_bytes(v), 2];
  } else {
    let v = value[0];
    _block = [$bit_array.from_string(v), 3];
  }
  let $ = _block;
  let value$1 = $[0];
  let major = $[1];
  let length = $bit_array.byte_size(value$1);
  let v = length;
  if (v < 24) {
    return new Ok(
      toBitArray([sizedInt(major, 3, true), sizedInt(v, 5, true), value$1]),
    );
  } else {
    let v$1 = length;
    if (v$1 < 0x100) {
      return new Ok(
        toBitArray([
          sizedInt(major, 3, true),
          sizedInt(24, 5, true),
          v$1,
          value$1,
        ]),
      );
    } else {
      let v$2 = length;
      if (v$2 < 0x10000) {
        return new Ok(
          toBitArray([
            sizedInt(major, 3, true),
            sizedInt(25, 5, true),
            sizedInt(v$2, 16, true),
            value$1,
          ]),
        );
      } else {
        let v$3 = length;
        if (v$3 < 0x100000000) {
          return new Ok(
            toBitArray([
              sizedInt(major, 3, true),
              sizedInt(26, 5, true),
              sizedInt(v$3, 32, true),
              value$1,
            ]),
          );
        } else {
          let v$4 = length;
          if (v$4 < 0x10000000000000000) {
            return new Ok(
              toBitArray([
                sizedInt(major, 3, true),
                sizedInt(27, 5, true),
                sizedInt(v$4, 64, true),
                value$1,
              ]),
            );
          } else {
            return new Error(new EncodeError("Binary length too large"));
          }
        }
      }
    }
  }
}

function float_encode(value) {
  let _block;
  let _pipe = value;
  let _pipe$1 = $i.finite(_pipe);
  _block = $i.to_bytes_64_be(_pipe$1);
  let bytes = _block;
  return toBitArray([sizedInt(7, 3, true), sizedInt(27, 5, true), bytes]);
}

function uint_encode(value) {
  let v = value;
  if (v < 24) {
    return new Ok(toBitArray([sizedInt(0, 3, true), sizedInt(v, 5, true)]));
  } else {
    let v$1 = value;
    if (v$1 < 0x100) {
      return new Ok(
        toBitArray([sizedInt(0, 3, true), sizedInt(24, 5, true), v$1]),
      );
    } else {
      let v$2 = value;
      if (v$2 < 0x10000) {
        return new Ok(
          toBitArray([
            sizedInt(0, 3, true),
            sizedInt(25, 5, true),
            sizedInt(v$2, 16, true),
          ]),
        );
      } else {
        let v$3 = value;
        if (v$3 < 0x100000000) {
          return new Ok(
            toBitArray([
              sizedInt(0, 3, true),
              sizedInt(26, 5, true),
              sizedInt(v$3, 32, true),
            ]),
          );
        } else {
          let v$4 = value;
          if (v$4 < 0x10000000000000000) {
            return new Ok(
              toBitArray([
                sizedInt(0, 3, true),
                sizedInt(27, 5, true),
                sizedInt(v$4, 64, true),
              ]),
            );
          } else {
            let v$5 = value;
            return new Error(
              new EncodeError("Int value too large: " + $string.inspect(v$5)),
            );
          }
        }
      }
    }
  }
}

function int_encode(value) {
  let value$1 = value * -1 - 1;
  let v = value$1;
  if (v < 24) {
    return new Ok(toBitArray([sizedInt(1, 3, true), sizedInt(v, 5, true)]));
  } else {
    let v$1 = value$1;
    if (v$1 < 0x100) {
      return new Ok(
        toBitArray([sizedInt(1, 3, true), sizedInt(24, 5, true), v$1]),
      );
    } else {
      let v$2 = value$1;
      if (v$2 < 0x10000) {
        return new Ok(
          toBitArray([
            sizedInt(1, 3, true),
            sizedInt(25, 5, true),
            sizedInt(v$2, 16, true),
          ]),
        );
      } else {
        let v$3 = value$1;
        if (v$3 < 0x100000000) {
          return new Ok(
            toBitArray([
              sizedInt(1, 3, true),
              sizedInt(26, 5, true),
              sizedInt(v$3, 32, true),
            ]),
          );
        } else {
          let v$4 = value$1;
          if (v$4 < 0x10000000000000000) {
            return new Ok(
              toBitArray([
                sizedInt(1, 3, true),
                sizedInt(27, 5, true),
                sizedInt(v$4, 64, true),
              ]),
            );
          } else {
            let v$5 = value$1;
            return new Error(
              new EncodeError("Int value too large: " + $string.inspect(v$5)),
            );
          }
        }
      }
    }
  }
}

function tagged_encode(t, v) {
  return $result.try$(
    (() => {
      let t$1 = t;
      if (t$1 < 24) {
        return new Ok(
          toBitArray([sizedInt(6, 3, true), sizedInt(t$1, 5, true)]),
        );
      } else {
        let t$2 = t;
        if (t$2 < 0x100) {
          return new Ok(
            toBitArray([sizedInt(6, 3, true), sizedInt(24, 5, true), t$2]),
          );
        } else {
          let t$3 = t;
          if (t$3 < 0x10000) {
            return new Ok(
              toBitArray([
                sizedInt(6, 3, true),
                sizedInt(25, 5, true),
                sizedInt(t$3, 16, true),
              ]),
            );
          } else {
            let t$4 = t;
            if (t$4 < 0x100000000) {
              return new Ok(
                toBitArray([
                  sizedInt(6, 3, true),
                  sizedInt(26, 5, true),
                  sizedInt(t$4, 32, true),
                ]),
              );
            } else {
              let t$5 = t;
              if (t$5 < 0x10000000000000000) {
                return new Ok(
                  toBitArray([
                    sizedInt(6, 3, true),
                    sizedInt(27, 5, true),
                    sizedInt(t$5, 64, true),
                  ]),
                );
              } else {
                return new Error(new EncodeError("Tagged tag too large"));
              }
            }
          }
        }
      }
    })(),
    (bin_tag) => {
      return $result.try$(
        to_bit_array(v),
        (bin_value) => {
          return new Ok(
            $bit_array.concat(
              listPrepend(bin_tag, listPrepend(bin_value, $List$Empty$const)),
            ),
          );
        },
      );
    },
  );
}

function map_encode(value) {
  let n_pairs = $list.length(value);
  return $result.try$(
    $list.try_fold(
      value,
      toBitArray([]),
      (acc, a) => {
        return $result.try$(
          to_bit_array(a[0]),
          (k_data) => {
            return $result.try$(
              to_bit_array(a[1]),
              (v_data) => {
                return new Ok(
                  $bit_array.concat(
                    listPrepend(
                      acc,
                      listPrepend(
                        k_data,
                        listPrepend(v_data, $List$Empty$const),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    ),
    (data) => {
      let v = n_pairs;
      if (v < 24) {
        return new Ok(
          toBitArray([sizedInt(5, 3, true), sizedInt(v, 5, true), data]),
        );
      } else {
        let v$1 = n_pairs;
        if (v$1 < 0x100) {
          return new Ok(
            toBitArray([sizedInt(5, 3, true), sizedInt(25, 5, true), v$1, data]),
          );
        } else {
          let v$2 = n_pairs;
          if (v$2 < 0x10000) {
            return new Ok(
              toBitArray([
                sizedInt(5, 3, true),
                sizedInt(26, 5, true),
                sizedInt(v$2, 16, true),
                data,
              ]),
            );
          } else {
            let v$3 = n_pairs;
            if (v$3 < 0x100000000) {
              return new Ok(
                toBitArray([
                  sizedInt(5, 3, true),
                  sizedInt(27, 5, true),
                  sizedInt(v$3, 32, true),
                  data,
                ]),
              );
            } else {
              let v$4 = n_pairs;
              if (v$4 < 0x10000000000000000) {
                return new Ok(
                  toBitArray([
                    sizedInt(5, 3, true),
                    sizedInt(28, 5, true),
                    sizedInt(v$4, 64, true),
                    data,
                  ]),
                );
              } else {
                return new Error(new EncodeError("N pairs size too large"));
              }
            }
          }
        }
      }
    },
  );
}

function array_encode(value) {
  let length = $list.length(value);
  return $result.try$(
    $list.try_map(value, to_bit_array),
    (data) => {
      let data$1 = $bit_array.concat(data);
      let v = length;
      if (v < 24) {
        return new Ok(
          toBitArray([sizedInt(4, 3, true), sizedInt(v, 5, true), data$1]),
        );
      } else {
        let v$1 = length;
        if (v$1 < 0x100) {
          return new Ok(
            toBitArray([
              sizedInt(4, 3, true),
              sizedInt(24, 5, true),
              v$1,
              data$1,
            ]),
          );
        } else {
          let v$2 = length;
          if (v$2 < 0x10000) {
            return new Ok(
              toBitArray([
                sizedInt(4, 3, true),
                sizedInt(25, 5, true),
                sizedInt(v$2, 16, true),
                data$1,
              ]),
            );
          } else {
            let v$3 = length;
            if (v$3 < 0x100000000) {
              return new Ok(
                toBitArray([
                  sizedInt(4, 3, true),
                  sizedInt(26, 5, true),
                  sizedInt(v$3, 32, true),
                  data$1,
                ]),
              );
            } else {
              let v$4 = length;
              if (v$4 < 0x10000000000000000) {
                return new Ok(
                  toBitArray([
                    sizedInt(4, 3, true),
                    sizedInt(27, 5, true),
                    sizedInt(v$4, 64, true),
                    data$1,
                  ]),
                );
              } else {
                return new Error(new EncodeError("Array length too large"));
              }
            }
          }
        }
      }
    },
  );
}

/**
 * Encode a CBOR value to a bit array
 */
export function to_bit_array(value) {
  if (value instanceof $g.CBInt) {
    let v = value[0];
    if (v >= 0) {
      return uint_encode(v);
    } else {
      let v$1 = value[0];
      if (v$1 < 0) {
        return int_encode(v$1);
      } else {
        let v$2 = value[0];
        return uint_encode(v$2);
      }
    }
  } else if (value instanceof $g.CBString) {
    let v = value[0];
    return binary_encode(new StringEncoding(v));
  } else if (value instanceof $g.CBFloat) {
    let v = value[0];
    return new Ok(float_encode(v));
  } else if (value instanceof $g.CBMap) {
    let v = value[0];
    return map_encode(v);
  } else if (value instanceof $g.CBArray) {
    let v = value[0];
    return array_encode(v);
  } else if (value instanceof $g.CBBool) {
    let v = value[0];
    return new Ok(bool_encode(v));
  } else if (value instanceof $g.CBNull) {
    return new Ok(null_encode());
  } else if (value instanceof $g.CBUndefined) {
    return new Ok(undefined_encode());
  } else if (value instanceof $g.CBBinary) {
    let v = value[0];
    return binary_encode(new BinaryEncoding(v));
  } else {
    let t = value[0];
    let v = value[1];
    return tagged_encode(t, v);
  }
}
