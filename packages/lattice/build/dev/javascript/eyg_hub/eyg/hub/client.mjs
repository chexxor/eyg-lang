import * as $car from "../../../eyg_ir/eyg/ir/car.mjs";
import * as $cid from "../../../eyg_ir/eyg/ir/cid.mjs";
import * as $dag_json from "../../../eyg_ir/eyg/ir/dag_json.mjs";
import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $request from "../../../gleam_http/gleam/http/request.mjs";
import * as $response from "../../../gleam_http/gleam/http/response.mjs";
import { Response } from "../../../gleam_http/gleam/http/response.mjs";
import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $continuation from "../../../midas/midas/continuation.mjs";
import * as $effect from "../../../midas/midas/effect.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $operation from "../../../ogre/ogre/operation.mjs";
import * as $origin from "../../../ogre/ogre/origin.mjs";
import * as $client from "../../../untethered/untethered/ledger/client.mjs";
import * as $lschema from "../../../untethered/untethered/ledger/schema.mjs";
import * as $substrate from "../../../untethered/untethered/substrate.mjs";
import * as $publisher from "../../eyg/hub/publisher.mjs";
import * as $schema from "../../eyg/hub/schema.mjs";
import * as $signatory from "../../eyg/hub/signatory.mjs";
import {
  Ok,
  Error,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  makeError,
  isEqual,
  toBitArray,
} from "../../gleam.mjs";

const FILEPATH = "src/eyg/hub/client.gleam";

export function submit_signatory(revision, signature) {
  let payload = $signatory.to_bytes(revision);
  let path = "/signatories/submit";
  return $client.submit_request(path, payload, signature);
}

export function submit_signatory_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.archived_entry_decoder());
    if ($ instanceof Ok) {
      let response$1 = $[0];
      return new Ok(new Ok(response$1));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 400) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 401) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 403) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 422) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

export function pull_signatories(parameters) {
  return $client.pull_request("/signatories/pull", parameters);
}

export function pull_signatories_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.pull_response_decoder());
    if ($ instanceof Ok) {
      return $;
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

export function fetch_module_operation(cid) {
  let _pipe = $operation.get("/modules/" + $v1.to_string(cid));
  return $operation.set_body(_pipe, toBitArray([]));
}

export function fetch_module_request(cid, origin) {
  let _pipe = fetch_module_operation(cid);
  return $operation.to_request(_pipe, origin);
}

export function fetch_module_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $dag_json.decoder(undefined));
    if ($ instanceof Ok) {
      let response$1 = $[0];
      return new Ok(new Some(response$1));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 204) {
    return new Ok(Option$None$const);
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

/**
 * Make a request to fetch a module by its content identifier from a hub.
 */
export function fetch_module(cid, origin, fetch, hash) {
  let request = fetch_module_request(cid, origin);
  return $continuation.then$(
    fetch(request),
    (result) => {
      if (result instanceof Ok) {
        let response = result[0];
        let $ = fetch_module_response(response);
        if ($ instanceof Ok) {
          let $1 = $[0];
          if ($1 instanceof Some) {
            let source = $1[0];
            return $continuation.then$(
              $cid.from_tree(
                source,
                (_capture) => {
                  return hash($effect.HashAlgorithm$Sha256$const, _capture);
                },
              ),
              (actual) => {
                let $2 = isEqual(actual, cid);
                if ($2) {
                  return $continuation.return$(new Ok(source));
                } else {
                  return $continuation.return$(
                    new Error("hub returned module with the wrong cid."),
                  );
                }
              },
            );
          } else {
            return $continuation.return$(new Error("no module"));
          }
        } else {
          return $continuation.return$(new Error("bad module lookup"));
        }
      } else {
        let reason = result[0];
        return $continuation.return$(new Error($string.inspect(reason)));
      }
    },
  );
}

/**
 * Create a share module operation
 */
export function share_module(module) {
  let body = $dag_json.to_block(module);
  let _pipe = $operation.post("/modules/share");
  let _pipe$1 = $operation.set_header(_pipe, "content-type", "application/json");
  return $operation.set_body(_pipe$1, body);
}

export function share_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.share_response_decoder());
    if ($ instanceof Ok) {
      return $;
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

/**
 * Describe a failed hub request without discarding its structured reason or
 * dumping an HTML error page into the terminal.
 */
export function describe_response(response) {
  let status = "HTTP " + $int.to_string(response.status);
  let $ = $json.parse_bits(response.body, $schema.failure_decoder());
  if ($ instanceof Ok) {
    let $1 = $[0];
    if ($1 === "wrong_sequence") {
      return status + ": Invalid release sequence. Update the EYG CLI and retry with fresh package history.";
    } else if ($1 === "does_not_have_permission") {
      return status + ": Signatory lacks publishing permission. Run 'eyg signatory list' and ask a hub administrator to check ownership of this package on the configured hub.";
    } else {
      let reason = $1;
      return (status + ": ") + reason;
    }
  } else {
    let _block;
    let $1 = response.status;
    if ($1 === 403) {
      _block = "Publishing permission denied. Check the signatory and package ownership on this hub.";
    } else if ($1 === 422) {
      _block = "The hub rejected the submitted data.";
    } else if ($1 === 500) {
      _block = "The hub failed while processing the request. This is a server bug; contact the hub administrator.";
    } else if ($1 === 503) {
      _block = "The hub is temporarily unavailable. Retry later.";
    } else {
      _block = "The hub returned an unexpected response.";
    }
    let explanation = _block;
    return ((status + ": ") + explanation) + " No JSON error reason was returned.";
  }
}

export function share_bundle_operation(bundle) {
  let cid;
  let block;
  let dependencies;
  dependencies = bundle[1];
  cid = bundle[0][0];
  block = bundle[0][1];
  let _block;
  let _pipe = new $car.Car(
    new $car.Header(1, listPrepend(cid, $List$Empty$const)),
    listPrepend([cid, block], dependencies),
  );
  _block = $car.encode(_pipe);
  let $ = _block;
  let body;
  if ($ instanceof Ok) {
    body = $[0];
  } else {
    throw makeError(
      "let_assert",
      FILEPATH,
      "eyg/hub/client",
      179,
      "share_bundle_operation",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 5903,
        end: 6059,
        pattern_start: 5914,
        pattern_end: 5922
      }
    )
  }
  let _pipe$1 = $operation.post("/modules/share");
  let _pipe$2 = $operation.set_header(
    _pipe$1,
    "content-type",
    $car.content_type,
  );
  return $operation.set_body(_pipe$2, body);
}

