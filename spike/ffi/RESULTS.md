# Results - spike/ffi

Everything below was run, on 2026-12-05, on this machine, at commit `60025d2`
(`docs(guides): one-page FFI overview for readers who do not know the IR`). Tool versions:
`eyg v0.1.0`, `gleam 1.19.2`, `node v24.22.1`.

The whole run is recorded in `out/run.log`. It is reproducible: `./run.sh 11` from
`spike/ffi/` writes that file. Each part can be run on its own; the commands are given with
each section.

Nothing in `packages/`, `spec/` or the Lean mirror was changed. The guard the spike emits is
text the spike splices into the JavaScript the real compiler already produced, and it is only
ever run inside the spike.

## 1. The manifest is data, and a resolver reads it

Command: `node resolve.mjs`

```
manifest   spike/ffi/manifest.json  sha256 e9e4439e40697e07
contract   spec/builtins.json        sha256 558b0b0f5c32ecb9
suite      spec/evaluation/builtins_suite.json  sha256 934bb576c0d4e78e
target     javascript
safe bound 9007199254740991  sqrt bound 94906265

  int_multiply    SELECT   attested 2/2 cases pinned in the shared suite; 2 break case(s) asserted only in this spike - the suite has no field for a break carrying a value
  int_add         SELECT   attested 2/2 cases pinned in the shared suite; 1 break case(s) asserted only in this spike - the suite has no field for a break carrying a value
  int_divide      SELECT   attested 3/3 cases pinned in the shared suite; 2 break case(s) asserted only in this spike - the suite has no field for a break carrying a value
  int_subtract    FALLBACK -        entry is for backend erlang, this build targets javascript
  base64_encode   REJECT   -        the contract does not declare base64_encode
  list_fold       REFUSE   -        precondition "the reducer performs no effects" cannot be discharged at the call site

selected 3   fallback 1   refused 1   rejected 1
```

What each decision shows, because each was deliberately built into the manifest:

| entry | why the resolver answered that way |
| --- | --- |
| `int_multiply` | key names a builtin in the contract, backend matches, body arity 2 equals the declared arity 2, precondition decidable from literals: selected, tier `attested` |
| `int_subtract` | the entry is for the erlang backend; the build targets javascript: fall back to the reference definition |
| `base64_encode` | the contract does not declare it (`spec/builtins.json` has 29 entries and `base64_encode` is not one of them): rejected before any code is generated |
| `list_fold` | its precondition - "the reducer performs no effects" - is not decidable from the literals at the call site: refused, and the reference body stays |

The three hashes are printed so a reader can tell which three files produced the table. The
same three files always produce the same table; nothing in the decision reads the environment.

The resolver never touches the IR term, so a program's content identifier is unchanged by a
manifest entry - the point of ADR-004's storage decision.

## 2. A fixture format that carries the value a break produces

Command: `gleam run --module ffi/reference --target javascript --runtime node`

The shared suite cannot express these cases, so the spike keeps its own fixture file,
`fixtures/breaks.json`, in the same shape as `spec/evaluation/builtins_suite.json` plus one
field: `expect` may be `{"break": {"Unrepresentable": {"builtin": ..., "args": [...]}}}`.

```
  fixture   : int_multiply in range
  reference : value 42
  expected  : value 42
  fixture   : int_multiply at the bound
  reference : value 9007199136250225
  expected  : value 9007199136250225
  fixture   : int_multiply just past the bound
  reference : break Unrepresentable({args: [94906266, 94906266], builtin: "int_multiply"})
  expected  : break Unrepresentable({args: [94906266, 94906266], builtin: "int_multiply"})
  fixture   : int_multiply out of range
  reference : break Unrepresentable({args: [4503599627370496, 2], builtin: "int_multiply"})
  expected  : break Unrepresentable({args: [4503599627370496, 2], builtin: "int_multiply"})
  fixture   : int_add out of range
  reference : break Unrepresentable({args: [4503599627370496, 4503599627370496], builtin: "int_add"})
  expected  : break Unrepresentable({args: [4503599627370496, 4503599627370496], builtin: "int_add"})

fixtures 7  passed 7  failed 0
```

