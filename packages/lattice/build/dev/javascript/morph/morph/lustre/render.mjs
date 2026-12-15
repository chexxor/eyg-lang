import * as $ir from "../../../eyg_ir/eyg/ir/tree.mjs";
import * as $int from "../../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { None, Some, Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import * as $listx from "../../../gleam_x/gleam/listx.mjs";
import * as $v1 from "../../../multiformats/multiformats/cid/v1.mjs";
import * as $non_empty_list from "../../../non_empty_list/non_empty_list.mjs";
import {
  Ok,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "../../gleam.mjs";
import * as $e from "../../morph/editable.mjs";
import * as $frame from "../../morph/lustre/frame.mjs";
import * as $highlight from "../../morph/lustre/highlight.mjs";
import * as $t from "../../morph/projection.mjs";

const FILEPATH = "src/morph/lustre/render.gleam";

export class Statements extends $CustomType {}
export const RenderKind$Statements$const = new Statements();
export const RenderKind$Statements = () => RenderKind$Statements$const;
export const RenderKind$isStatements = (value) => value instanceof Statements;

export class Expression extends $CustomType {}
export const RenderKind$Expression$const = new Expression();
export const RenderKind$Expression = () => RenderKind$Expression$const;
export const RenderKind$isExpression = (value) => value instanceof Expression;

export class ReadonlyStatements extends $CustomType {}
export const RenderKind$ReadonlyStatements$const = new ReadonlyStatements();
export const RenderKind$ReadonlyStatements = () =>
  RenderKind$ReadonlyStatements$const;
export const RenderKind$isReadonlyStatements = (value) =>
  value instanceof ReadonlyStatements;

function exp_key(rev) {
  return new Some(rev);
}

export function do_let(rev, pattern, value) {
  let assignment = $list.flatten(
    listPrepend(
      listPrepend(
        $frame.span($frame.TokenType$Keyword$const, exp_key(rev), "let "),
        $List$Empty$const,
      ),
      listPrepend(
        pattern,
        listPrepend(
          listPrepend(
            $frame.span($frame.TokenType$Plain$const, exp_key(rev), " = "),
            $List$Empty$const,
          ),
          $List$Empty$const,
        ),
      ),
    ),
  );
  return $frame.prepend_spans(assignment, value);
}

export function render_case(top, branches, otherwise, rev) {
  let _block;
  let _pipe = $list.append(
    branches,
    (() => {
      if (otherwise instanceof Some) {
        let otherwise$1 = otherwise[0];
        return listPrepend(otherwise$1, $List$Empty$const);
      } else {
        return $List$Empty$const;
      }
    })(),
  );
  _block = ((_capture) => {
    return new $frame.Multiline(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, " {"),
        $List$Empty$const,
      ),
      _capture,
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "}"),
        $List$Empty$const,
      ),
    );
  })(_pipe);
  let branches$1 = _block;
  let _pipe$1 = top;
  let _pipe$2 = ((_capture) => {
    return $frame.prepend_spans(
      listPrepend(
        $frame.span($frame.TokenType$Keyword$const, exp_key(rev), "match "),
        $List$Empty$const,
      ),
      _capture,
    );
  })(_pipe$1);
  return $frame.join(_pipe$2, branches$1);
}

function collection_punctuation(spans, rev) {
  return $list.map(
    spans,
    (span) => {
      let $ = span.rev;
      let $1 = span.text;
      if ($ instanceof None) {
        if ($1 === "(") {
          return new $frame.Span(
            span.token_type,
            exp_key(rev),
            span.text,
            span.focus,
            span.error,
            span.title,
          );
        } else if ($1 === ")") {
          return new $frame.Span(
            span.token_type,
            exp_key(rev),
            span.text,
            span.focus,
            span.error,
            span.title,
          );
        } else if ($1 === ".") {
          return new $frame.Span(
            span.token_type,
            exp_key(rev),
            span.text,
            span.focus,
            span.error,
            span.title,
          );
        } else {
          return span;
        }
      } else {
        return span;
      }
    },
  );
}

function collection_path(items, tail, rev) {
  let _block;
  if (tail instanceof Some) {
    let tail$1 = tail[0];
    _block = listPrepend(tail$1, items);
  } else {
    _block = items;
  }
  let items$1 = _block;
  let $ = $frame.all_inline(items$1);
  if ($ instanceof Ok) {
    return exp_key(rev);
  } else {
    return Option$None$const;
  }
}

export function render_record(fields, original, rev) {
  let inline_path = collection_path(fields, original, rev);
  let _block;
  if (original instanceof Some) {
    let original$1 = original[0];
    _block = listPrepend(
      $frame.prepend_spans(
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, inline_path, ".."),
          $List$Empty$const,
        ),
        original$1,
      ),
      $List$Empty$const,
    );
  } else {
    _block = $List$Empty$const;
  }
  let original$1 = _block;
  let fields$1 = $list.append(fields, original$1);
  let $ = $frame.all_inline(fields$1);
  if ($ instanceof Ok) {
    let spans = $[0];
    return new $frame.Inline(
      $list.flatten(
        listPrepend(
          listPrepend(
            $frame.span($frame.TokenType$Plain$const, exp_key(rev), "{"),
            $List$Empty$const,
          ),
          listPrepend(
            (() => {
              let _pipe = $list.intersperse(
                spans,
                listPrepend(
                  $frame.span($frame.TokenType$Plain$const, exp_key(rev), ", "),
                  $List$Empty$const,
                ),
              );
              let _pipe$1 = $list.flatten(_pipe);
              return collection_punctuation(_pipe$1, rev);
            })(),
            listPrepend(
              listPrepend(
                $frame.span($frame.TokenType$Plain$const, exp_key(rev), "}"),
                $List$Empty$const,
              ),
              $List$Empty$const,
            ),
          ),
        ),
      ),
    );
  } else {
    return new $frame.Multiline(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), "{"),
        $List$Empty$const,
      ),
      $frame.delimit(fields$1, ", "),
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), "}"),
        $List$Empty$const,
      ),
    );
  }
}

