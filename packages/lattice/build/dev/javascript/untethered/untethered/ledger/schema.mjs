import * as $dag_json from "../../../dag_json/dag_json.mjs";
import * as $request from "../../../gleam_http/gleam/http/request.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../../gleam.mjs";

export class ArchivedEntry extends $CustomType {
  constructor(cursor, cid, payload, entity, sequence, previous, type_) {
    super();
    this.cursor = cursor;
    this.cid = cid;
    this.payload = payload;
    this.entity = entity;
    this.sequence = sequence;
    this.previous = previous;
    this.type_ = type_;
  }
}
export const ArchivedEntry$ArchivedEntry = (cursor, cid, payload, entity, sequence, previous, type_) =>
  new ArchivedEntry(cursor, cid, payload, entity, sequence, previous, type_);
export const ArchivedEntry$isArchivedEntry = (value) =>
  value instanceof ArchivedEntry;
export const ArchivedEntry$ArchivedEntry$cursor = (value) => value.cursor;
export const ArchivedEntry$ArchivedEntry$0 = (value) => value.cursor;
export const ArchivedEntry$ArchivedEntry$cid = (value) => value.cid;
export const ArchivedEntry$ArchivedEntry$1 = (value) => value.cid;
export const ArchivedEntry$ArchivedEntry$payload = (value) => value.payload;
export const ArchivedEntry$ArchivedEntry$2 = (value) => value.payload;
export const ArchivedEntry$ArchivedEntry$entity = (value) => value.entity;
export const ArchivedEntry$ArchivedEntry$3 = (value) => value.entity;
export const ArchivedEntry$ArchivedEntry$sequence = (value) => value.sequence;
export const ArchivedEntry$ArchivedEntry$4 = (value) => value.sequence;
export const ArchivedEntry$ArchivedEntry$previous = (value) => value.previous;
export const ArchivedEntry$ArchivedEntry$5 = (value) => value.previous;
export const ArchivedEntry$ArchivedEntry$type_ = (value) => value.type_;
export const ArchivedEntry$ArchivedEntry$6 = (value) => value.type_;

export class PullParameters extends $CustomType {
  constructor(since, limit, entities) {
    super();
    this.since = since;
    this.limit = limit;
    this.entities = entities;
  }
}
export const PullParameters$PullParameters = (since, limit, entities) =>
  new PullParameters(since, limit, entities);
export const PullParameters$isPullParameters = (value) =>
  value instanceof PullParameters;
export const PullParameters$PullParameters$since = (value) => value.since;
export const PullParameters$PullParameters$0 = (value) => value.since;
export const PullParameters$PullParameters$limit = (value) => value.limit;
export const PullParameters$PullParameters$1 = (value) => value.limit;
export const PullParameters$PullParameters$entities = (value) => value.entities;
export const PullParameters$PullParameters$2 = (value) => value.entities;

export class PullResponse extends $CustomType {
  constructor(entries) {
    super();
    this.entries = entries;
  }
}
export const PullResponse$PullResponse = (entries) => new PullResponse(entries);
export const PullResponse$isPullResponse = (value) =>
  value instanceof PullResponse;
export const PullResponse$PullResponse$entries = (value) => value.entries;
export const PullResponse$PullResponse$0 = (value) => value.entries;

