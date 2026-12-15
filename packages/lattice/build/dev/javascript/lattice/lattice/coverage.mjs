import * as $dag_json from "../../eyg_ir/eyg/ir/dag_json.mjs";
import * as $ir from "../../eyg_ir/eyg/ir/tree.mjs";
import * as $json from "../../gleam_json/gleam/json.mjs";
import * as $result from "../../gleam_stdlib/gleam/result.mjs";
import { Ok, Error, CustomType as $CustomType } from "../gleam.mjs";

export class Cons extends $CustomType {}
export const Trivium$Cons$const = new Cons();
export const Trivium$Cons = () => Trivium$Cons$const;
export const Trivium$isCons = (value) => value instanceof Cons;

export class Extend extends $CustomType {}
export const Trivium$Extend$const = new Extend();
export const Trivium$Extend = () => Trivium$Extend$const;
export const Trivium$isExtend = (value) => value instanceof Extend;

export class Overwrite extends $CustomType {}
export const Trivium$Overwrite$const = new Overwrite();
export const Trivium$Overwrite = () => Trivium$Overwrite$const;
export const Trivium$isOverwrite = (value) => value instanceof Overwrite;

/**
 * No bare trivium in a dispatch position: `from_annotated` represents the
 * program, and M0 may demonstrate on it.
 */
export class Representable extends $CustomType {}
export const Coverage$Representable$const = new Representable();
export const Coverage$Representable = () => Coverage$Representable$const;
export const Coverage$isRepresentable = (value) =>
  value instanceof Representable;

/**
 * A bare trivium in a dispatch position: `from_annotated` panics on it.
 * The payload is the first one found, pre-order - a finding, not a repair
 * list.
 */
export class Bare extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Coverage$Bare = ($0) => new Bare($0);
export const Coverage$isBare = (value) => value instanceof Bare;
export const Coverage$Bare$0 = (value) => value[0];

function combine(a, b) {
  if (a instanceof Representable) {
    return b;
  } else {
    return a;
  }
}

function destructure_residue(loop$param, loop$node) {
  while (true) {
    let param = loop$param;
    let node = loop$node;
    let exp = node[0];
    if (exp instanceof $ir.Let) {
      let value = exp.definition;
      let then$ = exp.body;
      let $ = value[0];
      if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Select) {
        let $1 = $.argument[0];
        if ($1 instanceof $ir.Variable) {
          let v = $1.label;
          if (v === param) {
            loop$param = param;
            loop$node = then$;
          } else {
            return node;
          }
        } else {
          return node;
        }
      } else {
        return node;
      }
    } else {
      return node;
    }
  }
}

function case_residue(node) {
  let exp = node[0];
  if (exp instanceof $ir.Apply) {
    let $ = exp.func[0];
    if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Case) {
      let otherwise = exp.argument;
      let branch = $.argument;
      return combine(dispatch(branch), case_residue(otherwise));
    } else {
      return dispatch(node);
    }
  } else if (exp instanceof $ir.NoCases) {
    return Coverage$Representable$const;
  } else {
    return dispatch(node);
  }
}

function case_dispatch(node, branch) {
  return combine(branch, case_residue(node));
}

function overwrite_residue(node) {
  let exp = node[0];
  if (exp instanceof $ir.Apply) {
    let $ = exp.func[0];
    if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Overwrite) {
      let rest = exp.argument;
      let value = $.argument;
      return combine(dispatch(value), overwrite_residue(rest));
    } else {
      return dispatch(node);
    }
  } else {
    return dispatch(node);
  }
}

function extend_residue(node) {
  let exp = node[0];
  if (exp instanceof $ir.Apply) {
    let $ = exp.func[0];
    if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Extend) {
      let rest = exp.argument;
      let value = $.argument;
      return combine(dispatch(value), extend_residue(rest));
    } else {
      return Coverage$Representable$const;
    }
  } else if (exp instanceof $ir.Empty) {
    return Coverage$Representable$const;
  } else {
    return Coverage$Representable$const;
  }
}

function cons_tail_dispatch(node) {
  let exp = node[0];
  if (exp instanceof $ir.Apply) {
    let $ = exp.func[0];
    if ($ instanceof $ir.Apply && $.func[0] instanceof $ir.Cons) {
      let rest = exp.argument;
      let value = $.argument;
      return combine(dispatch(value), cons_tail_dispatch(rest));
    } else {
      return dispatch(node);
    }
  } else if (exp instanceof $ir.Tail) {
    return Coverage$Representable$const;
  } else {
    return dispatch(node);
  }
}