export function render_list(items, tail, rev) {
  let inline_path = collection_path(items, tail, rev);
  let _block;
  if (tail instanceof Some) {
    let tail$1 = tail[0];
    _block = listPrepend(
      $frame.prepend_spans(
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, inline_path, ".."),
          $List$Empty$const,
        ),
        tail$1,
      ),
      $List$Empty$const,
    );
  } else {
    _block = $List$Empty$const;
  }
  let tail$1 = _block;
  let items$1 = $list.append(items, tail$1);
  let $ = $frame.all_inline(items$1);
  if ($ instanceof Ok) {
    let spans = $[0];
    return new $frame.Inline(
      $list.flatten(
        listPrepend(
          listPrepend(
            $frame.span($frame.TokenType$Plain$const, exp_key(rev), "["),
            $List$Empty$const,
          ),
          listPrepend(
            (() => {
              let _pipe = $list.intersperse(
                spans,
                listPrepend(
                  $frame.span($frame.TokenType$Plain$const, exp_key(rev), ", "),
                  $List$Empty$const,
                ),
              );
              let _pipe$1 = $list.flatten(_pipe);
              return collection_punctuation(_pipe$1, rev);
            })(),
            listPrepend(
              listPrepend(
                $frame.span($frame.TokenType$Plain$const, exp_key(rev), "]"),
                $List$Empty$const,
              ),
              $List$Empty$const,
            ),
          ),
        ),
      ),
    );
  } else {
    return new $frame.Multiline(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), "["),
        $List$Empty$const,
      ),
      $frame.delimit(items$1, ", "),
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), "]"),
        $List$Empty$const,
      ),
    );
  }
}

export function join_patterns(ps) {
  let _pipe = ps;
  let _pipe$1 = $list.intersperse(
    _pipe,
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, Option$None$const, ", "),
      $List$Empty$const,
    ),
  );
  let _pipe$2 = $list.flatten(_pipe$1);
  let _pipe$3 = $list.append(
    _pipe$2,
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, Option$None$const, ")"),
      $List$Empty$const,
    ),
  );
  return ((_capture) => {
    return $list.append(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "("),
        $List$Empty$const,
      ),
      _capture,
    );
  })(_pipe$3);
}

export function do_destructured(fields, rev) {
  let _pipe = fields;
  let _pipe$1 = $list.intersperse(
    _pipe,
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, Option$None$const, ", "),
      $List$Empty$const,
    ),
  );
  let _pipe$2 = $list.flatten(_pipe$1);
  let _pipe$3 = $list.append(
    _pipe$2,
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, exp_key(rev), "}"),
      $List$Empty$const,
    ),
  );
  return ((_capture) => {
    return $list.append(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), "{"),
        $List$Empty$const,
      ),
      _capture,
    );
  })(_pipe$3);
}

export function do_field(f, i, rev) {
  let i$1 = i * 2;
  let j = i$1 + 1;
  let field = f[0];
  let var$ = f[1];
  return listPrepend(
    $frame.span(
      $frame.TokenType$Plain$const,
      exp_key(listPrepend(i$1, rev)),
      field,
    ),
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, Option$None$const, ": "),
      listPrepend(
        $frame.span(
          $frame.TokenType$Variable$const,
          exp_key(listPrepend(j, rev)),
          var$,
        ),
        $List$Empty$const,
      ),
    ),
  );
}

export function pattern(p, rev) {
  if (p instanceof $e.Bind) {
    let x = p[0];
    return listPrepend(
      $frame.span($frame.TokenType$Variable$const, exp_key(rev), x),
      $List$Empty$const,
    );
  } else {
    let fields = p[0];
    let _pipe = $list.index_map(
      $non_empty_list.to_list(fields),
      (f, i) => { return do_field(f, i, rev); },
    );
    return do_destructured(_pipe, rev);
  }
}

export function patterns(ps, rev) {
  let _pipe = $list.index_map(
    ps,
    (p, i) => { return pattern(p, listPrepend(i, rev)); },
  );
  return join_patterns(_pipe);
}

export function render_function(args, body, rev) {
  let _pipe = body;
  let _pipe$1 = ((_capture) => {
    return $frame.prepend_spans(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, exp_key(rev), " -> "),
        $List$Empty$const,
      ),
      _capture,
    );
  })(_pipe);
  return ((_capture) => { return $frame.prepend_spans(args, _capture); })(
    _pipe$1,
  );
}

export function render_call(f, args) {
  let _block;
  let _pipe = args;
  let _pipe$1 = ((_capture) => {
    return $frame.prepend_spans(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "("),
        $List$Empty$const,
      ),
      _capture,
    );
  })(_pipe);
  _block = $frame.append_spans(
    _pipe$1,
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, Option$None$const, ")"),
      $List$Empty$const,
    ),
  );
  let args$1 = _block;
  if (f instanceof $frame.Multiline) {
    return $frame.join(f, args$1);
  } else if (f instanceof $frame.Inline) {
    let fspans = f[0];
    return $frame.prepend_spans(fspans, args$1);
  } else {
    let inner = f[0];
    let f$1 = new $frame.Multiline(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "{"),
        $List$Empty$const,
      ),
      inner,
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "}"),
        $List$Empty$const,
      ),
    );
    return $frame.join(f$1, args$1);
  }
}

