import * as $bit_array from "../gleam_stdlib/gleam/bit_array.mjs";
import * as $bytes_tree from "../gleam_stdlib/gleam/bytes_tree.mjs";
import * as $int from "../gleam_stdlib/gleam/int.mjs";
import { Ok, Error, toBitArray, bitArraySliceToInt, sizedInt } from "./gleam.mjs";

function do_encode_unsigned(loop$value, loop$builder) {
  while (true) {
    let value = loop$value;
    let builder = loop$builder;
    let $ = value >= 0;
    if ($) {
      let current_chunk = $int.bitwise_and(value, 0b1111111);
      let next_chunk = $int.bitwise_shift_right(value, 7);
      if (next_chunk === 0) {
        return new Ok($bytes_tree.append(builder, toBitArray([current_chunk])));
      } else {
        let current_chunk$1 = $int.bitwise_or(current_chunk, 0b10000000);
        loop$value = next_chunk;
        loop$builder = $bytes_tree.append(
          builder,
          toBitArray([current_chunk$1]),
        );
      }
    } else {
      return new Error(undefined);
    }
  }
}

function do_encode_signed(loop$value, loop$builder) {
  while (true) {
    let value = loop$value;
    let builder = loop$builder;
    let current_chunk = $int.bitwise_and(value, 0b1111111);
    let next_chunk = $int.bitwise_shift_right(value, 7);
    let sign = $int.bitwise_and(value, 0b1000000);
    let sign$1 = $int.bitwise_shift_right(sign, 6);
    let $ = ((next_chunk === 0) && (sign$1 === 0)) || ((next_chunk === $int.bitwise_not(
      0,
    )) && (sign$1 === 1));
    if ($) {
      return $bytes_tree.append(builder, toBitArray([current_chunk]));
    } else {
      let current_chunk$1 = $int.bitwise_or(current_chunk, 0b10000000);
      loop$value = next_chunk;
      loop$builder = $bytes_tree.append(builder, toBitArray([current_chunk$1]));
    }
  }
}

