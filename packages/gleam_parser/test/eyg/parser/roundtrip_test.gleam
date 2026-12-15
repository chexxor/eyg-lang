//// W0.1 (weave M0, docs/plan/structured-editors/weave.md): the lexer
//// invariants the lossless CST is built on, pinned empirically before the
//// CST module exists.
////
//// 1. Contiguity: the token stream tiles the input exactly - the first
////    token starts at byte 0, every token starts where the previous ended,
////    the last ends at the byte size. Whitespace and comments are tokens,
////    so no byte of a lexable input is unaccounted for.
//// 2. Render divergence: `token.to_string` reproduces every token EXCEPT
////    strings with escapes. The lexer decodes escapes into the payload
////    (`\n` becomes a real newline) and `to_string` re-quotes without
////    re-escaping. The CST therefore renders from original byte spans,
////    never from `token.to_string`.
//// 3. Invalid escapes break contiguity: the token covers only the escape
////    sequence and the rest of the string is dropped. Malformed strings are
////    parse errors (M1 diagnostics), not round-trip inputs.

import eyg/parser/lexer
import eyg/parser/token as t
import gleam/list
import gleam/string
import gleeunit/should

fn assert_tiles(raw: String) -> Nil {
  let size = string.byte_size(raw)
  let tokens = lexer.lex(raw)
  case tokens {
    [] -> should.equal(size, 0)
    [#(_, #(start, end)), ..rest] -> {
      should.equal(start, 0)
      let final =
        list.fold(rest, Ok(end), fn(acc, item) {
          case acc {
            Error(_) -> acc
            Ok(previous_end) -> {
              let #(_, #(next_start, next_end)) = item
              should.equal(next_start, previous_end)
              Ok(next_end)
            }
          }
        })
      should.equal(final, Ok(size))
    }
  }
}

fn render(tokens: List(#(t.Token, #(Int, Int)))) -> String {
  tokens
  |> list.map(fn(item) { t.to_string(item.0) })
  |> string.concat
}

pub fn contiguity_simple_test() {
  assert_tiles("let x = 1")
}

pub fn contiguity_comment_test() {
  assert_tiles("// a comment\nlet x = 1 // trailing\n")
}

pub fn contiguity_comment_at_eof_test() {
  assert_tiles("let x = 1 // no newline after this one")
}

pub fn contiguity_crlf_test() {
  assert_tiles("let x = 1\r\nlet y = 2\r\n")
}

pub fn contiguity_tabs_and_spaces_test() {
  assert_tiles("let\tx  =\t 1")
}

pub fn contiguity_escapes_test() {
  assert_tiles("let s = \"a\\nb\\tc\\\"d\\\\e\"")
}

pub fn contiguity_non_ascii_test() {
  assert_tiles("let name = \"héllo wörld → 日本\"")
}

pub fn contiguity_unexpected_grapheme_test() {
  // `$` is not in the grammar: it becomes UnexpectedGrapheme and lexing
  // continues, so the stream still tiles (the parse will fail later).
  assert_tiles("let x = $ 1")
}

pub fn contiguity_unterminated_string_test() {
  assert_tiles("let s = \"abc")
}

pub fn comment_survives_with_span_test() {
  // W0.1 gate per weave.md: a comment survives the token stream with its
  // span, not dropped by the lexer (the parser drops it later).
  let raw = "let x = 1 // keep me"
  lexer.lex(raw)
  |> list.any(fn(item) {
    case item {
      #(t.Comment(content), #(10, 20)) -> content == " keep me"
      _ -> False
    }
  })
  |> should.equal(True)
}

pub fn render_roundtrip_plain_test() {
  // Without escapes, rendering every token back reproduces the input
  // byte-for-byte.
  let raw = "// comment\nlet x = 1 // tail"
  render(lexer.lex(raw))
  |> should.equal(raw)
}

pub fn render_diverges_on_escapes_test() {
  // The documented hole: escapes are decoded into the payload and
  // `to_string` does not re-escape, so token rendering is NOT a lossless
  // round trip. This is why the CST slices original bytes by span.
  let raw = "\"a\\nb\""
  render(lexer.lex(raw))
  |> should.not_equal(raw)
}

pub fn invalid_escape_breaks_contiguity_test() {
  // The second documented hole: an invalid escape emits a token that covers
  // only the escape sequence (`\q` at bytes 2..4) and drops the rest of the
  // string, so the stream does not tile the input. The existing parser
  // reports malformed strings as errors; the corpus is all valid, so the
  // round-trip kill gate never meets this case.
  lexer.lex("\"a\\q\"")
  |> should.equal([#(t.InvalidEscape("\\q"), #(2, 4))])
}
