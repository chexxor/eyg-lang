import birdie
import eyg/parser
import eyg/parser/parser as reason

fn snap_error(source: String) -> String {
  case parser.all_from_string(source) {
    Error(reason) -> parser.format_error(reason, source)
    Ok(_) -> panic as { "expected a parse error for: " <> source }
  }
}

pub fn missing_equals_test() {
  snap_error("let x 5")
  |> birdie.snap(title: "missing equals in let binding")
}

pub fn missing_equals_multiline_test() {
  snap_error("let x\n5")
  |> birdie.snap(title: "missing equals — multiline let binding")
}

pub fn missing_arrow_test() {
  snap_error("(x) { x }")
  |> birdie.snap(title: "missing arrow in function definition")
}

pub fn missing_brace_after_arrow_test() {
  snap_error("(x) -> x")
  |> birdie.snap(title: "missing opening brace after arrow")
}

pub fn unclosed_function_body_test() {
  snap_error("(x) -> { x")
  |> birdie.snap(title: "unclosed function body")
}

pub fn perform_lowercase_test() {
  snap_error("perform log")
  |> birdie.snap(title: "perform with lowercase effect name")
}

pub fn perform_missing_name_test() {
  snap_error("perform")
  |> birdie.snap(title: "perform with no effect name")
}

pub fn handle_lowercase_test() {
  snap_error("handle log")
  |> birdie.snap(title: "handle with lowercase effect name")
}

pub fn handle_missing_name_test() {
  snap_error("handle")
  |> birdie.snap(title: "handle with no effect name")
}

pub fn builtin_missing_name_test() {
  snap_error("!")
  |> birdie.snap(title: "bang with no builtin name")
}

pub fn builtin_uppercase_name_test() {
  snap_error("!IntAdd")
  |> birdie.snap(title: "bang with uppercase builtin name")
}

pub fn invalid_cid_test() {
  snap_error("#notacid")
  |> birdie.snap(title: "hash with invalid CID")
}

pub fn invalid_release_version_test() {
  snap_error("@standard:")
  |> birdie.snap(title: "named release with missing version")
}

pub fn invalid_release_version_word_test() {
  snap_error("@standard:foo")
  |> birdie.snap(title: "named release with non-integer version")
}

pub fn invalid_pinned_release_test() {
  snap_error("@standard:3:notacid")
  |> birdie.snap(title: "pinned release with invalid CID")
}

pub fn invalid_import_path_test() {
  snap_error("import foo")
  |> birdie.snap(title: "import with non-string path")
}

pub fn invalid_import_number_test() {
  snap_error("import 42")
  |> birdie.snap(title: "import with number instead of string")
}

pub fn unexpected_character_test() {
  snap_error(" `x")
  |> birdie.snap(title: "unexpected character backtick")
}

pub fn unexpected_plus_test() {
  snap_error("5 + 3")
  |> birdie.snap(title: "infix plus is not valid EYG syntax")
}

pub fn unterminated_string_test() {
  snap_error(" \"hello world")
  |> birdie.snap(title: "unterminated string literal")
}

pub fn invalid_escape_test() {
  snap_error(" \"\\q\"")
  |> birdie.snap(title: "invalid escape sequence in string")
}

pub fn trailing_tokens_test() {
  snap_error("5 6")
  |> birdie.snap(title: "trailing tokens after complete expression")
}

pub fn unexpected_end_test() {
  case parser.all_from_string("let x =") {
    Error(reason) ->
      parser.format_error(reason, "let x =")
      |> birdie.snap(title: "unexpected end after let equals")
    Ok(_) -> panic as "expected error"
  }
}

pub fn unclosed_lambda_args_test() {
  snap_error("(x")
  |> birdie.snap(title: "unclosed lambda parameter list")
}

pub fn multiline_error_test() {
  snap_error("let x = 5\nlet y = 10\nperform log")
  |> birdie.snap(title: "error on third line of multiline program")
}

pub fn let_after_expression_test() {
  snap_error("let x = 1\n3\nlet y = 5\n{}")
  |> birdie.snap(title: "let after expression")
}

pub fn error_at_start_test() {
  snap_error("$")
  |> birdie.snap(title: "error at the start of the source")
}

// The shared `fail` raise site carries the expectation as data: every site
// below names the construct the grammar wanted and the token found instead.

pub fn empty_parameter_list_test() {
  snap_error("let f = () -> { 1 } f(1)")
  |> birdie.snap(title: "empty lambda parameter list")
}

pub fn let_pattern_is_not_a_name_test() {
  snap_error("let 5 = x")
  |> birdie.snap(title: "let pattern is not a name")
}

