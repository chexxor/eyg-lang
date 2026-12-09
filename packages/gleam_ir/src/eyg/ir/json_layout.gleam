//// Where each value of a JSON document sits, in the bytes of that document.
////
//// The IR envelope carries no position: the wire is the term, and the term is
//// content-addressed. A tool that read a `.eyg.json` file has the text in hand
//// and no span for the node it has to blame, so it recovers the span from the
//// document it read. That is what this reads - the *layout* of a document.
////
//// Values are not decoded here. Each value records the bytes it occupies and an
//// object records its member names; giving a document's scalars meaning is
//// already `gleam_json`'s job, and this stays a single purpose: a place, not a
//// value. Member names are read as written, because the member names of this
//// grammar are plain ASCII and a document that spells one with an escape is not
//// in this grammar.

import gleam/list
import gleam/result
import gleam/string

/// A JSON value with the bytes it occupies in the document it was read from.
pub type Value {
  Value(
    /// Half open, like every other span here: the first byte of the value and
    /// the first byte after it.
    span: #(Int, Int),
    kind: Kind,
  )
}

pub type Kind {
  /// Members in document order: name, then the value under it.
  Object(List(#(String, Value)))
  Array(List(Value))
  /// A string, a number, `true`, `false` or `null`. A place, not a value.
  Scalar
}

/// Read the layout of a whole document. `Error(Nil)` when the text is not one
/// JSON value: a tool does not claim positions in text it could not read.
pub fn read(document: String) -> Result(Value, Nil) {
  let start = Cursor(string.to_graphemes(document), 0)
  use #(root, rest) <- result.try(value(skip_whitespace(start)))
  // The document is one value and nothing but it. Whatever follows is not part of
  // it, so it belongs to no span.
  case skip_whitespace(rest) {
    Cursor(rest: [], at: _) -> Ok(root)
    _ -> Error(Nil)
  }
}

/// The value written under a member name, if this object has one.
///
/// The name is looked up, never counted: this grammar's codec sorts the members of
/// an object, so the order a document was written in tells you nothing about which
/// child of a term a member is.
pub fn member(object: Value, name: String) -> Result(Value, Nil) {
  case object.kind {
    Object(entries) ->
      case
        list.find(entries, fn(entry) {
          let #(key, _value) = entry
          key == name
        })
      {
        Ok(#(_, value)) -> Ok(value)
        Error(_) -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

/// The remaining graphemes and the byte offset of the first of them. Offsets are
/// bytes, because every span in this language is a byte span; the walk is over
/// graphemes, so a multi-byte character advances the cursor by its own width
/// rather than being cut in half.
type Cursor {
  Cursor(rest: List(String), at: Int)
}

fn value(cursor: Cursor) -> Result(#(Value, Cursor), Nil) {
  case cursor {
    Cursor(rest: ["{", ..rest], at: at) -> object(Cursor(rest, at + 1), at)
    Cursor(rest: ["[", ..rest], at: at) -> array(Cursor(rest, at + 1), at)
    Cursor(rest: ["\"", ..rest], at: at) -> quoted(Cursor(rest, at + 1), at)
    // A word or a number is told apart by its first character, which is also
    // the only thing here that can make a document unreadable.
    Cursor(rest: [head, ..], at: at) ->
      case head {
        "t" | "f" | "n" -> literal(cursor, at)
        "-" | "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" ->
          number(cursor, at)
        _ -> Error(Nil)
      }
    // Nothing left where a value was expected.
    Cursor(rest: [], at: _) -> Error(Nil)
  }
}

fn object(cursor: Cursor, open_at: Int) -> Result(#(Value, Cursor), Nil) {
  use #(fields, cursor) <- result.try(members(skip_whitespace(cursor), []))
  case cursor {
    Cursor(rest: ["}", ..rest], at: at) ->
      Ok(#(Value(#(open_at, at + 1), Object(fields)), Cursor(rest, at + 1)))
    _ -> Error(Nil)
  }
}

fn members(
  cursor: Cursor,
  acc: List(#(String, Value)),
) -> Result(#(List(#(String, Value)), Cursor), Nil) {
  // Whitespace before the closing brace belongs to no member. The cursor handed
  // back is the one sitting on the brace, for `object` to close.
  let cursor = skip_whitespace(cursor)
  case cursor {
    Cursor(rest: ["}", ..], at: _) -> Ok(#(list.reverse(acc), cursor))
    _ -> {
      use #(name, cursor) <- result.try(key(cursor))
      use cursor <- result.try(colon(cursor))
      use #(item, cursor) <- result.try(value(skip_whitespace(cursor)))
      let acc = list.prepend(acc, #(name, item))
      case cursor {
        Cursor(rest: [",", ..rest], at: at) ->
          after_comma(Cursor(rest, at + 1), acc)
        _ -> members(cursor, acc)
      }
    }
  }
}

/// A comma inside an object is followed by another member: `{"a":1,}` is not an
/// object, and a reader that called it one would give a position to nothing.
fn after_comma(
  cursor: Cursor,
  acc: List(#(String, Value)),
) -> Result(#(List(#(String, Value)), Cursor), Nil) {
  case skip_whitespace(cursor) {
    Cursor(rest: ["}", ..], at: _) -> Error(Nil)
    next -> members(next, acc)
  }
}

fn key(cursor: Cursor) -> Result(#(String, Cursor), Nil) {
  case cursor {
    Cursor(rest: ["\"", ..rest], at: at) -> name(Cursor(rest, at + 1), [])
    _ -> Error(Nil)
  }
}

fn name(cursor: Cursor, acc: List(String)) -> Result(#(String, Cursor), Nil) {
  case cursor {
    Cursor(rest: [], at: _) -> Error(Nil)
    Cursor(rest: ["\"", ..rest], at: at) ->
      Ok(#(string.concat(list.reverse(acc)), Cursor(rest, at + 1)))
    // An escape is kept as written: this is a name to look up, not a value.
    // The accumulator is filled back to front, so the pair goes in reversed.
    Cursor(rest: ["\\", escape, ..rest], at: at) ->
      name(
        Cursor(rest, at + 1 + string.byte_size(escape)),
        acc
          |> list.prepend("\\")
          |> list.prepend(escape),
      )
    Cursor(rest: [head, ..rest], at: at) ->
      name(Cursor(rest, at + string.byte_size(head)), list.prepend(acc, head))
  }
}

fn colon(cursor: Cursor) -> Result(Cursor, Nil) {
  case skip_whitespace(cursor) {
    Cursor(rest: [":", ..rest], at: at) -> Ok(Cursor(rest, at + 1))
    _ -> Error(Nil)
  }
}

fn array(cursor: Cursor, open_at: Int) -> Result(#(Value, Cursor), Nil) {
  use #(elements, cursor) <- result.try(items(skip_whitespace(cursor), []))
  case cursor {
    Cursor(rest: ["]", ..rest], at: at) ->
      Ok(#(Value(#(open_at, at + 1), Array(elements)), Cursor(rest, at + 1)))
    _ -> Error(Nil)
  }
}

fn items(
  cursor: Cursor,
  acc: List(Value),
) -> Result(#(List(Value), Cursor), Nil) {
  let cursor = skip_whitespace(cursor)
  case cursor {
    Cursor(rest: ["]", ..], at: _) -> Ok(#(list.reverse(acc), cursor))
    _ -> {
      use #(item, cursor) <- result.try(value(cursor))
      let acc = list.prepend(acc, item)
      case cursor {
        Cursor(rest: [",", ..rest], at: at) ->
          after_array_comma(Cursor(rest, at + 1), acc)
        _ -> items(cursor, acc)
      }
    }
  }
}

/// A comma inside an array is followed by another element.
fn after_array_comma(
  cursor: Cursor,
  acc: List(Value),
) -> Result(#(List(Value), Cursor), Nil) {
  case skip_whitespace(cursor) {
    Cursor(rest: ["]", ..], at: _) -> Error(Nil)
    next -> items(next, acc)
  }
}

/// A quoted string: only its extent matters, so it is skipped, escape aware.
fn quoted(cursor: Cursor, open_at: Int) -> Result(#(Value, Cursor), Nil) {
  case skip_string(cursor) {
    Ok(end) -> Ok(#(Value(#(open_at, end.at), Scalar), end))
    Error(_) -> Error(Nil)
  }
}

fn skip_string(cursor: Cursor) -> Result(Cursor, Nil) {
  case cursor {
    Cursor(rest: [], at: _) -> Error(Nil)
    Cursor(rest: ["\"", ..rest], at: at) -> Ok(Cursor(rest, at + 1))
    Cursor(rest: ["\\", escape, ..rest], at: at) ->
      skip_string(Cursor(rest, at + 1 + string.byte_size(escape)))
    Cursor(rest: [head, ..rest], at: at) ->
      skip_string(Cursor(rest, at + string.byte_size(head)))
  }
}

/// `true`, `false` or `null`, read as words so that `truxe` is not a value.
fn literal(cursor: Cursor, at: Int) -> Result(#(Value, Cursor), Nil) {
  case word(cursor, []) {
    Ok(#(word, end)) if word == "true" || word == "false" || word == "null" ->
      Ok(#(Value(#(at, end.at), Scalar), end))
    _ -> Error(Nil)
  }
}

fn word(cursor: Cursor, acc: List(String)) -> Result(#(String, Cursor), Nil) {
  case cursor {
    Cursor(rest: [head, ..rest], at: at) ->
      case is_lowercase(head) {
        True ->
          word(
            Cursor(rest, at + string.byte_size(head)),
            list.prepend(acc, head),
          )
        False -> Ok(#(string.concat(list.reverse(acc)), cursor))
      }
    _ -> Ok(#(string.concat(list.reverse(acc)), cursor))
  }
}

/// A number, read as its bytes: what it means is `gleam_json`'s to say.
fn number(cursor: Cursor, at: Int) -> Result(#(Value, Cursor), Nil) {
  case digits(cursor, 0) {
    Ok(#(length, end)) if length > 0 ->
      Ok(#(Value(#(at, at + length), Scalar), end))
    _ -> Error(Nil)
  }
}

fn digits(cursor: Cursor, length: Int) -> Result(#(Int, Cursor), Nil) {
  case cursor {
    Cursor(rest: [head, ..rest], at: at) ->
      case is_number_character(head) {
        True -> digits(Cursor(rest, at + string.byte_size(head)), length + 1)
        False -> Ok(#(length, cursor))
      }
    _ -> Ok(#(length, cursor))
  }
}

fn skip_whitespace(cursor: Cursor) -> Cursor {
  case cursor {
    // A line ending is one grapheme: `\r\n` is a character here, not two.
    Cursor(rest: [head, ..rest], at: at)
      if head == " "
      || head == "\t"
      || head == "\n"
      || head == "\r"
      || head == "\r\n"
    -> skip_whitespace(Cursor(rest, at + string.byte_size(head)))
    _ -> cursor
  }
}

fn is_number_character(character: String) -> Bool {
  case character {
    "0"
    | "1"
    | "2"
    | "3"
    | "4"
    | "5"
    | "6"
    | "7"
    | "8"
    | "9"
    | "-"
    | "+"
    | "."
    | "e"
    | "E" -> True
    _ -> False
  }
}

fn is_lowercase(character: String) -> Bool {
  case character {
    "a"
    | "b"
    | "c"
    | "d"
    | "e"
    | "f"
    | "g"
    | "h"
    | "i"
    | "j"
    | "k"
    | "l"
    | "m"
    | "n"
    | "o"
    | "p"
    | "q"
    | "r"
    | "s"
    | "t"
    | "u"
    | "v"
    | "w"
    | "x"
    | "y"
    | "z" -> True
    _ -> False
  }
}