export function share_bundle_request(bundle, origin) {
  let _pipe = share_bundle_operation(bundle);
  return $operation.to_request(_pipe, origin);
}

export function share_bundle(bundle, origin, fetch) {
  let root;
  root = bundle[0][0];
  let request = share_bundle_request(bundle, origin);
  return $continuation.then$(
    fetch(request),
    (result) => {
      let _block;
      if (result instanceof Ok) {
        let response = result[0];
        let $ = share_response(response);
        if ($ instanceof Ok) {
          let cid = $[0];
          let $1 = isEqual(cid, root);
          if ($1) {
            _block = new Ok(cid);
          } else {
            _block = new Error("hub returned the wrong shared module ID");
          }
        } else {
          _block = new Error(
            "Could not upload module (POST /modules/share).\n" + describe_response(
              response,
            ),
          );
        }
      } else {
        let reason = result[0];
        _block = new Error($string.inspect(reason));
      }
      let result$1 = _block;
      return $continuation.return$(result$1);
    },
  );
}

export function submit_package(revision, signature) {
  let payload = $publisher.to_bytes(revision);
  let path = "/packages/submit";
  return $client.submit_request(path, payload, signature);
}

export function submit_package_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.archived_entry_decoder());
    if ($ instanceof Ok) {
      let response$1 = $[0];
      return new Ok(new Ok(response$1));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 400) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 401) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 403) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else if (status === 422) {
    let $ = $json.parse_bits(body, $schema.failure_decoder());
    if ($ instanceof Ok) {
      let reason = $[0];
      return new Ok(new Error(reason));
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

export function pull_packages_operation(parameters) {
  return $client.pull_request("/packages/pull", parameters);
}

export function pull_packages_request(parameters, origin) {
  let _pipe = pull_packages_operation(parameters);
  return $operation.to_request(_pipe, origin);
}

export function pull_packages_response(response) {
  let status = response.status;
  let body = response.body;
  if (status === 200) {
    let $ = $json.parse_bits(body, $schema.pull_response_decoder());
    if ($ instanceof Ok) {
      return $;
    } else {
      let reason = $[0];
      return new Error(new $client.UnableToDecode(reason));
    }
  } else {
    return new Error(new $client.UnexpectedStatus(status));
  }
}

export function pull_packages(parameters, origin, fetch) {
  let request = pull_packages_request(parameters, origin);
  return $continuation.then$(
    fetch(request),
    (result) => {
      let _block;
      if (result instanceof Ok) {
        let response = result[0];
        let $ = pull_packages_response(response);
        if ($ instanceof Ok) {
          let entries = $[0].entries;
          _block = new Ok(entries);
        } else {
          let reason = $[0];
          _block = new Error($client.describe_failure(reason));
        }
      } else {
        let reason = result[0];
        _block = new Error($string.inspect(reason));
      }
      let result$1 = _block;
      return $continuation.return$(result$1);
    },
  );
}