function render_args_rev(last, rest) {
  let $ = $frame.all_inline(rest);
  if ($ instanceof Ok) {
    let spanss = $[0];
    return $list.fold(
      spanss,
      last,
      (tail, spans) => {
        let _pipe = tail;
        let _pipe$1 = ((_capture) => {
          return $frame.prepend_spans(
            listPrepend(
              $frame.span($frame.TokenType$Plain$const, Option$None$const, ", "),
              $List$Empty$const,
            ),
            _capture,
          );
        })(_pipe);
        return ((_capture) => { return $frame.prepend_spans(spans, _capture); })(
          _pipe$1,
        );
      },
    );
  } else {
    let _pipe = $list.reverse(listPrepend(last, rest));
    let _pipe$1 = $list.map(
      _pipe,
      (_capture) => {
        return $frame.append_spans(
          _capture,
          listPrepend(
            $frame.span($frame.TokenType$Plain$const, Option$None$const, ","),
            $List$Empty$const,
          ),
        );
      },
    );
    return ((_capture) => {
      return new $frame.Multiline(
        $List$Empty$const,
        _capture,
        $List$Empty$const,
      );
    })(_pipe$1);
  }
}

export function render_branch(field, rev, errors) {
  let label = field[0];
  let value = field[1];
  let value$1 = expression(value, listPrepend(0, rev), errors);
  return $frame.prepend_spans(
    listPrepend(
      $frame.span($frame.TokenType$ClassName$const, exp_key(rev), label + " "),
      $List$Empty$const,
    ),
    value$1,
  );
}

export function render_field(field, i, rev, errors) {
  let label = field[0];
  let value = field[1];
  let value$1 = expression(value, listPrepend(i + 1, rev), errors);
  return $frame.prepend_spans(
    listPrepend(
      $frame.span(
        $frame.TokenType$Plain$const,
        exp_key(listPrepend(i, rev)),
        label + ": ",
      ),
      $List$Empty$const,
    ),
    value$1,
  );
}

function render_args(args, rev, errors) {
  let args$1 = $list.index_map(
    args,
    (a, i) => { return expression(a, listPrepend(i + 1, rev), errors); },
  );
  let $ = $list.reverse(args$1);
  let last;
  let rest;
  if ($ instanceof $Empty) {
    throw makeError(
      "let_assert",
      FILEPATH,
      "morph/lustre/render",
      111,
      "render_args",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 2901,
        end: 2947,
        pattern_start: 2912,
        pattern_end: 2926
      }
    )
  } else {
    last = $.head;
    rest = $.tail;
  }
  return render_args_rev(last, rest);
}

function assign_pair(kv, rev, errors) {
  let label = kv[0];
  let value = kv[1];
  return assign(label, value, rev, errors);
}

function block_content(assigns, tail, rev, errors) {
  let _pipe = $list.index_map(
    assigns,
    (a, i) => { return assign_pair(a, listPrepend(i, rev), errors); },
  );
  return $list.append(
    _pipe,
    listPrepend(
      expression(tail, listPrepend($list.length(assigns), rev), errors),
      $List$Empty$const,
    ),
  );
}

/**
 * errors are identified by their reverse path
 */
