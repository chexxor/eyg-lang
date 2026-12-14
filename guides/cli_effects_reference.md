---
name: CLI effects reference
description: Reference for effects implemented by the eyg CLI .
group: Effects
order: 200
---

EYG separates the **declaration** of an effect (in your script:
`perform Foo(...)`) from its **implementation** (provided by the runner).
The CLI in this repository ([`packages/gleam_cli`](https://github.com/CrowdHailer/eyg-lang/tree/main/packages/gleam_cli))
implements the effects below. The evaluation semantics of effects themselves -
raising order, resumption, handler scope - are documented in the
[IR semantics reference](/guides/ir-semantics-reference); this page is the
catalogue of what the CLI implements.

The examples on this page perform effects, which you can verify with
`eyg run -c '<code>'` because `eyg eval` does not run effects. The `Abort`
effect is handled by the runtime instead of being listed below, so a snippet
that performs `Abort` passes `eyg run` but not `eyg check`.

## Every effect at a glance

One row per effect the CLI can name, in the order they appear in `rule_mapping`
(`packages/gleam_cli/src/eyg/cli/overlay.gleam`). The effect names it under, and what a
policy module decides about it. Read this table for a capability question, the sections
below for an argument shape.

Gate classes, against the preset a codemode agent uses (`policy.read_write(roots)` in
`eyg_packages/overlay/policy.eyg`):

- `path-gated` - the policy allows it only for paths under the roots; a refusal comes back
  as `Error("<field> denied by policy: <path>")` and nothing touched the host.
- `constant` - the preset decides without looking at the value; "allowed" or "refused" below.
- `unchecked` - `DecodeJSON`, `EYGParse`, `Hash` and `Sign` are deterministic host helpers
  and have no policy field at all, so they are available in every preset, including
  `policy.deny_all`.

| Effect | Policy field | Gate class | Returns |
|---|---|---|---|
| AppendFile | `append_file` | path-gated, value is a record with `path` | `Result({}, String)` |
| CreateKey | `create_key` | constant, refused | `Ok(...) | Error(String)` |
| CWD | `cwd` | constant, allowed | `Ok(String) | Error({})` |
| DecodeJSON | none | unchecked | `Ok(List({term, depth})) | Error(String)` |
| DeleteFile | `delete_file` | path-gated, value is a bare path | `Result({}, String)` |
| Env | `env` | constant, refused (answers `None({})`) | `Option(String)` |
| Exit | `exit` | constant, allowed | `Never` |
| EYGParse | none | unchecked | `Ok(List(AstNode)) | Error(String)` |
| Fetch | `fetch` | constant, refused | `Result({status, headers, body}, String)` |
| Flip | `flip` | constant, allowed | `True({}) | False({})` |
| Hash | none | unchecked | `Binary` |
| MakeDirectory | `make_directory` | path-gated, value is a bare path | `Result({}, String)` |
| Now | `now` | constant, allowed | `Int` |
| Random | `random` | constant, allowed | `Int` |
| ReadDirectory | `read_directory` | path-gated, value is a bare path | `Result(List({name, type}), String)` |
| ReadFile | `read_file` | path-gated, value is a record with `path` | `Result(Binary, String)` |
| Search | `read_file` | path-gated, decides the whole walk | `Result(List(String), String)` |
| Sign | none | unchecked | `Result(Binary, String)` |
| Sleep | `sleep` | constant, allowed | `{}` |
| StandardError | `standard_error` | constant, allowed | `{}` |
| StandardIn | `standard_in` | constant, refused | `Result(Binary, String)` |
| StandardOut | `standard_out` | constant, allowed | `{}` |
| WriteFile | `write_file` | path-gated, value is a record with `path` | `Result({}, String)` |

`Search` shares the `read_file` field with `ReadFile`, so one decision covers the whole
walk. `env` refuses with `None({})` rather than an error, which is why a program that reads
a token sees an absent value instead of a refusal.

## File system

Relative filesystem paths are resolved from the directory of the source expression that performs the effect.
Inline code, code from stdin and the REPL resolve relative paths from the current working directory.
Shared and published modules have no source directory, a relative path from them will always fail.
Use `perform CWD({})` to build an absolute path for reading relative to a script's running location.

### `ReadFile`

Read a slice of a file at a given byte offset.

```eyg
match perform ReadFile({path: "data.txt", offset: 0, limit: 1000000}) {
  Ok(bytes) -> {
    match !string_from_binary(bytes) {
      Ok(text) -> { text }
      Error(_) -> { !never(perform Abort("not valid utf-8")) }
    }
  }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

| Field | Type | Notes |
|---|---|---|
| `path` | `String` | Absolute or relative to the source expression's directory |
| `offset` | `Integer` | Byte offset to start reading from |
| `limit` | `Integer` | Maximum bytes to read |

Returns `Result(Binary, String)`.

### `WriteFile`

Overwrite a file with new contents (creating it if necessary).

```eyg
perform WriteFile({path: "out.txt", contents: !string_to_binary("hello")})
```

Returns `Result({}, String)`.

### `DeleteFile`

Delete a file at the given path. Deleting a file that does not exist
is an error, surfaced via the `Result` return type — callers that
want delete-idempotency should match `Error(_)` and ignore.

```eyg
perform DeleteFile("scratch.txt")
```

Returns `Result({}, String)`.

### `AppendFile`

Append bytes to a file. Safe for concurrent appends.

```eyg
perform AppendFile({path: "log.txt", contents: !string_to_binary("a line\n")})
```

Returns `Result({}, String)`.

### `MakeDirectory`

Create a directory and every missing directory above it.
Relative paths use the same source-expression directory rules as the other file effects.

```eyg
match perform MakeDirectory("build/output") {
  Ok(_) -> { "ready" }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Making a directory that already exists succeeds. Returns `Result({}, String)`.

### `ReadDirectory`

List entries in a directory. Excludes `.` and `..`.

```eyg
match perform ReadDirectory(".") {
  Ok(entries) -> { entries }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Returns `Result(List({name: String, type: Directory({}) | File({size: Integer})}), String)`.

For a recursive walk, see
[`eyg_packages/fs/index.eyg`](https://github.com/CrowdHailer/eyg-lang/blob/main/eyg_packages/fs/index.eyg)'s `list` and
`list_files` helpers.

### `Search`

One host action that lists the files under a root whose path relative to it matches a
pattern. Implemented in the CLI runtime (`packages/loam/src/loam/platform/computer.gleam`,
`search_the_tree`) on the `touch_grass` interface.

```eyg
perform Search({path: "/abs/root", pattern: "**/*.eyg", limit: 20})
```

| Field | Type | Notes |
|---|---|---|
| `path` | `String` | Absolute root of the walk |
| `pattern` | `String` | Matched against the path relative to `path` |
| `limit` | `Int` | A budget spent while walking, not a slice taken afterwards |

Returns `Result(List(String), String)` of absolute paths, so one answer goes straight to
`ReadFile`. Matching is case sensitive, one `*` per segment (text before it a prefix, text
after it a suffix), a whole `**` segment spans depths, anything else compares equal, and
there are no character classes or alternation. The walk is capped at 32 directories deep
(`search_max_depth`).

The policy decides the walk once, under the `read_file` field: a root the preset does not
cover answers `Error("read_file denied by policy: <path>")`, and a directory the walk cannot
read contributes nothing, so a search reports what the policy let it see rather than failing.
For a walk on a runtime without this effect, see `search_lib` in `pi-eyg-codemode/README.md`.

### `CWD`

Return the Current Working Directory (CWD) where the `eyg` process was started.

```eyg
let cwd = perform CWD({})
```

Argument is unit (`{}`). Returns `Ok(String) | Error({})`.

## I/O

### `Now`

Returns the current wall-clock time as Unix epoch milliseconds.

```eyg
let millis = perform Now({})
```

Argument is unit (`{}`). Returns `Integer`.

### `StandardOut`

Write a string to stdout. No newline is added.

```eyg
perform StandardOut("hello\n")
```

Returns `{}`.

### `StandardError`

Write a string to stderr.

```eyg
perform StandardError("reading 3 files\n")
```

Returns `{}`.

### `StandardIn`

Read everything given to the program on standard input.
The bytes are read to the end rather than one line at a time.

```eyg
match perform StandardIn({}) {
  Ok(bytes) -> {
    match !string_from_binary(bytes) {
      Ok(text) -> { text }
      Error(_) -> { !never(perform Abort("input is not utf-8")) }
    }
  }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Argument is unit (`{}`). Returns `Ok(Binary) | Error(String)`.

### `Exit`

Stop the process immediately with an integer status.
A script's final integer value is already its status, this effect is for a program that exits early.

```eyg
perform Exit(1)
```

Nothing follows it, so its return type is `Never`.


### `Random`

Returns a uniformly random integer greater than or equal to 0 and less than max.

```eyg
let dice = !int_add(perform Random(6), 1)
```

Argument is `Integer` (the exclusive upper bound). Returns `Integer`.

### `Flip`

Returns a random boolean.

```eyg
match perform Flip({}) {
  True({}) -> { "heads" }
  False({}) -> { "tails" }
}
```

Argument is unit (`{}`). Returns `True({}) | False({})`.

### `Sleep`

Suspends the script for the given number of milliseconds.
Other effects in flight still progress.

```eyg
let _ = perform Sleep(1000)  // wait 1 second
```

Argument is `Integer` (milliseconds). Returns unit (`{}`).

### `Env`

Read a process environment variable.

```eyg
match perform Env("HOME") {
  Some(value) -> { value }
  None({}) -> { "" }
}
```

Argument is `String` (the variable name). Returns `Option(String)`.

## Network

### `Fetch`

Make an HTTP request.

```eyg
let request = {
  method: GET({}),
  scheme: HTTP({}),
  host: "example.com",
  port: None({}),
  path: "",
  query: None({}),
  headers: [],
  body: !string_to_binary("")
}
match perform Fetch(request) {
  Ok({status, headers, body}) -> { status }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Returns `Result({status: Int, headers: List(...), body: Binary}, String)`.

## Parsing

### `DecodeJSON`

Parse a JSON binary into a flat list of `{term, depth}` events.

```eyg
match perform DecodeJSON(!string_to_binary("{\"x\": 1}")) {
  Ok(events) -> { events }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Each event's `term` is one of: `True | False | Null | Integer i | String s | Number {sign, integer, decimal, exponent} | Array | Object | Field name`.

`Number` holds any number with a fraction or exponent, `-23.05e1` is `Number({sign: Negative({}), integer: 23, decimal: {numerator: 5, size: 2}, exponent: 1})`.

### `EYGParse`

Parse EYG source text into the canonical flat AST representation.

```eyg
match perform EYGParse("let x = 1\nx") {
  Ok(nodes) -> { nodes }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Argument is `String`. Returns `Ok(List(AstNode)) | Error(String)`.
AST nodes appear in pre-order and their fixed-arity children follow them in the
list. The CLI accepts both text syntax and DAG JSON through this effect.

## Cryptography

### `Hash`

Compute a cryptographic digest of a binary.

```eyg
let digest = perform Hash({algorithm: SHA256({}), bytes: !string_to_binary("abc")})
```

| Field | Type | Notes |
|---|---|---|
| `algorithm` | `SHA256({})` | The hash algorithm to use |
| `bytes` | `Binary` | The data to hash |

Returns `Binary` (the raw digest).

### `CreateKey`

Generate a key pair for a named algorithm.

```eyg
let key = match perform CreateKey(Eddsa({})) {
  Ok(key) -> { key }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

The request is an open algorithm variant. Currently the CLI supports
`Eddsa({})`, which generates an Ed25519 key and returns
`Ok(Eddsa({kty: "OKP", crv: "Ed25519", x, d}))`; `x` is the raw public key and
`d` is the raw private seed as binaries.

### `Sign`

Sign a binary with key material in the shape returned by `CreateKey`.

```eyg
match perform Sign({key: key, data: !string_to_binary("message")}) {
  Ok(signature) -> { signature }
  Error(reason) -> { !never(perform Abort(reason)) }
}
```

Returns `Result(Binary, String)`. The signature is the raw Ed25519 signature
binary; invalid key material is returned as `Error(reason)` rather than
crashing the host runtime.

## Authenticated services

Each of these performs a [spotless](https://hex.pm/packages/spotless) OAuth
flow the first time it's used and caches the token. The lift / lower shape
matches `Fetch`, but the request is rewritten to point at the service's API
host with the bearer token attached.

| Effect | Host |
|---|---|
| `GitHub` | `api.github.com` |
| `Netlify` | `api.netlify.com` |
| `DNSimple` | `api.dnsimple.com` |
| `Vimeo` | `api.vimeo.com` |

```eyg
let request = {
  method: GET({}),
  scheme: HTTPS({}),
  host: "api.github.com",
  port: None({}),
  path: "/user",
  query: None({}),
  headers: [],
  body: !string_to_binary("")
}
perform GitHub(request)
```
