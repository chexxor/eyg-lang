import * as $dag_json from "../../../eyg_ir/eyg/ir/dag_json.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $schema from "../../../untethered/untethered/ledger/schema.mjs";
import { Ok, List$Empty$const as $List$Empty$const, prepend as listPrepend } from "../../gleam.mjs";

export const archived_entry_decoder = $schema.archived_entry_decoder;

export const pull_response_decoder = $schema.pull_response_decoder;

export const entries_response_encode = $schema.entries_response_encode;

export function cid_decoder() {
  return $decode.then$(
    $decode.string,
    (encoded) => {
      let $ = $v1.from_string(encoded);
      if ($ instanceof Ok) {
        let cid = $[0][0];
        return $decode.success(cid);
      } else {
        return $decode.failure($dag_json.vacant_cid, "CID");
      }
    },
  );
}

export function package_entry(
  cursor,
  cid,
  payload,
  entity,
  sequence,
  previous,
  type_
) {
  return new $schema.ArchivedEntry(
    cursor,
    cid,
    payload,
    entity,
    sequence,
    previous,
    type_,
  );
}

export function share_response_decoder() {
  return $decode.field(
    "cid",
    cid_decoder(),
    (cid) => { return $decode.success(cid); },
  );
}

export function share_response_encode(cid) {
  return $json.object(
    listPrepend(["cid", $json.string($v1.to_string(cid))], $List$Empty$const),
  );
}

export function failure_decoder() {
  return $decode.field(
    "reason",
    $decode.string,
    (reason) => { return $decode.success(reason); },
  );
}
