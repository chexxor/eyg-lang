//// The `"""` block syntax. Every value and position here is what the parser
//// printed when the test was run, not what it was assumed to print.

import eyg/ir/dag_json as dag
import eyg/ir/tree as ir
import eyg/parser
import eyg/parser/lexer
import eyg/parser/parser as reason
import eyg/parser/token as t
import gleam/string
import gleeunit/should

pub fn block_lexes_as_one_token_test() {
  "\"\"\"\n  a\n  \"\"\""
  |> lexer.lex_with(True)
  |> should.equal([#(t.StringBlock("\n  a\n  ", 13), #(0, 13))])
}

// Without the flag the same text is an empty string, a literal that happens to
// span lines, and another empty string - the accident the ADR is fixing. With
// the flag it is one token.
pub fn the_flag_is_what_makes_it_a_block_test() {
  let source = "\"\"\"\n  a\n  \"\"\""
  lexer.lex(source)
  |> should.equal([
    #(t.String(""), #(0, 2)),
    #(t.String("\n  a\n  "), #(2, 11)),
    #(t.String(""), #(11, 13)),
  ])
  lexer.lex_with(source, False)
  |> should.equal(lexer.lex(source))
}

pub fn the_flag_changes_nothing_else_test() {
  let program = "let a = \"hi\" // comment\n  perform StandardOut(a\n)"
  lexer.lex(program)
  |> should.equal(lexer.lex_with(program, True))
}

pub fn block_is_an_ordinary_string_node_test() {
  let source = "\"\"\"\n  select 1\n  from t\n  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(
    Ok(#(ir.String("select 1\nfrom t"), #(0, string.byte_size(source)))),
  )
}

// The block and the ordinary spelling of the same value produce the same node,
// so they hash to the same content id and nothing downstream can tell them apart.
pub fn the_two_spellings_are_the_same_value_test() {
  let source = "\"\"\"\n  a\\nb\n  \"\"\""
  case
    parser.all_from_string_with(source, True),
    parser.all_from_string("\"a\\nb\"")
  {
    Ok(from_block), Ok(from_literal) -> {
      let #(block_exp, _) = from_block
      let #(literal_exp, _) = from_literal
      should.equal(block_exp, literal_exp)
      should.equal(dag.to_string(from_block), dag.to_string(from_literal))
    }
    _, _ -> should.equal("both parses should succeed", "one failed")
  }
}

pub fn closing_delimiter_column_is_the_baseline_test() {
  let source = "\"\"\"\n    a\n    b\n    \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a\nb"), #(0, string.byte_size(source)))))
}

pub fn closing_delimiter_at_column_one_keeps_indentation_test() {
  let source = "\"\"\"\n    a\n\"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("    a"), #(0, string.byte_size(source)))))
}

pub fn blank_lines_are_kept_and_collapsed_test() {
  let source = "\"\"\"\n  a\n\n  b\n  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a\n\nb"), #(0, string.byte_size(source)))))
}

pub fn closing_delimiter_on_the_last_content_line_test() {
  let source = "\"\"\"\n  a  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a  "), #(0, string.byte_size(source)))))
}

pub fn tab_baseline_test() {
  let source = "\"\"\"\n\ta\n\tb\n\t\"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a\nb"), #(0, string.byte_size(source)))))
}

// `\t` is two characters while the layout runs, so it is not indentation; it
// becomes a tab only when the escapes are interpreted, after the layout.
pub fn block_escapes_are_read_after_the_layout_test() {
  let source = "\"\"\"\n  a\\tb\n  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a\tb"), #(0, string.byte_size(source)))))
}

pub fn crlf_is_normalised_to_lf_test() {
  let source = "\"\"\"\r\n  a\r\n  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(Ok(#(ir.String("a"), #(0, string.byte_size(source)))))
}

pub fn an_unescaped_quote_is_content_test() {
  let source = "\"\"\"\n  she said \"hi\"\n  \"\"\""
  parser.all_from_string_with(source, True)
  |> should.equal(
    Ok(#(ir.String("she said \"hi\""), #(0, string.byte_size(source)))),
  )
}

pub fn unterminated_block_is_an_error_test() {
  parser.all_from_string_with("\"\"\"\n  a\n", True)
  |> should.equal(Error(reason.UnterminatedStringLiteral(#(0, 8))))
}

pub fn block_without_a_newline_is_an_error_test() {
  parser.all_from_string_with("\"\"\"abc\"\"\"", True)
  |> should.equal(Error(reason.BlockMissingNewline(#(0, 3))))
}

pub fn under_indented_line_is_an_error_test() {
  parser.all_from_string_with("\"\"\"\n a\n  \"\"\"", True)
  |> should.equal(Error(reason.BlockIndentation(" a", #(4, 6))))
}

pub fn bad_escape_in_a_block_is_an_error_test() {
  parser.all_from_string_with("\"\"\"\n  a\\qb\n  \"\"\"", True)
  |> should.equal(Error(reason.InvalidEscapeSequence("q", #(7, 9))))
}

pub fn a_block_inside_a_program_test() {
  let source = "let sql = \"\"\"\n  select 1\n  \"\"\"\nsql"
  parser.all_from_string_with(source, True)
  |> should.equal(
    Ok(#(
      ir.Let("sql", #(ir.String("select 1"), #(10, 30)), #(
        ir.Variable("sql"),
        #(31, 34),
      )),
      #(0, string.byte_size(source)),
    )),
  )
}

// The syntax is opt-in: a program that does not use `"""` parses the same way
// with the flag on as with it off.
pub fn a_program_without_blocks_is_unchanged_test() {
  let program = "let a = \"one\\ntwo\"\na"
  parser.all_from_string_with(program, True)
  |> should.equal(parser.all_from_string(program))
}