export function expression(exp, rev, errors) {
  let _block;
  if (exp instanceof $e.Variable) {
    let x = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span($frame.TokenType$Variable$const, exp_key(rev), x),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.Block) {
    if (exp.open) {
      let assigns$1 = exp[0];
      let tail = exp[1];
      _block = new $frame.Multiline(
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, "{"),
          $List$Empty$const,
        ),
        block_content(assigns$1, tail, rev, errors),
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, "}"),
          $List$Empty$const,
        ),
      );
    } else {
      _block = new $frame.Inline(
        listPrepend(
          $frame.span(
            $frame.TokenType$Plain$const,
            Option$None$const,
            "{ ... }",
          ),
          $List$Empty$const,
        ),
      );
    }
  } else if (exp instanceof $e.Call) {
    let f = exp[0];
    let args = exp[1];
    let args$1 = render_args(args, rev, errors);
    let f$1 = expression(f, listPrepend(0, rev), errors);
    _block = render_call(f$1, args$1);
  } else if (exp instanceof $e.Function) {
    let args = exp[0];
    let body = exp[1];
    _block = render_function(
      patterns(args, rev),
      expression(body, listPrepend($list.length(args), rev), errors),
      rev,
    );
  } else if (exp instanceof $e.Vacant) {
    _block = new $frame.Inline(
      listPrepend(
        $frame.span($frame.TokenType$Important$const, exp_key(rev), "Vacant"),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.Integer) {
    let v = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$Number$const,
          exp_key(rev),
          $int.to_string(v),
        ),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.Binary) {
    let bytes = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$Char$const,
          exp_key(rev),
          $string.inspect(bytes),
        ),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.String) {
    let v = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$String$const,
          exp_key(rev),
          $string.inspect(v),
        ),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.List) {
    let items = exp[0];
    let tail = exp[1];
    _block = render_list(
      $list.index_map(
        items,
        (item, i) => { return expression(item, listPrepend(i, rev), errors); },
      ),
      $option.map(
        tail,
        (_capture) => {
          return expression(
            _capture,
            listPrepend($list.length(items), rev),
            errors,
          );
        },
      ),
      rev,
    );
  } else if (exp instanceof $e.Record) {
    let fields = exp[0];
    let original = exp[1];
    let len = $list.length(fields) * 2;
    _block = render_record(
      $list.index_map(
        fields,
        (field, i) => { return render_field(field, i * 2, rev, errors); },
      ),
      $option.map(
        original,
        (_capture) => {
          return expression(_capture, listPrepend(len, rev), errors);
        },
      ),
      rev,
    );
  } else if (exp instanceof $e.Select) {
    let from = exp[0];
    let label = exp[1];
    let _pipe = expression(from, listPrepend(0, rev), errors);
    _block = $frame.append_spans(
      _pipe,
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "."),
        listPrepend(
          $frame.span(
            $frame.TokenType$Plain$const,
            exp_key(listPrepend(1, rev)),
            label,
          ),
          $List$Empty$const,
        ),
      ),
    );
  } else if (exp instanceof $e.Tag) {
    let label = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span($frame.TokenType$ClassName$const, exp_key(rev), label),
        $List$Empty$const,
      ),
    );
  } else if (exp instanceof $e.Case) {
    let top$1 = exp.top;
    let matches = exp.matches;
    let otherwise = exp.otherwise;
    let top$2 = expression(top$1, listPrepend(0, rev), errors);
    let matches$1 = $list.index_map(
      matches,
      (match, i) => {
        return render_branch(match, listPrepend(i + 1, rev), errors);
      },
    );
    let otherwise$1 = $option.map(
      otherwise,
      (_capture) => {
        return expression(
          _capture,
          listPrepend($list.length(matches$1) + 1, rev),
          errors,
        );
      },
    );
    _block = render_case(top$2, matches$1, otherwise$1, rev);
  } else if (exp instanceof $e.Perform) {
    let label = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$Keyword$const,
          Option$None$const,
          "perform ",
        ),
        listPrepend(
          $frame.span($frame.TokenType$ClassName$const, exp_key(rev), label),
          $List$Empty$const,
        ),
      ),
    );
  } else if (exp instanceof $e.Deep) {
    let label = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$Keyword$const,
          Option$None$const,
          "handle ",
        ),
        listPrepend(
          $frame.span($frame.TokenType$ClassName$const, exp_key(rev), label),
          $List$Empty$const,
        ),
      ),
    );
  } else if (exp instanceof $e.Builtin) {
    let identifier = exp[0];
    _block = new $frame.Inline(
      listPrepend(
        $frame.span(
          $frame.TokenType$Builtin$const,
          exp_key(rev),
          "!" + identifier,
        ),
        $List$Empty$const,
      ),
    );
  } else {
    let $ = exp[0];
    if ($ instanceof $ir.Content) {
      let cid = $.cid;
      _block = new $frame.Inline(
        listPrepend(
          $frame.span(
            $frame.TokenType$Symbol$const,
            exp_key(rev),
            "#" + $v1.to_string(cid),
          ),
          $List$Empty$const,
        ),
      );
    } else if ($ instanceof $ir.Package) {
      let package$ = $.package;
      _block = new $frame.Inline(
        listPrepend(
          $frame.span(
            $frame.TokenType$Symbol$const,
            exp_key(rev),
            "@" + package$,
          ),
          $List$Empty$const,
        ),
      );
    } else if ($ instanceof $ir.Version) {
      let package$ = $.package;
      let version = $.version;
      _block = new $frame.Inline(
        listPrepend(
          (() => {
            let _pipe = $frame.span(
              $frame.TokenType$Symbol$const,
              exp_key(rev),
              (("@" + package$) + ":") + $int.to_string(version),
            );
            return $frame.with_title(
              _pipe,
              "release = " + $int.to_string(version),
            );
          })(),
          $List$Empty$const,
        ),
      );
    } else if ($ instanceof $ir.Pinned) {
      let package$ = $.release.package;
      let version = $.release.version;
      let module = $.release.module;
      _block = new $frame.Inline(
        listPrepend(
          (() => {
            let _pipe = $frame.span(
              $frame.TokenType$Symbol$const,
              exp_key(rev),
              (("@" + package$) + ":") + $int.to_string(version),
            );
            return $frame.with_title(_pipe, "module = " + $v1.to_string(module));
          })(),
          $List$Empty$const,
        ),
      );
    } else {
      let location = $.location;
      _block = new $frame.Inline(
        listPrepend(
          $frame.span($frame.TokenType$Keyword$const, exp_key(rev), "import "),
          listPrepend(
            $frame.span(
              $frame.TokenType$String$const,
              exp_key(rev),
              $string.inspect(location),
            ),
            $List$Empty$const,
          ),
        ),
      );
    }
  }
  let frame = _block;
  let $ = $list.key_find(errors, rev);
  if (exp instanceof $e.Vacant) {
    return frame;
  } else if ($ instanceof Ok) {
    return $highlight.frame(frame, $highlight.error());
  } else {
    return frame;
  }
}

export function assign(p, value, rev, errors) {
  return do_let(
    rev,
    pattern(p, listPrepend(0, rev)),
    expression(value, listPrepend(1, rev), errors),
  );
}

export function assigns(a, rev, errors) {
  return $list.index_map(
    a,
    (a, i) => { return assign_pair(a, listPrepend(i, rev), errors); },
  );
}

export function statements(code, errors) {
  let rev = $List$Empty$const;
  if (code instanceof $e.Block) {
    let $ = code[1];
    if ($ instanceof $e.Vacant) {
      let assigns$1 = code[0];
      return $list.index_map(
        assigns$1,
        (a, i) => { return assign_pair(a, listPrepend(i, rev), errors); },
      );
    } else {
      let assigns$1 = code[0];
      let tail = $;
      return block_content(assigns$1, tail, rev, errors);
    }
  } else {
    let exp = code;
    return listPrepend(expression(exp, rev, errors), $List$Empty$const);
  }
}

export function top(code, errors) {
  let rev = $List$Empty$const;
  if (code instanceof $e.Block) {
    let assigns$1 = code[0];
    let tail = code[1];
    return block_content(assigns$1, tail, rev, errors);
  } else {
    let exp = code;
    return listPrepend(expression(exp, rev, errors), $List$Empty$const);
  }
}

function render_args_e(args) {
  let $ = $list.reverse(args);
  let last;
  let rest;
  if ($ instanceof $Empty) {
    throw makeError(
      "let_assert",
      FILEPATH,
      "morph/lustre/render",
      116,
      "render_args_e",
      "Pattern match failed, no pattern matched the value.",
      {
        value: $,
        start: 3008,
        end: 3054,
        pattern_start: 3019,
        pattern_end: 3033
      }
    )
  } else {
    last = $.head;
    rest = $.tail;
  }
  return render_args_rev(last, rest);
}

