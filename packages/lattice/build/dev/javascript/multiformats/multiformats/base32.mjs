import * as $bit_array from "../../gleam_stdlib/gleam/bit_array.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import {
  Ok,
  Error,
  makeError,
  toBitArray,
  bitArraySlice,
  bitArraySliceToInt,
  sizedInt,
  stringBits,
} from "../gleam.mjs";

const FILEPATH = "src/multiformats/base32.gleam";

function num(a) {
  let a$1 = a;
  if ((a$1 >= 65) && (a$1 <= 90)) {
    return new Ok(a$1 - 65);
  } else {
    let a$2 = a;
    if ((a$2 >= 97) && (a$2 <= 122)) {
      return new Ok(a$2 - 97);
    } else {
      let a$3 = a;
      if ((a$3 >= 50) && (a$3 <= 55)) {
        return new Ok(a$3 - 24);
      } else {
        return new Error(undefined);
      }
    }
  }
}

function do_decode(encoded) {
  if (encoded.bitSize === 0) {
    return new Ok(toBitArray([]));
  } else if (encoded.bitSize >= 8) {
    if (encoded.bitSize === 16) {
      let a = encoded.byteAt(0);
      let b = encoded.byteAt(1);
      return $result.try$(
        num(a),
        (a) => {
          return $result.try$(
            num(b),
            (b) => {
              let $ = toBitArray([
                sizedInt(a, 5, true),
                sizedInt(b, 5, true),
                sizedInt(0, 6, true),
              ]);
              let out;
              if ($.bitSize >= 8 && $.bitSize === 16) {
                out = bitArraySlice($, 0, 8);
              } else {
                throw makeError(
                  "let_assert",
                  FILEPATH,
                  "multiformats/base32",
                  22,
                  "do_decode",
                  "Pattern match failed, no pattern matched the value.",
                  {
                    value: $,
                    start: 589,
                    end: 644,
                    pattern_start: 600,
                    pattern_end: 624
                  }
                )
              }
              return new Ok(out);
            },
          );
        },
      );
    } else if (encoded.bitSize >= 16) {
      if (encoded.bitSize === 64) {
        if (
          encoded.byteAt(2) === 61 &&
            encoded.byteAt(3) === 61 &&
            encoded.byteAt(4) === 61 &&
            encoded.byteAt(5) === 61 &&
            encoded.byteAt(6) === 61 &&
            encoded.byteAt(7) === 61
        ) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  let $ = toBitArray([
                    sizedInt(a, 5, true),
                    sizedInt(b, 5, true),
                    sizedInt(0, 6, true),
                  ]);
                  let out;
                  if ($.bitSize >= 8 && $.bitSize === 16) {
                    out = bitArraySlice($, 0, 8);
                  } else {
                    throw makeError(
                      "let_assert",
                      FILEPATH,
                      "multiformats/base32",
                      22,
                      "do_decode",
                      "Pattern match failed, no pattern matched the value.",
                      {
                        value: $,
                        start: 589,
                        end: 644,
                        pattern_start: 600,
                        pattern_end: 624
                      }
                    )
                  }
                  return new Ok(out);
                },
              );
            },
          );
        } else if (
          encoded.byteAt(4) === 61 &&
            encoded.byteAt(5) === 61 &&
            encoded.byteAt(6) === 61 &&
            encoded.byteAt(7) === 61
        ) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          let c = encoded.byteAt(2);
          let d = encoded.byteAt(3);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  return $result.try$(
                    num(c),
                    (c) => {
                      return $result.try$(
                        num(d),
                        (d) => {
                          let $ = toBitArray([
                            sizedInt(a, 5, true),
                            sizedInt(b, 5, true),
                            sizedInt(c, 5, true),
                            sizedInt(d, 5, true),
                            sizedInt(0, 4, true),
                          ]);
                          let out;
                          if ($.bitSize >= 16 && $.bitSize === 24) {
                            out = bitArraySlice($, 0, 16);
                          } else {
                            throw makeError(
                              "let_assert",
                              FILEPATH,
                              "multiformats/base32",
                              30,
                              "do_decode",
                              "Pattern match failed, no pattern matched the value.",
                              {
                                value: $,
                                start: 856,
                                end: 921,
                                pattern_start: 867,
                                pattern_end: 891
                              }
                            )
                          }
                          return new Ok(out);
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        } else if (
          encoded.byteAt(5) === 61 &&
            encoded.byteAt(6) === 61 &&
            encoded.byteAt(7) === 61
        ) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          let c = encoded.byteAt(2);
          let d = encoded.byteAt(3);
          let e = encoded.byteAt(4);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  return $result.try$(
                    num(c),
                    (c) => {
                      return $result.try$(
                        num(d),
                        (d) => {
                          return $result.try$(
                            num(e),
                            (e) => {
                              let $ = toBitArray([
                                sizedInt(a, 5, true),
                                sizedInt(b, 5, true),
                                sizedInt(c, 5, true),
                                sizedInt(d, 5, true),
                                sizedInt(e, 5, true),
                                sizedInt(0, 7, true),
                              ]);
                              let out;
                              if ($.bitSize >= 24 && $.bitSize === 32) {
                                out = bitArraySlice($, 0, 24);
                              } else {
                                throw makeError(
                                  "let_assert",
                                  FILEPATH,
                                  "multiformats/base32",
                                  39,
                                  "do_decode",
                                  "Pattern match failed, no pattern matched the value.",
                                  {
                                    value: $,
                                    start: 1172,
                                    end: 1242,
                                    pattern_start: 1183,
                                    pattern_end: 1207
                                  }
                                )
                              }
                              return new Ok(out);
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        } else if (encoded.byteAt(7) === 61) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          let c = encoded.byteAt(2);
          let d = encoded.byteAt(3);
          let e = encoded.byteAt(4);
          let f = encoded.byteAt(5);
          let g = encoded.byteAt(6);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  return $result.try$(
                    num(c),
                    (c) => {
                      return $result.try$(
                        num(d),
                        (d) => {
                          return $result.try$(
                            num(e),
                            (e) => {
                              return $result.try$(
                                num(f),
                                (f) => {
                                  return $result.try$(
                                    num(g),
                                    (g) => {
                                      let $ = toBitArray([
                                        sizedInt(a, 5, true),
                                        sizedInt(b, 5, true),
                                        sizedInt(c, 5, true),
                                        sizedInt(d, 5, true),
                                        sizedInt(e, 5, true),
                                        sizedInt(f, 5, true),
                                        sizedInt(g, 5, true),
                                        sizedInt(0, 5, true),
                                      ]);
                                      let out;
                                      if ($.bitSize >= 32 && $.bitSize === 40) {
                                        out = bitArraySlice($, 0, 32);
                                      } else {
                                        throw makeError(
                                          "let_assert",
                                          FILEPATH,
                                          "multiformats/base32",
                                          50,
                                          "do_decode",
                                          "Pattern match failed, no pattern matched the value.",
                                          {
                                            value: $,
                                            start: 1571,
                                            end: 1724,
                                            pattern_start: 1582,
                                            pattern_end: 1606
                                          }
                                        )
                                      }
                                      return new Ok(out);
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        } else if (encoded.bitSize % 8 === 0) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          let c = encoded.byteAt(2);
          let d = encoded.byteAt(3);
          let e = encoded.byteAt(4);
          let f = encoded.byteAt(5);
          let g = encoded.byteAt(6);
          let h = encoded.byteAt(7);
          let rest = bitArraySlice(encoded, 64);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  return $result.try$(
                    num(c),
                    (c) => {
                      return $result.try$(
                        num(d),
                        (d) => {
                          return $result.try$(
                            num(e),
                            (e) => {
                              return $result.try$(
                                num(f),
                                (f) => {
                                  return $result.try$(
                                    num(g),
                                    (g) => {
                                      return $result.try$(
                                        num(h),
                                        (h) => {
                                          return $result.try$(
                                            do_decode(rest),
                                            (rest) => {
                                              return new Ok(
                                                toBitArray([
                                                  sizedInt(a, 5, true),
                                                  sizedInt(b, 5, true),
                                                  sizedInt(c, 5, true),
                                                  sizedInt(d, 5, true),
                                                  sizedInt(e, 5, true),
                                                  sizedInt(f, 5, true),
                                                  sizedInt(g, 5, true),
                                                  sizedInt(h, 5, true),
                                                  rest,
                                                ]),
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        } else {
          return new Error(undefined);
        }
      } else if (encoded.bitSize >= 24) {
        if (encoded.bitSize === 32) {
          let a = encoded.byteAt(0);
          let b = encoded.byteAt(1);
          let c = encoded.byteAt(2);
          let d = encoded.byteAt(3);
          return $result.try$(
            num(a),
            (a) => {
              return $result.try$(
                num(b),
                (b) => {
                  return $result.try$(
                    num(c),
                    (c) => {
                      return $result.try$(
                        num(d),
                        (d) => {
                          let $ = toBitArray([
                            sizedInt(a, 5, true),
                            sizedInt(b, 5, true),
                            sizedInt(c, 5, true),
                            sizedInt(d, 5, true),
                            sizedInt(0, 4, true),
                          ]);
                          let out;
                          if ($.bitSize >= 16 && $.bitSize === 24) {
                            out = bitArraySlice($, 0, 16);
                          } else {
                            throw makeError(
                              "let_assert",
                              FILEPATH,
                              "multiformats/base32",
                              30,
                              "do_decode",
                              "Pattern match failed, no pattern matched the value.",
                              {
                                value: $,
                                start: 856,
                                end: 921,
                                pattern_start: 867,
                                pattern_end: 891
                              }
                            )
                          }
                          return new Ok(out);
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        } else if (encoded.bitSize >= 32) {
          if (encoded.bitSize === 40) {
            let a = encoded.byteAt(0);
            let b = encoded.byteAt(1);
            let c = encoded.byteAt(2);
            let d = encoded.byteAt(3);
            let e = encoded.byteAt(4);
            return $result.try$(
              num(a),
              (a) => {
                return $result.try$(
                  num(b),
                  (b) => {
                    return $result.try$(
                      num(c),
                      (c) => {
                        return $result.try$(
                          num(d),
                          (d) => {
                            return $result.try$(
                              num(e),
                              (e) => {
                                let $ = toBitArray([
                                  sizedInt(a, 5, true),
                                  sizedInt(b, 5, true),
                                  sizedInt(c, 5, true),
                                  sizedInt(d, 5, true),
                                  sizedInt(e, 5, true),
                                  sizedInt(0, 7, true),
                                ]);
                                let out;
                                if ($.bitSize >= 24 && $.bitSize === 32) {
                                  out = bitArraySlice($, 0, 24);
                                } else {
                                  throw makeError(
                                    "let_assert",
                                    FILEPATH,
                                    "multiformats/base32",
                                    39,
                                    "do_decode",
                                    "Pattern match failed, no pattern matched the value.",
                                    {
                                      value: $,
                                      start: 1172,
                                      end: 1242,
                                      pattern_start: 1183,
                                      pattern_end: 1207
                                    }
                                  )
                                }
                                return new Ok(out);
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          } else if (encoded.bitSize >= 40 && encoded.bitSize >= 48) {
            if (encoded.bitSize === 56) {
              let a = encoded.byteAt(0);
              let b = encoded.byteAt(1);
              let c = encoded.byteAt(2);
              let d = encoded.byteAt(3);
              let e = encoded.byteAt(4);
              let f = encoded.byteAt(5);
              let g = encoded.byteAt(6);
              return $result.try$(
                num(a),
                (a) => {
                  return $result.try$(
                    num(b),
                    (b) => {
                      return $result.try$(
                        num(c),
                        (c) => {
                          return $result.try$(
                            num(d),
                            (d) => {
                              return $result.try$(
                                num(e),
                                (e) => {
                                  return $result.try$(
                                    num(f),
                                    (f) => {
                                      return $result.try$(
                                        num(g),
                                        (g) => {
                                          let $ = toBitArray([
                                            sizedInt(a, 5, true),
                                            sizedInt(b, 5, true),
                                            sizedInt(c, 5, true),
                                            sizedInt(d, 5, true),
                                            sizedInt(e, 5, true),
                                            sizedInt(f, 5, true),
                                            sizedInt(g, 5, true),
                                            sizedInt(0, 5, true),
                                          ]);
                                          let out;
                                          if (
                                            $.bitSize >= 32 &&
                                            $.bitSize === 40
                                          ) {
                                            out = bitArraySlice($, 0, 32);
                                          } else {
                                            throw makeError(
                                              "let_assert",
                                              FILEPATH,
                                              "multiformats/base32",
                                              50,
                                              "do_decode",
                                              "Pattern match failed, no pattern matched the value.",
                                              {
                                                value: $,
                                                start: 1571,
                                                end: 1724,
                                                pattern_start: 1582,
                                                pattern_end: 1606
                                              }
                                            )
                                          }
                                          return new Ok(out);
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            } else if (
              encoded.bitSize >= 56 &&
              encoded.bitSize >= 64 &&
              encoded.bitSize % 8 === 0
            ) {
              let a = encoded.byteAt(0);
              let b = encoded.byteAt(1);
              let c = encoded.byteAt(2);
              let d = encoded.byteAt(3);
              let e = encoded.byteAt(4);
              let f = encoded.byteAt(5);
              let g = encoded.byteAt(6);
              let h = encoded.byteAt(7);
              let rest = bitArraySlice(encoded, 64);
              return $result.try$(
                num(a),
                (a) => {
                  return $result.try$(
                    num(b),
                    (b) => {
                      return $result.try$(
                        num(c),
                        (c) => {
                          return $result.try$(
                            num(d),
                            (d) => {
                              return $result.try$(
                                num(e),
                                (e) => {
                                  return $result.try$(
                                    num(f),
                                    (f) => {
                                      return $result.try$(
                                        num(g),
                                        (g) => {
                                          return $result.try$(
                                            num(h),
                                            (h) => {
                                              return $result.try$(
                                                do_decode(rest),
                                                (rest) => {
                                                  return new Ok(
                                                    toBitArray([
                                                      sizedInt(a, 5, true),
                                                      sizedInt(b, 5, true),
                                                      sizedInt(c, 5, true),
                                                      sizedInt(d, 5, true),
                                                      sizedInt(e, 5, true),
                                                      sizedInt(f, 5, true),
                                                      sizedInt(g, 5, true),
                                                      sizedInt(h, 5, true),
                                                      rest,
                                                    ]),
                                                  );
                                                },
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              );
            } else {
              return new Error(undefined);
            }
          } else {
            return new Error(undefined);
          }
        } else {
          return new Error(undefined);
        }
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

/**
 * Decode base32 text, with or without padding.
 */
export function try_decode(encoded) {
  return do_decode($bit_array.from_string(encoded));
}

/**
 * Decode base32 text and panic if it is not valid.
 */
export function decode(encoded) {
  let $ = try_decode(encoded);
  let decoded;
  if ($ instanceof Ok) {
    decoded = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/base32",
      6,
      "decode",
      "Pattern match failed, no pattern matched the value.",
      { value: $, start: 144, end: 188, pattern_start: 155, pattern_end: 166 }
    )
  }
  return decoded;
}

function char(n) {
  let n$1 = n;
  if ((n$1 >= 0) && (n$1 <= 25)) {
    return n$1 + 65;
  } else {
    let n$2 = n;
    if ((n$2 >= 26) && (n$2 <= 31)) {
      return n$2 + 24;
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "multiformats/base32",
        97,
        "char",
        "`panic` expression evaluated.",
        {}
      )
    }
  }
}

function do_encode(input) {
  if (input.bitSize === 0) {
    return toBitArray([]);
  } else if (input.bitSize >= 5) {
    if (input.bitSize === 8) {
      let a = bitArraySliceToInt(input, 0, 5, true, false);
      let b = bitArraySliceToInt(input, 5, 8, true, false);
      return toBitArray([char(a), char(b * 4), stringBits("======")]);
    } else if (input.bitSize >= 10 && input.bitSize >= 15) {
      if (input.bitSize === 16) {
        let a = bitArraySliceToInt(input, 0, 5, true, false);
        let b = bitArraySliceToInt(input, 5, 10, true, false);
        let c = bitArraySliceToInt(input, 10, 15, true, false);
        let d = bitArraySliceToInt(input, 15, 16, true, false);
        return toBitArray([
          char(a),
          char(b),
          char(c),
          char(d * 16),
          stringBits("===="),
        ]);
      } else if (input.bitSize >= 20) {
        if (input.bitSize === 24) {
          let a = bitArraySliceToInt(input, 0, 5, true, false);
          let b = bitArraySliceToInt(input, 5, 10, true, false);
          let c = bitArraySliceToInt(input, 10, 15, true, false);
          let d = bitArraySliceToInt(input, 15, 20, true, false);
          let e = bitArraySliceToInt(input, 20, 24, true, false);
          return toBitArray([
            char(a),
            char(b),
            char(c),
            char(d),
            char(e * 2),
            stringBits("==="),
          ]);
        } else if (input.bitSize >= 25 && input.bitSize >= 30) {
          if (input.bitSize === 32) {
            let a = bitArraySliceToInt(input, 0, 5, true, false);
            let b = bitArraySliceToInt(input, 5, 10, true, false);
            let c = bitArraySliceToInt(input, 10, 15, true, false);
            let d = bitArraySliceToInt(input, 15, 20, true, false);
            let e = bitArraySliceToInt(input, 20, 25, true, false);
            let f = bitArraySliceToInt(input, 25, 30, true, false);
            let g = bitArraySliceToInt(input, 30, 32, true, false);
            return toBitArray([
              char(a),
              char(b),
              char(c),
              char(d),
              char(e),
              char(f),
              char(g * 8),
              stringBits("="),
            ]);
          } else if (input.bitSize >= 35 && input.bitSize >= 40) {
            let a = bitArraySliceToInt(input, 0, 5, true, false);
            let b = bitArraySliceToInt(input, 5, 10, true, false);
            let c = bitArraySliceToInt(input, 10, 15, true, false);
            let d = bitArraySliceToInt(input, 15, 20, true, false);
            let e = bitArraySliceToInt(input, 20, 25, true, false);
            let f = bitArraySliceToInt(input, 25, 30, true, false);
            let g = bitArraySliceToInt(input, 30, 35, true, false);
            let h = bitArraySliceToInt(input, 35, 40, true, false);
            let rest = bitArraySlice(input, 40);
            return toBitArray([
              char(a),
              char(b),
              char(c),
              char(d),
              char(e),
              char(f),
              char(g),
              char(h),
              do_encode(rest),
            ]);
          } else {
            throw makeError(
              "panic",
              FILEPATH,
              "multiformats/base32",
              141,
              "do_encode",
              "`panic` expression evaluated.",
              {}
            )
          }
        } else {
          throw makeError(
            "panic",
            FILEPATH,
            "multiformats/base32",
            141,
            "do_encode",
            "`panic` expression evaluated.",
            {}
          )
        }
      } else {
        throw makeError(
          "panic",
          FILEPATH,
          "multiformats/base32",
          141,
          "do_encode",
          "`panic` expression evaluated.",
          {}
        )
      }
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "multiformats/base32",
        141,
        "do_encode",
        "`panic` expression evaluated.",
        {}
      )
    }
  } else {
    throw makeError(
      "panic",
      FILEPATH,
      "multiformats/base32",
      141,
      "do_encode",
      "`panic` expression evaluated.",
      {}
    )
  }
}

export function encode(input) {
  let $ = $bit_array.to_string(do_encode(input));
  let out;
  if ($ instanceof Ok) {
    out = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "multiformats/base32",
      89,
      "encode",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 2480,
        end: 2538,
        pattern_start: 2491,
        pattern_end: 2498
      }
    )
  }
  return out;
}
