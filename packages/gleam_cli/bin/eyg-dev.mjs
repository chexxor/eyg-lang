// Run the CLI straight from the Gleam dev build, without compiling a binary.
//
//   gleam build                     (in packages/gleam_cli)
//   node bin/eyg-dev.mjs eval -c '!int_add(2, 3)'
//
// It exists so a measurement or a check can run against the source at HEAD rather
// than against a release binary that lags behind it. `bin/compile` is the only way
// to produce `dist/eyg`; this is not an install path.
import { main } from "../build/dev/javascript/eyg_cli/eyg_cli.mjs";

main();