function do_decode_unsigned(
  loop$data,
  loop$position_accumulator,
  loop$result_accumulator,
  loop$shift_accumulator
) {
  while (true) {
    let data = loop$data;
    let position_accumulator = loop$position_accumulator;
    let result_accumulator = loop$result_accumulator;
    let shift_accumulator = loop$shift_accumulator;
    let $ = $bit_array.slice(data, position_accumulator, 1);
    if ($ instanceof Ok) {
      let slice = $[0];
      if (slice.bitSize === 8) {
        let byte = slice.byteAt(0);
        let current_chunk = $int.bitwise_and(byte, 0b1111111);
        let current_chunk$1 = $int.bitwise_shift_left(
          current_chunk,
          shift_accumulator,
        );
        let result_accumulator$1 = $int.bitwise_or(
          result_accumulator,
          current_chunk$1,
        );
        let next_chunk = $int.bitwise_shift_right(byte, 7);
        if (next_chunk === 0) {
          return new Ok([result_accumulator$1, position_accumulator + 1]);
        } else {
          loop$data = data;
          loop$position_accumulator = position_accumulator + 1;
          loop$result_accumulator = result_accumulator$1;
          loop$shift_accumulator = shift_accumulator + 7;
        }
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  }
}

function do_decode_signed(
  loop$data,
  loop$position_accumulator,
  loop$result_accumulator,
  loop$shift_accumulator
) {
  while (true) {
    let data = loop$data;
    let position_accumulator = loop$position_accumulator;
    let result_accumulator = loop$result_accumulator;
    let shift_accumulator = loop$shift_accumulator;
    let $ = $bit_array.slice(data, position_accumulator, 1);
    if ($ instanceof Ok) {
      let slice = $[0];
      if (slice.bitSize === 8) {
        let byte = slice.byteAt(0);
        let current_chunk = $int.bitwise_and(byte, 0b1111111);
        let current_chunk$1 = $int.bitwise_shift_left(
          current_chunk,
          shift_accumulator,
        );
        let result_accumulator$1 = $int.bitwise_or(
          result_accumulator,
          current_chunk$1,
        );
        let shift_accumulator$1 = shift_accumulator + 7;
        let next_chunk = $int.bitwise_shift_right(byte, 7);
        if (next_chunk === 0) {
          let sign = $int.bitwise_and(byte, 0b1000000);
          let sign$1 = $int.bitwise_shift_right(sign, 6);
          if (sign$1 === 1) {
            return new Ok(
              [
                $int.bitwise_or(
                  result_accumulator$1,
                  $int.bitwise_shift_left(
                    $int.bitwise_not(0),
                    shift_accumulator$1,
                  ),
                ),
                position_accumulator + 1,
              ],
            );
          } else {
            return new Ok([result_accumulator$1, position_accumulator + 1]);
          }
        } else {
          loop$data = data;
          loop$position_accumulator = position_accumulator + 1;
          loop$result_accumulator = result_accumulator$1;
          loop$shift_accumulator = shift_accumulator$1;
        }
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  }
}

function do_fast_decode_unsigned(
  loop$data,
  loop$position_accumulator,
  loop$result_accumulator,
  loop$shift_accumulator
) {
  while (true) {
    let data = loop$data;
    let position_accumulator = loop$position_accumulator;
    let result_accumulator = loop$result_accumulator;
    let shift_accumulator = loop$shift_accumulator;
    let byte = $int.bitwise_shift_right(data, 8 * position_accumulator);
    let byte$1 = $int.bitwise_and(byte, 0xff);
    let current_chunk = $int.bitwise_and(byte$1, 0b1111111);
    let current_chunk$1 = $int.bitwise_shift_left(
      current_chunk,
      shift_accumulator,
    );
    let result_accumulator$1 = $int.bitwise_or(
      result_accumulator,
      current_chunk$1,
    );
    let next_chunk = $int.bitwise_shift_right(byte$1, 7);
    if (next_chunk === 0) {
      return new Ok([result_accumulator$1, position_accumulator + 1]);
    } else {
      loop$data = data;
      loop$position_accumulator = position_accumulator + 1;
      loop$result_accumulator = result_accumulator$1;
      loop$shift_accumulator = shift_accumulator + 7;
    }
  }
}

function do_fast_decode_signed(
  loop$data,
  loop$position_accumulator,
  loop$result_accumulator,
  loop$shift_accumulator
) {
  while (true) {
    let data = loop$data;
    let position_accumulator = loop$position_accumulator;
    let result_accumulator = loop$result_accumulator;
    let shift_accumulator = loop$shift_accumulator;
    let byte = $int.bitwise_shift_right(data, 8 * position_accumulator);
    let byte$1 = $int.bitwise_and(byte, 0xff);
    let current_chunk = $int.bitwise_and(byte$1, 0b1111111);
    let current_chunk$1 = $int.bitwise_shift_left(
      current_chunk,
      shift_accumulator,
    );
    let result_accumulator$1 = $int.bitwise_or(
      result_accumulator,
      current_chunk$1,
    );
    let shift_accumulator$1 = shift_accumulator + 7;
    let next_chunk = $int.bitwise_shift_right(byte$1, 7);
    if (next_chunk === 0) {
      let sign = $int.bitwise_and(byte$1, 0b1000000);
      let sign$1 = $int.bitwise_shift_right(sign, 6);
      if (sign$1 === 1) {
        return new Ok(
          [
            $int.bitwise_or(
              result_accumulator$1,
              $int.bitwise_shift_left($int.bitwise_not(0), shift_accumulator$1),
            ),
            position_accumulator + 1,
          ],
        );
      } else {
        return new Ok([result_accumulator$1, position_accumulator + 1]);
      }
    } else {
      loop$data = data;
      loop$position_accumulator = position_accumulator + 1;
      loop$result_accumulator = result_accumulator$1;
      loop$shift_accumulator = shift_accumulator$1;
    }
  }
}

/**
 * Encodes an unsigned (positive) integer to a bit array containing its LEB128 representation.
 *
 * Returns an error when the given value to encode is negative.
 */
export function encode_unsigned(value) {
  let $ = do_encode_unsigned(value, $bytes_tree.new$());
  if ($ instanceof Ok) {
    let result = $[0];
    return new Ok($bytes_tree.to_bit_array(result));
  } else {
    return $;
  }
}

/**
 * Encodes an signed (positive or negative) integer to a bit array containing its LEB128 representation.
 */
export function encode_signed(value) {
  let _pipe = do_encode_signed(value, $bytes_tree.new$());
  return $bytes_tree.to_bit_array(_pipe);
}

/**
 * Decodes a bit array containing some LEB128 integer as an unsigned (positive) integer.
 * 
 * Returns a tuple containing the decoded value in its first position, followed by the count of
 * bytes read in its second position. Returns an error when the given data can't be decoded.
 * 
 * This function is designed to optimize small inputs (whose length is less than or equal to 8 bytes)
 * by treating them as integers; since the input size is close to the word size of a 64-bit CPU,
 * the Erlang runtime will internally treat it as a "native" integer and not as a bignum/boxed integer
 * (which are stored on the heap and referenced via pointers), thus significantly reducing memory
 * consumption and speeding up arithmetic operations. See [erl_arith.c](https://github.com/erlang/otp/blob/55d43cd555e78b9071e514b42834ae31e2081f59/erts/emulator/beam/erl_arith.c#L146C1-L146C11).
 */
export function decode_unsigned(data) {
  let $ = $bit_array.byte_size(data);
  let size = $;
  if (size <= 8) {
    let $1 = $bit_array.slice(toBitArray([data, sizedInt(0x0, 64, true)]), 0, 8);
    if ($1 instanceof Ok) {
      let $2 = $1[0];
      if ($2.bitSize === 64) {
        let value = bitArraySliceToInt($2, 0, 64, false, false);
        return do_fast_decode_unsigned(value, 0, 0, 0);
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return do_decode_unsigned(data, 0, 0, 0);
  }
}

/**
 * Decodes a bit array containing some LEB128 integer as an signed (positive or negative) integer.
 * 
 * Returns a tuple containing the decoded value in its first position, followed by the count of
 * bytes read in its second position. Returns an error when the given data can't be decoded.
 * 
 * This function is designed to optimize small inputs (whose length is less than or equal to 8 bytes)
 * by treating them as integers; since the input size is close to the word size of a 64-bit CPU,
 * the Erlang runtime will internally treat it as a "native" integer and not as a bignum/boxed integer
 * (which are stored on the heap and referenced via pointers), thus significantly reducing memory
 * consumption and speeding up arithmetic operations. See [erl_arith.c](https://github.com/erlang/otp/blob/55d43cd555e78b9071e514b42834ae31e2081f59/erts/emulator/beam/erl_arith.c#L146C1-L146C11).
 */
export function decode_signed(data) {
  let $ = $bit_array.byte_size(data);
  let size = $;
  if (size <= 8) {
    let $1 = $bit_array.slice(toBitArray([data, sizedInt(0x0, 64, true)]), 0, 8);
    if ($1 instanceof Ok) {
      let $2 = $1[0];
      if ($2.bitSize === 64) {
        let value = bitArraySliceToInt($2, 0, 64, false, true);
        return do_fast_decode_signed(value, 0, 0, 0);
      } else {
        return new Error(undefined);
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return do_decode_signed(data, 0, 0, 0);
  }
}
