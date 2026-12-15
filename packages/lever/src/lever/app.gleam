import eyg/ir/tree as ir
import gleam/int
import gleam/io
import gleam/javascript/promise
import gleam/list
import gleam/option.{type Option, None, Some}
import lever/corpus
import lever/handle
import lever/model.{
  type Model, type Msg, CancelEdit, CommitEdit, ConfirmEdit, EditTarget,
  ManifestFetched, Model, Preview, ProgramFetched, SelectProgram, StartEdit,
  UndoEdit, UpdateEditField, empty,
}
import lever/patch
import lever/provenance
import lever/run
import lever/value
import lever/view
import lustre
import lustre/effect

/// The lever application (milestone plan lever.md). M0 loads the corpus,
/// evaluates the selected program and renders its value as widgets next to the
/// code pane. M1 adds editing: a traced program's literal leaves are handles;
/// an edit patches the IR tree at the provenance path, previews the diff, and
/// applies with one undo (pitfall 5: inferred edits are never silent).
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
    empty(),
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
    ProgramFetched(id, Ok(source)) -> load(model, id, source)
    StartEdit(path, kind, current) -> #(
      Model(..model, editing: Some(EditTarget(path:, kind:, current:))),
      effect.none(),
    )
    UpdateEditField(text) ->
      case model.editing {
        Some(target) -> #(
          Model(..model, editing: Some(EditTarget(..target, current: text))),
          effect.none(),
        )
        None -> #(model, effect.none())
      }
    CommitEdit -> commit(model)
    ConfirmEdit -> confirm(model)
    CancelEdit -> #(Model(..model, preview: None, editing: None), effect.none())
    UndoEdit -> undo(model)
  }
}

/// Load a fetched program: parse it to the IR tree, evaluate it (the real
/// interpreter, so a value exists for every program), and trace it (the shadow
/// tracer, so a pure program also gets editable provenance). Programs the
/// tracer refuses get `traced`/`editable` of None and render read-only.
fn load(
  model: Model,
  id: String,
  source: String,
) -> #(Model, effect.Effect(Msg)) {
  case run.source_to_node(source) {
    Error(failure) -> #(
      Model(
        ..model,
        selected: Some(id),
        source: Some(source),
        evaluated: None,
        node: None,
        traced: None,
        editable: None,
        undo: [],
        preview: None,
        editing: None,
        failure: Some(describe(failure)),
      ),
      effect.none(),
    )
    Ok(node) -> {
      let #(editable, traced) = retrace(node)
      let evaluated = evaluate_widget(node)
      let failure = case run.evaluate_node(node) {
        Error(failure) -> Some(describe(failure))
        Ok(_) -> None
      }
      #(
        Model(
          ..model,
          selected: Some(id),
          source: Some(source),
          evaluated:,
          node: Some(node),
          traced:,
          editable:,
          undo: [],
          preview: None,
          editing: None,
          failure:,
        ),
        effect.none(),
      )
    }
  }
}

/// Synthesize the edit the editor holds and preview it (never apply silently).
fn commit(model: Model) -> #(Model, effect.Effect(Msg)) {
  case model.editing, model.node {
    Some(target), Some(node) ->
      case replacement_for(target.kind, target.current) {
        Error(reason) -> #(Model(..model, failure: Some(reason)), effect.none())
        Ok(replacement) ->
          case patch.edit(node, target.path, replacement) {
            Error(error) -> #(
              Model(..model, failure: Some(describe_patch_error(error))),
              effect.none(),
            )
            Ok(edit) -> #(
              Model(
                ..model,
                preview: Some(Preview(
                  edit:,
                  before: value_text(node),
                  after: value_text(edit.after),
                )),
                editing: None,
              ),
              effect.none(),
            )
          }
      }
    _, _ -> #(model, effect.none())
  }
}

/// Apply the previewed edit: the patched tree becomes current, one undo entry
/// records the tree it replaces.
fn confirm(model: Model) -> #(Model, effect.Effect(Msg)) {
  case model.preview, model.node {
    Some(preview), Some(previous) -> {
      let new_node = preview.edit.after
      let #(editable, traced) = retrace(new_node)
      #(
        Model(
          ..model,
          node: Some(new_node),
          traced:,
          editable:,
          evaluated: evaluate_widget(new_node),
          undo: [previous, ..model.undo],
          preview: None,
          editing: None,
          failure: None,
        ),
        effect.none(),
      )
    }
    _, _ -> #(model, effect.none())
  }
}

/// Restore the most recent undone tree.
fn undo(model: Model) -> #(Model, effect.Effect(Msg)) {
  case model.undo {
    [previous, ..rest] -> {
      let #(editable, traced) = retrace(previous)
      #(
        Model(
          ..model,
          node: Some(previous),
          traced:,
          editable:,
          evaluated: evaluate_widget(previous),
          undo: rest,
          preview: None,
          editing: None,
        ),
        effect.none(),
      )
    }
    [] -> #(model, effect.none())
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
        node: None,
        traced: None,
        editable: None,
        undo: [],
        preview: None,
        editing: None,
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

/// Trace a tree and rebuild the editable widget tree. Returns
/// `#(editable, traced)`; both are None when the tracer refused the program.
fn retrace(
  node: patch.Tree,
) -> #(Option(handle.Editable), Option(provenance.Traced)) {
  case provenance.trace_program(node) {
    Ok(traced) -> #(Some(handle.from_traced(traced)), Some(traced))
    Error(_) -> #(None, None)
  }
}

/// The real interpreter's value for a tree, as the M0 display widget.
fn evaluate_widget(node: patch.Tree) -> Option(value.Widget) {
  case run.evaluate_node(node) {
    Ok(result) -> Some(value.from_value(result))
    Error(_) -> None
  }
}

/// A tree's value as text, for the preview's before/after.
fn value_text(node: patch.Tree) -> String {
  case run.evaluate_node(node) {
    Ok(result) -> provenance.show(result)
    Error(_) -> "(evaluation failed)"
  }
}

/// The IR node a replacement literal becomes. The span is a placeholder: the
/// edited value has no source text yet, and re-tracing recomputes paths.
fn replacement_for(
  kind: handle.Kind,
  text: String,
) -> Result(patch.Tree, String) {
  case kind {
    handle.IntKind ->
      case int.parse(text) {
        Ok(number) -> Ok(#(ir.Integer(number), #(0, 0)))
        Error(Nil) -> Error("not an integer: " <> text)
      }
    handle.StrKind -> Ok(#(ir.String(text), #(0, 0)))
  }
}

fn describe(failure: run.PipelineError) -> String {
  case failure {
    run.ParseFailure(message) -> "parse: " <> message
    run.EvalFailure(message) -> "evaluate: " <> message
  }
}

fn describe_patch_error(error: patch.PatchError) -> String {
  case error {
    patch.PathMismatch(what) -> "edit refused: " <> what
  }
}
