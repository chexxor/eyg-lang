import eyg/ir/integer
import eyg/ir/tree as ir
import eyg/parser/token as t
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result.{try}
import gleam/string
import multiformats/cid/v1

/// A source position pair: the byte offset a construct starts at and the byte
/// offset just past where it ends. A zero width span (`#(at, at)`) means
/// "nothing is here, this is where the missing thing should have been".
pub type Reason {
  UnexpectEnd
  UnexpectedToken(token: t.Token, span: Span)
  // Raised where the grammar knew what it expected and found something else
  // instead. `expected` names the missing token or construct in the reader's
  // vocabulary; `found` is the token in its place; `span` points at `found`.
  Expected(expected: String, found: t.Token, span: Span)
  // Raised when `=` is missing in a let binding: `let x 5`
  MissingEquals(span: Span)
  // Raised when `->` or the opening `{` is missing in a function: `(x) { x }`
  MissingArrow(span: Span)
  // Raised when the closing `}` of a function body is not found
  UnclosedFunctionBody(open_at: Span)
  // Raised when perform/handle is not followed by an uppercase effect name
  ExpectedEffectName(keyword: String, span: Span)
  // Raised when `!` is not followed by a lowercase builtin identifier
  ExpectedBuiltinName(span: Span)
  // Raised when `#` is followed by a label that is not a valid CID
  InvalidCidReference(span: Span)
  // Raised when `:` after `@name` is not followed by an integer version
  InvalidReleaseVersion(span: Span)
  // Raised when `import` is not followed by a string path literal
  InvalidImportPath(span: Span)
  // Raised when tokens remain after a complete expression is parsed
  TrailingTokens(token: t.Token, span: Span)
  // Raised when the whole input is one bare name that is one edit away from a
  // keyword: the name is the mistake, the leftover tokens are noise. `span`
  // is the name's, so the caret blames the leading token, not the leftover.
  MistypedKeyword(name: String, candidates: List(String), span: Span)
  // Raised when a bare `import` completes the block and `let` follows: the
  // import was never bound, and the fix is the binding form, not the leftover.
  // `span` is the import's, so the caret shows the expression to bind.
  UnboundImport(path: String, span: Span)
  // Raised for characters the lexer does not recognise (e.g. `+`, `` ` ``)
  InvalidCharacter(char: String, span: Span)
  // Raised when a string literal is not closed before end of input
  UnterminatedStringLiteral(span: Span)
  // Raised when a string contains an unrecognised escape sequence (e.g. `\q`)
  InvalidEscapeSequence(escape_char: String, span: Span)
  // Raised when an integer literal can't be represented exactly on the target.
  IntegerLiteralOutOfRange(raw: String, span: Span)
  // Raised when a `[` or `{` is never closed. `span` is the opener, not the
  // point where input ran out, so the caret can show what was left open.
  UnclosedBracket(kind: String, opener: String, span: Span)
  // Raised when the parse failed while constructs were still open. `open`
  // lists every construct still open at the point of failure, in the order
  // they were opened; `inside` is the failure itself, which names the
  // innermost problem. The renderer says the inner failure first and names
  // every open construct with its position.
  InsideOpen(open: List(Open), inside: Reason)
}

pub type Span =
  #(Int, Int)

/// A construct the parser has entered and not left. `kind` names it in the
/// reader's vocabulary (`"list"`, `"record"`, ...), `opener` is the token that
/// opened it, and `span` is the opener's span, so the report can point at it.
pub type Open {
  Open(kind: String, opener: String, span: Span)
}

pub type Match =
  #(#(String, Span), Option(#(Span, #(String, Span))))

pub type Pattern {
  Assign(String)
  Destructure(List(Match))
}

