import * as $decode from "../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import { Ok, CustomType as $CustomType } from "../gleam.mjs";

export class DecoderSet extends $CustomType {
  constructor(decoders, zero) {
    super();
    this.decoders = decoders;
    this.zero = zero;
  }
}
export const DecoderSet$DecoderSet = (decoders, zero) =>
  new DecoderSet(decoders, zero);
export const DecoderSet$isDecoderSet = (value) => value instanceof DecoderSet;
export const DecoderSet$DecoderSet$decoders = (value) => value.decoders;
export const DecoderSet$DecoderSet$0 = (value) => value.decoders;
export const DecoderSet$DecoderSet$zero = (value) => value.zero;
export const DecoderSet$DecoderSet$1 = (value) => value.zero;

export function to_decoder(set, type_) {
  let decoders = set.decoders;
  let zero = set.zero;
  let $ = $list.key_find(decoders, type_);
  if ($ instanceof Ok) {
    let decoder = $[0];
    return decoder;
  } else {
    return $decode.failure(zero, "unknown type");
  }
}
