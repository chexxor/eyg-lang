import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $io from "../../gleam_stdlib/gleam/io.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $should from "../../gleeunit/gleeunit/should.mjs";
import * as $et from "../../morph/morph/editable.mjs";
import { Ok, List$Empty$const as $List$Empty$const, makeError } from "../gleam.mjs";
import * as $corpus_ir_snapshot from "../lattice/corpus_ir_snapshot.mjs";
import { programs } from "../lattice/corpus_ir_snapshot.mjs";
import * as $coverage from "../lattice/coverage.mjs";

const FILEPATH = "test/lattice/coverage_test.gleam";

export function every_corpus_document_decodes_test() {
  let undecodable = $list.filter(
    programs,
    (entry) => {
      let document = entry[1];
      let $ = $coverage.decode(document);
      if ($ instanceof Ok) {
        return false;
      } else {
        return true;
      }
    },
  );
  let _pipe = undecodable;
  return $should.equal(_pipe, $List$Empty$const);
}

export function the_snapshot_is_the_whole_corpus_test() {
  let _pipe = $list.length(programs);
  return $should.equal(_pipe, 32);
}

export function bare_trivium_walk_test() {
  let bare = [$ir.Expression$Cons$const, undefined];
  let _pipe = $coverage.classify_node(bare);
  $should.equal(_pipe, new $coverage.Bare($coverage.Trivium$Cons$const));
  let bare_extend_in_a_let = [
    new $ir.Let(
      "x",
      [new $ir.Extend("f"), undefined],
      [new $ir.Variable("x"), undefined],
    ),
    undefined,
  ];
  let _pipe$1 = $coverage.classify_node(bare_extend_in_a_let);
  $should.equal(_pipe$1, new $coverage.Bare($coverage.Trivium$Extend$const));
  let clean = [new $ir.Variable("x"), undefined];
  let _pipe$2 = $coverage.classify_node(clean);
  return $should.equal(_pipe$2, $coverage.Coverage$Representable$const);
}

export function from_annotated_never_panics_test() {
  return $list.each(
    programs,
    (entry) => {
      let document = entry[1];
      let $ = $coverage.classify(document);
      if ($ instanceof Ok) {
        if ($[0] instanceof $coverage.Representable) {
          let $1 = $coverage.decode(document);
          let tree;
          if ($1 instanceof Ok) {
            tree = $1[0];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "lattice/coverage_test",
              61,
              "from_annotated_never_panics_test",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $1,
                start: 2245,
                end: 2292,
                pattern_start: 2256,
                pattern_end: 2264
              }
            )
          }
          let $2 = $et.from_annotated(tree);
          
          return undefined;
        } else {
          return undefined;
        }
      } else {
        return undefined;
      }
    },
  );
}

export function editable_representation_is_stable_test() {
  return $list.each(
    programs,
    (entry) => {
      let document = entry[1];
      let $ = $coverage.classify(document);
      if ($ instanceof Ok) {
        if ($[0] instanceof $coverage.Representable) {
          let $1 = $coverage.decode(document);
          let tree;
          if ($1 instanceof Ok) {
            tree = $1[0];
          } else {
            throw makeError(
              "let_assert",
              FILEPATH,
              "lattice/coverage_test",
              92,
              "editable_representation_is_stable_test",
              "Pattern match failed, no pattern matched the value.",
              {
                value: $1,
                start: 3703,
                end: 3750,
                pattern_start: 3714,
                pattern_end: 3722
              }
            )
          }
          let editable = $et.from_annotated(tree);
          let back = $ir.clear_annotation(
            $et.to_annotated(editable, $List$Empty$const),
          );
          let again = $et.from_annotated(back);
          let _pipe = again;
          $should.equal(_pipe, editable);
          return undefined;
        } else {
          return undefined;
        }
      } else {
        return undefined;
      }
    },
  );
}

export function coverage_table_test() {
  let representable = $list.filter(
    programs,
    (entry) => {
      let document = entry[1];
      let $ = $coverage.classify(document);
      if ($ instanceof Ok && $[0] instanceof $coverage.Representable) {
        return true;
      } else {
        return false;
      }
    },
  );
  let bare = $list.filter(
    programs,
    (entry) => {
      let document = entry[1];
      let $ = $coverage.classify(document);
      if ($ instanceof Ok && $[0] instanceof $coverage.Bare) {
        return true;
      } else {
        return false;
      }
    },
  );
  $list.each(
    programs,
    (entry) => {
      let id = entry[0];
      let document = entry[1];
      let _block;
      let $ = $coverage.classify(document);
      if ($ instanceof Ok) {
        let $1 = $[0];
        if ($1 instanceof $coverage.Representable) {
          _block = "representable";
        } else {
          let $2 = $1[0];
          if ($2 instanceof $coverage.Cons) {
            _block = "BARE cons";
          } else if ($2 instanceof $coverage.Extend) {
            _block = "BARE extend";
          } else {
            _block = "BARE overwrite";
          }
        }
      } else {
        _block = "DECODE-FAIL";
      }
      let verdict = _block;
      return $io.println((id + ": ") + verdict);
    },
  );
  $io.println(
    ((("coverage: " + $int.to_string($list.length(representable))) + " representable, ") + $int.to_string(
      $list.length(bare),
    )) + " bare",
  );
  let _pipe = $list.length(representable) + $list.length(bare);
  return $should.equal(_pipe, 32);
}
