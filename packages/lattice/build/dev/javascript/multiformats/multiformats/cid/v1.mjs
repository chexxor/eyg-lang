import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import { Ok, Error, CustomType as $CustomType, makeError, toBitArray } from "../../gleam.mjs";
import * as $base32 from "../../multiformats/base32.mjs";
import * as $hashes from "../../multiformats/hashes.mjs";
import * as $leb128 from "../../multiformats/leb128.mjs";

const FILEPATH = "src/multiformats/cid/v1.gleam";

export class Cid extends $CustomType {
  constructor(content_type, content) {
    super();
    this.content_type = content_type;
    this.content = content;
  }
}
export const Cid$Cid = (content_type, content) =>
  new Cid(content_type, content);
export const Cid$isCid = (value) => value instanceof Cid;
export const Cid$Cid$content_type = (value) => value.content_type;
export const Cid$Cid$0 = (value) => value.content_type;
export const Cid$Cid$content = (value) => value.content;
export const Cid$Cid$1 = (value) => value.content;

/**
 * Convert a decoded CID to it's binary representation
 */
export function to_bytes(cid) {
  let content_type = cid.content_type;
  let content = cid.content;
  let $ = $leb128.encode(1);
  let cid_version;
  if ($ instanceof Ok) {
    cid_version = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/cid/v1",
      15,
      "to_bytes",
      "Pattern match failed, no pattern matched the value.",
      { value: $, start: 335, end: 380, pattern_start: 346, pattern_end: 361 }
    )
  }
  let $1 = $leb128.encode($int.max(content_type, 0));
  let content_type$1;
  if ($1 instanceof Ok) {
    content_type$1 = $1[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/cid/v1",
      18,
      "to_bytes",
      "Pattern match failed, no pattern matched the value.",
      { value: $1, start: 536, end: 605, pattern_start: 547, pattern_end: 563 }
    )
  }
  let content$1 = $hashes.encode(content);
  return toBitArray([cid_version, content_type$1, content$1]);
}

/**
 * Convert a decoded CID to it's string representation
 */
export function to_string(cid) {
  let bytes = to_bytes(cid);
  let _block;
  let _pipe = $base32.encode(bytes);
  let _pipe$1 = $string.lowercase(_pipe);
  _block = $string.replace(_pipe$1, "=", "");
  let encoded = _block;
  return "b" + encoded;
}

export function from_bytes(cid) {
  if (
    cid.bitSize >= 8 &&
    cid.byteAt(0) === 12 &&
    cid.bitSize >= 16 &&
    cid.byteAt(1) === 20 &&
    cid.bitSize === 272
  ) {
    return new Error("V0 cid");
  } else {
    let buffer = cid;
    return try$(
      (() => {
        let _pipe = $leb128.decode(buffer);
        return $result.replace_error(_pipe, "Failed to decode CID version");
      })(),
      (_use0) => {
        let version = _use0[0];
        let buffer$1 = _use0[1];
        return try$(
          (() => {
            let $ = version === 1;
            if ($) {
              return new Ok(undefined);
            } else {
              return new Error("not a version 1 CID");
            }
          })(),
          (_use0) => {
            
            return try$(
              (() => {
                let _pipe = $leb128.decode(buffer$1);
                return $result.replace_error(
                  _pipe,
                  "Failed to decode content-type",
                );
              })(),
              (_use0) => {
                let content_type = _use0[0];
                let buffer$2 = _use0[1];
                return try$(
                  (() => {
                    let _pipe = $hashes.decode(buffer$2);
                    return $result.replace_error(
                      _pipe,
                      "Failed to decoded content hash",
                    );
                  })(),
                  (_use0) => {
                    let multihash = _use0[0];
                    let buffer$3 = _use0[1];
                    return new Ok([new Cid(content_type, multihash), buffer$3]);
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

export function from_string(cid) {
  return try$(
    (() => {
      if (cid.startsWith("Qm")) {
        let $ = $string.byte_size(cid) === 46;
        if ($) {
          return new Error(
            " Decode V0 cid as base58btc and continue to step 2.",
          );
        } else {
          return new Error("not v0 but also not a known encoding");
        }
      } else if (cid.charCodeAt(0) === 98) {
        let rest = cid.slice(1);
        let _pipe = $base32.try_decode(rest);
        return $result.replace_error(_pipe, "invalid base32 encoding");
      } else {
        return new Error("unsuppoted multibase encoding");
      }
    })(),
    (decoded) => { return from_bytes(decoded); },
  );
}
