# Contributing to EYG

## Running tests

To test all the packages on the BEAM environment.
```sh
# Erlang-target Gleam packages
for pkg in packages/{gleam_analysis,gleam_hub,gleam_ir,gleam_parser,intelligence,overlay_llm,topological,touch_grass,untethered}; do
  ( cd "$pkg" && gleam format --check src test && gleam build --warnings-as-errors && gleam test )
done
```
That loop needs `erl`, `erlc` and `escript` on the host. Without them run the same loop in the
Erlang image, passing the `gleam` binary in from the host. Do not add `,z` or `,Z` to the mount:
that relabels the working tree, and `--security-opt label=disable` is what keeps host labels
intact.
```sh
podman run --rm --security-opt label=disable -v "$PWD":/work:rw \
  -v "$HOME/.local/bin/gleam":/usr/local/bin/gleam:ro -w /work \
  docker.io/library/erlang:27-slim sh -c '
  for pkg in packages/gleam_analysis packages/gleam_hub packages/gleam_ir packages/gleam_parser packages/intelligence packages/overlay_llm packages/topological packages/touch_grass packages/untethered; do
    ( cd "$pkg" && gleam format --check src test && gleam build --warnings-as-errors && gleam test )
  done'
```
The image is `docker.io/library/erlang:27-slim`; no Gleam image is published to a registry this
repository can pull from.

To test all the packages on the JavaScript environment.
```sh
for pkg in packages/{gleam_analysis,gleam_cli,gleam_compiler,gleam_hub,gleam_interpreter,gleam_ir,gleam_parser,gleam_x,intelligence,loam,morph,overlay_llm,topological,touch_grass,untethered,website}; do
  ( cd "$pkg" && gleam format --check src test && gleam build --target javascript --warnings-as-errors && gleam test --target javascript --runtime bun )
done
```
Test all the eyg packages.
```sh
eyg script entry.eyg
```

When a check needs the CLI itself rather than a Gleam test - a corpus fixture, a snapshot re-baseline, a
`--format json` proof - run it as `gleam run --target javascript --runtime bun -- <args>` from
`packages/gleam_cli`. The built entry (`build/dev/javascript/eyg_cli/gleam@@private_main_*.mjs`) is
whatever main was built last: after a `gleam test` it imports the **test** main and replays the suite, so
running that file directly measures the wrong program, and `gleam build` does not rewrite it. The `--`
keeps `gleam`'s own progress output off the streams a snapshot or a transcript reads. `gleam clean` is not
a gate step: it also wipes `~/.gleam`, the shared prebuild cache every package here builds against.

## Writing EYG packages

All EYG packages are in the `eyg_packages` directory.
A package should expose it's tests as the `tests` field of the entry module.
The entry module will be in `entry.eyg` of the package directory.

The tests for all packages can be run using the repository level `entry.eyg` file.

## Local site development

The infrastructure for the website and hub application is specified as a Docker Compose file in the eyg.run [package](./packages/eyg.run)
This includes a local development setup.

Local development for the cloud package is described in `packages/cloud/CONTRIBUTING.md`

### Create a `.env` file

All configuration is expected to be stored in a `.env` file in the `packages/eyg.run` directory.
The created file needs.

```sh
AUTHORITY=:8001
POSTGRES_HOST=db
POSTGRES_PASSWORD=postgres
SECRET_KEY_BASE=aS3cret
```

Note restarting the docker compose stack will not change the Postgres password value.
The password is taken from the mounted volume, and only uses the env value if the mounted volume is empty.

### Start Docker Compose

```sh
# packages/eyg.run
docker compose -f compose.yaml -f compose.dev.yaml up -d --build
```
Make sure to include the dev file for local development.

You can now visit the website at [localhost:8001](http://localhost:8001)

### Running migrations

Migrations are saved in the [hub package](./packages/hub/)

```sh
# packages/hub
(set -a; source ../eyg.run/.env; POSTGRES_HOST=localhost; set +a; gleam dev migrate)
```
Check the migrations have run by running the hub tests.
```sh
# packages/hub
(set -a; source ../eyg.run/.env; POSTGRES_HOST=localhost; set +a; gleam test)
```

Setting the `POSTGRES_HOST` to localhost is for the migrations to be run outside the docker containers.

## Connect to the database
```sh
# packages/eyg.run
(set -a; source .env; POSTGRES_HOST=localhost; set +a; ./bin/db_tui)
```

## Uploading packages

### Share a module

Upload a module that can be referenced by hash.

Release references must use the fully pinned `@name:version:<module-cid>` form.

```sh
# packages/gleam_cli
EYG_ORIGIN=http://localhost:8001 gleam run -- share ../../eyg_packages/standard/index.eyg.json 
```

### Create a new signatory

```sh
# packages/gleam_cli
EYG_ORIGIN=http://localhost:8001 gleam run -- signatory initial $EYG_ALIAS
```

I normally create an alias `local` for a signatory only registered against the local hub.

### Publish a package

**An administrator must grant a package name to a signatory entity before the hub any published entries.**

Upload a module that can be referenced by hash.

```sh
# packages/gleam_cli
EYG_ORIGIN=http://localhost:8001 gleam run -- publish standard ../../eyg_packages/standard/index.eyg.json 
```
