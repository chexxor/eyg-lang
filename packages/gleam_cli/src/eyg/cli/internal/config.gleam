import eyg/cli/internal/client
import eyg/cli/internal/terminal
import gleam/option.{type Option, None}
import gleam/result
import loam/os
import loam/source
import loam/system
import ogre/origin

/// The dialect a run asked for. `--classes <table>` is the only opt-in switch, and it
/// turns on both experiments at once: the class-dictionary pass and the `"""` string
/// blocks the lexer reads only while the pass is on.
pub type OptIn {
  OptIn(classes: Option(source.Input))
}

pub const off: OptIn = OptIn(classes: None)

pub type Config {
  Config(
    client: client.Client,
    dirs: os.Directories,
    styled: Bool,
    // `config.load` cannot know the dialect - the command line does - so the dispatcher
    // stamps it onto the config before a command runs.
    opt_in: OptIn,
  )
}

pub fn load() -> system.Effect(Result(Config, Nil)) {
  use configured_origin <- system.then(system.env("EYG_ORIGIN"))
  let origin =
    configured_origin
    |> option.to_result(Nil)
    |> result.try(origin.from_string)
    |> result.unwrap(origin.https("eyg.run"))
  use dirs <- system.then(os.directories())
  use dirs <- system.try(dirs)
  let client = client.Client(origin:)
  // TODO move interactive check to system
  system.Done(
    Ok(Config(client:, dirs:, styled: terminal.styled(), opt_in: off)),
  )
}

/// A copy of the config with this run's dialect on it.
pub fn with_classes(config: Config, classes: Option(source.Input)) -> Config {
  Config(
    client: config.client,
    dirs: config.dirs,
    styled: config.styled,
    opt_in: OptIn(classes: classes),
  )
}
