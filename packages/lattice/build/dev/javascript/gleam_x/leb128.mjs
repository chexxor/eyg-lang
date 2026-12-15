import * as $bit_array from "../gleam_stdlib/gleam/bit_array.mjs";
import * as $float from "../gleam_stdlib/gleam/float.mjs";
import * as $int from "../gleam_stdlib/gleam/int.mjs";
import * as $list from "../gleam_stdlib/gleam/list.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
  toBitArray,
  bitArraySlice,
  bitArraySliceToInt,
  sizedInt,
} from "./gleam.mjs";

const FILEPATH = "src/leb128.gleam";

function do_encode_unsigned(loop$value, loop$acc) {
  while (true) {
    let value = loop$value;
    let acc = loop$acc;
    let v = value;
    if (v < 0) {
      return new Error(undefined);
    } else {
      let v$1 = value;
      if (v$1 < 128) {
        let _pipe = listPrepend(
          toBitArray([sizedInt(0, 1, true), sizedInt(v$1, 7, true)]),
          acc,
        );
        let _pipe$1 = $list.reverse(_pipe);
        let _pipe$2 = $bit_array.concat(_pipe$1);
        return new Ok(_pipe$2);
      } else {
        let v$2 = value;
        loop$value = globalThis.Math.trunc(v$2 / 128);
        loop$acc = listPrepend(
          toBitArray([sizedInt(1, 1, true), sizedInt((v$2 % 128), 7, true)]),
          acc,
        );
      }
    }
  }
}

export function encode_unsigned(value) {
  return do_encode_unsigned(value, $List$Empty$const);
}

function do_decode_unsigned(loop$bytes, loop$value, loop$scale, loop$limit) {
  while (true) {
    let bytes = loop$bytes;
    let value = loop$value;
    let scale = loop$scale;
    let limit = loop$limit;
    if (bytes.bitSize >= 1 && bytes.bitSize >= 8 && bytes.bitSize % 8 === 0) {
      let more = bitArraySliceToInt(bytes, 0, 1, true, false);
      let low = bitArraySliceToInt(bytes, 1, 8, true, false);
      let rest = bitArraySlice(bytes, 8);
      let value$1 = value + low * scale;
      if (more === 0) {
        let $ = value$1 < limit;
        if ($) {
          return new Ok([value$1, rest]);
        } else {
          return new Error(undefined);
        }
      } else {
        let scale$1 = scale * 128;
        let $ = scale$1 < limit;
        if ($) {
          loop$bytes = rest;
          loop$value = value$1;
          loop$scale = scale$1;
          loop$limit = limit;
        } else {
          return new Error(undefined);
        }
      }
    } else {
      return new Error(undefined);
    }
  }
}

export function decode_unsigned(bytes) {
  let $ = $int.power(2, 53.0);
  let max;
  if ($ instanceof Ok) {
    max = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "leb128",
      23,
      "decode_unsigned",
      "Pattern match failed, no pattern matched the value.",
      { value: $, start: 487, end: 526, pattern_start: 498, pattern_end: 505 }
    )
  }
  return do_decode_unsigned(bytes, 0, 1, $float.round(max));
}
