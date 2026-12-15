import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../../gleam_stdlib/gleam/option.mjs";
import { Option$None$const } from "../../../gleam_stdlib/gleam/option.mjs";
import {
  Ok,
  Error,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
  makeError,
} from "../../gleam.mjs";

const FILEPATH = "src/morph/lustre/frame.gleam";

export class Plain extends $CustomType {}
export const TokenType$Plain$const = new Plain();
export const TokenType$Plain = () => TokenType$Plain$const;
export const TokenType$isPlain = (value) => value instanceof Plain;

export class Comment extends $CustomType {}
export const TokenType$Comment$const = new Comment();
export const TokenType$Comment = () => TokenType$Comment$const;
export const TokenType$isComment = (value) => value instanceof Comment;

export class Punctuation extends $CustomType {}
export const TokenType$Punctuation$const = new Punctuation();
export const TokenType$Punctuation = () => TokenType$Punctuation$const;
export const TokenType$isPunctuation = (value) => value instanceof Punctuation;

export class Important extends $CustomType {}
export const TokenType$Important$const = new Important();
export const TokenType$Important = () => TokenType$Important$const;
export const TokenType$isImportant = (value) => value instanceof Important;

export class Char extends $CustomType {}
export const TokenType$Char$const = new Char();
export const TokenType$Char = () => TokenType$Char$const;
export const TokenType$isChar = (value) => value instanceof Char;

export class Number extends $CustomType {}
export const TokenType$Number$const = new Number();
export const TokenType$Number = () => TokenType$Number$const;
export const TokenType$isNumber = (value) => value instanceof Number;

export class String extends $CustomType {}
export const TokenType$String$const = new String();
export const TokenType$String = () => TokenType$String$const;
export const TokenType$isString = (value) => value instanceof String;

export class ClassName extends $CustomType {}
export const TokenType$ClassName$const = new ClassName();
export const TokenType$ClassName = () => TokenType$ClassName$const;
export const TokenType$isClassName = (value) => value instanceof ClassName;

export class Keyword extends $CustomType {}
export const TokenType$Keyword$const = new Keyword();
export const TokenType$Keyword = () => TokenType$Keyword$const;
export const TokenType$isKeyword = (value) => value instanceof Keyword;

export class Builtin extends $CustomType {}
export const TokenType$Builtin$const = new Builtin();
export const TokenType$Builtin = () => TokenType$Builtin$const;
export const TokenType$isBuiltin = (value) => value instanceof Builtin;

export class Symbol extends $CustomType {}
export const TokenType$Symbol$const = new Symbol();
export const TokenType$Symbol = () => TokenType$Symbol$const;
export const TokenType$isSymbol = (value) => value instanceof Symbol;

export class Variable extends $CustomType {}
export const TokenType$Variable$const = new Variable();
export const TokenType$Variable = () => TokenType$Variable$const;
export const TokenType$isVariable = (value) => value instanceof Variable;

export class Span extends $CustomType {
  constructor(token_type, rev, text, focus, error, title) {
    super();
    this.token_type = token_type;
    this.rev = rev;
    this.text = text;
    this.focus = focus;
    this.error = error;
    this.title = title;
  }
}
export const Span$Span = (token_type, rev, text, focus, error, title) =>
  new Span(token_type, rev, text, focus, error, title);
export const Span$isSpan = (value) => value instanceof Span;
export const Span$Span$token_type = (value) => value.token_type;
export const Span$Span$0 = (value) => value.token_type;
export const Span$Span$rev = (value) => value.rev;
export const Span$Span$1 = (value) => value.rev;
export const Span$Span$text = (value) => value.text;
export const Span$Span$2 = (value) => value.text;
export const Span$Span$focus = (value) => value.focus;
export const Span$Span$3 = (value) => value.focus;
export const Span$Span$error = (value) => value.error;
export const Span$Span$4 = (value) => value.error;
export const Span$Span$title = (value) => value.title;
export const Span$Span$5 = (value) => value.title;

export class Multiline extends $CustomType {
  constructor($0, $1, $2) {
    super();
    this[0] = $0;
    this[1] = $1;
    this[2] = $2;
  }
}
export const Frame$Multiline = ($0, $1, $2) => new Multiline($0, $1, $2);
export const Frame$isMultiline = (value) => value instanceof Multiline;
export const Frame$Multiline$0 = (value) => value[0];
export const Frame$Multiline$1 = (value) => value[1];
export const Frame$Multiline$2 = (value) => value[2];

export class Inline extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Frame$Inline = ($0) => new Inline($0);
export const Frame$isInline = (value) => value instanceof Inline;
export const Frame$Inline$0 = (value) => value[0];

export class Statements extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Frame$Statements = ($0) => new Statements($0);
export const Frame$isStatements = (value) => value instanceof Statements;
export const Frame$Statements$0 = (value) => value[0];

export function span(token_type, rev, text) {
  return new Span(token_type, rev, text, false, false, Option$None$const);
}

export function with_title(span, title) {
  return new Span(
    span.token_type,
    span.rev,
    span.text,
    span.focus,
    span.error,
    new $option.Some(title),
  );
}

/**
 * Whether all spans in a frame belong to the structural selection.
 * Renderers can use this to extend selection styling through layout spacing.
 */
