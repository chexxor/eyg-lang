import gleam/list

pub type Token {
  Comment(String)
  Whitespace(String)
  Name(String)
  Uppername(String)
  Integer(String)
  String(String)
  // A `"""` block. `raw` is the text between the delimiters as written; the
  // layout and escape rules are applied by eyg/parser/block. `size` is the
  // byte length of the whole literal, so the parser can give the node a span.
  StringBlock(raw: String, size: Int)
  Let
  Match
  Perform
  Deep
  Handle
  Import
  Todo
  Extern
  // Having keyword token instead of using name prevents keywords used as names
  Equal
  Comma
  DotDot
  Dot
  Colon
  RightArrow
  Minus
  Bang
  Bar
  Hash
  At

  LeftParen
  RightParen
  LeftBrace
  RightBrace
  LeftSquare
  RightSquare

  // Invalid token
  UnexpectedGrapheme(String)
  UnterminatedString(String)
  InvalidEscape(String)
}

pub fn drop_whitespace(tokens) {
  list.filter(tokens, fn(token) {
    case token {
      #(Whitespace(_), _) -> False
      _ -> True
    }
  })
}

pub fn drop_comments(tokens) {
  list.filter(tokens, fn(token) {
    case token {
      #(Comment(_), _) -> False
      _ -> True
    }
  })
}

/// The word keywords, in declaration order. The table a bare name is ranked
/// against at parse time (`nearby.nearby`): the words a mistyped keyword
/// produces as a `Name`.
pub fn keywords() {
  ["let", "match", "perform", "deep", "handle", "import", "todo", "extern"]
}

pub fn to_string(token) {
  case token {
    Comment(content) -> "//" <> content
    Whitespace(raw) -> raw
    Name(raw) -> raw
    Uppername(raw) -> raw
    Integer(raw) -> raw
    String(raw) -> "\"" <> raw <> "\""
    StringBlock(raw, _) -> "\"\"\"" <> raw <> "\"\"\""
    Let -> "let"
    Match -> "match"
    Perform -> "perform"
    Deep -> "deep"
    Handle -> "handle"
    Import -> "import"
    Todo -> "todo"
    Extern -> "extern"
    // Having keyword token instead of using name prevents keywords used as names
    Equal -> "="
    Comma -> ","
    DotDot -> ".."
    Dot -> "."
    Colon -> ":"
    RightArrow -> "->"
    Minus -> "-"
    Bang -> "!"
    Bar -> "|"
    Hash -> "#"
    At -> "@"

    LeftParen -> "("
    RightParen -> ")"
    LeftBrace -> "{"
    RightBrace -> "}"
    LeftSquare -> "["
    RightSquare -> "]"

    // Invalid token
    UnexpectedGrapheme(raw) -> raw
    UnterminatedString(raw) -> "\"" <> raw
    InvalidEscape(raw) -> "\"" <> raw
  }
}