pub fn destructure_first_item_is_not_a_field_test() {
  snap_error("let {5} = x")
  |> birdie.snap(title: "destructuring pattern is not a field name")
}

pub fn destructure_field_without_comma_test() {
  snap_error("let {a 5} = x")
  |> birdie.snap(title: "destructuring field without comma or brace")
}

pub fn destructure_field_value_without_comma_test() {
  snap_error("let {a: b 5} = x")
  |> birdie.snap(title: "destructuring field value without comma or brace")
}

pub fn match_subject_without_brace_test() {
  snap_error("match 5 6 { Zero(_) -> { 1 } }")
  |> birdie.snap(title: "match subject without opening brace")
}

pub fn at_sign_without_package_test() {
  snap_error("@5")
  |> birdie.snap(title: "at sign without package name")
}

pub fn call_argument_without_comma_test() {
  snap_error("let double = (x) -> { x }  double(1 2)")
  |> birdie.snap(title: "call argument without comma or closing paren")
}

pub fn bar_clause_without_closing_brace_test() {
  snap_error("match x { Zero(_) -> { 1 } | 2 3 }")
  |> birdie.snap(title: "match bar clause not followed by closing brace")
}

// The stack of open constructs: a failure inside open constructs names every
// one of them with its position, innermost failure first.

pub fn nested_unclosed_lists_test() {
  snap_error("[1, [2")
  |> birdie.snap(title: "nested unclosed lists")
}

pub fn record_inside_unclosed_list_test() {
  snap_error("[ {x: 1 2")
  |> birdie.snap(title: "record inside unclosed list")
}

pub fn unclosed_list_inside_function_body_test() {
  snap_error("(x) -> { [1, 2")
  |> birdie.snap(title: "unclosed list inside function body")
}

pub fn unclosed_destructuring_test() {
  snap_error("let {a, b")
  |> birdie.snap(title: "unclosed destructuring pattern")
}

pub fn unclosed_match_clauses_test() {
  snap_error("match x { Zero")
  |> birdie.snap(title: "unclosed match clauses")
}

pub fn mistyped_keyword_blames_the_name_test() {
  case parser.all_from_string("perfom log") {
    Error(reason.MistypedKeyword(
      name: "perfom",
      candidates: ["perform"],
      span: #(0, 6),
    )) -> Nil
    Error(other) ->
      panic as {
        "expected MistypedKeyword blaming perfom, got: "
        <> parser.format_error(other, "perfom log")
      }
    Ok(_) -> panic as "expected a parse error for perfom log"
  }
}

pub fn mistyped_keyword_silent_below_the_bar_test() {
  // `zzzz` is no edit from any keyword: the ordinary trailing-token error stands.
  case parser.all_from_string("zzzz log") {
    Error(reason.TrailingTokens(token: _, span: _)) -> Nil
    _ -> panic as "expected TrailingTokens for zzzz log"
  }
}

pub fn trailing_tokens_when_the_expression_is_not_a_bare_name_test() {
  // The leading expression is `5`, not a name: no keyword story to tell.
  case parser.all_from_string("5 perfom") {
    Error(reason.TrailingTokens(token: _, span: _)) -> Nil
    _ -> panic as "expected TrailingTokens for 5 perfom"
  }
}

pub fn a_bare_name_alone_is_an_expression_test() {
  // `perfom` on its own is a valid expression; the error needs the leftovers.
  case parser.all_from_string("perfom") {
    Ok(_) -> Nil
    _ -> panic as "expected perfom alone to parse"
  }
}

pub fn unbound_import_blames_the_import_test() {
  case parser.all_from_string("import \"./lib.eyg\"  let x = 1") {
    Error(reason.UnboundImport(path: "./lib.eyg", span: #(0, 18))) -> Nil
    Error(other) ->
      panic as {
        "expected UnboundImport blaming the import, got: "
        <> parser.format_error(other, "import \"./lib.eyg\"  let x = 1")
      }
    Ok(_) -> panic as "expected a parse error for the unbound import"
  }
}

pub fn an_import_followed_by_a_non_let_is_trailing_tokens_test() {
  // The trigger is narrow: only `let` tells the binding story.
  case parser.all_from_string("import \"./lib.eyg\" 5") {
    Error(reason.TrailingTokens(token: _, span: _)) -> Nil
    _ -> panic as "expected TrailingTokens for the import followed by 5"
  }
}

pub fn a_bare_import_alone_is_an_expression_test() {
  case parser.all_from_string("import \"./lib.eyg\"") {
    Ok(_) -> Nil
    _ -> panic as "expected the bare import to parse"
  }
}
