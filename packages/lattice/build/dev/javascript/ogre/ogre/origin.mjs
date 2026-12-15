import * as $http from "../../gleam_http/gleam/http.mjs";
import * as $request from "../../gleam_http/gleam/http/request.mjs";
import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { None, Some, Option$None$const } from "../../gleam_stdlib/gleam/option.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import * as $uri from "../../gleam_stdlib/gleam/uri.mjs";
import { Ok, Error, CustomType as $CustomType } from "../gleam.mjs";

export class Origin extends $CustomType {
  constructor(scheme, host, port) {
    super();
    this.scheme = scheme;
    this.host = host;
    this.port = port;
  }
}
export const Origin$Origin = (scheme, host, port) =>
  new Origin(scheme, host, port);
export const Origin$isOrigin = (value) => value instanceof Origin;
export const Origin$Origin$scheme = (value) => value.scheme;
export const Origin$Origin$0 = (value) => value.scheme;
export const Origin$Origin$host = (value) => value.host;
export const Origin$Origin$1 = (value) => value.host;
export const Origin$Origin$port = (value) => value.port;
export const Origin$Origin$2 = (value) => value.port;

export function http(host) {
  return new Origin($http.Scheme$Http$const, host, Option$None$const);
}

export function https(host) {
  return new Origin($http.Scheme$Https$const, host, Option$None$const);
}

export function to_request(origin) {
  let scheme = origin.scheme;
  let host = origin.host;
  let port = origin.port;
  let _block;
  let _pipe = $request.new$();
  let _pipe$1 = $request.set_scheme(_pipe, scheme);
  _block = $request.set_host(_pipe$1, host);
  let request = _block;
  if (port instanceof Some) {
    let port$1 = port[0];
    return $request.set_port(request, port$1);
  } else {
    return request;
  }
}

export function to_uri(origin) {
  let scheme = origin.scheme;
  let host = origin.host;
  let port = origin.port;
  return new $uri.Uri(
    new Some($http.scheme_to_string(scheme)),
    Option$None$const,
    new Some(host),
    port,
    "",
    Option$None$const,
    Option$None$const,
  );
}

export function from_uri(uri) {
  let $ = uri.scheme;
  if ($ instanceof Some) {
    let $1 = uri.host;
    if ($1 instanceof Some) {
      let port = uri.port;
      let scheme = $[0];
      let host = $1[0];
      let $2 = $http.scheme_from_string(scheme);
      if ($2 instanceof Ok) {
        let scheme$1 = $2[0];
        return new Ok(new Origin(scheme$1, host, port));
      } else {
        return $2;
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

/**
 * Convert a url representing an origin into an `Origin` type.
 * Will fail if the url has any additional components.
 * 
 * use `from_url` to extract an origin from a url.
 */
export function from_uri_strict(uri) {
  let $ = uri.scheme;
  if ($ instanceof Some && uri.userinfo instanceof None) {
    let $1 = uri.host;
    if (
      $1 instanceof Some &&
      uri.query instanceof None &&
      uri.fragment instanceof None &&
      uri.path === ""
    ) {
      let port = uri.port;
      let scheme = $[0];
      let host = $1[0];
      let $2 = $http.scheme_from_string(scheme);
      if ($2 instanceof Ok) {
        let scheme$1 = $2[0];
        return new Ok(new Origin(scheme$1, host, port));
      } else {
        return $2;
      }
    } else {
      return new Error(undefined);
    }
  } else {
    return new Error(undefined);
  }
}

export function to_string(origin) {
  let scheme = origin.scheme;
  let host = origin.host;
  let port = origin.port;
  let scheme$1 = $http.scheme_to_string(scheme);
  let _block;
  if (port instanceof Some) {
    let port$1 = port[0];
    _block = ":" + $int.to_string(port$1);
  } else {
    _block = "";
  }
  let port$1 = _block;
  return ((scheme$1 + "://") + host) + port$1;
}

export function from_string(uri) {
  return $result.try$($uri.parse(uri), (uri) => { return from_uri(uri); });
}

/**
 * Parse an `Origin` from a string.
 * Will fail if the string contains a path, query or hash component.
 * 
 * use `from_string` for loose requirements to extract an origin from any valid url string.
 */
export function from_string_strict(uri) {
  return $result.try$(
    $uri.parse(uri),
    (uri) => { return from_uri_strict(uri); },
  );
}
