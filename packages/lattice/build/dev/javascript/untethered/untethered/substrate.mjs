import * as $dag_json from "../../dag_json/dag_json.mjs";
import * as $json from "../../gleam_json/gleam/json.mjs";
import * as $bit_array from "../../gleam_stdlib/gleam/bit_array.mjs";
import * as $decode from "../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import * as $v1 from "../../multiformats/multiformats/cid/v1.mjs";
import {
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";

export class Entry extends $CustomType {
  constructor(sequence, previous, signatory, key, content) {
    super();
    this.sequence = sequence;
    this.previous = previous;
    this.signatory = signatory;
    this.key = key;
    this.content = content;
  }
}
export const Entry$Entry = (sequence, previous, signatory, key, content) =>
  new Entry(sequence, previous, signatory, key, content);
export const Entry$isEntry = (value) => value instanceof Entry;
export const Entry$Entry$sequence = (value) => value.sequence;
export const Entry$Entry$0 = (value) => value.sequence;
export const Entry$Entry$previous = (value) => value.previous;
export const Entry$Entry$1 = (value) => value.previous;
export const Entry$Entry$signatory = (value) => value.signatory;
export const Entry$Entry$2 = (value) => value.signatory;
export const Entry$Entry$key = (value) => value.key;
export const Entry$Entry$3 = (value) => value.key;
export const Entry$Entry$content = (value) => value.content;
export const Entry$Entry$4 = (value) => value.content;

export function intrinsic_decoder(content_decoder) {
  return $decode.field(
    "sequence",
    $decode.int,
    (sequence) => {
      return $decode.field(
        "previous",
        $decode.optional($dag_json.decode_cid()),
        (previous) => {
          let signatory = undefined;
          return $decode.field(
            "key",
            $decode.string,
            (key) => {
              return $decode.field(
                "type",
                $decode.string,
                (type_) => {
                  return $decode.field(
                    "content",
                    content_decoder(type_),
                    (content) => {
                      return $decode.success(
                        new Entry(sequence, previous, signatory, key, content),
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
}

export function intrinsic_encode(entry, content_encode) {
  let $ = content_encode(entry.content);
  let type_ = $[0];
  let content = $[1];
  return $dag_json.object(
    listPrepend(
      ["sequence", $dag_json.int(entry.sequence)],
      listPrepend(
        ["previous", $dag_json.nullable(entry.previous, $dag_json.cid)],
        listPrepend(
          ["key", $dag_json.string(entry.key)],
          listPrepend(
            ["type", $dag_json.string(type_)],
            listPrepend(["content", content], $List$Empty$const),
          ),
        ),
      ),
    ),
  );
}

export function delegated_decoder(content_decoder) {
  return $decode.field(
    "sequence",
    $decode.int,
    (sequence) => {
      return $decode.field(
        "previous",
        $decode.optional($dag_json.decode_cid()),
        (previous) => {
          return $decode.field(
            "signatory",
            $dag_json.decode_cid(),
            (signatory) => {
              return $decode.field(
                "key",
                $decode.string,
                (key) => {
                  return $decode.field(
                    "type",
                    $decode.string,
                    (type_) => {
                      return $decode.field(
                        "content",
                        content_decoder(type_),
                        (content) => {
                          return $decode.success(
                            new Entry(
                              sequence,
                              previous,
                              signatory,
                              key,
                              content,
                            ),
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
}

export function delegated_encode(entry, content_encode) {
  let $ = content_encode(entry.content);
  let type_ = $[0];
  let content = $[1];
  return $dag_json.object(
    listPrepend(
      ["sequence", $dag_json.int(entry.sequence)],
      listPrepend(
        ["previous", $dag_json.nullable(entry.previous, $dag_json.cid)],
        listPrepend(
          ["signatory", $dag_json.cid(entry.signatory)],
          listPrepend(
            ["key", $dag_json.string(entry.key)],
            listPrepend(
              ["type", $dag_json.string(type_)],
              listPrepend(["content", content], $List$Empty$const),
            ),
          ),
        ),
      ),
    ),
  );
}

export function to_bytes(data) {
  let _pipe = data;
  let _pipe$1 = $json.to_string(_pipe);
  return $bit_array.from_string(_pipe$1);
}
