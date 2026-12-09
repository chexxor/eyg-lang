import eyg/parser/lexer
import eyg/parser/token as t
import gleeunit/should

pub fn grouping_test() {
  "()"
  |> lexer.lex
  |> should.equal([#(t.LeftParen, #(0, 1)), #(t.RightParen, #(1, 2))])
  "{}"
  |> lexer.lex
  |> should.equal([#(t.LeftBrace, #(0, 1)), #(t.RightBrace, #(1, 2))])
  "[]"
  |> lexer.lex
  |> should.equal([#(t.LeftSquare, #(0, 1)), #(t.RightSquare, #(1, 2))])
}

pub fn punctuation_test() {
  "=->,.:!..-|#@"
  |> lexer.lex
  |> should.equal([
    #(t.Equal, #(0, 1)),
    #(t.RightArrow, #(1, 3)),
    #(t.Comma, #(3, 4)),
    #(t.Dot, #(4, 5)),
    #(t.Colon, #(5, 6)),
    #(t.Bang, #(6, 7)),
    #(t.DotDot, #(7, 9)),
    #(t.Minus, #(9, 10)),
    #(t.Bar, #(10, 11)),
    #(t.Hash, #(11, 12)),
    #(t.At, #(12, 13)),
  ])
}

pub fn keyword_test() {
  "let match perform deep handle import todo"
  |> lexer.lex
  |> should.equal([
    #(t.Let, #(0, 3)),
    #(t.Whitespace(" "), #(3, 4)),
    #(t.Match, #(4, 9)),
    #(t.Whitespace(" "), #(9, 10)),
    #(t.Perform, #(10, 17)),
    #(t.Whitespace(" "), #(17, 18)),
    #(t.Deep, #(18, 22)),
    #(t.Whitespace(" "), #(22, 23)),
    #(t.Handle, #(23, 29)),
    #(t.Whitespace(" "), #(29, 30)),
    #(t.Import, #(30, 36)),
    #(t.Whitespace(" "), #(36, 37)),
    #(t.Todo, #(37, 41)),
  ])
}

pub fn todo_keyword_boundary_test() {
  "todos todo_value todo1"
  |> lexer.lex
  |> should.equal([
    #(t.Name("todos"), #(0, 5)),
    #(t.Whitespace(" "), #(5, 6)),
    #(t.Name("todo_value"), #(6, 16)),
    #(t.Whitespace(" "), #(16, 17)),
    #(t.Name("todo1"), #(17, 22)),
  ])

  t.Todo |> t.to_string |> should.equal("todo")
}

pub fn string_test() {
  "\"\"\"hello\"\"\\\\\""
  |> lexer.lex
  |> should.equal([
    #(t.String(""), #(0, 2)),
    #(t.String("hello"), #(2, 9)),
    #(t.String("\\"), #(9, 13)),
  ])
}

pub fn number_test() {
  "1 01 1000 -5"
  |> lexer.lex
  |> should.equal([
    #(t.Integer("1"), #(0, 1)),
    #(t.Whitespace(" "), #(1, 2)),
    #(t.Integer("01"), #(2, 4)),
    #(t.Whitespace(" "), #(4, 5)),
    #(t.Integer("1000"), #(5, 9)),
    #(t.Whitespace(" "), #(9, 10)),
    #(t.Minus, #(10, 11)),
    #(t.Integer("5"), #(11, 12)),
  ])
}

pub fn name_test() {
  "alice x1 _"
  |> lexer.lex
  |> should.equal([
    #(t.Name("alice"), #(0, 5)),
    #(t.Whitespace(" "), #(5, 6)),
    #(t.Name("x1"), #(6, 8)),
    #(t.Whitespace(" "), #(8, 9)),
    #(t.Name("_"), #(9, 10)),
  ])
}

pub fn uppername_test() {
  "Ok MyThing A1"
  |> lexer.lex
  |> should.equal([
    #(t.Uppername("Ok"), #(0, 2)),
    #(t.Whitespace(" "), #(2, 3)),
    #(t.Uppername("MyThing"), #(3, 10)),
    #(t.Whitespace(" "), #(10, 11)),
    #(t.Uppername("A1"), #(11, 13)),
  ])
}

pub fn call_test() {
  "alice(1)"
  |> lexer.lex
  |> should.equal([
    #(t.Name("alice"), #(0, 5)),
    #(t.LeftParen, #(5, 6)),
    #(t.Integer("1"), #(6, 7)),
    #(t.RightParen, #(7, 8)),
  ])

  "Ok(1)"
  |> lexer.lex
  |> should.equal([
    #(t.Uppername("Ok"), #(0, 2)),
    #(t.LeftParen, #(2, 3)),
    #(t.Integer("1"), #(3, 4)),
    #(t.RightParen, #(4, 5)),
  ])
}

pub fn unexpected_charachter_test() {
  "`"
  |> lexer.lex
  |> should.equal([#(t.UnexpectedGrapheme("`"), #(0, 1))])
}

pub fn unterminated_string_test() {
  "\"ab"
  |> lexer.lex
  |> should.equal([#(t.UnterminatedString("ab"), #(0, 3))])

  "\"xy\\"
  |> lexer.lex
  |> should.equal([#(t.UnterminatedString("xy\\"), #(0, 4))])
}

pub fn invalid_escape_test() {
  // The escape is reported where it is written: the payload is the escape as
  // written and the span covers the backslash and the character after it,
  // not the start of the string that holds it.
  "\"\\q\""
  |> lexer.lex
  |> should.equal([#(t.InvalidEscape("\\q"), #(1, 3))])
}

pub fn invalid_escape_after_content_test() {
  // The same rule when the escape is not the first thing in the string: the
  // span still starts at the backslash.
  "\"ab\\q\""
  |> lexer.lex
  |> should.equal([#(t.InvalidEscape("\\q"), #(3, 5))])
}

pub fn invalid_escape_multibyte_character_test() {
  // An invalid character of several bytes is covered whole: the input is a
  // string holding a backslash and `é` (two bytes), and the span covers
  // both.
  let input = "\"\\\u{e9}\""
  input
  |> lexer.lex
  |> should.equal([#(t.InvalidEscape("\\\u{e9}"), #(1, 4))])
}

pub fn name_with_keyword_prefix_test() {
  "letter matching performance deeper handler imported"
  |> lexer.lex
  |> should.equal([
    #(t.Name("letter"), #(0, 6)),
    #(t.Whitespace(" "), #(6, 7)),
    #(t.Name("matching"), #(7, 15)),
    #(t.Whitespace(" "), #(15, 16)),
    #(t.Name("performance"), #(16, 27)),
    #(t.Whitespace(" "), #(27, 28)),
    #(t.Name("deeper"), #(28, 34)),
    #(t.Whitespace(" "), #(34, 35)),
    #(t.Name("handler"), #(35, 42)),
    #(t.Whitespace(" "), #(42, 43)),
    #(t.Name("imported"), #(43, 51)),
  ])
}

pub fn name_with_keyword_and_underscore_test() {
  "let_value match_arm perform_side_effect"
  |> lexer.lex
  |> should.equal([
    #(t.Name("let_value"), #(0, 9)),
    #(t.Whitespace(" "), #(9, 10)),
    #(t.Name("match_arm"), #(10, 19)),
    #(t.Whitespace(" "), #(19, 20)),
    #(t.Name("perform_side_effect"), #(20, 39)),
  ])
}

pub fn name_with_keyword_and_digits_test() {
  "let1 match2"
  |> lexer.lex
  |> should.equal([
    #(t.Name("let1"), #(0, 4)),
    #(t.Whitespace(" "), #(4, 5)),
    #(t.Name("match2"), #(5, 11)),
  ])
}

pub fn panic_in_comment_test() {
  "// Hi 🫛 there\n"
  |> lexer.lex
  |> should.equal([
    #(t.Comment(" Hi 🫛 there"), #(0, 16)),
    #(t.Whitespace("\n"), #(16, 17)),
  ])
}

pub fn non_ascii_string_test() {
  "\"🫛\""
  |> lexer.lex
  |> should.equal([#(t.String("🫛"), #(0, 6))])
}

pub fn non_ascii_name_test() {
  "o🫛qrs"
  |> lexer.lex
  |> should.equal([
    #(t.Name("o"), #(0, 1)),
    #(t.UnexpectedGrapheme("🫛"), #(1, 5)),
    #(t.Name("qrs"), #(5, 8)),
  ])
}
