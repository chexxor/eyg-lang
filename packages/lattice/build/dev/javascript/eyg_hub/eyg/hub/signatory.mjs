import * as $dag_json from "../../../dag_json/dag_json.mjs";
import * as $dict from "../../../gleam_stdlib/gleam/dict.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $decoder_set from "../../../untethered/untethered/decoder_set.mjs";
import * as $substrate from "../../../untethered/untethered/substrate.mjs";
import {
  Ok,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/hub/signatory.gleam";

export class AddKey extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Event$AddKey = ($0) => new AddKey($0);
export const Event$isAddKey = (value) => value instanceof AddKey;
export const Event$AddKey$0 = (value) => value[0];

export class RemoveKey extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Event$RemoveKey = ($0) => new RemoveKey($0);
export const Event$isRemoveKey = (value) => value instanceof RemoveKey;
export const Event$RemoveKey$0 = (value) => value[0];

export class AddSelf extends $CustomType {
  constructor(key) {
    super();
    this.key = key;
  }
}
export const Policy$AddSelf = (key) => new AddSelf(key);
export const Policy$isAddSelf = (value) => value instanceof AddSelf;
export const Policy$AddSelf$key = (value) => value.key;
export const Policy$AddSelf$0 = (value) => value.key;

export class Admin extends $CustomType {}
export const Policy$Admin$const = new Admin();
export const Policy$Admin = () => Policy$Admin$const;
export const Policy$isAdmin = (value) => value instanceof Admin;

export function first(key) {
  let sequence = 1;
  let previous = Option$None$const;
  let content = new AddKey(key);
  return new $substrate.Entry(sequence, previous, undefined, key, content);
}

export function event_encode(event) {
  if (event instanceof AddKey) {
    let key = event[0];
    return [
      "add_key",
      $dag_json.object(
        listPrepend(["key", $dag_json.string(key)], $List$Empty$const),
      ),
    ];
  } else {
    let key = event[0];
    return [
      "remove_key",
      $dag_json.object(
        listPrepend(["key", $dag_json.string(key)], $List$Empty$const),
      ),
    ];
  }
}

export function encode(entry) {
  return $substrate.intrinsic_encode(entry, event_encode);
}

function event_decoders() {
  return new $decoder_set.DecoderSet(
    listPrepend(
      [
        "add_key",
        $decode.field(
          "key",
          $decode.string,
          (key) => { return $decode.success(new AddKey(key)); },
        ),
      ],
      listPrepend(
        [
          "remove_key",
          $decode.field(
            "key",
            $decode.string,
            (key) => { return $decode.success(new RemoveKey(key)); },
          ),
        ],
        $List$Empty$const,
      ),
    ),
    new AddKey(""),
  );
}

export function event_decoder() {
  return (_capture) => {
    return $decoder_set.to_decoder(event_decoders(), _capture);
  };
}

export function decoder() {
  return $substrate.intrinsic_decoder(event_decoder());
}

export function to_bytes(entry) {
  return $substrate.to_bytes(encode(entry));
}

export function state(history) {
  return $list.fold(
    history,
    $dict.new$(),
    (acc, event) => {
      if (event instanceof AddKey) {
        let key = event[0];
        return $dict.insert(acc, key, undefined);
      } else {
        let key = event[0];
        return $dict.delete$(acc, key);
      }
    },
  );
}

export function fetch_permissions(key, history) {
  let keys = state(history);
  let $ = $dict.get(keys, key);
  if ($ instanceof Ok) {
    if (history instanceof $Empty) {
      throw makeError(
        "panic",
        FILEPATH,
        "eyg/hub/signatory",
        87,
        "fetch_permissions",
        "`panic` expression evaluated.",
        {}
      )
    } else {
      return new Ok(Policy$Admin$const);
    }
  } else if (history instanceof $Empty) {
    return new Ok(new AddSelf(key));
  } else {
    return $;
  }
}
