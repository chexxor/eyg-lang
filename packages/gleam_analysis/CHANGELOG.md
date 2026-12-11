# Changelog

## Unreleased

Breaking changes to `eyg/analysis/type_/binding/error`'s public `Reason` type,
landed with the error-reporting work (the CLI's one-diagnostic shape, see
`docs/error-reporting.md`):

- `MissingVariable(String)` and `MissingBuiltin(String)` gained a second field:
  `candidates`, the near-miss names in scope when the error was stamped, ranked
  and thresholded, empty when nothing is close enough to suggest. Consumers
  matching on the old one-field shape must update.
- `TypeMismatch(binding.Mono, binding.Mono)` now carries labels, and the order
  a report reads it in: `TypeMismatch(supplied:, required:)` - the type the
  reader's expression has, then the type the construct demands. Code reading
  the fields positionally keeps working; code relying on the old
  expected/given order must check which side is which.
- `SameTail(binding.Mono, binding.Mono)` gained labels `first:` and `second:`
  (the pair is symmetric; the labels name the two row tails, not a polarity).
- New constructor `MissingEffect(label: String, candidates: List(String))`: an
  effect the program performs and nothing in scope handles - the same clash
  `MissingRow` names, in the vocabulary the reader wrote `perform` in, with the
  same ranked `candidates` the checker knew about when the error was stamped.
  Exhaustive matches on `Reason` must handle it.

Non-breaking additions elsewhere in the package accompany the checker's
candidate ranking and the shared diagnostic shape; see the branch history for
detail.