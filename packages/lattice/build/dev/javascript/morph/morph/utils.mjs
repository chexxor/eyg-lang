import * as $decode from "../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $string from "../../gleam_stdlib/gleam/string.mjs";
import * as $a from "../../lustre/lustre/attribute.mjs";
import * as $event from "../../lustre/lustre/event.mjs";

function handled(message) {
  return $event.handler(message, false, true);
}

export function on_hotkey(message, zero) {
  return $event.advanced(
    "keydown",
    $decode.field(
      "key",
      $decode.string,
      (key) => {
        return $decode.optional_field(
          "shiftKey",
          false,
          $decode.bool,
          (shift) => {
            return $decode.optional_field(
              "ctrlKey",
              false,
              $decode.bool,
              (ctrl) => {
                return $decode.optional_field(
                  "altKey",
                  false,
                  $decode.bool,
                  (alt) => {
                    return $decode.optional_field(
                      "metaKey",
                      false,
                      $decode.bool,
                      (meta) => {
                        let ignore = $decode.failure(
                          handled(zero),
                          "unhandled key",
                        );
                        if (key === "Alt") {
                          return ignore;
                        } else if (key === "Control") {
                          return ignore;
                        } else if (key === "Shift") {
                          return ignore;
                        } else if (key === "Meta") {
                          return ignore;
                        } else if (key === "Tab") {
                          return ignore;
                        } else if (key === "F1") {
                          return ignore;
                        } else if (key === "F2") {
                          return ignore;
                        } else if (key === "F3") {
                          return ignore;
                        } else if (key === "F4") {
                          return ignore;
                        } else if (key === "F5") {
                          return ignore;
                        } else if (key === "F6") {
                          return ignore;
                        } else if (key === "F7") {
                          return ignore;
                        } else if (key === "F8") {
                          return ignore;
                        } else if (key === "F9") {
                          return ignore;
                        } else if (key === "F10") {
                          return ignore;
                        } else if (key === "F11") {
                          return ignore;
                        } else if (key === "F12") {
                          return ignore;
                        } else if (meta) {
                          return ignore;
                        } else if (shift) {
                          let k = key;
                          return $decode.success(
                            handled(message($string.uppercase(k))),
                          );
                        } else if ((ctrl || alt)) {
                          return ignore;
                        } else {
                          let k$1 = key;
                          return $decode.success(handled(message(k$1)));
                        }
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    ),
  );
}
