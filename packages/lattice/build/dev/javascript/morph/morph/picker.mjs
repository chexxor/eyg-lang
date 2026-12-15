import * as $list from "../../gleam_stdlib/gleam/list.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $listx from "../../gleam_x/gleam/listx.mjs";
import * as $a from "../../lustre/lustre/attribute.mjs";
import * as $element from "../../lustre/lustre/element.mjs";
import { text } from "../../lustre/lustre/element.mjs";
import * as $h from "../../lustre/lustre/element/html.mjs";
import * as $event from "../../lustre/lustre/event.mjs";
import {
  toList,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";
import * as $utils from "../morph/utils.mjs";

export class Typing extends $CustomType {
  constructor(value, suggestions) {
    super();
    this.value = value;
    this.suggestions = suggestions;
  }
}
export const Picker$Typing = (value, suggestions) =>
  new Typing(value, suggestions);
export const Picker$isTyping = (value) => value instanceof Typing;
export const Picker$Typing$value = (value) => value.value;
export const Picker$Typing$0 = (value) => value.value;
export const Picker$Typing$suggestions = (value) => value.suggestions;
export const Picker$Typing$1 = (value) => value.suggestions;

export class Scrolling extends $CustomType {
  constructor(filtered, suggestions) {
    super();
    this.filtered = filtered;
    this.suggestions = suggestions;
  }
}
export const Picker$Scrolling = (filtered, suggestions) =>
  new Scrolling(filtered, suggestions);
export const Picker$isScrolling = (value) => value instanceof Scrolling;
export const Picker$Scrolling$filtered = (value) => value.filtered;
export const Picker$Scrolling$0 = (value) => value.filtered;
export const Picker$Scrolling$suggestions = (value) => value.suggestions;
export const Picker$Scrolling$1 = (value) => value.suggestions;

export const Picker$suggestions = (value) => value.suggestions;

export class Updated extends $CustomType {
  constructor(picker) {
    super();
    this.picker = picker;
  }
}
export const Message$Updated = (picker) => new Updated(picker);
export const Message$isUpdated = (value) => value instanceof Updated;
export const Message$Updated$picker = (value) => value.picker;
export const Message$Updated$0 = (value) => value.picker;

export class Decided extends $CustomType {
  constructor(value) {
    super();
    this.value = value;
  }
}
export const Message$Decided = (value) => new Decided(value);
export const Message$isDecided = (value) => value instanceof Decided;
export const Message$Decided$value = (value) => value.value;
export const Message$Decided$0 = (value) => value.value;

export class Dismissed extends $CustomType {}
export const Message$Dismissed$const = new Dismissed();
export const Message$Dismissed = () => Message$Dismissed$const;
export const Message$isDismissed = (value) => value instanceof Dismissed;

export function new$(value, suggestions) {
  return new Typing(value, suggestions);
}

function on_input(new$, picker) {
  let _block;
  if (picker instanceof Typing) {
    let suggestions = picker.suggestions;
    _block = new Typing(new$, suggestions);
  } else {
    let suggestions = picker.suggestions;
    _block = new Typing(new$, suggestions);
  }
  let picker$1 = _block;
  return new Updated(picker$1);
}

function filter_suggestions(suggestions, filter) {
  return $list.filter(
    suggestions,
    (suggestion) => {
      let name = suggestion[0];
      return $string.contains(name, filter);
    },
  );
}

function on_keydown(key, picker) {
  if (key === "Escape") {
    return Message$Dismissed$const;
  } else if (key === " " && picker instanceof Typing) {
    let value = picker.value;
    let suggestions = picker.suggestions;
    let _block;
    let $ = filter_suggestions(suggestions, value);
    if ($ instanceof $Empty) {
      _block = new Typing(value, suggestions);
    } else {
      let next = $.head;
      let post = $.tail;
      _block = new Scrolling([$List$Empty$const, next, post], suggestions);
    }
    let picker$1 = _block;
    return new Updated(picker$1);
  } else if (key === "ArrowDown") {
    if (picker instanceof Typing) {
      let value = picker.value;
      let suggestions = picker.suggestions;
      let _block;
      let $ = filter_suggestions(suggestions, value);
      if ($ instanceof $Empty) {
        _block = new Typing(value, suggestions);
      } else {
        let next = $.head;
        let post = $.tail;
        _block = new Scrolling([$List$Empty$const, next, post], suggestions);
      }
      let picker$1 = _block;
      return new Updated(picker$1);
    } else {
      let $ = picker.filtered[2];
      if ($ instanceof $Empty) {
        return new Updated(picker);
      } else {
        let suggestions = picker.suggestions;
        let pre = picker.filtered[0];
        let current$1 = picker.filtered[1];
        let next = $.head;
        let post = $.tail;
        let picker$1 = new Scrolling(
          [listPrepend(current$1, pre), next, post],
          suggestions,
        );
        return new Updated(picker$1);
      }
    }
  } else if (key === "ArrowUp" && picker instanceof Scrolling) {
    let $ = picker.filtered[0];
    if ($ instanceof $Empty) {
      return new Updated(picker);
    } else {
      let suggestions = picker.suggestions;
      let current$1 = picker.filtered[1];
      let post = picker.filtered[2];
      let next = $.head;
      let pre = $.tail;
      let picker$1 = new Scrolling(
        [pre, next, listPrepend(current$1, post)],
        suggestions,
      );
      return new Updated(picker$1);
    }
  } else {
    return new Updated(picker);
  }
}

export function current(picker) {
  if (picker instanceof Typing) {
    let value = picker.value;
    return value;
  } else {
    let value = picker.filtered[1][0];
    return value;
  }
}

function on_submit(picker) {
  return new Decided(current(picker));
}

function do_render(picker, filter, suggestions, index) {
  return $h.form(
    listPrepend(
      $a.styles(
        listPrepend(
          [
            "font-family",
            "ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, \"Liberation Mono\", \"Courier New\", monospace",
          ],
          $List$Empty$const,
        ),
      ),
      listPrepend(
        $event.on_submit((_) => { return on_submit(picker); }),
        $List$Empty$const,
      ),
    ),
    listPrepend(
      $h.input(
        listPrepend(
          $a.styles(
            toList([
              ["line-height", "inherit"],
              ["color", "inherit"],
              ["font-family", "inherit"],
              ["font-size", "100%"],
              ["margin", "0"],
              ["outline", "2px solid transparent"],
              ["outline-offset", "2px"],
              ["padding", ".25rem"],
              ["background-color", "transparent"],
              ["border-style", "solid"],
              ["border-color", "rgb(55, 65, 81)"],
              ["border-width", "0"],
              ["border-left-width", "8px"],
              ["width", "100%"],
              ["display", "block"],
            ]),
          ),
          listPrepend(
            $a.id("focus-input"),
            listPrepend(
              $a.value(filter),
              listPrepend(
                $a.attribute("autocomplete", "off"),
                listPrepend(
                  $a.attribute("autofocus", "true"),
                  listPrepend(
                    $a.required(true),
                    listPrepend(
                      $utils.on_hotkey(
                        (_capture) => { return on_keydown(_capture, picker); },
                        Message$Dismissed$const,
                      ),
                      listPrepend(
                        $event.on_input(
                          (_capture) => { return on_input(_capture, picker); },
                        ),
                        $List$Empty$const,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      listPrepend(
        $h.hr(
          listPrepend(
            $a.styles(
              listPrepend(
                ["border-color", "rgb(55, 65, 81)"],
                listPrepend(
                  ["margin-top", ".25rem"],
                  listPrepend(
                    ["margin-bottom", ".25rem"],
                    listPrepend(
                      ["margin-left", "10rem"],
                      listPrepend(
                        ["margin-right", "10rem"],
                        listPrepend(
                          ["border-top-width", "1px"],
                          $List$Empty$const,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            $List$Empty$const,
          ),
        ),
        $list.index_map(
          suggestions,
          (line, i) => {
            let name = line[0];
            let detail = line[1];
            return $h.div(
              listPrepend(
                $a.styles(
                  listPrepend(
                    ["padding-top", ".25rem"],
                    listPrepend(
                      ["padding-bottom", ".25rem"],
                      listPrepend(
                        ["padding-left", ".75rem"],
                        listPrepend(
                          ["padding-right", ".75rem"],
                          listPrepend(
                            ["display", "flex"],
                            (() => {
                              let $ = i === index;
                              if ($) {
                                return listPrepend(
                                  ["background-color", "rgb(31, 41, 55)"],
                                  listPrepend(
                                    ["color", "rgb(255, 255, 255)"],
                                    $List$Empty$const,
                                  ),
                                );
                              } else {
                                return $List$Empty$const;
                              }
                            })(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                listPrepend(
                  $event.on_click(new Decided(name)),
                  $List$Empty$const,
                ),
              ),
              listPrepend(
                $h.span(
                  listPrepend(
                    $a.styles(
                      listPrepend(["font-weight", "700"], $List$Empty$const),
                    ),
                    $List$Empty$const,
                  ),
                  listPrepend(text(name), $List$Empty$const),
                ),
                listPrepend(
                  $h.span(
                    listPrepend(
                      $a.styles(
                        listPrepend(["flex-grow", "1"], $List$Empty$const),
                      ),
                      $List$Empty$const,
                    ),
                    listPrepend(text(": "), $List$Empty$const),
                  ),
                  listPrepend(
                    $h.span(
                      listPrepend(
                        $a.styles(
                          listPrepend(
                            ["padding-left", ".5rem"],
                            listPrepend(
                              ["overflow", "hidden"],
                              listPrepend(
                                ["text-overflow", "ellipsis"],
                                listPrepend(
                                  ["white-space", "nowrap"],
                                  $List$Empty$const,
                                ),
                              ),
                            ),
                          ),
                        ),
                        $List$Empty$const,
                      ),
                      listPrepend(text(detail), $List$Empty$const),
                    ),
                    $List$Empty$const,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

export function render(picker) {
  let _block;
  if (picker instanceof Typing) {
    let value = picker.value;
    let suggestions = picker.suggestions;
    let filtered = $list.filter(
      suggestions,
      (suggestion) => {
        let name = suggestion[0];
        return $string.contains(name, value);
      },
    );
    _block = [value, filtered, -1];
  } else {
    let cleave = picker.filtered;
    let index = $list.length(cleave[0]);
    let pre = $list.take(cleave[0], 5);
    let filtered = $listx.gather_around(
      pre,
      cleave[1],
      $list.take(cleave[2], 10 - $list.length(pre)),
    );
    _block = [
      cleave[1][0],
      filtered,
      index - $list.length($list.drop(cleave[0], 5)),
    ];
  }
  let $ = _block;
  let filter = $[0];
  let suggestions = $[1];
  let index = $[2];
  return do_render(picker, filter, suggestions, index);
}
