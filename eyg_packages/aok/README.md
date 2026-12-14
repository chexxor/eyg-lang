# aok

Typed assertions and ordered effect expectations for EYG tests.
The guide is [`guides/writing_tests_with_aok.md`](../../guides/writing_tests_with_aok.md);
this README lists the API surface only.

A test is a `{name, test}` record; `test` returns any value and aborts on
failure. Import with `let {assert, expect} = @aok`.

## Public API

| Helper | What it does |
|--------|--------------|
| `assert.equal(a, b)` | Abort unless the values are equal; returns `a` on success. |
| `assert.equal_string(a, b)` | As `equal`, with a quoted message naming both sides. |
| `assert.ok(result)` | Return the `Ok` value, or abort. |
| `assert.error(result)` | Return the `Error` reason, or abort. |
| `assert.true(condition)` / `assert.false(condition)` | Abort unless the condition matches. |
| `assert.contains(items, value)` | Abort unless the list contains the value. |
| `expect.run(program, expectations)` | Run `program` against ordered expectations; returns its final value. |
| `expect.<effect>(check)` | One expectation per CLI effect (`now`, `standard_out`, `write_file`, ...); `check` receives the request and returns the resume value. |
| `run_test(test)` | Run one test; `Pass({})` or `Fail(reason)`; catches `Abort`, no stack. |
| `run_all(tests)` | Run every test in order; returns `[{name, outcome}]`. |
| `all(tests)` | Run every test, print a PASS/FAIL report; returns `{passed, failed}`. |
| `debug(tests, name)` | Run the named test without catching `Abort`, for source-located stack traces. |

## Running

`entry.eyg` exposes the suite as the `tests` field (collected by the repository
`entry.eyg`) and a `script` field that exits non-zero when any test fails.