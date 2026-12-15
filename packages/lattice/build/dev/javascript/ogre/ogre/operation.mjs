import * as $http from "../../gleam_http/gleam/http.mjs";
import * as $request from "../../gleam_http/gleam/http/request.mjs";
import { Request } from "../../gleam_http/gleam/http/request.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $uri from "../../gleam_stdlib/gleam/uri.mjs";
import {
  List$Empty$const as $List$Empty$const,
  CustomType as $CustomType,
  toBitArray,
} from "../gleam.mjs";
import * as $origin from "../ogre/origin.mjs";

export class Operation extends $CustomType {
  constructor(method, path, query, headers, body) {
    super();
    this.method = method;
    this.path = path;
    this.query = query;
    this.headers = headers;
    this.body = body;
  }
}
export const Operation$Operation = (method, path, query, headers, body) =>
  new Operation(method, path, query, headers, body);
export const Operation$isOperation = (value) => value instanceof Operation;
export const Operation$Operation$method = (value) => value.method;
export const Operation$Operation$0 = (value) => value.method;
export const Operation$Operation$path = (value) => value.path;
export const Operation$Operation$1 = (value) => value.path;
export const Operation$Operation$query = (value) => value.query;
export const Operation$Operation$2 = (value) => value.query;
export const Operation$Operation$headers = (value) => value.headers;
export const Operation$Operation$3 = (value) => value.headers;
export const Operation$Operation$body = (value) => value.body;
export const Operation$Operation$4 = (value) => value.body;

/**
 * An operation with commonly used default values.
 * This operation can be used as an initial value and then update to create the desired operation.
 * 
 * @ignore
 */
function default$(method, path) {
  return new Operation(
    method,
    path,
    Option$None$const,
    $List$Empty$const,
    toBitArray([]),
  );
}

/**
 * Construct an operation to GET from the given path.
 */
export function get(path) {
  return default$($http.Method$Get$const, path);
}

/**
 * Construct an operation to POST to the given path.
 */
export function post(path) {
  return default$($http.Method$Post$const, path);
}

/**
 * Set the query of the request.
 * Query params will be percent encoded before being added to the Request.
 */
export function set_query(operation, query) {
  let _block;
  let _pipe = $list.map(
    query,
    (pair) => {
      let key = pair[0];
      let value = pair[1];
      return ($uri.percent_encode(key) + "=") + $uri.percent_encode(value);
    },
  );
  let _pipe$1 = $string.join(_pipe, "&");
  _block = new $option.Some(_pipe$1);
  let query$1 = _block;
  return new Operation(
    operation.method,
    operation.path,
    query$1,
    operation.headers,
    operation.body,
  );
}

/**
 * Set the header with the given value under the given header key.
 *
 * If already present, it is replaced.
 *
 * Header keys are always lowercase in `gleam_http`. To use any uppercase
 * letter is invalid.
 */
export function set_header(operation, key, value) {
  let headers = $list.key_set(operation.headers, $string.lowercase(key), value);
  return new Operation(
    operation.method,
    operation.path,
    operation.query,
    headers,
    operation.body,
  );
}

/**
 * Set the body of the request, overwriting any existing body.
 */
export function set_body(req, body) {
  return new Operation(req.method, req.path, req.query, req.headers, body);
}

/**
 * Convert an operation to a request targeting the provided origin.
 */
export function to_request(operation, origin) {
  return new Request(
    operation.method,
    operation.headers,
    operation.body,
    origin.scheme,
    origin.host,
    origin.port,
    operation.path,
    operation.query,
  );
}

/**
 * Push a path prefix onto an operation
 */
export function prefix_path(operation, prefix) {
  let path = prefix + operation.path;
  return new Operation(
    operation.method,
    path,
    operation.query,
    operation.headers,
    operation.body,
  );
}
