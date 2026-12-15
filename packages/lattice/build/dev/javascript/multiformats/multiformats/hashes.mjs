import * as $bit_array from "../../gleam_stdlib/gleam/bit_array.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../gleam_stdlib/gleam/result.mjs";
import {
  Ok,
  Error,
  CustomType as $CustomType,
  makeError,
  toBitArray,
  bitArraySlice,
} from "../gleam.mjs";
import * as $leb128 from "../multiformats/leb128.mjs";

const FILEPATH = "src/multiformats/hashes.gleam";

export class Multihash extends $CustomType {
  constructor(algorithm, digest) {
    super();
    this.algorithm = algorithm;
    this.digest = digest;
  }
}
export const Multihash$Multihash = (algorithm, digest) =>
  new Multihash(algorithm, digest);
export const Multihash$isMultihash = (value) => value instanceof Multihash;
export const Multihash$Multihash$algorithm = (value) => value.algorithm;
export const Multihash$Multihash$0 = (value) => value.algorithm;
export const Multihash$Multihash$digest = (value) => value.digest;
export const Multihash$Multihash$1 = (value) => value.digest;

export class Sha256 extends $CustomType {}
export const Algorithm$Sha256$const = new Sha256();
export const Algorithm$Sha256 = () => Algorithm$Sha256$const;
export const Algorithm$isSha256 = (value) => value instanceof Sha256;

export function name(algorithm) {
  return "sha2-256";
}

export function code(algorithm) {
  return 0x12;
}

export function from_code(code) {
  if (code === 18) {
    return new Ok(Algorithm$Sha256$const);
  } else {
    return new Error(undefined);
  }
}

export function decode(buffer) {
  return try$(
    $leb128.decode(buffer),
    (_use0) => {
      let code$1 = _use0[0];
      let buffer$1 = _use0[1];
      return try$(
        from_code(code$1),
        (algorithm) => {
          return try$(
            $leb128.decode(buffer$1),
            (_use0) => {
              let length = _use0[0];
              let buffer$2 = _use0[1];
              if (
                length * 8 >= 0 &&
                buffer$2.bitSize >= length * 8 &&
                (buffer$2.bitSize - length * 8) % 8 === 0
              ) {
                let digest = bitArraySlice(buffer$2, 0, length * 8);
                let rest = bitArraySlice(buffer$2, length * 8);
                return new Ok([new Multihash(algorithm, digest), rest]);
              } else {
                return new Error(undefined);
              }
            },
          );
        },
      );
    },
  );
}

export function encode(hash) {
  let algorithm = hash.algorithm;
  let digest = hash.digest;
  let code$1 = code(algorithm);
  let $ = $leb128.encode(code$1);
  let code$2;
  if ($ instanceof Ok) {
    code$2 = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/hashes",
      47,
      "encode",
      "Pattern match failed, no pattern matched the value.",
      { value: $, start: 858, end: 899, pattern_start: 869, pattern_end: 877 }
    )
  }
  let $1 = $leb128.encode($bit_array.byte_size(digest));
  let length;
  if ($1 instanceof Ok) {
    length = $1[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/hashes",
      49,
      "encode",
      "Pattern match failed, no pattern matched the value.",
      { value: $1, start: 933, end: 999, pattern_start: 944, pattern_end: 954 }
    )
  }
  return toBitArray([code$2, length, digest]);
}
