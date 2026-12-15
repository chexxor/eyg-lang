import * as $dag_json from "../../../dag_json/dag_json.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $hashes from "../../../multiformats/multiformats/hashes.mjs";
import * as $decoder_set from "../../../untethered/untethered/decoder_set.mjs";
import * as $schema from "../../../untethered/untethered/ledger/schema.mjs";
import * as $substrate from "../../../untethered/untethered/substrate.mjs";
import {
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  toBitArray,
} from "../../gleam.mjs";

export class Release extends $CustomType {
  constructor(package$, version, module) {
    super();
    this.package = package$;
    this.version = version;
    this.module = module;
  }
}
export const Event$Release = (package$, version, module) =>
  new Release(package$, version, module);
export const Event$isRelease = (value) => value instanceof Release;
export const Event$Release$package = (value) => value.package;
export const Event$Release$0 = (value) => value.package;
export const Event$Release$version = (value) => value.version;
export const Event$Release$1 = (value) => value.version;
export const Event$Release$module = (value) => value.module;
export const Event$Release$2 = (value) => value.module;

export function first(signatory, key, package$, module) {
  return new $substrate.Entry(
    1,
    Option$None$const,
    signatory,
    key,
    new Release(package$, 1, module),
  );
}

export function follow(signatory, key, package$, module, previous) {
  let previous$1 = previous.cid;
  let sequence = previous.sequence;
  return new $substrate.Entry(
    sequence + 1,
    new Some(previous$1),
    signatory,
    key,
    new Release(package$, sequence + 1, module),
  );
}

function payload_encode(payload) {
  let package$ = payload.package;
  let version = payload.version;
  let module = payload.module;
  return [
    "release",
    $dag_json.object(
      listPrepend(
        ["package", $dag_json.string(package$)],
        listPrepend(
          ["version", $dag_json.int(version)],
          listPrepend(["module", $dag_json.cid(module)], $List$Empty$const),
        ),
      ),
    ),
  ];
}

export function encode(entry) {
  return $substrate.delegated_encode(entry, payload_encode);
}

function release_decoder() {
  return $decode.field(
    "package",
    $decode.string,
    (package$) => {
      return $decode.field(
        "version",
        $decode.int,
        (version) => {
          return $decode.field(
            "module",
            $dag_json.decode_cid(),
            (module) => {
              return $decode.success(new Release(package$, version, module));
            },
          );
        },
      );
    },
  );
}

export function event_decoder() {
  let set = new $decoder_set.DecoderSet(
    listPrepend(["release", release_decoder()], $List$Empty$const),
    new Release(
      "",
      0,
      new $v1.Cid(
        $dag_json.code(),
        new $hashes.Multihash($hashes.Algorithm$Sha256$const, toBitArray([])),
      ),
    ),
  );
  return (_capture) => { return $decoder_set.to_decoder(set, _capture); };
}

export function decoder() {
  return $substrate.delegated_decoder(event_decoder());
}

export function to_bytes(entry) {
  return $substrate.to_bytes(encode(entry));
}