export function fully_focused(value) {
  if (value instanceof Multiline) {
    let pre = value[0];
    let inner = value[1];
    let post = value[2];
    return ($list.all(pre, (s) => { return s.focus; }) && $list.all(
      inner,
      fully_focused,
    )) && $list.all(post, (s) => { return s.focus; });
  } else if (value instanceof Inline) {
    let spans = value[0];
    return $list.all(spans, (s) => { return s.focus; });
  } else {
    let inner = value[0];
    return $list.all(inner, fully_focused);
  }
}

function is_inline(m) {
  if (m instanceof Inline) {
    let spans = m[0];
    return new Ok(spans);
  } else {
    return new Error(undefined);
  }
}

export function line_height(frame) {
  if (frame instanceof Multiline) {
    let inner = frame[1];
    return $list.length(inner);
  } else if (frame instanceof Inline) {
    return 1;
  } else {
    let inner = frame[0];
    return $list.length(inner);
  }
}

export function all_inline(ms) {
  return $list.try_map(ms, is_inline);
}

export function prepend_spans(loop$new, loop$m) {
  while (true) {
    let new$ = loop$new;
    let m = loop$m;
    if (m instanceof Multiline) {
      let pre = m[0];
      let inner = m[1];
      let post = m[2];
      return new Multiline($list.append(new$, pre), inner, post);
    } else if (m instanceof Inline) {
      let spans = m[0];
      return new Inline($list.append(new$, spans));
    } else {
      let inner = m[0];
      loop$new = new$;
      loop$m = new Multiline(
        listPrepend(
          span(TokenType$Plain$const, Option$None$const, "{"),
          $List$Empty$const,
        ),
        inner,
        listPrepend(
          span(TokenType$Plain$const, Option$None$const, "}"),
          $List$Empty$const,
        ),
      );
    }
  }
}

export function append_spans(loop$m, loop$new) {
  while (true) {
    let m = loop$m;
    let new$ = loop$new;
    if (m instanceof Multiline) {
      let pre = m[0];
      let inner = m[1];
      let post = m[2];
      return new Multiline(pre, inner, $list.append(post, new$));
    } else if (m instanceof Inline) {
      let spans = m[0];
      return new Inline($list.append(spans, new$));
    } else {
      let inner = m[0];
      loop$m = new Multiline(
        listPrepend(
          span(TokenType$Plain$const, Option$None$const, "{"),
          $List$Empty$const,
        ),
        inner,
        listPrepend(
          span(TokenType$Plain$const, Option$None$const, "}"),
          $List$Empty$const,
        ),
      );
      loop$new = new$;
    }
  }
}

export function join(a, b) {
  if (a instanceof Multiline) {
    if (b instanceof Multiline) {
      let pre = a[0];
      let inner_a = a[1];
      let span_a = a[2];
      let span_b = b[0];
      let inner_b = b[1];
      let post = b[2];
      let middle = new Inline($list.append(span_a, span_b));
      let inner = $list.flatten(
        listPrepend(
          inner_a,
          listPrepend(
            listPrepend(middle, $List$Empty$const),
            listPrepend(inner_b, $List$Empty$const),
          ),
        ),
      );
      return new Multiline(pre, inner, post);
    } else if (b instanceof Inline) {
      let a$1 = a;
      let spans = b[0];
      return append_spans(a$1, spans);
    } else {
      throw makeError(
        "panic",
        FILEPATH,
        "morph/lustre/frame",
        115,
        "join",
        "joining statements should not occur",
        {}
      )
    }
  } else if (a instanceof Inline) {
    let b$1 = b;
    let spans = a[0];
    return prepend_spans(spans, b$1);
  } else if (b instanceof Inline) {
    let a$1 = a;
    let spans = b[0];
    return append_spans(a$1, spans);
  } else {
    throw makeError(
      "panic",
      FILEPATH,
      "morph/lustre/frame",
      115,
      "join",
      "joining statements should not occur",
      {}
    )
  }
}

export function delimit(frames, delimiter) {
  let $ = $list.reverse(frames);
  if ($ instanceof $Empty) {
    return $;
  } else {
    let last = $.head;
    let rest = $.tail;
    let rest$1 = $list.map(
      rest,
      (_capture) => {
        return append_spans(
          _capture,
          listPrepend(
            span(TokenType$Plain$const, Option$None$const, delimiter),
            $List$Empty$const,
          ),
        );
      },
    );
    return $list.reverse(listPrepend(last, rest$1));
  }
}

export function to_fat_line(exp) {
  if (exp instanceof Multiline) {
    let $ = exp[0];
    if ($ instanceof $Empty) {
      let $1 = exp[2];
      if ($1 instanceof $Empty) {
        let inner = exp[1];
        return new Statements(inner);
      } else {
        let pre = $;
        let inner = exp[1];
        let post = $1;
        return new Statements(
          listPrepend(
            new Inline(pre),
            listPrepend(
              new Statements(inner),
              listPrepend(new Inline(post), $List$Empty$const),
            ),
          ),
        );
      }
    } else {
      let pre = $;
      let inner = exp[1];
      let post = exp[2];
      return new Statements(
        listPrepend(
          new Inline(pre),
          listPrepend(
            new Statements(inner),
            listPrepend(new Inline(post), $List$Empty$const),
          ),
        ),
      );
    }
  } else if (exp instanceof Inline) {
    return exp;
  } else {
    return exp;
  }
}
