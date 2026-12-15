import * as $json from "../gleam_json/gleam/json.mjs";
import * as $bit_array from "../gleam_stdlib/gleam/bit_array.mjs";
import * as $decode from "../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $list from "../gleam_stdlib/gleam/list.mjs";
import * as $v1 from "../multiformats/multiformats/cid/v1.mjs";
import * as $hashes from "../multiformats/multiformats/hashes.mjs";
import {
  Ok,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  toBitArray,
} from "./gleam.mjs";

export const bool = $json.bool;

export const string = $json.string;

export const int = $json.int;

export const float = $json.float;

export const null$ = $json.null$;

export const nullable = $json.nullable;

export const array = $json.preprocessed_array;

export function code() {
  return 297;
}

export function name() {
  return "dag-json";
}

export function encode(node) {
  let _pipe = node;
  let _pipe$1 = $json.to_string(_pipe);
  return $bit_array.from_string(_pipe$1);
}

export function binary(bytes) {
  let encoded = $bit_array.base64_encode(bytes, false);
  return $json.object(
    listPrepend(
      [
        "/",
        $json.object(
          listPrepend(["bytes", $json.string(encoded)], $List$Empty$const),
        ),
      ],
      $List$Empty$const,
    ),
  );
}

export function cid(cid) {
  return $json.object(
    listPrepend(["/", $json.string($v1.to_string(cid))], $List$Empty$const),
  );
}

export function object(entries) {
  let _pipe = $list.sort(
    entries,
    (a, b) => {
      let key_a = a[0];
      let key_b = b[0];
      return $bit_array.compare(
        $bit_array.from_string(key_a),
        $bit_array.from_string(key_b),
      );
    },
  );
  return $json.object(_pipe);
}

export function decode_bytes() {
  return $decode.field(
    "/",
    $decode.field(
      "bytes",
      $decode.string,
      (encoded) => {
        let $ = $bit_array.base64_decode(encoded);
        if ($ instanceof Ok) {
          let bytes = $[0];
          return $decode.success(bytes);
        } else {
          return $decode.failure(toBitArray([]), "Invalid base64");
        }
      },
    ),
    (bytes) => { return $decode.success(bytes); },
  );
}

export function decode_cid() {
  return $decode.field(
    "/",
    $decode.string,
    (cid) => {
      let $ = $v1.from_string(cid);
      if ($ instanceof Ok) {
        let cid$1 = $[0][0];
        return $decode.success(cid$1);
      } else {
        let reason = $[0];
        return $decode.failure(
          new $v1.Cid(
            0,
            new $hashes.Multihash(
              $hashes.Algorithm$Sha256$const,
              toBitArray([]),
            ),
          ),
          reason,
        );
      }
    },
  );
}
