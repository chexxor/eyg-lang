import eyg/parser/nearby
import eyg/parser/token
import gleeunit/should

pub fn distance_counts_edits_test() {
  nearby.distance("perfom", "perform") |> should.equal(1)
  nearby.distance("count", "counnt") |> should.equal(1)
  nearby.distance("log", "let") |> should.equal(2)
  nearby.distance("", "abc") |> should.equal(3)
  nearby.distance("abc", "abc") |> should.equal(0)
}

pub fn keyword_candidate_for_a_mistyped_perform_test() {
  nearby.nearby("perfom", token.keywords(), 3) |> should.equal(["perform"])
}

pub fn short_names_stay_silent_below_one_edit_test() {
  // `log` is two edits from `let`; a short name gets one edit, so no candidate.
  nearby.nearby("log", token.keywords(), 3) |> should.equal([])
  nearby.nearby("zzzz", token.keywords(), 3) |> should.equal([])
}

pub fn long_names_get_two_edits_test() {
  // `perfrom` is two edits from `perform`; the shorter name is longer than
  // five characters, so two edits are allowed.
  nearby.nearby("perfrom", token.keywords(), 3) |> should.equal(["perform"])
  // The same distance over a short name is silent: `ab` is two edits from `cd`.
  nearby.nearby("ab", ["cd"], 3) |> should.equal([])
}

pub fn candidates_rank_nearest_first_then_alphabetically_test() {
  // All three are one edit from `count`; `cnt` is two edits away and the
  // shorter name is short, so it stays below the bar and is never offered.
  nearby.nearby("count", ["counnt", "cnt", "countt"], 3)
  |> should.equal(["counnt", "countt"])
  nearby.nearby("count", ["cont", "counnt", "countt"], 3)
  |> should.equal(["cont", "counnt", "countt"])
}

pub fn the_cap_holds_test() {
  nearby.nearby("count", ["cont", "counnt", "countt"], 2)
  |> should.equal(["cont", "counnt"])
}
