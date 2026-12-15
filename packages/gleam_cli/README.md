# EYG CLI

CLI for running EYG programs and interacting with the EYG hub.

## Usage

*The CLI supports running EYG IR files, saved as `.eyg.json` and textual code file, saved as `.eyg`.*

*Set the remote to use with env variable `EYG_ORIGIN`.*

### Which subcommand do I want?

The three "execute" subcommands are close but not interchangeable.
Pick the one that matches what you're doing:

| Subcommand   | Runs effects? | Prints final value? | Source must be... | Exit code |
|--------------|---------------|---------------------|-------------------|-----------|
| `eyg script` | yes           | no — the `script` function's `Int` return value is the exit code | a record with a `script: (List(String)) -> Int` field | the returned `Int` |
| `eyg run`    | yes           | no                  | any expression    | 0 on success, 1 on error |
| `eyg eval`   | **no** (pure) | yes — prints the evaluated value | any expression | 0 on success, 1 on error |

Rules of thumb:

- **Production scripts** with command-line args and an exit code → `script`.
- **One-liner with side effects** ("read this file and print it") → `run`.
- **Pure computation you want to see the result of** ("what does this expression evaluate to?") → `eval`.

All accept the source as a file argument, as inline source `-c <code>` or from `-` / `--stdin`.

### Diagnostics: one stream, two encodings

Standard output carries what a command produced; standard error carries why it did not. Every failing
command writes its whole report to stderr and exits 1 with nothing on stdout, so
`eyg check -c 'missing_thing' 2>/dev/null` prints nothing and a captured `compile` gives an empty file
rather than half a program.

`--format text|json` chooses the encoding of that report, never the stream, and it belongs first or
straight after the command word. The JSON form is the same diagnostic list a reader sees - stage,
message, hint, and the sites to look at with a byte span plus a character line and column - so a tool
and a human are reading one thing:

```sh
eyg check --format json prog.eyg 2>&1 1>/dev/null
# [{"stage":"check","message":"type mismatch given: Integer expected: String", ... }]
```

[`guides/cli.md`](../../guides/cli.md) documents the array field by field, the geometry behind its
spans and columns, and an example of each stage.

### Run a script

The `script` command will execute the a `script` function.
Command line args are passed as a list of strings and the return value should be a integer, that will be the final exit code.

A valid script file has the type `{script: (List(String)) -> Int, ..}`.

The `script` command accepts a source file containing text syntax or JSON encoded IR.

```sh
eyg script path/to/file
```

A shared script can be referenced by it's hash, or if published it's release.

```sh
eyg script #baguqee...
eyg script @myscript
```

### Start the REPL

Starting the REPL is the default command for the CLI, so run as follows.

```sh
eyg
```

Lines beginning with `/` are shell commands rather than EYG source:

| Command | Description |
|---|---|
| `/help` | show the available commands |
| `/scope` | list the variables in scope and their values |
| `/type <expr>`, `/t <expr>` | infer and show the type of an expression |


### Structural TUI

Run `eyg tui` and press `@` on an expression to choose a published package.
Type its name, use Tab to complete, and Enter to insert its latest release pinned
to a version and module CID. Esc cancels the picker.

The package list is fetched at startup. Module contents are fetched only when a
reference is inserted into the draft; its type is updated when the module arrives.
If you press Enter to run while references are loading, the draft is kept so you
can run it once they are ready.

Press `q` to import a file relative to the working directory. Type a path, use
Tab to complete file or directory names, and Enter to insert it. Hidden entries
appear when their name starts with a dot. Esc cancels the picker.

### Evaluate an expression

To evaluate a file, without running any effects, pass in the file to the CLI `eval` command.

```sh
eyg eval path/to/file.eyg
```

The `eval` command accepts EYG source as a text file or a JSON file.
The evaluated value will printed.
To evaluate inline source, pass `-c` or `--code`.

```sh
eyg eval -c '!int_add(1, 1)'
```

To evaluate source from stdin, pass `-` or `--stdin`.

```sh
printf '@standard.integer.add(1, 1)' | eyg eval -
```

### Run a file

**Prefer running a script, instead of running a file.**

The `run` command will execute the file and run any valid effects found.

```sh
eyg run path/to/file.eyg
```

The `run` command accepts EYG source as a text file or a JSON file.
To run inline source, pass `-c` or `--code`.

```sh
eyg run -c '!print("hello")'
```

To run source from stdin, pass `-` or `--stdin`.

```sh
printf 'perform StandardOut("hello")' | eyg run -
```


### Compile inline source

The `compile` command also accepts inline source.

```sh
eyg compile -c '!int_add(1, 1)'
```

Compile source from stdin with `-` or `--stdin`.

```sh
printf '@standard.integer.add(1, 1)' | eyg compile -
```

### Development: run the CLI without a release build

`bin/compile` is the only way to produce `dist/eyg`. While working on the source you can run the
Gleam dev build directly:

```sh
gleam build
node bin/eyg-dev.mjs eval -c '!int_add(1, 1)'
```

`bin/bench.mjs` uses that entry point to measure the reference interpreter against the emitted
JavaScript:

```sh
node bin/bench.mjs --reps 11 --n 2000
```

It prints, per builtin, the median wall time of `eval` and of the emitted JavaScript with each side's
startup subtracted, plus whether the two sides produced the same value. The numbers and their bound are
recorded in `notes/ffi-benchmark-baseline.md`.

### Manage signatories

```sh
eyg signatory initial <name>
eyg signatory list
eyg signatory show <name>
```

The name is a local alias for the principal. `list` displays safe local metadata
and current hub status for each immediate `.json` credential. `show` displays
the same metadata followed by the principal's complete hub event history.
Neither inspection command prints private keys or modifies local files.

See the
[Managing signatories](../../guides/managing_signatories.md) guide for storage,
security, backup, publishing, and planned management commands.

### Share

```sh
eyg share path/to/file.eyg
```

Shares the module and its local import dependencies as a bundle.

All release references must be fully pinned as `@name:version:<module-cid>`.

### Publish

```sh
eyg publish package-name path/to/file.eyg
```

The package name must first be granted to your signatory by a hub administrator.
Use `eyg signatory list` to inspect your local identity and its status on the hub.
