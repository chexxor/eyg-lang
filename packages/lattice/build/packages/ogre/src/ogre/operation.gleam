import gleam/http
import gleam/http/request.{Request}
import gleam/list
import gleam/option.{type Option, None}
import gleam/string
import gleam/uri
import ogre/origin.{type Origin}

pub type Operation(t) {
  Operation(
    method: http.Method,
    path: String,
    query: Option(String),
    headers: List(#(String, String)),
    body: t,
  )
}

/// An operation with commonly used default values.
/// This operation can be used as an initial value and then update to create the desired operation.
fn default(method: http.Method, path: String) -> Operation(BitArray) {
  Operation(method:, path:, query: None, headers: [], body: <<>>)
}

/// Construct an operation to GET from the given path.
pub fn get(path: String) -> Operation(BitArray) {
  default(http.Get, path)
}

/// Construct an operation to POST to the given path.
pub fn post(path: String) -> Operation(BitArray) {
  default(http.Post, path)
}

/// Set the query of the request.
/// Query params will be percent encoded before being added to the Request.
///
pub fn set_query(
  operation: Operation(body),
  query: List(#(String, String)),
) -> Operation(body) {
  let query =
    list.map(query, fn(pair) {
      let #(key, value) = pair
      uri.percent_encode(key) <> "=" <> uri.percent_encode(value)
    })
    |> string.join(with: "&")
    |> option.Some

  Operation(..operation, query:)
}

/// Set the header with the given value under the given header key.
///
/// If already present, it is replaced.
///
/// Header keys are always lowercase in `gleam_http`. To use any uppercase
/// letter is invalid.
///
pub fn set_header(
  operation: Operation(body),
  key: String,
  value: String,
) -> Operation(body) {
  let headers = list.key_set(operation.headers, string.lowercase(key), value)
  Operation(..operation, headers:)
}

/// Set the body of the request, overwriting any existing body.
pub fn set_body(
  req: Operation(old_body),
  body: new_body,
) -> Operation(new_body) {
  Operation(..req, body:)
}

/// Convert an operation to a request targeting the provided origin.
pub fn to_request(
  operation: Operation(t),
  origin: Origin,
) -> request.Request(t) {
  Request(
    method: operation.method,
    scheme: origin.scheme,
    host: origin.host,
    port: origin.port,
    path: operation.path,
    query: operation.query,
    headers: operation.headers,
    body: operation.body,
  )
}

/// Push a path prefix onto an operation
pub fn prefix_path(operation: Operation(t), prefix: String) -> Operation(t) {
  let path = prefix <> operation.path
  Operation(..operation, path:)
}
