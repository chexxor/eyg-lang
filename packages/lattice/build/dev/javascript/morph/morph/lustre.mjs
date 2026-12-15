import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $option from "../../gleam_stdlib/gleam/option.mjs";
import { None, Some } from "../../gleam_stdlib/gleam/option.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $a from "../../lustre/lustre/attribute.mjs";
import * as $element from "../../lustre/lustre/element.mjs";
import * as $h from "../../lustre/lustre/element/html.mjs";
import {
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
} from "../gleam.mjs";
import * as $f from "../morph/lustre/frame.mjs";
import * as $render from "../morph/lustre/render.mjs";
import * as $p from "../morph/projection.mjs";

function focus_styles() {
  return listPrepend(
    ["padding", ".25rem"],
    listPrepend(
      ["background-color", "rgb(167, 243, 208)"],
      listPrepend(
        ["border-radius", ".25rem"],
        listPrepend(["margin", "-.25rem"], $List$Empty$const),
      ),
    ),
  );
}

function span(value, inherited_focus) {
  let _block;
  let $ = value.token_type;
  if ($ instanceof $f.Plain) {
    _block = $List$Empty$const;
  } else if ($ instanceof $f.Comment) {
    _block = listPrepend($a.class$("token comment"), $List$Empty$const);
  } else if ($ instanceof $f.Punctuation) {
    _block = listPrepend($a.class$("token punctuation"), $List$Empty$const);
  } else if ($ instanceof $f.Important) {
    _block = listPrepend($a.class$("token important"), $List$Empty$const);
  } else if ($ instanceof $f.Char) {
    _block = listPrepend($a.class$("token char"), $List$Empty$const);
  } else if ($ instanceof $f.Number) {
    _block = listPrepend($a.class$("token number"), $List$Empty$const);
  } else if ($ instanceof $f.String) {
    _block = listPrepend($a.class$("token string"), $List$Empty$const);
  } else if ($ instanceof $f.ClassName) {
    _block = listPrepend($a.class$("token class-name"), $List$Empty$const);
  } else if ($ instanceof $f.Keyword) {
    _block = listPrepend($a.class$("token keyword"), $List$Empty$const);
  } else if ($ instanceof $f.Builtin) {
    _block = listPrepend($a.class$("token builtin"), $List$Empty$const);
  } else if ($ instanceof $f.Symbol) {
    _block = listPrepend($a.class$("token symbol"), $List$Empty$const);
  } else {
    _block = listPrepend($a.class$("token variable"), $List$Empty$const);
  }
  let classes = _block;
  let _block$1;
  let $1 = value.rev;
  if ($1 instanceof Some) {
    let rev = $1[0];
    _block$1 = listPrepend(
      $a.attribute(
        "data-rev",
        $string.join($list.map(rev, $int.to_string), ","),
      ),
      $List$Empty$const,
    );
  } else {
    _block$1 = $List$Empty$const;
  }
  let path = _block$1;
  let _block$2;
  let $2 = value.title;
  if ($2 instanceof Some) {
    let title = $2[0];
    _block$2 = listPrepend($a.title(title), $List$Empty$const);
  } else {
    _block$2 = $List$Empty$const;
  }
  let title = _block$2;
  let _block$3;
  let $3 = value.focus && !inherited_focus;
  if ($3) {
    _block$3 = focus_styles();
  } else {
    _block$3 = $List$Empty$const;
  }
  let focus = _block$3;
  let _block$4;
  let $4 = value.error;
  if ($4) {
    _block$4 = listPrepend(
      ["text-decoration", "underline red wavy"],
      $List$Empty$const,
    );
  } else {
    _block$4 = $List$Empty$const;
  }
  let error = _block$4;
  let _block$5;
  let $5 = $list.append(focus, error);
  if ($5 instanceof $Empty) {
    _block$5 = $5;
  } else {
    let styles = $5;
    _block$5 = listPrepend($a.styles(styles), $List$Empty$const);
  }
  let styles = _block$5;
  let $6 = $list.flatten(
    listPrepend(
      classes,
      listPrepend(
        path,
        listPrepend(title, listPrepend(styles, $List$Empty$const)),
      ),
    ),
  );
  if ($6 instanceof $Empty) {
    return $element.text(value.text);
  } else {
    let attributes = $6;
    return $h.span(
      attributes,
      listPrepend($element.text(value.text), $List$Empty$const),
    );
  }
}

function focus_spans(values, inherited_focus) {
  let _pipe = values;
  let _pipe$1 = $list.chunk(
    _pipe,
    (s) => { return s.focus && !inherited_focus; },
  );
  return $list.flat_map(
    _pipe$1,
    (group) => {
      if (group instanceof $Empty) {
        return $list.map(
          group,
          (_capture) => { return span(_capture, inherited_focus); },
        );
      } else if (group.tail instanceof $Empty) {
        return $list.map(
          group,
          (_capture) => { return span(_capture, inherited_focus); },
        );
      } else {
        let first = group.head;
        if (first.focus && !inherited_focus) {
          return listPrepend(
            $h.span(
              listPrepend($a.styles(focus_styles()), $List$Empty$const),
              $list.map(group, (_capture) => { return span(_capture, true); }),
            ),
            $List$Empty$const,
          );
        } else {
          return $list.map(
            group,
            (_capture) => { return span(_capture, inherited_focus); },
          );
        }
      }
    },
  );
}