The driver imports `eyg_interpreter` as a path dependency and reads the break structurally,
because the CLI throws the payload away: `packages/gleam_interpreter/src/eyg/interpreter/simple_debug.gleam:53`
renders `break.Unrepresentable(..)` as the string `"integer out of range"`. The same seven
fixtures run through `eyg eval` in the differential below and report only
`break Unrepresentable` - the payload is there in the machine and not in the printed error.

So the blocker is not that a break cannot carry a value; the constructor already does
(`packages/gleam_interpreter/src/eyg/interpreter/break.gleam:17`). The blocker is that the
shared fixture format has nowhere to put it, and two decoders would have to learn it:

- `packages/gleam_interpreter/test/eyg/interpreter_test.gleam:108-139` - `expectation_decoder`
  knows `UndefinedVariable`, `UndefinedBuiltin` and `NotImplemented` only; `value_decoder` at
  `:31` already handles nested lists and records, so a payload of integer arguments needs no
  new value grammar, only a new break case;
- `packages/gleam_compiler/test/eyg/compile/spec_test.gleam:180` - the compiled side already
  captures `{break: error.eygBreak}` structurally at `:170-171`, but builds the *expected* side
  with `json.dict(reason, fn(k) { k }, json.string)`, i.e. the payload is compared as a string.

Those are the exact anchor points. The spike does not change them.

## 3. The guard, and the divergence it prevents

Command: `node differential.mjs`

First the bound, computed with BigInt rather than asserted:

```
safe integer bound 9007199254740991 (2^53 - 1)
manifest bound matches   : true
largest n with n*n <= bound : 94906265, n*n = 9007199136250225
next integer 94906266, squared = 9007199326062756, outside it
manifest sqrt_bound matches: true
```

Then every fixture, three ways: the reference interpreter through the CLI, the shipped body the
real compiler emits, and the body the resolver emits for that call site.

```
--- int_multiply at the bound
  expected           : value 9007199136250225
  reference (cli)    : value 9007199136250225
  shipped body       : value 9007199136250225
  guard              : elided - precondition proved at the call site
  emitted body       : let int_multiply = (x) => (y) => x * y
  guarded run        : value 9007199136250225
  shipped vs guarded : agree on this case

--- int_multiply just past the bound
  expected           : break Unrepresentable {args: [94906266, 94906266], builtin: int_multiply}
  reference (cli)    : break Unrepresentable
  shipped body       : value 9007199326062756
  guard              : emitted - precondition "abs(x) <= 94906265 and abs(y) <= 94906265" not discharged
  guarded run        : break Unrepresentable {args: [94906266, 94906266], builtin: int_multiply}
  shipped vs guarded : DIVERGENCE shipped=value 9007199326062756 guarded=break Unrepresentable {args: [94906266, 94906266], builtin: int_multiply}

--- int_multiply out of range
  expected           : break Unrepresentable {args: [4503599627370496, 2], builtin: int_multiply}
  reference (cli)    : break Unrepresentable
  shipped body       : value 9007199254740992
  guard              : emitted - precondition "abs(x) <= 94906265 and abs(y) <= 94906265" not discharged
  guarded run        : break Unrepresentable {args: [4503599627370496, 2], builtin: int_multiply}
  shipped vs guarded : DIVERGENCE shipped=value 9007199254740992 guarded=break Unrepresentable {args: [4503599627370496, 2], builtin: int_multiply}

fixtures 7  diverging between shipped and guarded: 3
```

The three divergences are exactly the three cases the reference interpreter breaks on and the
emitted JavaScript does not. `9007199254740992` is `2^53`, one past the largest safe integer;
the shipped body returns it as if it were an EYG integer.

The guard is emitted only when the precondition is not discharged. Two operands each within
94906265 have a product within the bound, so at such a call site the guard is provably
unnecessary and the shipped body is used verbatim. The bound of the check is the number printed
above, computed in integers: 94906265 is the largest integer whose square is inside 2^53 - 1.

The throw shape matches what the shipped backend already uses for breaks
(`packages/gleam_compiler/src/eyg/compiler/js.gleam:134` and `:273`), so the guard is not a new
protocol invented for the spike.

**Tier reached for these three entries: `attested`.** The reference side and the guarded side
agree on seven cases run here. That is not equivalence. It is seven inputs, chosen to include
the bound, one past the bound, and the case the docs already cite. No theorem relates the two
bodies; the Lean mirror has nothing to say about a host fast path. Say "these seven cases agree",
not "the fast body is correct".

