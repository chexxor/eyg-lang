//// The near-miss ranking behind the missing-variable hint.
////
//// Two pins matter here: a wrong suggestion is worse than none, so names
//// below the edit threshold never become candidates, and the name itself is
//// never offered back.

import eyg/analysis/inference/levels_j/nearby
import gleeunit/should

pub fn distance_counts_edits_test() {
  nearby.distance("count", "count") |> should.equal(0)
  nearby.distance("count", "counnt") |> should.equal(1)
  // A transposition is two edits, not one.
  nearby.distance("count", "coutn") |> should.equal(2)
  nearby.distance("expresson", "expressions") |> should.equal(2)
  nearby.distance("", "abc") |> should.equal(3)
  nearby.distance("abc", "") |> should.equal(3)
  nearby.distance("", "") |> should.equal(0)
}

pub fn distance_counts_characters_not_bytes_test() {
  // `é` is one character, not two bytes and not two characters: the distance
  // is in graphemes.
  nearby.distance("aéb", "aeb") |> should.equal(1)
}

pub fn nearby_keeps_names_within_one_edit_test() {
  nearby.nearby("counnt", ["count", "zzzz"], 3) |> should.equal(["count"])
}

pub fn nearby_stays_silent_below_the_threshold_test() {
  // Nothing close: no candidates, the report stays silent about suggestions.
  nearby.nearby("zzzz", ["count"], 3) |> should.equal([])
  // Two edits only reach long names: a short name this far away is not
  // guessed at.
  nearby.nearby("coutn", ["count"], 3) |> should.equal([])
  nearby.nearby("expresson", ["expressions"], 3)
  |> should.equal(["expressions"])
}

pub fn nearby_ranks_nearest_first_then_alphabetically_test() {
  nearby.nearby("cvt", ["cut", "cat", "cot"], 3)
  |> should.equal(["cat", "cot", "cut"])
}

pub fn nearby_caps_the_list_test() {
  nearby.nearby("cqt", ["cat", "cot", "cut"], 2)
  |> should.equal(["cat", "cot"])
}

pub fn nearby_never_offers_the_name_itself_test() {
  // The name is not in scope - that is why this was called - but even where
  // it appears in the list it is never a candidate.
  nearby.nearby("count", ["count", "counnt"], 3) |> should.equal(["counnt"])
}

pub fn nearby_offers_a_shadowed_name_once_test() {
  // A name bound twice is one name to the reader: `count` twice, offered once.
  nearby.nearby("counnt", ["count", "count"], 3) |> should.equal(["count"])
}