fn do_destructure(tokens, acc) {
  case tokens {
    [#(t.RightBrace, _), ..rest] -> Ok(#(acc, rest))
    // can be spaces between colon and rest
    [#(t.Name(field), f), #(t.Colon, colon), #(t.Name(var), v), ..rest] -> {
      let field = #(field, f)
      let acc = [#(field, Some(#(colon, #(var, v)))), ..acc]

      case rest {
        [#(t.RightBrace, _), ..rest] -> Ok(#(acc, rest))
        [#(t.Comma, _), ..rest] -> do_destructure(rest, acc)
        _ -> fail(rest, "`,` or `}` after the field")
      }
    }
    [#(t.Name(field), span), ..rest] -> {
      let field = #(field, span)
      let acc = [#(field, None), ..acc]
      case rest {
        [#(t.RightBrace, _), ..rest] -> Ok(#(acc, rest))
        [#(t.Comma, _), ..rest] -> do_destructure(rest, acc)
        _ -> fail(rest, "`,` or `}` after the field")
      }
    }
    _ -> fail(tokens, "a field name")
  }
}

fn one_pattern(tokens) {
  case tokens {
    [#(t.Name(label), _), ..rest] -> Ok(#(Assign(label), rest))
    [#(t.LeftBrace, brace), ..rest] -> {
      use #(matches, rest) <- try(open_child(
        Open(kind: "destructuring pattern", opener: "{", span: brace),
        do_destructure(rest, []),
      ))
      Ok(#(Destructure(matches), rest))
    }
    _ -> fail(tokens, "a name or `{` to destructure")
  }
}

pub fn do_patterns(tokens, acc) {
  use #(pattern, tokens) <- try(one_pattern(tokens))
  let acc = [pattern, ..acc]
  use #(#(next, span), rest) <- try(pop(tokens))
  case next {
    t.Comma -> do_patterns(rest, acc)
    t.RightParen -> Ok(#(acc, rest))
    _ -> Error(UnexpectedToken(next, span))
  }
}

pub fn destructured(matches: List(Match), term: #(ir.Expression(_), Span)) {
  list.fold(matches, term, fn(acc, pair) {
    let #(field, assign) = pair
    let #(field, fspan) = field
    let #(cspan, #(var, _vspan)) = case assign {
      Some(#(cspan, #(var, vspan))) -> #(cspan, #(var, vspan))
      None -> #(fspan, #(field, fspan))
    }
    let aspan = #(fspan.0, cspan.1)
    let lspan = #(fspan.0, term.1.1)
    #(
      ir.Let(
        var,
        #(
          ir.Apply(#(ir.Select(field), fspan), #(ir.Variable("$"), cspan)),
          aspan,
        ),
        acc,
      ),
      lspan,
    )
  })
}

pub fn block(tokens) {
  use #(#(token, span), rest) <- try(pop(tokens))
  case token {
    t.Let -> {
      use #(pattern, rest) <- try(one_pattern(rest))
      use rest <- try(case rest {
        [#(t.Equal, _), ..rest] -> Ok(rest)
        [#(_, at), ..] -> Error(MissingEquals(at))
        [] -> Error(UnexpectEnd)
      })
      use #(value, rest) <- try(expression(rest))
      case block(rest) {
        Ok(#(then, rest)) -> {
          let #(_, #(_start, end)) = then
          let span = #(span.0, end)
          let exp = case pattern {
            Assign(label) -> #(ir.Let(label, value, then), span)
            Destructure(matches) -> #(
              ir.Let("$", value, destructured(matches, then)),
              span,
            )
          }
          Ok(#(exp, rest))
        }
        Error(UnexpectEnd) -> {
          let span = #(span.0, span.0)
          let then = #(ir.Vacant, #(0, 0))
          let exp = case pattern {
            Assign(label) -> #(ir.Let(label, value, then), span)
            Destructure(matches) -> #(
              ir.Let("$", value, destructured(matches, then)),
              span,
            )
          }
          Ok(#(exp, rest))
        }
        Error(other) -> Error(other)
      }
    }
    _ -> {
      expression(tokens)
    }
  }
}

pub fn expression(tokens) {
  use #(#(token, span), rest) <- try(pop(tokens))

  use #(exp, rest) <- try(case token {
    t.Todo -> Ok(#(#(ir.Vacant, span), rest))
    t.Name(label) -> Ok(#(#(ir.Variable(label), span), rest))
    t.Let -> {
      use #(pattern, rest) <- try(one_pattern(rest))
      use rest <- try(case rest {
        [#(t.Equal, _), ..rest] -> Ok(rest)
        [#(_, at), ..] -> Error(MissingEquals(at))
        [] -> Error(UnexpectEnd)
      })
      use #(value, rest) <- try(expression(rest))
      use #(then, rest) <- try(expression(rest))
      let #(_, #(_start, end)) = then
      let span = #(span.0, end)
      let exp = case pattern {
        Assign(label) -> #(ir.Let(label, value, then), span)
        Destructure(matches) -> #(
          ir.Let("$", value, destructured(matches, then)),
          span,
        )
      }
      Ok(#(exp, rest))
    }
    t.LeftParen -> {
      use #(patterns_reversed, rest) <- try(do_patterns(rest, []))
      use #(rest, brace_at) <- try(case rest {
        [#(t.RightArrow, _), #(t.LeftBrace, brace_at), ..rest] ->
          Ok(#(rest, brace_at))
        // `->` present but `{` missing — point to the token where `{` was expected
        [#(t.RightArrow, _), #(_, at), ..] -> Error(MissingArrow(at))
        [#(t.RightArrow, arrow)] -> Error(MissingArrow(#(arrow.1, arrow.1)))
        [#(_, at), ..] -> Error(MissingArrow(at))
        [] -> Error(UnexpectEnd)
      })
      use #(body, rest) <- try(open_child(
        Open(kind: "function body", opener: "{", span: brace_at),
        expression(rest),
      ))
      use #(rest, close) <- try(case rest {
        [#(t.RightBrace, close), ..rest] -> Ok(#(rest, close))
        _ -> Error(UnclosedFunctionBody(brace_at))
      })
      let span = #(span.0, close.1)
      let exp =
        list.fold(patterns_reversed, body, fn(body, pattern) {
          case pattern {
            Assign(label) -> #(ir.Lambda(label, body), span)
            Destructure(matches) -> #(
              ir.Lambda("$", destructured(matches, body)),
              span,
            )
          }
        })

      Ok(#(exp, rest))
    }
    t.Integer(raw) -> {
      let assert Ok(value) = int.parse(raw)
      use value <- try(in_range(value, raw, span))
      Ok(#(#(ir.Integer(value), span), rest))
    }
    t.Minus -> {
      use #(#(next, at), rest) <- try(pop(rest))
      case next {
        t.Integer(raw) -> {
          let assert Ok(value) = int.parse(raw)
          let literal = #(span.0, at.1)
          use value <- try(in_range(-1 * value, raw, literal))
          Ok(#(#(ir.Integer(value), literal), rest))
        }
        _ -> Error(UnexpectedToken(token, span))
      }
    }
    t.String(value) -> Ok(#(#(ir.String(value), span), rest))
    t.LeftSquare -> do_list(rest, span, span, [])
    t.LeftBrace -> do_record(rest, span, span, [])
    t.Uppername(label) -> Ok(#(#(ir.Tag(label), span), rest))
    t.Match -> {
      case rest {
        [#(t.LeftBrace, brace), ..rest] -> {
          use #(exp, _, rest) <- try(open_child(
            Open(kind: "match clauses", opener: "{", span: brace),
            clauses(rest, span),
          ))
          Ok(#(exp, rest))
        }
        _ -> {
          use #(subject, rest) <- try(expression(rest))
          case rest {
            [#(t.LeftBrace, inner), ..rest] -> {
              use #(exp, end, rest) <- try(open_child(
                Open(kind: "match clauses", opener: "{", span: inner),
                clauses(rest, inner),
              ))
              let span = #(span.0, end)
              Ok(#(#(ir.Apply(exp, subject), span), rest))
            }
            _ -> fail(rest, "`{` after the match subject")
          }
        }
      }
    }
    t.Perform ->
      case rest {
        [#(t.Uppername(label), at), ..rest] -> {
          let span = #(span.0, at.1)
          Ok(#(#(ir.Perform(label), span), rest))
        }
        _ ->
          Error(ExpectedEffectName(
            "perform",
            next_span(rest, #(span.1, span.1)),
          ))
      }
    t.Handle ->
      case rest {
        [#(t.Uppername(label), at), ..rest] -> {
          let span = #(span.0, at.1)
          Ok(#(#(ir.Handle(label), span), rest))
        }
        _ ->
          Error(ExpectedEffectName("handle", next_span(rest, #(span.1, span.1))))
      }
    t.Bang ->
      case rest {
        [#(t.Name(label), at), ..rest] -> {
          let span = #(span.0, at.1)
          Ok(#(#(ir.Builtin(label), span), rest))
        }
        _ -> Error(ExpectedBuiltinName(next_span(rest, #(span.1, span.1))))
      }
    t.Hash ->
      case rest {
        [#(t.Name(label), at), ..rest] -> {
          let span = #(span.0, at.1)
          case v1.from_string(label) {
            Ok(#(cid, _)) -> Ok(#(#(ir.Reference(ir.Content(cid)), span), rest))
            Error(_) -> Error(InvalidCidReference(at))
          }
        }
        _ -> Error(InvalidCidReference(next_span(rest, #(span.1, span.1))))
      }
    t.At ->
      case rest {
        [#(t.Name(label), at), ..rest] -> {
          case rest {
            [#(t.Colon, _), #(t.Integer(raw), version_at), ..rest] -> {
              let assert Ok(version) = int.parse(raw)
              case version > 0, rest {
                False, _ -> Error(InvalidReleaseVersion(version_at))
                True, [#(t.Colon, _), #(t.Name(cid_label), cid_at), ..rest] -> {
                  let span = #(span.0, cid_at.1)
                  case v1.from_string(cid_label) {
                    Ok(#(cid, _)) ->
                      Ok(#(
                        #(
                          ir.Reference(
                            ir.Pinned(ir.Release(label, version, cid)),
                          ),
                          span,
                        ),
                        rest,
                      ))
                    Error(_) -> Error(InvalidCidReference(cid_at))
                  }
                }
                True, [#(t.Colon, colon), ..] ->
                  Error(InvalidCidReference(#(colon.1, colon.1)))
                True, _ -> {
                  let span = #(span.0, version_at.1)
                  Ok(#(#(ir.Reference(ir.Version(label, version)), span), rest))
                }
              }
            }
            [#(t.Colon, colon), ..] ->
              Error(InvalidReleaseVersion(#(colon.1, colon.1)))
            _ -> {
              let span = #(span.0, at.1)
              Ok(#(#(ir.Reference(ir.Package(label)), span), rest))
            }
          }
        }
        _ -> fail(rest, "a package name after `@`")
      }
    t.Import ->
      case rest {
        [#(t.String(value), at), ..rest] -> {
          let span = #(span.0, at.1)
          Ok(#(#(ir.Reference(ir.Relative(value)), span), rest))
        }
        _ -> Error(InvalidImportPath(next_span(rest, #(span.1, span.1))))
      }
    t.UnexpectedGrapheme(raw) ->
      Error(InvalidCharacter(string.slice(raw, 0, 1), span))
    t.UnterminatedString(_) -> Error(UnterminatedStringLiteral(span))
    t.InvalidEscape(raw) ->
      Error(InvalidEscapeSequence(string.slice(raw, 1, 1), span))
    _ -> Error(UnexpectedToken(token, span))
  })

  after_expression(exp, rest)
}

fn after_expression(exp, rest) {
  case rest {
    [#(t.LeftParen, _start), ..rest] -> {
      use #(arg, rest) <- try(expression(rest))
      use #(args, _end, rest) <- try(do_args(rest, [arg]))
      let args = list.reverse(args)
      let exp =
        list.fold(args, exp, fn(acc, arg) {
          let #(_, #(start, _)) = acc
          let #(_, #(_, end)) = arg
          #(ir.Apply(acc, arg), #(start, end + 1))
        })
      after_expression(exp, rest)
    }
    [#(t.Dot, dot), #(t.Name(label), name), ..rest] -> {
      // The select covers `.field`, dot included, as it always has.
      let select = #(ir.Select(label), #(dot.0, name.1))
      let #(_value, #(start, _)) = exp
      let span = #(start, name.1)
      after_expression(#(ir.Apply(select, exp), span), rest)
    }
    _ -> Ok(#(exp, rest))
  }
}

fn do_args(tokens: List(#(t.Token, Span)), acc) {
  case tokens {
    [#(t.RightParen, close), ..rest] -> Ok(#(acc, close.1, rest))
    [#(t.Comma, _), ..rest] -> {
      use #(arg, rest) <- try(expression(rest))
      do_args(rest, [arg, ..acc])
    }
    _ -> fail(tokens, "`,` or `)` after an argument")
  }
}

// The shared raise site: the grammar knows what it expected, so the reason
// carries the expectation as data instead of blaming the token found there.
fn fail(tokens, expected: String) {
  case tokens {
    [] -> Error(UnexpectEnd)
    [#(tok, span), ..] -> Error(Expected(expected, tok, span))
  }
}

// Add `me` to the front of a failure's stack of open constructs: the stack is
// in opening order, so the construct added last (the outermost) is named
// first. A failure that already carries a stack is flattened into it rather
// than nested.
fn open_wrap(me: Open, reason: Reason) -> Reason {
  case reason {
    InsideOpen(open:, inside:) -> InsideOpen([me, ..open], inside)
    _ -> InsideOpen([me], reason)
  }
}

// Wrap a child parse's failure with the construct the child failed inside.
fn open_child(me: Open, result: Result(a, Reason)) -> Result(a, Reason) {
  case result {
    Ok(value) -> Ok(value)
    Error(reason) -> Error(open_wrap(me, reason))
  }
}

// Where the next token sits, or `fallback` when the input has run out.
fn next_span(rest, fallback: Span) -> Span {
  case rest {
    [#(_, at), ..] -> at
    [] -> fallback
  }
}

// Reject an integer literal the target can't represent exactly. On Erlang
// every integer is exact so this always succeeds; on JavaScript `int.parse`
// has already rounded an out-of-range literal to the nearest double, so we
// fail loudly instead of keeping the corrupted value.
fn in_range(value: Int, raw: String, span: Span) -> Result(Int, Reason) {
  case integer.is_safe(value) {
    True -> Ok(value)
    False -> Error(IntegerLiteralOutOfRange(raw, span))
  }
}

// this supports trailing comma
fn do_list(tokens: List(#(t.Token, Span)), opener: Span, from: Span, acc) {
  let me = Open(kind: "list", opener: "[", span: opener)
  case tokens {
    [] -> Error(UnclosedBracket("list", "[", opener))
    [#(t.RightSquare, close), ..rest] -> {
      let span = #(opener.0, close.1)
      Ok(#(build_list(acc, #(ir.Tail, span)), rest))
    }
    _ -> {
      use #(item, rest) <- try(open_child(me, expression(tokens)))
      let acc = [#(from, item), ..acc]
      case rest {
        [#(t.Comma, _), #(t.DotDot, _), ..rest] -> {
          use #(tail, rest) <- try(open_child(me, expression(rest)))
          use #(#(token, at), rest) <- try(open_child(me, pop(rest)))
          case token {
            t.RightSquare -> Ok(#(build_list(acc, tail), rest))
            _ -> Error(open_wrap(me, UnexpectedToken(token, at)))
          }
        }
        [#(t.Comma, comma), ..rest] -> do_list(rest, opener, comma, acc)

        [#(t.RightSquare, close), ..rest] ->
          Ok(#(build_list(acc, #(ir.Tail, close)), rest))
        [#(tok, at), ..] -> Error(open_wrap(me, UnexpectedToken(tok, at)))
        [] -> Error(UnclosedBracket("list", "[", opener))
      }
    }
  }
}

pub fn build_list(reversed, acc) {
  case reversed {
    [#(from, item), ..rest] -> {
      let #(_, #(_, c)) = acc
      let #(_, #(_, b)) = item

      build_list(rest, #(
        ir.Apply(#(ir.Apply(#(ir.Cons, from), item), #(from.0, b)), acc),
        #(from.0, c),
      ))
    }
    [] -> acc
  }
}

// `opener` is the `{` that must be closed, `from` is the separator (`{` or `,`)
// that introduced the field currently being read.
fn do_record(tokens: List(#(t.Token, Span)), opener: Span, from: Span, acc) {
  let me = Open(kind: "record", opener: "{", span: opener)
  case tokens {
    [] -> Error(UnclosedBracket("record", "{", opener))
    [#(token, at), ..rest] ->
      case token {
        t.RightBrace ->
          // in the empty case the finishing span covers the whole record `{}`
          // in the field case the finishing span covers only the closing `}`
          case acc {
            [] -> Ok(#(#(ir.Empty, #(opener.0, at.1)), rest))
            _ -> Ok(#(build_record(acc, #(ir.Empty, at)), rest))
          }
        t.Name(label) ->
          case rest {
            [] -> Error(UnclosedBracket("record", "{", opener))
            [#(separator, sep), ..after] ->
              case separator {
                t.Colon -> {
                  use #(value, rest) <- try(open_child(me, expression(after)))
                  let acc = [#(#(from.0, sep.1), label, value), ..acc]

                  case rest {
                    [#(t.Comma, comma), ..more] ->
                      do_record(more, opener, comma, acc)

                    [#(t.RightBrace, close), ..more] ->
                      Ok(#(build_record(acc, #(ir.Empty, close)), more))
                    [] -> Error(UnclosedBracket("record", "{", opener))
                    [#(bad, bad_at), ..] ->
                      Error(open_wrap(me, UnexpectedToken(bad, bad_at)))
                  }
                }
                t.Comma -> {
                  let acc = [
                    #(#(from.0, at.1), label, #(ir.Variable(label), at)),
                    ..acc
                  ]
                  do_record(after, opener, sep, acc)
                }
                t.RightBrace -> {
                  let acc = [
                    #(#(from.0, at.1), label, #(ir.Variable(label), at)),
                    ..acc
                  ]
                  Ok(#(build_record(acc, #(ir.Empty, sep)), after))
                }
                _ -> Error(open_wrap(me, UnexpectedToken(separator, sep)))
              }
          }
        t.DotDot if acc == [] -> Error(open_wrap(me, UnexpectedToken(token, at)))
        t.DotDot -> {
          use #(value, rest) <- try(open_child(me, expression(rest)))
          use #(#(closer, close_at), rest) <- try(open_child(me, pop(rest)))
          use rest <- try(case closer {
            // could include right brace in the tail for editing
            t.RightBrace -> Ok(rest)
            _ -> Error(open_wrap(me, UnexpectedToken(closer, close_at)))
          })
          Ok(#(build_overwrite(acc, value), rest))
        }
        _ -> Error(open_wrap(me, UnexpectedToken(token, at)))
      }
  }
}

pub fn build_record(reversed, acc) {
  case reversed {
    [#(span, label, item), ..rest] -> {
      let #(_, #(_, c)) = acc
      let #(_, #(_, b)) = item
      let #(a, _) = span

      build_record(rest, #(
        ir.Apply(#(ir.Apply(#(ir.Extend(label), span), item), #(a, b)), acc),
        #(a, c),
      ))
    }
    [] -> acc
  }
}

pub fn build_overwrite(reversed, acc) {
  case reversed {
    [#(span, label, item), ..rest] -> {
      let #(_, #(_, c)) = acc
      let #(_, #(_, b)) = item
      let #(a, _) = span

      build_overwrite(rest, #(
        ir.Apply(#(ir.Apply(#(ir.Overwrite(label), span), item), #(a, b)), acc),
        #(a, c),
      ))
    }
    [] -> acc
  }
}

fn clauses(tokens, opener) {
  use #(clauses, tail, rest) <- try(do_clauses(tokens, opener, []))
  let #(_, #(_, end)) = tail
  let exp =
    list.fold(clauses, tail, fn(exp, clause) {
      let #(from, label, cspan, branch) = clause
      let case_ = #(ir.Case(label), cspan)
      let #(_, #(_, branch_end)) = branch
      let inner = #(ir.Apply(case_, branch), #(cspan.0, branch_end))
      let #(_, #(_, final)) = tail
      #(ir.Apply(inner, exp), #(from.0, final))
    })
  Ok(#(exp, end, rest))
}

fn do_clauses(tokens: List(#(t.Token, Span)), from: Span, acc) {
  use #(#(token, at), rest) <- try(pop(tokens))
  case token {
    t.RightBrace -> Ok(#(acc, #(ir.NoCases, #(from.0, at.1)), rest))
    t.Uppername(label) -> {
      use #(branch, rest) <- try(expression(rest))
      let acc = [#(from, label, at, branch), ..acc]
      case rest {
        [#(_, last), ..] -> do_clauses(rest, last, acc)
        [] -> Error(UnexpectEnd)
      }
    }
    // Open function is parens that are treated as a call to the line above
    // uppername can never be a tag expression because return from Tag is not another fn
    t.Bar -> {
      use #(#(otherwise, span), rest) <- try(expression(rest))
      case rest {
        [#(t.RightBrace, _), ..rest] -> Ok(#(acc, #(otherwise, span), rest))
        _ -> fail(rest, "`}` to close the match clauses")
      }
    }
    _ -> Error(UnexpectedToken(token, at))
  }
}

fn pop(tokens) {
  case tokens {
    [t, ..rest] -> Ok(#(t, rest))
    [] -> Error(UnexpectEnd)
  }
}
