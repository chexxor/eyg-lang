import * as $int from "../../gleam_stdlib/gleam/int.mjs";
import * as $a from "../../lustre/lustre/attribute.mjs";
import * as $h from "../../lustre/lustre/element/html.mjs";
import * as $event from "../../lustre/lustre/event.mjs";
import {
  Ok,
  toList,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../gleam.mjs";
import * as $utils from "../morph/utils.mjs";

export class Submit extends $CustomType {}
export const Message$Submit$const = new Submit();
export const Message$Submit = () => Message$Submit$const;
export const Message$isSubmit = (value) => value instanceof Submit;

export class KeyDown extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Message$KeyDown = ($0) => new KeyDown($0);
export const Message$isKeyDown = (value) => value instanceof KeyDown;
export const Message$KeyDown$0 = (value) => value[0];

export class UpdateInput extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Message$UpdateInput = ($0) => new UpdateInput($0);
export const Message$isUpdateInput = (value) => value instanceof UpdateInput;
export const Message$UpdateInput$0 = (value) => value[0];

export class Confirmed extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Next$Confirmed = ($0) => new Confirmed($0);
export const Next$isConfirmed = (value) => value instanceof Confirmed;
export const Next$Confirmed$0 = (value) => value[0];

export class Cancelled extends $CustomType {}
export const Next$Cancelled$const = new Cancelled();
export const Next$Cancelled = () => Next$Cancelled$const;
export const Next$isCancelled = (value) => value instanceof Cancelled;

export class Continue extends $CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
export const Next$Continue = ($0) => new Continue($0);
export const Next$isContinue = (value) => value instanceof Continue;
export const Next$Continue$0 = (value) => value[0];

export function styled_input(value, type_, class$, styles) {
  return $h.form(
    listPrepend(
      $event.on_submit((_) => { return Message$Submit$const; }),
      $List$Empty$const,
    ),
    listPrepend(
      $h.input(
        listPrepend(
          $a.class$(class$),
          listPrepend(
            $a.styles(styles),
            listPrepend(
              $a.value(value),
              listPrepend(
                $a.type_(type_),
                listPrepend(
                  $a.attribute("autofocus", "true"),
                  listPrepend(
                    $utils.on_hotkey(
                      (var0) => { return new KeyDown(var0); },
                      Message$Submit$const,
                    ),
                    listPrepend(
                      $event.on_input(
                        (var0) => { return new UpdateInput(var0); },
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
      $List$Empty$const,
    ),
  );
}

function input(value, type_) {
  let styles = toList([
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
  ]);
  return styled_input(value, type_, "", styles);
}

export function render_text(value) {
  return input(value, "text");
}

export function render_number(value) {
  let _block;
  if (value === 0) {
    _block = "";
  } else {
    _block = $int.to_string(value);
  }
  let raw = _block;
  return input(raw, "number");
}

export function update_text(old, message) {
  if (message instanceof Submit) {
    return new Confirmed(old);
  } else if (message instanceof KeyDown) {
    if (message[0] === "Escape") {
      return Next$Cancelled$const;
    } else {
      return new Continue(old);
    }
  } else {
    let new$ = message[0];
    return new Continue(new$);
  }
}

export function update_number(old, message) {
  if (message instanceof Submit) {
    return new Confirmed(old);
  } else if (message instanceof KeyDown) {
    if (message[0] === "Escape") {
      return Next$Cancelled$const;
    } else {
      return new Continue(old);
    }
  } else {
    let new$ = message[0];
    let $ = $int.parse(new$);
    if ($ instanceof Ok) {
      let new$1 = $[0];
      return new Continue(new$1);
    } else {
      return new Continue(old);
    }
  }
}
