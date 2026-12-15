// Stable server entry for the W1.1 demo: the app module's main(), called
// directly. `gleam run` and `gleam test` share one generated
// `gleam@@private_main_*.mjs` and repoint it at whichever ran last, so the
// demo imports `eyg_cli.mjs` (the app module, stable across test runs)
// instead of trusting the generated pointer.
import { main } from "../build/dev/javascript/eyg_cli/eyg_cli.mjs";

main();