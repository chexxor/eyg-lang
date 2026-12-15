import * as $response from "../../../gleam_http/gleam/http/response.mjs";
import { Response } from "../../../gleam_http/gleam/http/response.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $operation from "../../../ogre/ogre/operation.mjs";
import { Ok, Error, CustomType as $CustomType, toBitArray } from "../../gleam.mjs";
import * as $schema from "../../untethered/ledger/schema.mjs";

export class UnexpectedStatus extends $CustomType {
  constructor(status) {
    super();
    this.status = status;
  }
}
export const Failure$UnexpectedStatus = (status) =>
  new UnexpectedStatus(status);
export const Failure$isUnexpectedStatus = (value) =>
  value instanceof UnexpectedStatus;
export const Failure$UnexpectedStatus$status = (value) => value.status;
export const Failure$UnexpectedStatus$0 = (value) => value.status;

export class UnableToDecode extends $CustomType {
  constructor(reason) {
    super();
    this.reason = reason;
  }
}
export const Failure$UnableToDecode = (reason) => new UnableToDecode(reason);
export const Failure$isUnableToDecode = (value) =>
  value instanceof UnableToDecode;
export const Failure$UnableToDecode$reason = (value) => value.reason;
export const Failure$UnableToDecode$0 = (value) => value.reason;

export class NetworkError extends $CustomType {
  constructor(reason) {
    super();
    this.reason = reason;
  }
}
export const Failure$NetworkError = (reason) => new NetworkError(reason);
export const Failure$isNetworkError = (value) => value instanceof NetworkError;
export const Failure$NetworkError$reason = (value) => value.reason;
export const Failure$NetworkError$0 = (value) => value.reason;

export function describe_failure(failure) {
  if (failure instanceof UnexpectedStatus) {
    let status = failure.status;
    return "Unexpected status: " + $int.to_string(status);
  } else if (failure instanceof UnableToDecode) {
    let reason = failure.reason;
    return "Decode error: " + $string.inspect(reason);
  } else {
    let reason = failure.reason;
    return "Network error: " + reason;
  }
}

export function submit_request(path, payload, signature) {
  let _pipe = $operation.post(path);
  let _pipe$1 = $operation.set_header(_pipe, "content-type", "application/json");
  let _pipe$2 = $operation.set_header(
    _pipe$1,
    "authorization",
    "Signature " + signature,
  );
  return $operation.set_body(_pipe$2, payload);
}

export function submit_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.archived_entry_decoder());
    if ($ instanceof Ok) {
      return $;
    } else {
      let reason = $[0];
      return new Error(new UnableToDecode(reason));
    }
  } else {
    return new Error(new UnexpectedStatus(status));
  }
}

export function pull_request(path, parameters) {
  let _pipe = $operation.get(path);
  let _pipe$1 = $operation.set_query(
    _pipe,
    $schema.pull_parameters_to_query(parameters),
  );
  return $operation.set_body(_pipe$1, toBitArray([]));
}

export function pull_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.pull_response_decoder());
    if ($ instanceof Ok) {
      return $;
    } else {
      let reason = $[0];
      return new Error(new UnableToDecode(reason));
    }
  } else {
    return new Error(new UnexpectedStatus(status));
  }
}