## 4. The measurement, repeatable

Command: `node bench.mjs 11`

Each builtin is called 2000 times in one program, once through `eyg eval` (the reference
interpreter) and once through `eyg compile` plus node. Both sides run the identical IR; the
programs are written to `out/bench_sources.txt` so they can be audited. Only endomorphic
builtins are in the set - the accumulator must come back with the type it went in, which is why
`string_length` is not measured.

```
builtins measured 7  calls per run 2000  reps 11
baseline: eyg eval of a bare integer 75.6 ms, node of a bare integer 34.0 ms

  builtin            reference ms   backend ms   delta ms   us per call   same result
  ------------------------------------------------------------------------
  int_add                105.8         3.6     102.1        51.07      yes
  int_subtract            99.7         1.3      98.5        49.24      yes
  int_multiply           104.7         2.3     102.5        51.24      yes
  int_absolute            99.8         2.3      97.5        48.76      yes
  string_append          111.7         6.0     105.7        52.85      yes
  string_uppercase        97.9         6.2      91.7        45.86      yes
  string_lowercase        94.4         2.7      91.7        45.87      yes

result mismatches between the two runtimes: 0
```

Read these as bounds, not as numbers to quote in a benchmark report. They are whole-process wall
time with that process's own startup subtracted, and the startup is most of it: 75.6 ms for the
CLI, 34.0 ms for node. Over 2000 calls the reference interpreter costs roughly 50 microseconds a
builtin call more than the emitted JavaScript; the emitted side is in the low single-digit
microsecond range per call. The spread between the two sides of the table moves by several
milliseconds run to run, so the safe statement is the order of magnitude, not the delta.

What the measurement is for: it is the number a manifest entry would have to earn its keep
against. A fast body that only wins 3 ms on a 2000-call program is not worth a guard, and the
resolver has no way to know that until this measurement exists outside a spike.

## What the spike proved, and what it did not

Proved, in the sense of "ran and recorded":

1. A manifest keyed `(contract, name, backend)` with backend, body, precondition, tier and
   pinned cases is a shape a resolver can read, and it produces four distinguishable decisions:
   select, fall back, refuse, reject.
2. A break carrying a value can be asserted as a fixture, and both sides of the boundary can be
   made to report it in the same text shape. The gap is two decoders in `packages/`, named above.
3. The guard the plan proposes is generated per call site from the precondition, is elided when
   the literals discharge the bound, and changes observable behaviour exactly where the shipped
   body diverges from the reference interpreter.
4. The reference-interpreter-versus-backend measurement is repeatable and cheap to run.

Not proved:

- That any fast body is equivalent to the reference. Seven cases agreeing is `attested`, and the
  bound of the guard's correctness is the seven inputs plus the arithmetic of the bound.
- That the guard is cheaper than the check it replaces. The spike measures pipelines, not guards.
- That a real compiler would emit this guard. `guard.mjs` is a string generator; the emitted
  text is spliced into output that already exists. A real implementation would live in
  `packages/gleam_compiler/src/eyg/compiler/js.gleam`.
- That the manifest belongs in the CAR envelope rather than a file beside the document. The
  spike stores it as a file; `docs/world/proposed/ir-outbox.md` and
  `docs/world/proposed/surface-envelope.md` are still undecided on that.

## The follow-up this spike argues for, not applied

Milestone 4 of `notes/ffi-plan.md` (value-carrying breaks in the shared suite) is the one the
spike makes concrete, and it is the prerequisite for milestones 8 and 10 being *checked* rather
than *claimed*. The change is three anchors, all named above:

- add an `Unrepresentable` case, carrying `builtin` and `args`, to
  `packages/gleam_interpreter/test/eyg/interpreter_test.gleam:108-139`;
- build the expected break side structurally instead of as a string in
  `packages/gleam_compiler/test/eyg/compile/spec_test.gleam:180`;
- give the CLI a way to print the payload it currently drops,
  `packages/gleam_interpreter/src/eyg/interpreter/simple_debug.gleam:53`.

All three are outside the scope of this spike. They are recorded here so the next session does
not have to rediscover them.
