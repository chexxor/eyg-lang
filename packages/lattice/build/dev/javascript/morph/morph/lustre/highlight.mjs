import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import { CustomType as $CustomType } from "../../gleam.mjs";
import * as $frame from "../../morph/lustre/frame.mjs";

export class Focus extends $CustomType {}
export const Highlight$Focus$const = new Focus();
export const Highlight$Focus = () => Highlight$Focus$const;
export const Highlight$isFocus = (value) => value instanceof Focus;

export class Error extends $CustomType {}
export const Highlight$Error$const = new Error();
export const Highlight$Error = () => Highlight$Error$const;
export const Highlight$isError = (value) => value instanceof Error;

export function focus() {
  return Highlight$Focus$const;
}

export function error() {
  return Highlight$Error$const;
}

export function spans(spans, highlight) {
  return $list.map(
    spans,
    (span) => {
      if (highlight instanceof Focus) {
        return new $frame.Span(
          span.token_type,
          span.rev,
          span.text,
          true,
          span.error,
          span.title,
        );
      } else {
        return new $frame.Span(
          span.token_type,
          span.rev,
          span.text,
          span.focus,
          true,
          span.title,
        );
      }
    },
  );
}

export function frame(f, highlight) {
  if (f instanceof $frame.Multiline) {
    let pre = f[0];
    let inner = f[1];
    let post = f[2];
    return new $frame.Multiline(
      spans(pre, highlight),
      $list.map(inner, (_capture) => { return frame(_capture, highlight); }),
      spans(post, highlight),
    );
  } else if (f instanceof $frame.Inline) {
    let text = f[0];
    return new $frame.Inline(spans(text, highlight));
  } else {
    let inner = f[0];
    return new $frame.Statements(
      $list.map(inner, (_capture) => { return frame(_capture, highlight); }),
    );
  }
}
