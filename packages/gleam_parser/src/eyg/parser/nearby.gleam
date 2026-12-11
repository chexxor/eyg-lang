//// Near-miss names at parse time: which keywords a bare name could have been.
////
//// The parser twin of the checker's `inference/levels_j/nearby.gleam`: the
//// same ranking - one edit away, or two when the shorter name is longer than
//// five characters, nearest first, capped - but over the keyword table instead
//// of the names in scope. The two cannot share one module: the checker cannot
//// be a dependency of the parser, and the keyword table belongs to the lexer.
////
//// A wrong suggestion is worse than none, so the bar is high: below it there
//// is no candidate, and the report stays silent rather than guess.

import gleam/int
import gleam/list
import gleam/order
import gleam/string

/// The edit distance between two names: the fewest insertions, deletions and
/// substitutions that turn one into the other. Characters, not bytes.
pub fn distance(a: String, b: String) -> Int {
  let a = string.to_graphemes(a)
  let b = string.to_graphemes(b)
  case a, b {
    [], [] -> 0
    [], _ -> list.length(b)
    _, [] -> list.length(a)
    [ga, ..a_rest], b_graphemes -> {
      // Row 0 is the distance from the empty prefix of `a`: j deletions.
      let row0 = range_up_to(list.length(b_graphemes))
      let row1 = row_step(row0, ga, b_graphemes)
      let final_row =
        list.fold(a_rest, row1, fn(prev, g) { row_step(prev, g, b_graphemes) })
      case list.last(final_row) {
        Ok(d) -> d
        Error(_) -> 0
      }
    }
  }
}

// [0, 1, ..., n].
fn range_up_to(n: Int) -> List(Int) {
  case n > 0 {
    True -> [0, ..list.map(range_up_to(n - 1), fn(i) { i + 1 })]
    False -> [0]
  }
}

/// The keywords that could have been `name`, nearest first and then
/// alphabetically, at most `limit` of them. A name is never a candidate of
/// itself (distance 0 is filtered out).
pub fn nearby(
  name: String,
  candidates: List(String),
  limit: Int,
) -> List(String) {
  candidates
  |> list.map(fn(candidate) { #(distance(name, candidate), candidate) })
  |> list.filter(fn(pair) {
    let #(d, candidate) = pair
    d >= 1 && d <= threshold(name, candidate)
  })
  |> list.sort(fn(x, y) {
    let #(dx, nx) = x
    let #(dy, ny) = y
    case int.compare(dx, with: dy) {
      order.Eq -> string.compare(nx, ny)
      ordering -> ordering
    }
  })
  |> list.take(limit)
  |> list.map(fn(pair) { pair.1 })
}

// One edit for short names, two for longer ones: `perfom` is one edit from
// `perform`, and a name this short has fewer ways to be wrong.
fn threshold(a: String, b: String) -> Int {
  let shortest = int.min(string.length(a), string.length(b))
  case shortest > 5 {
    True -> 2
    False -> 1
  }
}

/// One DP row: the previous row, the grapheme of the prefix of `a` just
/// extended, and the graphemes of `b`.
fn row_step(prev: List(Int), ga: String, b: List(String)) -> List(Int) {
  case prev {
    [p0, ..prev_rest] -> {
      let first = p0 + 1
      go(prev_rest, b, first, p0, [first], ga)
    }
    [] -> []
  }
}

// `prev_rest` is prev[j..], `b_rest` is b[j-1..], `new_prev` is new[j-1],
// `prev_left` is prev[j-1], `acc` is the new row reversed so far.
fn go(
  prev_rest: List(Int),
  b_rest: List(String),
  new_prev: Int,
  prev_left: Int,
  acc: List(Int),
  ga: String,
) -> List(Int) {
  case prev_rest, b_rest {
    [], [] -> list.reverse(acc)
    [p, ..more_prev], [g, ..more_b] -> {
      let cost = case g == ga {
        True -> 0
        False -> 1
      }
      let value = int.min(int.min(p + 1, new_prev + 1), prev_left + cost)
      go(more_prev, more_b, value, p, [value, ..acc], ga)
    }
    [], _ -> list.reverse(acc)
    [_, ..], [] -> list.reverse(acc)
  }
}
