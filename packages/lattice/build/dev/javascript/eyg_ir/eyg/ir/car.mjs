import * as $gbor from "../../../gbor/gbor.mjs";
import * as $gbor_decode from "../../../gbor/gbor/decode.mjs";
import * as $encode from "../../../gbor/gbor/encode.mjs";
import * as $bit_array from "../../../gleam_stdlib/gleam/bit_array.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import { try$ } from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $gleb128 from "../../../gleb128/gleb128.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
  toBitArray,
  bitArraySlice,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/ir/car.gleam";

export class Car extends $CustomType {
  constructor(header, blocks) {
    super();
    this.header = header;
    this.blocks = blocks;
  }
}
export const Car$Car = (header, blocks) => new Car(header, blocks);
export const Car$isCar = (value) => value instanceof Car;
export const Car$Car$header = (value) => value.header;
export const Car$Car$0 = (value) => value.header;
export const Car$Car$blocks = (value) => value.blocks;
export const Car$Car$1 = (value) => value.blocks;

export class Header extends $CustomType {
  constructor(version, roots) {
    super();
    this.version = version;
    this.roots = roots;
  }
}
export const Header$Header = (version, roots) => new Header(version, roots);
export const Header$isHeader = (value) => value instanceof Header;
export const Header$Header$version = (value) => value.version;
export const Header$Header$0 = (value) => value.version;
export const Header$Header$roots = (value) => value.roots;
export const Header$Header$1 = (value) => value.roots;

/**
 * The media type a CAR file is sent as, from the IANA registry.
 */
export const content_type = "application/vnd.ipld.car";

/**
 * Extract a leb128 prefixed frame from a bit array, return the content and remaining bytes.
 * 
 * @ignore
 */
function frame(bytes) {
  return try$(
    (() => {
      let _pipe = $gleb128.decode_unsigned(bytes);
      return $result.replace_error(_pipe, "failed to decode frame size");
    })(),
    (_use0) => {
      let number = _use0[0];
      let size = _use0[1];
      if (
        size * 8 >= 0 &&
        bytes.bitSize >= size * 8 &&
        number * 8 >= 0 &&
        bytes.bitSize >= number * 8 + size * 8 &&
        (bytes.bitSize - (number * 8 + size * 8)) % 8 === 0
      ) {
        let header = bitArraySlice(bytes, size * 8, size * 8 + number * 8);
        let rest = bitArraySlice(bytes, number * 8 + size * 8);
        return new Ok([header, rest]);
      } else {
        return new Error("frame did not match size");
      }
    },
  );
}

function decode_blocks(body, acc) {
  if (body.bitSize === 0) {
    return new Ok($list.reverse(acc));
  } else {
    return try$(
      frame(body),
      (_use0) => {
        let block = _use0[0];
        let rest = _use0[1];
        return try$(
          $v1.from_bytes(block),
          (_use0) => {
            let cid = _use0[0];
            let content = _use0[1];
            return decode_blocks(rest, listPrepend([cid, content], acc));
          },
        );
      },
    );
  }
}

export function decode(bytes) {
  return try$(
    frame(bytes),
    (_use0) => {
      let header = _use0[0];
      let blocks = _use0[1];
      return try$(
        (() => {
          let _pipe = $gbor_decode.from_bit_array(header);
          return $result.map_error(_pipe, $string.inspect);
        })(),
        (decoded) => {
          return try$(
            (() => {
              if (decoded instanceof $gbor.CBMap) {
                let items = decoded[0];
                let $ = $list.key_find(items, new $gbor.CBString("version"));
                let $1 = $list.key_find(items, new $gbor.CBString("roots"));
                if ($ instanceof Ok && $1 instanceof Ok) {
                  let $2 = $[0];
                  if ($2 instanceof $gbor.CBInt) {
                    let $3 = $1[0];
                    if ($3 instanceof $gbor.CBArray) {
                      let version = $2[0];
                      let roots = $3[0];
                      return try$(
                        $list.try_map(
                          roots,
                          (root) => {
                            if (root instanceof $gbor.CBTagged) {
                              let $4 = root[1];
                              if ($4 instanceof $gbor.CBBinary && root[0] === 42) {
                                let $5 = $4[0];
                                if (
                                  $5.bitSize >= 8 &&
                                  $5.byteAt(0) === 0 &&
                                  $5.bitSize % 8 === 0
                                ) {
                                  let bytes$1 = bitArraySlice($5, 8);
                                  let $6 = $v1.from_bytes(bytes$1);
                                  if ($6 instanceof Ok) {
                                    let cid = $6[0][0];
                                    return new Ok(cid);
                                  } else {
                                    return $6;
                                  }
                                } else {
                                  return new Error("Not a CID");
                                }
                              } else {
                                return new Error("Not a CID");
                              }
                            } else {
                              return new Error("Not a CID");
                            }
                          },
                        ),
                        (roots) => { return new Ok(new Header(version, roots)); },
                      );
                    } else {
                      return new Error("could not find header fields");
                    }
                  } else {
                    return new Error("could not find header fields");
                  }
                } else {
                  return new Error("could not find header fields");
                }
              } else {
                return new Error("invalid header type");
              }
            })(),
            (header) => {
              return try$(
                decode_blocks(blocks, $List$Empty$const),
                (blocks) => { return new Ok(new Car(header, blocks)); },
              );
            },
          );
        },
      );
    },
  );
}

function framed(bytes) {
  let $ = $gleb128.encode_unsigned($bit_array.byte_size(bytes));
  let size;
  if ($ instanceof Ok) {
    size = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "eyg/ir/car",
      147,
      "framed",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 4570,
        end: 4643,
        pattern_start: 4581,
        pattern_end: 4589
      }
    )
  }
  return toBitArray([size, bytes]);
}

export function encode(car) {
  let header = car.header;
  let blocks = car.blocks;
  return try$(
    (() => {
      let _pipe = new $gbor.CBMap(
        listPrepend(
          [new $gbor.CBString("version"), new $gbor.CBInt(header.version)],
          listPrepend(
            [
              new $gbor.CBString("roots"),
              new $gbor.CBArray(
                $list.map(
                  header.roots,
                  (root) => {
                    return new $gbor.CBTagged(
                      42,
                      new $gbor.CBBinary(toBitArray([0, $v1.to_bytes(root)])),
                    );
                  },
                ),
              ),
            ],
            $List$Empty$const,
          ),
        ),
      );
      let _pipe$1 = $encode.to_bit_array(_pipe);
      return $result.map_error(
        _pipe$1,
        (reason) => {
          let reason$1 = reason[0];
          return reason$1;
        },
      );
    })(),
    (header) => {
      let blocks$1 = $list.map(
        blocks,
        (block) => {
          let cid = block[0];
          let content = block[1];
          return framed(toBitArray([$v1.to_bytes(cid), content]));
        },
      );
      return new Ok($bit_array.concat(listPrepend(framed(header), blocks$1)));
    },
  );
}
