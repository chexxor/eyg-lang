import * as $fetch from "../../gleam_fetch/gleam/fetch.mjs";
import * as $promise from "../../gleam_javascript/gleam/javascript/promise.mjs";

export function send_bits(request) {
  return $promise.try_await(
    $fetch.send_bits(request),
    (response) => { return $fetch.read_bytes_body(response); },
  );
}
