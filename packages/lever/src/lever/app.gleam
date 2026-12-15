import gleam/io
import gleam/javascript/promise
import gleam/list
import gleam/option.{None, Some}
import lever/corpus
import lever/model.{
  type Model, type Msg, ManifestFetched, Model, ProgramFetched, SelectProgram,
}
import lever/run
import lever/value
import lever/view
import lustre
import lustre/effect

/// The lever application (milestone plan lever.md, L0.3/L0.4): load the
/// corpus manifest, evaluate the selected program in the browser
/// interpreter, and render its value as widgets next to the code pane.
/// M0 renders; it does not edit.
pub fn main() {
  let app =
    lustre.application(init: fn(_) { init() }, update: update, view: view.page)

  case lustre.start(app, "#app", Nil) {
    Ok(_) -> Nil
    Error(_) -> io.println("lever: not running in a browser")
  }
}

fn init() -> #(Model, effect.Effect(Msg)) {
  #(
    model.empty(),
    effect.from(fn(send) {
      let _ =
        corpus.fetch_manifest()
        |> promise.map(fn(result) { send(ManifestFetched(result)) })
      Nil
    }),
  )
}

pub fn update(model: Model, msg: Msg) -> #(Model, effect.Effect(Msg)) {
  case msg {
    ManifestFetched(Error(failure)) -> #(
      Model(..model, manifest_failed: Some(failure)),
      effect.none(),
    )
    ManifestFetched(Ok(programs)) ->
      case list.first(programs) {
        Error(Nil) -> #(
          Model(..model, programs:, manifest_failed: Some("empty manifest")),
          effect.none(),
        )
        Ok(program) -> select(model, programs, program.id)
      }
    SelectProgram(id) -> select(model, model.programs, id)
    ProgramFetched(_, Error(failure)) -> #(
      Model(..model, failure: Some(failure)),
      effect.none(),
    )
    ProgramFetched(id, Ok(source)) ->
      case run.evaluate(source) {
        Ok(result) -> #(
          Model(
            ..model,
            selected: Some(id),
            source: Some(source),
            evaluated: Some(value.from_value(result)),
            failure: None,
          ),
          effect.none(),
        )
        Error(failure) -> #(
          Model(
            ..model,
            selected: Some(id),
            source: Some(source),
            evaluated: None,
            failure: Some(describe(failure)),
          ),
          effect.none(),
        )
      }
  }
}

fn select(
  model: Model,
  programs: List(corpus.Program),
  id: String,
) -> #(Model, effect.Effect(Msg)) {
  case list.find(programs, fn(program) { program.id == id }) {
    Ok(program) -> #(
      Model(
        ..model,
        programs:,
        selected: Some(id),
        source: None,
        evaluated: None,
        failure: None,
      ),
      fetch_program(program),
    )
    Error(Nil) -> #(
      Model(..model, programs:, failure: Some("program not in manifest")),
      effect.none(),
    )
  }
}

fn fetch_program(program: corpus.Program) -> effect.Effect(Msg) {
  effect.from(fn(send) {
    let _ =
      corpus.fetch_program(program)
      |> promise.map(fn(result) { send(ProgramFetched(program.id, result)) })
    Nil
  })
}

fn describe(failure: run.PipelineError) -> String {
  case failure {
    run.ParseFailure(message) -> "parse: " <> message
    run.EvalFailure(message) -> "evaluate: " <> message
  }
}