function lambda_dispatch(loop$param, loop$body) {
  while (true) {
    let param = loop$param;
    let body = loop$body;
    let residue = destructure_residue(param, body);
    let exp = residue[0];
    if (exp instanceof $ir.Lambda) {
      let next_param = exp.label;
      let next_body = exp.body;
      loop$param = next_param;
      loop$body = next_body;
    } else {
      return dispatch(residue);
    }
  }
}

/**
 * Mirrors `from_annotated`'s case arms, in the same order. Every arm here
 * either finds a bare trivium in a dispatch position or says `Representable`
 * - it never constructs an Editable.
 * 
 * @ignore
 */
function dispatch(loop$node) {
  while (true) {
    let node = loop$node;
    let exp = node[0];
    if (exp instanceof $ir.Lambda) {
      let param = exp.label;
      let body = exp.body;
      return lambda_dispatch(param, body);
    } else if (exp instanceof $ir.Apply) {
      let $ = exp.func[0];
      if ($ instanceof $ir.Apply) {
        let $1 = $.func[0];
        if ($1 instanceof $ir.Apply && $1.func[0] instanceof $ir.Case) {
          let value = exp.argument;
          let otherwise = $.argument;
          let branch = $1.argument;
          return combine(
            dispatch(value),
            case_dispatch(otherwise, dispatch(branch)),
          );
        } else if ($1 instanceof $ir.Cons) {
          let rest = exp.argument;
          let value = $.argument;
          return combine(dispatch(value), cons_tail_dispatch(rest));
        } else if ($1 instanceof $ir.Extend) {
          let rest = exp.argument;
          let value = $.argument;
          return combine(dispatch(value), extend_residue(rest));
        } else if ($1 instanceof $ir.Overwrite) {
          let rest = exp.argument;
          let value = $.argument;
          return combine(dispatch(value), overwrite_residue(rest));
        } else if ($1 instanceof $ir.Case) {
          let otherwise = exp.argument;
          let branch = $.argument;
          return case_dispatch(otherwise, dispatch(branch));
        } else {
          let func = exp.func;
          let argument = exp.argument;
          return combine(dispatch(func), dispatch(argument));
        }
      } else if ($ instanceof $ir.Select) {
        let from = exp.argument;
        loop$node = from;
      } else {
        let func = exp.func;
        let argument = exp.argument;
        return combine(dispatch(func), dispatch(argument));
      }
    } else if (exp instanceof $ir.Let) {
      let definition = exp.definition;
      let body = exp.body;
      return combine(dispatch(definition), dispatch(body));
    } else if (exp instanceof $ir.Tail) {
      return Coverage$Representable$const;
    } else if (exp instanceof $ir.Cons) {
      return new Bare(Trivium$Cons$const);
    } else if (exp instanceof $ir.Empty) {
      return Coverage$Representable$const;
    } else if (exp instanceof $ir.Extend) {
      return new Bare(Trivium$Extend$const);
    } else if (exp instanceof $ir.Select) {
      return Coverage$Representable$const;
    } else if (exp instanceof $ir.Overwrite) {
      return new Bare(Trivium$Overwrite$const);
    } else if (exp instanceof $ir.Case) {
      return Coverage$Representable$const;
    } else if (exp instanceof $ir.NoCases) {
      return Coverage$Representable$const;
    } else {
      return Coverage$Representable$const;
    }
  }
}

/**
 * Classify an already-decoded tree: the exact panic predicate of
 * `from_annotated` (the module comment above is the argument).
 */
export function classify_node(node) {
  return dispatch(node);
}

/**
 * The dag_json decode path M0 storage uses: text -> `ir.Node(Nil)`.
 */
export function decode(document) {
  let _pipe = $json.parse(document, $dag_json.decoder(undefined));
  return $result.map_error(_pipe, (_) => { return undefined; });
}

/**
 * Decode a dag_json document (the `eyg parse` output) and classify it.
 * `Error(Nil)` when the document does not decode: the snapshot is generated
 * from `eyg parse`, so a decode failure here is a toolchain change to
 * investigate, not corpus data to drop.
 */
export function classify(document) {
  let $ = decode(document);
  if ($ instanceof Ok) {
    let tree = $[0];
    return new Ok(classify_node(tree));
  } else {
    return new Error(undefined);
  }
}
