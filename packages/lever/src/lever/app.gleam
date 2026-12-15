import gleam/io
import lustre
import lustre/element/html as h

/// The lever application skeleton (milestone plan L0.1): mounts an empty
/// Lustre app on `#app`. Value rendering (L0.2) and corpus loading (L0.3)
/// land on top of this shell.
pub fn main() {
  let app =
    lustre.simple(
      init: fn(_) { Model },
      update: fn(_model, _msg) { Model },
      view: fn(_model) { h.div([], [h.text("lever — skeleton")]) },
    )

  case lustre.start(app, "#app", Nil) {
    Ok(_) -> Nil
    Error(_) -> io.println("lever: not running in a browser")
  }
}

pub type Model {
  Model
}

pub type Msg {
  Noop
}
