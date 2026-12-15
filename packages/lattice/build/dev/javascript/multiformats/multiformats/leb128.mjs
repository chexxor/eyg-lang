import * as $gleb128 from "../../gleb128/gleb128.mjs";
import { Ok, Error, makeError, bitArraySlice } from "../gleam.mjs";

const FILEPATH = "src/multiformats/leb128.gleam";

export function decode(buffer) {
  let $ = $gleb128.decode_unsigned(buffer);
  if ($ instanceof Ok) {
    let value = $[0][0];
    let consumed = $[0][1];
    let rest;
    if (
      consumed * 8 >= 0 &&
      buffer.bitSize >= consumed * 8 &&
      (buffer.bitSize - consumed * 8) % 8 === 0
    ) {
      rest = bitArraySlice(buffer, consumed * 8);
    } else {
      throw makeError(
        "let_assert",
        FILEPATH,
        "multiformats/leb128",
        7,
        "decode",
        "Pattern match failed, no pattern matched the value.",
        {
          value: buffer,
          start: 138,
          end: 196,
          pattern_start: 149,
          pattern_end: 187
        }
      )
    }
    return new Ok([value, rest]);
  } else {
    return new Error(undefined);
  }
}

export function encode(int) {
  return $gleb128.encode_unsigned(int);
}
