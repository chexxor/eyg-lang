import eyg/ir/integer
import eyg/ir/tree as ir
import eyg/parser/block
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
  // Raised when an `extern` declaration is malformed: the keyword must be
  // followed by a name, a `:`, and a type ascription.
  InvalidExternDeclaration(span: Span)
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
  // Raised when a `"""` block is opened but not followed by a line terminator
  BlockMissingNewline(span: Span)
  // Raised when a line of a `"""` block is less indented than the closing `"""`
  BlockIndentation(line: String, span: Span)
  // Raised when a `[` or `{` is never closed. `span` is the opener, not the
  // point where input ran out, so the caret can show what was left open.
  UnclosedBracket(kind: String, opener: String, span: Span)
  // Raised when the parse failed while constructs were still open. `open`
  // lists every construct still open at the point of failure, in the order
  // they were opened; `inside` is the failure itself, which names the
  // innermost problem. The renderer says the inner failure first and names
  // every open construct with its position.
  InsideOpen(open: List(Open), inside: Reason)
  // Raised when an operator declared `infix` (non-associative) is followed by
  // another operator of the same precedence: `a op b op c`. `op` is the
  // non-associative operator, `next_op` the one that cannot follow it,
  // `precedence` their shared level, and `span` points at `next_op`.
  InfixChain(op: String, next_op: String, precedence: Int, span: Span)
}

pub type Span =
  #(Int, Int)

/// A construct the parser has entered and not left. `kind` names it in the
/// reader's vocabulary (`"list"`, `"record"`, ...), `opener` is the token that
/// opened it, and `span` is the opener's span, so the report can point at it.
pub type Open {
  Open(kind: String, opener: String, span: Span)
}

/// How a declared infix operator groups with another operator of the same
/// precedence: `infix` (non-associative) refuses a same-precedence successor,
/// `infixl` groups to the left, `infixr` groups to the right.
pub type Assoc {
  NonAssoc
  Left
  Right
}

/// A declared infix operator: the name written between the operands, the
/// strength it binds at (higher binds tighter), and how it groups. The parser
/// keeps them newest-first, so a later declaration shadows an earlier one.
pub type Infix {
  Infix(name: String, precedence: Int, assoc: Assoc)
}

pub type Match =
  #(#(String, Span), Option(#(Span, #(String, Span))))

pub type Pattern {
  Assign(String)
  Destructure(List(Match))
}