function continue_space(rev) {
  return new $frame.Inline(
    listPrepend(
      $frame.span($frame.TokenType$Comment$const, exp_key(rev), "..."),
      $List$Empty$const,
    ),
  );
}

export function do_render_field(field, rev) {
  let label = field[0];
  let value = field[1];
  return $frame.prepend_spans(
    listPrepend(
      $frame.span($frame.TokenType$Plain$const, exp_key(rev), label + ": "),
      $List$Empty$const,
    ),
    value,
  );
}

function render_break(break$, inner, rev, kind, errors) {
  let _block;
  if (break$ instanceof $t.BlockValue) {
    let p = break$.pattern;
    let pre = break$.pre;
    let post = break$.post;
    let then$ = break$.then$;
    let self = $list.length(pre);
    let pre$1 = $list.index_map(
      pre,
      (a, i) => {
        return assign_pair(a, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (a, i) => {
        return assign_pair(a, listPrepend((self + 1) + i, rev), errors);
      },
    );
    let assign$1 = do_let(
      listPrepend(self, rev),
      pattern(p, listPrepend(0, listPrepend(self, rev))),
      inner,
    );
    let assignments = $listx.gather_around(pre$1, assign$1, post$1);
    let len = (self + 1) + $list.length(post$1);
    let _block$1;
    if (rev instanceof $Empty) {
      if (kind instanceof Statements && then$ instanceof $e.Vacant) {
        _block$1 = $list.append(
          assignments,
          listPrepend(continue_space(listPrepend(len, rev)), $List$Empty$const),
        );
      } else if (
        kind instanceof ReadonlyStatements &&
        then$ instanceof $e.Vacant
      ) {
        _block$1 = assignments;
      } else {
        _block$1 = $list.append(
          assignments,
          listPrepend(
            expression(then$, listPrepend(len, rev), errors),
            $List$Empty$const,
          ),
        );
      }
    } else {
      _block$1 = $list.append(
        assignments,
        listPrepend(
          expression(then$, listPrepend(len, rev), errors),
          $List$Empty$const,
        ),
      );
    }
    let _pipe = _block$1;
    _block = new $frame.Statements(_pipe);
  } else if (break$ instanceof $t.BlockTail) {
    let assigns$1 = break$.assignments;
    let _block$1;
    let _pipe = $list.index_map(
      assigns$1,
      (a, i) => { return assign_pair(a, listPrepend(i, rev), errors); },
    );
    _block$1 = $list.append(_pipe, listPrepend(inner, $List$Empty$const));
    let lines = _block$1;
    _block = new $frame.Statements(lines);
  } else if (break$ instanceof $t.CallFn) {
    let args = break$.args;
    _block = render_call(inner, render_args(args, rev, errors));
  } else if (break$ instanceof $t.CallArg) {
    let f = break$.func;
    let pre = break$.pre;
    let post = break$.post;
    let self = $list.length(pre) + 1;
    let pre$1 = $list.index_map(
      pre,
      (arg, i) => {
        return expression(arg, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (arg, i) => {
        return expression(arg, listPrepend((self + i) + 1, rev), errors);
      },
    );
    let args = $listx.gather_around(pre$1, inner, post$1);
    _block = render_call(
      expression(f, listPrepend(0, rev), errors),
      render_args_e(args),
    );
  } else if (break$ instanceof $t.Body) {
    let args = break$.args;
    _block = render_function(patterns(args, rev), inner, rev);
  } else if (break$ instanceof $t.ListItem) {
    let pre = break$.pre;
    let post = break$.post;
    let tail = break$.tail;
    let self = $list.length(pre);
    let pre$1 = $list.index_map(
      pre,
      (item, i) => {
        return expression(item, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (item, i) => {
        return expression(item, listPrepend((self + i) + 1, rev), errors);
      },
    );
    let len = (self + 1) + $list.length(post$1);
    _block = render_list(
      $listx.gather_around(pre$1, inner, post$1),
      $option.map(
        tail,
        (_capture) => {
          return expression(_capture, listPrepend(len, rev), errors);
        },
      ),
      rev,
    );
  } else if (break$ instanceof $t.ListTail) {
    let items = break$.items;
    _block = render_list(
      $list.index_map(
        $list.reverse(items),
        (item, i) => { return expression(item, listPrepend(i, rev), errors); },
      ),
      new Some(inner),
      rev,
    );
  } else if (break$ instanceof $t.RecordValue) {
    let l = break$.label;
    let pre = break$.pre;
    let post = break$.post;
    let for$ = break$.for;
    let self = $list.length(pre) * 2;
    let pre$1 = $list.index_map(
      pre,
      (field, i) => {
        return render_field(field, (self - i * 2) - 2, rev, errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (field, i) => {
        return render_field(field, (self + i * 2) + 2, rev, errors);
      },
    );
    let inner$1 = do_render_field([l, inner], listPrepend(self, rev));
    let len = self + (1 + $list.length(post$1)) * 2;
    let _block$1;
    if (for$ instanceof $t.Record) {
      _block$1 = Option$None$const;
    } else {
      let original = for$.original;
      _block$1 = new Some(expression(original, listPrepend(len, rev), errors));
    }
    let original = _block$1;
    _block = render_record(
      $listx.gather_around(pre$1, inner$1, post$1),
      original,
      rev,
    );
  } else if (break$ instanceof $t.SelectValue) {
    let label = break$.label;
    let _pipe = inner;
    _block = $frame.append_spans(
      _pipe,
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, "."),
        listPrepend(
          $frame.span(
            $frame.TokenType$Plain$const,
            exp_key(listPrepend(1, rev)),
            label,
          ),
          $List$Empty$const,
        ),
      ),
    );
  } else if (break$ instanceof $t.OverwriteTail) {
    let fields = break$.fields;
    let fields$1 = $list.index_map(
      $list.reverse(fields),
      (field, i) => { return render_field(field, i * 2, rev, errors); },
    );
    _block = render_record(fields$1, new Some(inner), rev);
  } else if (break$ instanceof $t.CaseTop) {
    let matches = break$.branches;
    let otherwise = break$.otherwise;
    let matches$1 = $list.index_map(
      matches,
      (m, i) => { return render_branch(m, listPrepend(i + 1, rev), errors); },
    );
    let otherwise$1 = $option.map(
      otherwise,
      (_capture) => {
        return expression(
          _capture,
          listPrepend($list.length(matches$1) + 1, rev),
          errors,
        );
      },
    );
    _block = render_case(inner, matches$1, otherwise$1, rev);
  } else if (break$ instanceof $t.CaseMatch) {
    let top$1 = break$.top;
    let label = break$.label;
    let pre = break$.pre;
    let post = break$.post;
    let otherwise = break$.otherwise;
    let top$2 = expression(top$1, listPrepend(0, rev), errors);
    let self = $list.length(pre) + 1;
    let pre$1 = $list.index_map(
      pre,
      (branch, i) => {
        return render_branch(branch, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (branch, i) => {
        return render_branch(branch, listPrepend((self + 1) + i, rev), errors);
      },
    );
    let branch = $frame.prepend_spans(
      listPrepend(
        $frame.span(
          $frame.TokenType$ClassName$const,
          exp_key(listPrepend(self, rev)),
          label + " ",
        ),
        $List$Empty$const,
      ),
      inner,
    );
    let len = (self + 1) + $list.length(post$1);
    let otherwise$1 = $option.map(
      otherwise,
      (_capture) => {
        return expression(_capture, listPrepend(len, rev), errors);
      },
    );
    _block = render_case(
      top$2,
      $listx.gather_around(pre$1, branch, post$1),
      otherwise$1,
      rev,
    );
  } else {
    let top$1 = break$.top;
    let matches = break$.branches;
    let top$2 = expression(top$1, listPrepend(0, rev), errors);
    let matches$1 = $list.index_map(
      matches,
      (m, i) => { return render_branch(m, listPrepend(i + 1, rev), errors); },
    );
    _block = render_case(top$2, matches$1, new Some(inner), rev);
  }
  let frame = _block;
  let $ = $list.key_find(errors, $list.reverse(rev));
  if ($ instanceof Ok) {
    return $highlight.frame(frame, $highlight.error());
  } else {
    return frame;
  }
}

export function push_render(
  loop$frame,
  loop$zoom,
  loop$is_expression,
  loop$errors
) {
  while (true) {
    let frame = loop$frame;
    let zoom = loop$zoom;
    let is_expression = loop$is_expression;
    let errors = loop$errors;
    if (zoom instanceof $Empty) {
      return frame;
    } else {
      let break$ = zoom.head;
      let rest = zoom.tail;
      let frame$1 = render_break(
        break$,
        frame,
        $list.reverse($t.path_to_zoom(rest, $List$Empty$const)),
        is_expression,
        errors,
      );
      loop$frame = frame$1;
      loop$zoom = rest;
      loop$is_expression = is_expression;
      loop$errors = errors;
    }
  }
}

function do_assign(kv, rev, errors) {
  let label = kv[0];
  let value = kv[1];
  return assign(label, value, rev, errors);
}

export function projection_frame(zip, kind, errors) {
  let focus = zip[0];
  let zoom = zip[1];
  let path = $t.path_to_zoom(zoom, $List$Empty$const);
  let rev = $list.reverse(path);
  if (focus instanceof $t.Exp) {
    let exp = focus[0];
    return $highlight.frame(expression(exp, rev, errors), $highlight.focus());
  } else if (focus instanceof $t.Assign) {
    let detail = focus.focus;
    let value = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let then$ = focus.tail;
    let self = $list.length(pre);
    let pre$1 = $list.index_map(
      pre,
      (a, i) => {
        return do_assign(a, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (a, i) => {
        return do_assign(a, listPrepend((self + 1) + i, rev), errors);
      },
    );
    let _block;
    if (detail instanceof $t.AssignStatement) {
      let p = detail[0];
      _block = $highlight.frame(
        assign(p, value, listPrepend(self, rev), errors),
        $highlight.focus(),
      );
    } else if (detail instanceof $t.AssignPattern) {
      let p = detail[0];
      let p$1 = $highlight.spans(
        pattern(p, listPrepend(0, listPrepend(self, rev))),
        $highlight.focus(),
      );
      _block = do_let(
        listPrepend(self, rev),
        p$1,
        expression(value, listPrepend(1, listPrepend(self, rev)), errors),
      );
    } else if (detail instanceof $t.AssignField) {
      let label = detail.field;
      let var$ = detail.var;
      let pre$2 = detail.pre;
      let post$2 = detail.post;
      let rev$1 = listPrepend(0, listPrepend(self, rev));
      let self$1 = $list.length(pre$2) * 2;
      let _block$1;
      let _pipe = $highlight.spans(
        listPrepend(
          $frame.span(
            $frame.TokenType$Plain$const,
            exp_key(listPrepend(self$1, rev$1)),
            label,
          ),
          $List$Empty$const,
        ),
        $highlight.focus(),
      );
      _block$1 = $list.append(
        _pipe,
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, ": "),
          listPrepend(
            $frame.span(
              $frame.TokenType$Variable$const,
              exp_key(listPrepend(self$1 + 1, rev$1)),
              var$,
            ),
            $List$Empty$const,
          ),
        ),
      );
      let spans = _block$1;
      let pre$3 = $list.index_map(
        pre$2,
        (f, i) => { return do_field(f, (self$1 - 2) - 2 * i, rev$1); },
      );
      let post$3 = $list.index_map(
        post$2,
        (f, i) => { return do_field(f, (self$1 + 2) + 2 * i, rev$1); },
      );
      let pattern$1 = do_destructured(
        $listx.gather_around(pre$3, spans, post$3),
        rev$1,
      );
      _block = do_let(
        listPrepend(self$1, rev$1),
        pattern$1,
        expression(value, listPrepend(1, listPrepend(self$1, rev$1)), errors),
      );
    } else {
      let label = detail.field;
      let var$ = detail.var;
      let pre$2 = detail.pre;
      let post$2 = detail.post;
      let rev$1 = listPrepend(0, listPrepend(self, rev));
      let self$1 = $list.length(pre$2) * 2;
      let _block$1;
      let _pipe = listPrepend(
        $frame.span(
          $frame.TokenType$Plain$const,
          exp_key(listPrepend(self$1, rev$1)),
          label,
        ),
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, ": "),
          $List$Empty$const,
        ),
      );
      _block$1 = $list.append(
        _pipe,
        $highlight.spans(
          listPrepend(
            $frame.span($frame.TokenType$Variable$const, exp_key(rev$1), var$),
            $List$Empty$const,
          ),
          $highlight.focus(),
        ),
      );
      let spans = _block$1;
      let pre$3 = $list.index_map(
        pre$2,
        (f, i) => { return do_field(f, (self$1 - 2) - 2 * i, rev$1); },
      );
      let post$3 = $list.index_map(
        post$2,
        (f, i) => { return do_field(f, (self$1 + 2) + 2 * i, rev$1); },
      );
      let pattern$1 = do_destructured(
        $listx.gather_around(pre$3, spans, post$3),
        rev$1,
      );
      _block = do_let(
        listPrepend(self$1, rev$1),
        pattern$1,
        expression(value, listPrepend(1, rev$1), errors),
      );
    }
    let assign$1 = _block;
    let len = ($list.length(pre$1) + $list.length(post$1)) + 1;
    let assignments = $listx.gather_around(pre$1, assign$1, post$1);
    let _block$1;
    let _block$2;
    if (rev instanceof $Empty) {
      if (kind instanceof Statements && then$ instanceof $e.Vacant) {
        _block$2 = $list.append(
          assignments,
          listPrepend(continue_space(listPrepend(len, rev)), $List$Empty$const),
        );
      } else if (
        kind instanceof ReadonlyStatements &&
        then$ instanceof $e.Vacant
      ) {
        _block$2 = assignments;
      } else {
        _block$2 = $list.append(
          assignments,
          listPrepend(
            expression(then$, listPrepend(len, rev), errors),
            $List$Empty$const,
          ),
        );
      }
    } else {
      _block$2 = $list.append(
        assignments,
        listPrepend(
          expression(then$, listPrepend(len, rev), errors),
          $List$Empty$const,
        ),
      );
    }
    let _pipe = _block$2;
    _block$1 = new $frame.Statements(_pipe);
    let frame = _block$1;
    let $ = $list.key_find(errors, $list.reverse(rev));
    if ($ instanceof Ok) {
      return $highlight.frame(frame, $highlight.error());
    } else {
      return frame;
    }
  } else if (focus instanceof $t.FnParam) {
    let detail = focus.pattern;
    let pre = focus.pre;
    let post = focus.post;
    let body = focus.body;
    let self = $list.length(pre);
    let len = (self + $list.length(post)) + 1;
    let pre$1 = $list.index_map(
      pre,
      (p, i) => { return pattern(p, listPrepend((self - 1) - i, rev)); },
    );
    let post$1 = $list.index_map(
      post,
      (p, i) => { return pattern(p, listPrepend((self + 1) + i, rev)); },
    );
    let _block;
    if (detail instanceof $t.AssignStatement) {
      let p = detail[0];
      _block = $highlight.spans(
        pattern(p, listPrepend(self, rev)),
        $highlight.focus(),
      );
    } else if (detail instanceof $t.AssignPattern) {
      let p = detail[0];
      _block = $highlight.spans(
        pattern(p, listPrepend(self, rev)),
        $highlight.focus(),
      );
    } else if (detail instanceof $t.AssignField) {
      let label = detail.field;
      let var$ = detail.var;
      let pre$2 = detail.pre;
      let post$2 = detail.post;
      let rev$1 = listPrepend(self, rev);
      let self$1 = $list.length(pre$2) * 2;
      let _block$1;
      let _pipe = $highlight.spans(
        listPrepend(
          $frame.span(
            $frame.TokenType$Plain$const,
            exp_key(listPrepend(self$1, rev$1)),
            label,
          ),
          $List$Empty$const,
        ),
        $highlight.focus(),
      );
      _block$1 = $list.append(
        _pipe,
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, ": "),
          listPrepend(
            $frame.span(
              $frame.TokenType$Variable$const,
              exp_key(listPrepend(self$1 + 1, rev$1)),
              var$,
            ),
            $List$Empty$const,
          ),
        ),
      );
      let spans = _block$1;
      let pre$3 = $list.index_map(
        pre$2,
        (f, i) => { return do_field(f, (self$1 - 2) - 2 * i, rev$1); },
      );
      let post$3 = $list.index_map(
        post$2,
        (f, i) => { return do_field(f, (self$1 + 2) + 2 * i, rev$1); },
      );
      _block = do_destructured(
        $listx.gather_around(pre$3, spans, post$3),
        rev$1,
      );
    } else {
      let label = detail.field;
      let var$ = detail.var;
      let pre$2 = detail.pre;
      let post$2 = detail.post;
      let rev$1 = listPrepend(self, rev);
      let self$1 = $list.length(pre$2) * 2;
      let _block$1;
      let _pipe = listPrepend(
        $frame.span(
          $frame.TokenType$Plain$const,
          exp_key(listPrepend(self$1, rev$1)),
          label,
        ),
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, ": "),
          $List$Empty$const,
        ),
      );
      _block$1 = $list.append(
        _pipe,
        $highlight.spans(
          listPrepend(
            $frame.span($frame.TokenType$Variable$const, exp_key(rev$1), var$),
            $List$Empty$const,
          ),
          $highlight.focus(),
        ),
      );
      let spans = _block$1;
      let pre$3 = $list.index_map(
        pre$2,
        (f, i) => { return do_field(f, (self$1 - 2) - 2 * i, rev$1); },
      );
      let post$3 = $list.index_map(
        post$2,
        (f, i) => { return do_field(f, (self$1 + 2) + 2 * i, rev$1); },
      );
      _block = do_destructured(
        $listx.gather_around(pre$3, spans, post$3),
        rev$1,
      );
    }
    let pattern$1 = _block;
    let patterns$1 = $listx.gather_around(pre$1, pattern$1, post$1);
    let patterns$2 = join_patterns(patterns$1);
    return render_function(
      patterns$2,
      expression(body, listPrepend(len, rev), errors),
      rev,
    );
  } else if (focus instanceof $t.Label) {
    let label = focus.label;
    let value = focus.value;
    let pre = focus.pre;
    let post = focus.post;
    let for$ = focus.for;
    let self = $list.length(pre) * 2;
    let len = self + ($list.length(post) + 1) * 2;
    let value$1 = expression(value, listPrepend(self + 1, rev), errors);
    let label$1 = $highlight.spans(
      listPrepend(
        $frame.span($frame.TokenType$Plain$const, Option$None$const, label),
        $List$Empty$const,
      ),
      $highlight.focus(),
    );
    let field = $frame.prepend_spans(
      (() => {
        let _pipe = listPrepend(
          label$1,
          listPrepend(
            listPrepend(
              $frame.span($frame.TokenType$Plain$const, exp_key(rev), ": "),
              $List$Empty$const,
            ),
            $List$Empty$const,
          ),
        );
        return $list.flatten(_pipe);
      })(),
      value$1,
    );
    let pre$1 = $list.index_map(
      pre,
      (field, i) => {
        return render_field(field, (self - i * 2) - 2, rev, errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (field, i) => {
        return render_field(field, (self + i * 2) + 2, rev, errors);
      },
    );
    let _block;
    if (for$ instanceof $t.Record) {
      _block = Option$None$const;
    } else {
      let original = for$.original;
      _block = new Some(expression(original, listPrepend(len, rev), errors));
    }
    let original = _block;
    let frame = render_record(
      $listx.gather_around(pre$1, field, post$1),
      original,
      rev,
    );
    let $ = $list.key_find(errors, $list.reverse(rev));
    if ($ instanceof Ok) {
      return $highlight.frame(frame, $highlight.error());
    } else {
      return frame;
    }
  } else if (focus instanceof $t.Select) {
    let label = focus.label;
    let from = focus.from;
    let from$1 = expression(from, rev, errors);
    let _block;
    let _pipe = from$1;
    _block = $frame.append_spans(
      _pipe,
      $highlight.spans(
        listPrepend(
          $frame.span($frame.TokenType$Plain$const, Option$None$const, "."),
          listPrepend(
            $frame.span($frame.TokenType$Plain$const, exp_key(rev), label),
            $List$Empty$const,
          ),
        ),
        $highlight.focus(),
      ),
    );
    let frame = _block;
    let $ = $list.key_find(errors, $list.reverse(rev));
    if ($ instanceof Ok) {
      return $highlight.frame(frame, $highlight.error());
    } else {
      return frame;
    }
  } else {
    let top$1 = focus.top;
    let label = focus.label;
    let value = focus.branch;
    let pre = focus.pre;
    let post = focus.post;
    let otherwise = focus.otherwise;
    let self = $list.length(pre) + 1;
    let len = (self + $list.length(post)) + 1;
    let value$1 = expression(
      value,
      listPrepend(0, listPrepend(self, rev)),
      errors,
    );
    let branch = $frame.prepend_spans(
      (() => {
        let _pipe = listPrepend(
          $highlight.spans(
            listPrepend(
              $frame.span(
                $frame.TokenType$ClassName$const,
                Option$None$const,
                label,
              ),
              $List$Empty$const,
            ),
            $highlight.focus(),
          ),
          listPrepend(
            listPrepend(
              $frame.span($frame.TokenType$Plain$const, Option$None$const, " "),
              $List$Empty$const,
            ),
            $List$Empty$const,
          ),
        );
        return $list.flatten(_pipe);
      })(),
      value$1,
    );
    let pre$1 = $list.index_map(
      pre,
      (branch, i) => {
        return render_branch(branch, listPrepend((self - i) - 1, rev), errors);
      },
    );
    let post$1 = $list.index_map(
      post,
      (branch, i) => {
        return render_branch(branch, listPrepend((self + i) + 1, rev), errors);
      },
    );
    let frame = render_case(
      expression(top$1, listPrepend(0, rev), errors),
      $listx.gather_around(pre$1, branch, post$1),
      $option.map(
        otherwise,
        (_capture) => {
          return expression(_capture, listPrepend(len, rev), errors);
        },
      ),
      rev,
    );
    let $ = $list.key_find(errors, $list.reverse(rev));
    if ($ instanceof Ok) {
      return $highlight.frame(frame, $highlight.error());
    } else {
      return frame;
    }
  }
}

/**
 * Render the selected structure and its surrounding context as a frame.
 */
export function projection(proj, kind, errors) {
  let focus = proj[0];
  let zoom = proj[1];
  if (zoom instanceof $Empty && focus instanceof $t.Exp) {
    let exp = focus[0];
    let _block;
    if (kind instanceof Statements) {
      _block = new $frame.Statements(statements(exp, errors));
    } else if (kind instanceof Expression) {
      _block = expression(exp, $List$Empty$const, errors);
    } else {
      _block = new $frame.Statements(statements(exp, errors));
    }
    let rendered = _block;
    return $highlight.frame(rendered, $highlight.focus());
  } else {
    let _pipe = projection_frame(proj, kind, errors);
    return push_render(_pipe, zoom, kind, errors);
  }
}
