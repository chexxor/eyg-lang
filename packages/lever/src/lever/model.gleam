import gleam/option.{type Option, None}
import lever/corpus
import lever/value.{type Widget}

/// The app's state (lever.md L0.3/L0.4). Shared between `app` (init,
/// update) and `view` so the two modules do not import each other.
pub type Model {
  Model(
    /// Every manifest row, in manifest order.
    programs: List(corpus.Program),
    /// Why the manifest could not be loaded, if it could not.
    manifest_failed: Option(String),
    /// The id of the selected program.
    selected: Option(String),
    /// The selected program's source, once fetched.
    source: Option(String),
    /// The selected program's result value, once evaluated.
    evaluated: Option(Widget),
    /// Why the selected program could not be loaded or evaluated, if it
    /// could not.
    failure: Option(String),
  )
}

pub type Msg {
  /// The corpus manifest arrived.
  ManifestFetched(Result(List(corpus.Program), String))
  /// The user picked a program by id.
  SelectProgram(String)
  /// A program's source arrived (id, result).
  ProgramFetched(String, Result(String, String))
}

pub fn empty() -> Model {
  Model(
    programs: [],
    manifest_failed: None,
    selected: None,
    source: None,
    evaluated: None,
    failure: None,
  )
}
