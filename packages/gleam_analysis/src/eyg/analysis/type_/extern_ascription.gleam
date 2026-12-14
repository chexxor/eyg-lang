import eyg/analysis/type_/binding.{type Mono}
import eyg/analysis/type_/isomorphic as t
import gleam/list
import gleam/result.{try}
import gleam/string

/// What an extern ascription can fail to say: a type name the checker does
/// not know, or text that is not the minimal grammar at all.
pub type Fault {
  UnknownType(name: String)
  Unexpected(text: String)
}

/// Parse an extern ascription into the closed type it declares.
///
/// The grammar is the parser's minimal one (`name | ( ascription )`, with
/// `->` chains), already whitespace-normalised by Change A; this reads the
/// text the checker has, not tokens the parser holds - the parser is only a
/// dev dependency of this package, so the grammar is re-read here in full.
///
/// Supported names: `Unit`, `String`, `Integer`, `Int`, `Binary`, `Never`,
/// and the empty group `()`. A name the checker does not know is a fault,
/// not a guess: the caller then cannot constrain the binding with it, and
/// the declaration keeps the ordinary Vacant verdict.
pub fn parse(text: String) -> Result(Mono, Fault) {
  case tokenize(text) {
    [] -> Error(Unexpected(text))
    tokens ->
      case ascription(tokens) {
        Ok(#(type_, [])) -> Ok(type_)
        Ok(#(_, _rest)) -> Error(Unexpected(text))
        Error(fault) -> Error(fault)
      }
  }
}

fn tokenize(text: String) -> List(String) {
  go(string.to_graphemes(text), [])
}

fn go(graphemes: List(String), acc: List(String)) -> List(String) {
  case graphemes {
    [] -> list.reverse(acc)
    [g, ..rest] ->
      case g {
        "(" -> go(rest, list.prepend(acc, "("))
        ")" -> go(rest, list.prepend(acc, ")"))
        " " -> go(rest, acc)
        "-" ->
          case rest {
            [">", ..more] -> go(more, list.prepend(acc, "->"))
            _ -> {
              let #(word, rest) = word_go(graphemes)
              go(rest, list.prepend(acc, word))
            }
          }
        _ -> {
          let #(word, rest) = word_go(graphemes)
          go(rest, list.prepend(acc, word))
        }
      }
  }
}

fn word_go(graphemes: List(String)) -> #(String, List(String)) {
  case graphemes {
    [g, ..rest] if g != " " && g != "(" && g != ")" && g != "-" && g != ">" -> {
      let #(word, rest) = word_go(rest)
      #(g <> word, rest)
    }
    _ -> #("", graphemes)
  }
}

/// `ascription := part ('->' part)*`, right-associated: `A -> B -> C` is
/// `A -> (B -> C)`. One part is the part.
fn ascription(tokens: List(String)) -> Result(#(Mono, List(String)), Fault) {
  use #(first, tokens) <- try(part(tokens))
  chain(tokens, first)
}

fn chain(
  tokens: List(String),
  first: Mono,
) -> Result(#(Mono, List(String)), Fault) {
  case tokens {
    ["->", ..rest] -> {
      use #(next, rest) <- try(part(rest))
      use #(tail, rest) <- try(chain(rest, next))
      Ok(#(t.Fun(first, t.Empty, tail), rest))
    }
    _ -> Ok(#(first, tokens))
  }
}

/// `part := '(' ascription ')' | '()' | name`
fn part(tokens: List(String)) -> Result(#(Mono, List(String)), Fault) {
  case tokens {
    ["(", ")", ..rest] -> Ok(#(t.unit, rest))
    ["(", ..rest] -> {
      use #(inner, rest) <- try(ascription(rest))
      case rest {
        [")", ..rest] -> Ok(#(inner, rest))
        _ -> Error(Unexpected(text: "unbalanced '('"))
      }
    }
    ["->", ..] -> Error(Unexpected(text: "expected a type name"))
    [")", ..] -> Error(Unexpected(text: "unexpected ')'"))
    [name, ..rest] -> {
      use type_ <- try(named(name))
      Ok(#(type_, rest))
    }
    [] -> Error(Unexpected(text: "expected a type name"))
  }
}

fn named(name: String) -> Result(Mono, Fault) {
  case name {
    "Unit" -> Ok(t.unit)
    "String" -> Ok(t.String)
    "Integer" -> Ok(t.Integer)
    "Int" -> Ok(t.Integer)
    "Binary" -> Ok(t.Binary)
    "Never" -> Ok(t.Never)
    _ -> Error(UnknownType(name: name))
  }
}