/// One `extern` declaration of a block: the name it declares, the ascription
/// text (whitespace-normalised, so two spellings of one ascription share it),
/// and the span of the `extern` keyword.
pub type Declaration {
  Declaration(name: String, type_: String, span: Span)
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

pub fn block(tokens, ops: List(Infix)) {
  use #(exp, rest, _declarations) <- try(block_with_declarations(tokens, ops))
  Ok(#(exp, rest))
}

/// Like `block`, but also returns the `extern` declarations the block
/// contains, in source order.
pub fn block_with_declarations(tokens, ops: List(Infix)) {
  use #(exp, rest, declarations) <- try(do_block(tokens, ops, []))
  Ok(#(exp, rest, list.reverse(declarations)))
}

fn do_block(tokens, ops: List(Infix), declarations: List(Declaration)) {
  use #(#(token, span), rest) <- try(pop(tokens))
  case token {
    t.Let -> {
      use #(pattern, declared, rest) <- try(let_head(rest))
      use rest <- try(consume_equals(rest))
      use #(value, rest) <- try(expression(rest, ops, 0))
      // A declaration is in scope for the body, not for its own value: the
      // name is not an operand of itself.
      let ops = extend_ops(ops, declared)
      case do_block(rest, ops, declarations) {
        Ok(#(then, rest, declarations)) -> {
          let #(_, #(_start, end)) = then
          let span = #(span.0, end)
          let exp = case pattern {
            Assign(label) -> #(ir.Let(label, value, then), span)
            Destructure(matches) -> #(
              ir.Let("$", value, destructured(matches, then)),
              span,
            )
          }
          Ok(#(exp, rest, declarations))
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
          Ok(#(exp, rest, declarations))
        }
        Error(other) -> Error(other)
      }
    }
    // `extern <name> : <type>` declares a named dependency without saying
    // where its implementation comes from. It desugars to a Vacant binding:
    // the name is in scope for the whole block, and evaluating it unfilled is
    // the undefined-symbol condition (PROPOSAL.md §2). The ascription is
    // recorded in the declaration table, not in the binding's value.
    t.Extern -> {
      use #(#(name, at, type_), rest) <- try(extern_head(rest, span))
      let declaration = Declaration(name: name, type_: type_, span: span)
      case do_block(rest, ops, [declaration, ..declarations]) {
        Ok(#(then, rest, declarations)) -> {
          let #(_, #(_start, end)) = then
          let span = #(span.0, end)
          let exp = #(ir.Let(name, #(ir.Vacant, at), then), span)
          Ok(#(exp, rest, declarations))
        }
        Error(UnexpectEnd) -> {
          let span = #(span.0, span.0)
          let then = #(ir.Vacant, #(0, 0))
          let exp = #(ir.Let(name, #(ir.Vacant, at), then), span)
          Ok(#(exp, [], [declaration, ..declarations]))
        }
        Error(other) -> Error(other)
      }
    }
    _ -> {
      use #(exp, rest) <- try(expression(tokens, ops, 0))
      Ok(#(exp, rest, declarations))
    }
  }
}

/// The name, its span, and the ascription of an `extern` declaration, after
/// the keyword: `extern <name> : <type>`.
fn extern_head(tokens, extern_span) {
  case pop(tokens) {
    Error(_) -> Error(InvalidExternDeclaration(extern_span))
    Ok(#(#(t.Name(name), at), rest)) ->
      case rest {
        [#(t.Colon, _), ..rest] -> {
          use #(type_, rest) <- try(ascription(rest, extern_span))
          Ok(#(#(name, at, type_), rest))
        }
        [#(other, at), ..] ->
          Error(Expected("a `:` after the extern name", other, at))
        [] -> Error(InvalidExternDeclaration(extern_span))
      }
    Ok(#(#(_, at), _)) -> Error(InvalidExternDeclaration(at))
  }
}

/// The type ascription of an extern declaration, in the minimal grammar
/// `name | ( ascription )`, with `->` chains kept: `(Unit) -> String`.
/// The text is recorded with whitespace normalised around the arrows, so two
/// spellings of one ascription share one identity.
fn ascription(tokens, extern_span) {
  use #(first, rest) <- try(ascription_simple(tokens, extern_span))
  ascription_chain(rest, [first], extern_span)
}

fn ascription_chain(tokens, parts: List(String), extern_span) {
  case tokens {
    [#(t.RightArrow, _), ..rest] -> {
      use #(part, rest) <- try(ascription_simple(rest, extern_span))
      ascription_chain(rest, [part, ..parts], extern_span)
    }
    _ -> Ok(#(parts |> list.reverse |> string.join(" -> "), tokens))
  }
}

fn ascription_simple(tokens, extern_span) {
  case pop(tokens) {
    Error(_) -> Error(InvalidExternDeclaration(extern_span))
    Ok(#(#(t.Name(name), _), rest)) -> Ok(#(name, rest))
    // Type names read uppercase: `Unit`, `String`, `Integer`.
    Ok(#(#(t.Uppername(name), _), rest)) -> Ok(#(name, rest))
    Ok(#(#(t.LeftParen, _), rest)) ->
      case rest {
        [#(t.RightParen, _), ..rest] -> Ok(#("()", rest))
        _ -> {
          use #(inner, rest) <- try(ascription(rest, extern_span))
          case rest {
            [#(t.RightParen, _), ..rest] -> Ok(#("(" <> inner <> ")", rest))
            [#(_, at), ..] -> Error(InvalidExternDeclaration(at))
            [] -> Error(InvalidExternDeclaration(extern_span))
          }
        }
      }
    Ok(#(#(_, at), _)) -> Error(InvalidExternDeclaration(at))
  }
}

pub fn expression(tokens, ops: List(Infix), min_prec: Int) {
  use #(#(token, span), rest) <- try(pop(tokens))

  use #(exp, rest) <- try(case token {
    t.Todo -> Ok(#(#(ir.Vacant, span), rest))
    t.Name(label) -> Ok(#(#(ir.Variable(label), span), rest))
    t.Let -> {
      use #(pattern, declared, rest) <- try(let_head(rest))
      use rest <- try(consume_equals(rest))
      use #(value, rest) <- try(expression(rest, ops, 0))
      // A declaration is in scope for the body, not for its own value: the
      // name is not an operand of itself.
      let ops = extend_ops(ops, declared)
      use #(then, rest) <- try(expression(rest, ops, min_prec))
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
    // `extern <name> : <type>` desugars to a Vacant binding exactly as the
    // block rule does (PROPOSAL.md §2); the ascription is carried by the
    // block's declaration table, not by this binding.
    t.Extern -> {
      use #(#(name, at, _type), rest) <- try(extern_head(rest, span))
      use #(then, rest) <- try(expression(rest, ops, min_prec))
      let #(_, #(_start, end)) = then
      let span = #(span.0, end)
      Ok(#(#(ir.Let(name, #(ir.Vacant, at), then), span), rest))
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
        expression(rest, ops, 0),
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
    // A `"""` block is the same IR node as an ordinary string: the layout and
    // escape rules run here and produce one plain value.
    t.StringBlock(raw, _) -> {
      // The offsets block.value reports are bytes into the text between the
      // delimiters; the opening delimiter itself spans span.0 .. span.0 + 3.
      let base = span.0 + 3
      case block.value(raw) {
        Ok(value) -> Ok(#(#(ir.String(value), span), rest))
        Error(block.MissingNewline) ->
          Error(BlockMissingNewline(#(span.0, base)))
        Error(block.UnderIndented(line, offset)) ->
          Error(
            BlockIndentation(line, #(
              base + offset,
              base + offset + string.byte_size(line),
            )),
          )
        Error(block.BadEscape(char, offset)) ->
          Error(
            InvalidEscapeSequence(char, #(
              base + offset,
              base + offset + 1 + string.byte_size(char),
            )),
          )
        Error(block.Unterminated) -> Error(UnterminatedStringLiteral(span))
      }
    }
    t.LeftSquare -> do_list(rest, span, span, [], ops)
    t.LeftBrace -> do_record(rest, span, span, [], ops)
    t.Uppername(label) -> Ok(#(#(ir.Tag(label), span), rest))
    t.Match -> {
      case rest {
        [#(t.LeftBrace, brace), ..rest] -> {
          use #(exp, _, rest) <- try(open_child(
            Open(kind: "match clauses", opener: "{", span: brace),
            clauses(rest, span, ops),
          ))
          Ok(#(exp, rest))
        }
        _ -> {
          use #(subject, rest) <- try(expression(rest, ops, 0))
          case rest {
            [#(t.LeftBrace, inner), ..rest] -> {
              use #(exp, end, rest) <- try(open_child(
                Open(kind: "match clauses", opener: "{", span: inner),
                clauses(rest, inner, ops),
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

  after_expression(exp, rest, ops, min_prec)
}

fn after_expression(exp, rest, ops, min_prec) {
  case rest {
    [#(t.LeftParen, _start), ..rest] -> {
      use #(arg, rest) <- try(expression(rest, ops, 0))
      use #(args, _end, rest) <- try(do_args(rest, [arg], ops))
      let args = list.reverse(args)
      let exp =
        list.fold(args, exp, fn(acc, arg) {
          let #(_, #(start, _)) = acc
          let #(_, #(_, end)) = arg
          #(ir.Apply(acc, arg), #(start, end + 1))
        })
      after_expression(exp, rest, ops, min_prec)
    }
    [#(t.Dot, dot), #(t.Name(label), name), ..rest] -> {
      // The select covers `.field`, dot included, as it always has.
      let select = #(ir.Select(label), #(dot.0, name.1))
      let #(_value, #(start, _)) = exp
      let span = #(start, name.1)
      after_expression(#(ir.Apply(select, exp), span), rest, ops, min_prec)
    }
    // An operator between operands: a `Name` that a declaration made an
    // operator, at a precedence the current level admits, and not the head of
    // a prefix application - EYG has no parenthesised expressions, so `name(`
    // is the call spelling, never the infix one. Anything else - an
    // undeclared name, or an operator below the minimum - is not a
    // continuation: the operator name goes back to the caller untouched, so
    // the tail is named `more` and `rest` keeps pointing at the name.
    [#(t.Name(op), at), ..more] ->
      case more, find_infix(op, ops) {
        [#(t.LeftParen, _), ..], _ -> Ok(#(exp, rest))
        _, None -> Ok(#(exp, rest))
        _, Some(decl) if decl.precedence < min_prec -> Ok(#(exp, rest))
        _, Some(decl) -> infix_step(exp, op, at, decl, more, ops, min_prec)
      }
    _ -> Ok(#(exp, rest))
  }
}

// The continuation of an infix operator: parse the right operand, then apply.
// A left- or non-associative operator parses its right operand one level
// tighter, so a following operator of the same precedence lands on the left;
// a right-associative one parses it at the same level, so it lands on the
// right. The result is continued at the precedence the continuation was found
// in, so operators of different precedence nest by strength.
fn infix_step(exp, op: String, op_at: Span, decl: Infix, rest, ops, min_prec) {
  let right_min = case decl.assoc {
    Left -> decl.precedence + 1
    NonAssoc -> decl.precedence + 1
    Right -> decl.precedence
  }
  use #(right, rest) <- try(expression(rest, ops, right_min))
  use rest <- try(no_infix_chain(decl, op, rest, ops))
  let #(_, #(start, _)) = exp
  let #(_, #(_, end)) = right
  let func = #(ir.Variable(op), op_at)
  let inner = #(ir.Apply(func, exp), #(start, op_at.1))
  let app = #(ir.Apply(inner, right), #(start, end))
  after_expression(app, rest, ops, min_prec)
}

// A non-associative operator cannot be followed by another operator of its
// own precedence: `a op b op c` has no single grouping, so it is a parse
// error, in Agda's sense of the word. Different precedences nest as usual.
// A `name(` is a prefix application, not an operator, so it never chains.
fn no_infix_chain(decl: Infix, op: String, rest, ops) {
  case decl.assoc, rest {
    NonAssoc, [#(t.Name(next_op), at), ..more] ->
      case more, find_infix(next_op, ops) {
        [#(t.LeftParen, _), ..], _ -> Ok(rest)
        _, Some(next) if next.precedence == decl.precedence ->
          Error(InfixChain(op:, next_op:, precedence: decl.precedence, span: at))
        _, _ -> Ok(rest)
      }
    _, _ -> Ok(rest)
  }
}

fn find_infix(name: String, ops: List(Infix)) -> Option(Infix) {
  case list.find(ops, fn(decl) { decl.name == name }) {
    Ok(decl) -> Some(decl)
    Error(Nil) -> None
  }
}

fn extend_ops(ops: List(Infix), declared: Option(#(String, Int, Assoc))) {
  case declared {
    Some(#(name, precedence, assoc)) -> [
      Infix(name:, precedence:, assoc:),
      ..ops
    ]
    None -> ops
  }
}

// The head of a `let` binding, after the `let` token: either a declaration -
// `infix`/`infixl`/`infixr` followed by a precedence, which names the
// operator and extends the environment for the body - or an ordinary pattern.
// The modifier words are recognised contextually: `let infix = 5` binds a
// name reading `infix`, because what follows it is `=`, not a precedence.
fn let_head(
  tokens,
) -> Result(
  #(Pattern, Option(#(String, Int, Assoc)), List(#(t.Token, Span))),
  Reason,
) {
  case infix_shape(tokens) {
    Some(#(raw, prec_at, assoc, after)) -> {
      use #(name, after) <- try(case after {
        [#(t.Name(name), _), ..rest] -> Ok(#(name, rest))
        [] -> Error(UnexpectEnd)
        [#(tok, at), ..] ->
          Error(Expected("an operator name after the precedence", tok, at))
      })
      use precedence <- try(case int.parse(raw) {
        Ok(precedence) -> Ok(precedence)
        Error(_) ->
          Error(Expected(
            "a precedence the target can represent",
            t.Integer(raw),
            prec_at,
          ))
      })
      Ok(#(Assign(name), Some(#(name, precedence, assoc)), after))
    }
    None -> {
      use #(pattern, rest) <- try(one_pattern(tokens))
      Ok(#(pattern, None, rest))
    }
  }
}

/// The unmistakable start of a declaration: one of the three modifier words
/// followed by an integer. Returns the precedence as written, its span, the
/// associativity the word declares, and the tokens after the integer.
fn infix_shape(tokens) {
  case tokens {
    [#(t.Name("infix"), _), #(t.Integer(raw), at), ..after] ->
      Some(#(raw, at, NonAssoc, after))
    [#(t.Name("infixl"), _), #(t.Integer(raw), at), ..after] ->
      Some(#(raw, at, Left, after))
    [#(t.Name("infixr"), _), #(t.Integer(raw), at), ..after] ->
      Some(#(raw, at, Right, after))
    _ -> None
  }
}

fn consume_equals(tokens) {
  case tokens {
    [#(t.Equal, _), ..rest] -> Ok(rest)
    [#(_, at), ..] -> Error(MissingEquals(at))
    [] -> Error(UnexpectEnd)
  }
}

fn do_args(tokens: List(#(t.Token, Span)), acc, ops: List(Infix)) {
  case tokens {
    [#(t.RightParen, close), ..rest] -> Ok(#(acc, close.1, rest))
    [#(t.Comma, _), ..rest] -> {
      use #(arg, rest) <- try(expression(rest, ops, 0))
      do_args(rest, [arg, ..acc], ops)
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
fn do_list(
  tokens: List(#(t.Token, Span)),
  opener: Span,
  from: Span,
  acc,
  ops: List(Infix),
) {
  let me = Open(kind: "list", opener: "[", span: opener)
  case tokens {
    [] -> Error(UnclosedBracket("list", "[", opener))
    [#(t.RightSquare, close), ..rest] -> {
      let span = #(opener.0, close.1)
      Ok(#(build_list(acc, #(ir.Tail, span)), rest))
    }
    _ -> {
      use #(item, rest) <- try(open_child(me, expression(tokens, ops, 0)))
      let acc = [#(from, item), ..acc]
      case rest {
        [#(t.Comma, _), #(t.DotDot, _), ..rest] -> {
          use #(tail, rest) <- try(open_child(me, expression(rest, ops, 0)))
          use #(#(token, at), rest) <- try(open_child(me, pop(rest)))
          case token {
            t.RightSquare -> Ok(#(build_list(acc, tail), rest))
            _ -> Error(open_wrap(me, UnexpectedToken(token, at)))
          }
        }
        [#(t.Comma, comma), ..rest] -> do_list(rest, opener, comma, acc, ops)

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
fn do_record(
  tokens: List(#(t.Token, Span)),
  opener: Span,
  from: Span,
  acc,
  ops: List(Infix),
) {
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
                  use #(value, rest) <- try(open_child(
                    me,
                    expression(after, ops, 0),
                  ))
                  let acc = [#(#(from.0, sep.1), label, value), ..acc]

                  case rest {
                    [#(t.Comma, comma), ..more] ->
                      do_record(more, opener, comma, acc, ops)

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
                  do_record(after, opener, sep, acc, ops)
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
          use #(value, rest) <- try(open_child(me, expression(rest, ops, 0)))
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

fn clauses(tokens, opener, ops: List(Infix)) {
  use #(clauses, tail, rest) <- try(do_clauses(tokens, opener, [], ops))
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

fn do_clauses(
  tokens: List(#(t.Token, Span)),
  from: Span,
  acc,
  ops: List(Infix),
) {
  use #(#(token, at), rest) <- try(pop(tokens))
  case token {
    t.RightBrace -> Ok(#(acc, #(ir.NoCases, #(from.0, at.1)), rest))
    t.Uppername(label) -> {
      use #(branch, rest) <- try(expression(rest, ops, 0))
      let acc = [#(from, label, at, branch), ..acc]
      case rest {
        [#(_, last), ..] -> do_clauses(rest, last, acc, ops)
        [] -> Error(UnexpectEnd)
      }
    }
    // Open function is parens that are treated as a call to the line above
    // uppername can never be a tag expression because return from Tag is not another fn
    t.Bar -> {
      use #(#(otherwise, span), rest) <- try(expression(rest, ops, 0))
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