function render_spans(values, inherited_focus) {
  let _pipe = values;
  let _pipe$1 = $list.chunk(_pipe, (s) => { return s.error; });
  return $list.flat_map(
    _pipe$1,
    (group) => {
      if (group instanceof $Empty) {
        return focus_spans(group, inherited_focus);
      } else if (group.tail instanceof $Empty) {
        return focus_spans(group, inherited_focus);
      } else {
        let first = group.head;
        if (first.error) {
          return listPrepend(
            $h.span(
              listPrepend(
                $a.styles(
                  listPrepend(
                    ["text-decoration", "underline red wavy"],
                    $List$Empty$const,
                  ),
                ),
                $List$Empty$const,
              ),
              (() => {
                let _pipe$2 = group;
                let _pipe$3 = $list.map(
                  _pipe$2,
                  (s) => {
                    return new $f.Span(
                      s.token_type,
                      s.rev,
                      s.text,
                      s.focus,
                      false,
                      s.title,
                    );
                  },
                );
                return focus_spans(_pipe$3, inherited_focus);
              })(),
            ),
            $List$Empty$const,
          );
        } else {
          return focus_spans(group, inherited_focus);
        }
      }
    },
  );
}

function body(children, inherited_focus, selected_boundaries) {
  let focused = ((!inherited_focus && selected_boundaries) && (!(children instanceof $Empty))) && $list.all(
    children,
    $f.fully_focused,
  );
  let content = $list.map(
    children,
    (_capture) => { return render_frame(_capture, inherited_focus || focused); },
  );
  if (focused) {
    return listPrepend(
      $h.div(listPrepend($a.styles(focus_styles()), $List$Empty$const), content),
      $List$Empty$const,
    );
  } else {
    return content;
  }
}

function render_frame(value, inherited_focus) {
  if (value instanceof $f.Multiline) {
    let $ = value[0];
    if ($ instanceof $Empty) {
      let $1 = value[2];
      if ($1 instanceof $Empty) {
        let inner = value[1];
        return $h.div($List$Empty$const, body(inner, inherited_focus, true));
      } else {
        let pre = $;
        let inner = value[1];
        let post = $1;
        return $h.div(
          $List$Empty$const,
          listPrepend(
            $h.div($List$Empty$const, render_spans(pre, inherited_focus)),
            listPrepend(
              $h.div(
                listPrepend(
                  $a.styles(
                    listPrepend(["padding-left", "2ch"], $List$Empty$const),
                  ),
                  $List$Empty$const,
                ),
                body(
                  inner,
                  inherited_focus,
                  $list.any(pre, (s) => { return s.focus; }) && $list.any(
                    post,
                    (s) => { return s.focus; },
                  ),
                ),
              ),
              listPrepend(
                $h.div($List$Empty$const, render_spans(post, inherited_focus)),
                $List$Empty$const,
              ),
            ),
          ),
        );
      }
    } else {
      let pre = $;
      let inner = value[1];
      let post = value[2];
      return $h.div(
        $List$Empty$const,
        listPrepend(
          $h.div($List$Empty$const, render_spans(pre, inherited_focus)),
          listPrepend(
            $h.div(
              listPrepend(
                $a.styles(
                  listPrepend(["padding-left", "2ch"], $List$Empty$const),
                ),
                $List$Empty$const,
              ),
              body(
                inner,
                inherited_focus,
                $list.any(pre, (s) => { return s.focus; }) && $list.any(
                  post,
                  (s) => { return s.focus; },
                ),
              ),
            ),
            listPrepend(
              $h.div($List$Empty$const, render_spans(post, inherited_focus)),
              $List$Empty$const,
            ),
          ),
        ),
      );
    }
  } else if (value instanceof $f.Inline) {
    let spans = value[0];
    return $h.div($List$Empty$const, render_spans(spans, inherited_focus));
  } else {
    let inner = value[0];
    return $h.div($List$Empty$const, body(inner, inherited_focus, true));
  }
}

/**
 * Interpret the chosen layout without flattening its indentation boundaries.
 */
export function frame(value) {
  return render_frame(value, false);
}

/**
 * Render an expression with its syntax classes, AST paths, and errors.
 */
export function expression(exp, rev, errors) {
  let _pipe = $render.expression(exp, rev, errors);
  return frame(_pipe);
}

/**
 * Render top-level statements, omitting a vacant continuation.
 */
export function statements(code, errors) {
  let _pipe = $render.statements(code, errors);
  return $list.map(_pipe, frame);
}

/**
 * Render an unwrapped top-level block, including its continuation.
 */
export function top(code, errors) {
  let _pipe = $render.top(code, errors);
  return $list.map(_pipe, frame);
}

/**
 * Render the focus and its surrounding context, then produce Lustre elements.
 */
export function projection(proj, kind, errors) {
  let _pipe = $render.projection(proj, kind, errors);
  return frame(_pipe);
}
