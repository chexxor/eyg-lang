import * as $dag_json from "../../../dag_json/dag_json.mjs";
import * as $continuation from "../../../midas/midas/continuation.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $hashes from "../../../multiformats/multiformats/hashes.mjs";
import * as $djson from "../../eyg/ir/dag_json.mjs";
import * as $ir from "../../eyg/ir/tree.mjs";

export function from_block(bytes, hash_sha256) {
  return $continuation.then$(
    hash_sha256(bytes),
    (digest) => {
      let multihash = new $hashes.Multihash(
        $hashes.Algorithm$Sha256$const,
        digest,
      );
      return $continuation.return$(new $v1.Cid($dag_json.code(), multihash));
    },
  );
}

export function from_tree(source, hash_sha256) {
  let bytes = $djson.to_block(source);
  return from_block(bytes, hash_sha256);
}
