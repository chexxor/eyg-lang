import eyg/cli/internal/client
import eyg/cli/internal/terminal
import gleam/option.{type Option, None}
import gleam/result
import loam/os
import loam/source
import loam/system
import ogre/origin

/// The dialect a run asked for. `--classes <table>` is the only switch that changes
/// what the program means: it turns on both experiments at once, the class-dictionary
/// pass and the `"""` string blocks the lexer reads only while the pass is on.
///
/// `contract`, `ffi` and `certificates` do not change the meaning of a program. They
/// say what the host is: which file declares the builtin set, which modules the host
/// is willing to run, and where each host's declaration is written. A name is callable
/// only when the declaration says it is and the host registered it, so all three are
/// collected together.
pub type OptIn {
  OptIn(
    classes: Option(source.Input),
    contract: Option(String),
    ffi: List(String),
    certificates: List(String),
  )
}

pub const off: OptIn =
  OptIn(classes: None, contract: None, ffi: [], certificates: [])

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

/// A copy of the config with the dialect only, the boundary left undeclared.
pub fn with_classes(config: Config, classes: Option(source.Input)) -> Config {
  with_dialect(config, classes, None, [], [])
}

/// A copy of the config with this run's dialect and its declared boundary on it.
pub fn with_dialect(
  config: Config,
  classes: Option(source.Input),
  contract: Option(String),
  ffi: List(String),
  certificates: List(String),
) -> Config {
  Config(
    client: config.client,
    dirs: config.dirs,
    styled: config.styled,
    opt_in:
      OptIn(
        classes: classes,
        contract: contract,
        ffi: ffi,
        certificates: certificates,
      ),
  )
}