export function archived_entry_decoder() {
  return $decode.field(
    "cursor",
    $decode.int,
    (cursor) => {
      return $decode.field(
        "cid",
        $dag_json.decode_cid(),
        (cid) => {
          return $decode.field(
            "payload",
            $decode.string,
            (payload) => {
              return $decode.field(
                "entity",
                $dag_json.decode_cid(),
                (entity) => {
                  return $decode.field(
                    "sequence",
                    $decode.int,
                    (sequence) => {
                      return $decode.optional_field(
                        "previous",
                        Option$None$const,
                        $decode.map(
                          $dag_json.decode_cid(),
                          (var0) => { return new Some(var0); },
                        ),
                        (previous) => {
                          return $decode.field(
                            "type",
                            $decode.string,
                            (type_) => {
                              return $decode.success(
                                new ArchivedEntry(
                                  cursor,
                                  cid,
                                  payload,
                                  entity,
                                  sequence,
                                  previous,
                                  type_,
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
    },
  );
}

export function archived_entry_encode(entry) {
  let cursor = entry.cursor;
  let cid = entry.cid;
  let payload = entry.payload;
  let entity = entry.entity;
  let sequence = entry.sequence;
  let previous = entry.previous;
  let type_ = entry.type_;
  return $json.object(
    listPrepend(
      ["cursor", $json.int(cursor)],
      listPrepend(
        ["cid", $dag_json.cid(cid)],
        listPrepend(
          ["payload", $json.string(payload)],
          listPrepend(
            ["entity", $dag_json.cid(entity)],
            listPrepend(
              ["sequence", $json.int(sequence)],
              listPrepend(
                ["type", $json.string(type_)],
                (() => {
                  if (previous instanceof Some) {
                    let previous$1 = previous[0];
                    return listPrepend(
                      ["previous", $dag_json.cid(previous$1)],
                      $List$Empty$const,
                    );
                  } else {
                    return $List$Empty$const;
                  }
                })(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

export function pull_parameters() {
  return new PullParameters(0, 1000, $List$Empty$const);
}

export function pull_parameters_from_query(query) {
  let _block;
  let _pipe = $list.key_find(query, "since");
  let _pipe$1 = $result.try$(_pipe, $int.parse);
  _block = $result.unwrap(_pipe$1, 0);
  let since = _block;
  let _block$1;
  let _pipe$2 = $list.key_find(query, "limit");
  let _pipe$3 = $result.try$(_pipe$2, $int.parse);
  _block$1 = $result.unwrap(_pipe$3, 1000);
  let limit = _block$1;
  let _block$2;
  let _pipe$4 = $list.key_find(query, "entities");
  let _pipe$5 = $result.map(
    _pipe$4,
    (_capture) => { return $string.split(_capture, ","); },
  );
  _block$2 = $result.unwrap(_pipe$5, $List$Empty$const);
  let entities = _block$2;
  return new PullParameters(since, limit, entities);
}

export function pull_parameters_from_request(request) {
  let _pipe = $request.get_query(request);
  let _pipe$1 = $result.unwrap(_pipe, $List$Empty$const);
  return pull_parameters_from_query(_pipe$1);
}

export function pull_parameters_to_query(parameters) {
  let since = parameters.since;
  let limit = parameters.limit;
  let entities = parameters.entities;
  let _pipe = listPrepend(
    (() => {
      if (since === 0) {
        return $List$Empty$const;
      } else {
        let n = since;
        return listPrepend(["since", $int.to_string(n)], $List$Empty$const);
      }
    })(),
    listPrepend(
      (() => {
        if (limit === 1000) {
          return $List$Empty$const;
        } else {
          let n = limit;
          return listPrepend(["limit", $int.to_string(n)], $List$Empty$const);
        }
      })(),
      listPrepend(
        (() => {
          if (entities instanceof $Empty) {
            return entities;
          } else {
            return listPrepend(
              ["entities", $string.join(entities, ",")],
              $List$Empty$const,
            );
          }
        })(),
        $List$Empty$const,
      ),
    ),
  );
  return $list.flatten(_pipe);
}

export function pull_response_decoder() {
  return $decode.field(
    "entries",
    $decode.list(archived_entry_decoder()),
    (entries) => { return $decode.success(new PullResponse(entries)); },
  );
}

export function entries_response_encode(entries) {
  return $json.object(
    listPrepend(
      ["entries", $json.array(entries, archived_entry_encode)],
      $List$Empty$const,
    ),
  );
}
