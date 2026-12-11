//// Evaluate EYG with the computer harness and resolve imports through Loam effects.

import eyg/hub/cache.{type Cache}
import eyg/interpreter/block
import eyg/interpreter/break
import eyg/interpreter/evaluation
import eyg/interpreter/expression
import eyg/interpreter/simple_debug
import eyg/interpreter/state
import eyg/interpreter/value as v
import eyg/ir/tree as ir
import eyg/parser/diagnostic
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import loam/platform/computer
import loam/source as source_io
import loam/system
import multiformats/cid/v1
import ogre/origin
import touch_grass/source

pub type Module =
  cache.Module(source.Location)

pub type Value =
  state.Value(source.Location)

pub type Scope =
  state.Scope(source.Location)

pub type Env =
  state.Env(source.Location)

pub type Stack =
  state.Stack(source.Location)

pub type Reason =
  state.Reason(source.Location)

pub type Debug =
  state.Debug(source.Location)

/// What a reference lookup fails with.
///
/// `Failed` is the lookup's own failure - a reason with no position of its
/// own. The caller pairs it with the position that asked for the reference.
/// `Inner` is a failure inside the resolved source: that source's position
/// and stack travel with the reason, so the report blames where the failure
/// happened instead of the import that reached it.
pub type Resolution {
  Failed(reason: Reason)
  Inner(debug: Debug)
}

pub type State {
  State(origin: origin.Origin, cache: Cache(source.Location))
}

pub fn block(source, scope, state) {
  evaluation.await(block.execute(source, scope))
  |> loop(state, block.resume)
}

/// Evaluate a program and say whether it performed an effect of its own.
///
/// The third element is `True` when the program performed at least one effect
/// through the computer harness - its own `perform`s - and `False` when it
/// evaluated without performing any. The module resolution the tool does to
/// run the program (fetching an import) does not count: a program that only
/// names a package has still done nothing itself. `eyg run` uses this to
/// report the program that produced nothing (corpus `C7`, `E3`, bottleneck
/// `bn15`) instead of exiting 0 in silence.
pub fn block_tracked(source, scope, state) {
  produced_loop(
    evaluation.await(block.execute(source, scope)),
    state,
    False,
    block.resume,
  )
}

/// Rebuild a failed reason back into full debug information
pub fn try_await(
  result: system.Effect(#(Result(t, Resolution), State)),
  meta: source.Location,
  env: Env,
  k: Stack,
  then: fn(t, State) -> system.Effect(#(Result(r, Debug), State)),
) -> system.Effect(#(Result(r, Debug), State)) {
  use #(result, state) <- system.then(result)
  case result {
    Ok(value) -> then(value, state)
    Error(resolution) ->
      case resolution {
        // The lookup itself failed: pair the reason with the position that
        // asked for the reference.
        Failed(reason) -> system.Done(#(Error(#(reason, meta, env, k)), state))
        // The failure happened inside the resolved source and carries its
        // own position and stack: let it travel unchanged.
        Inner(debug) -> system.Done(#(Error(debug), state))
      }
  }
}

pub fn loop(
  return: evaluation.Evaluation(a, b, source.Location),
  state: State,
  resume_interpreter: fn(Value, Env, Stack) -> Result(b, Debug),
) -> system.Effect(#(a, State)) {
  use #(value, state, _) <- system.then(produced_loop(
    return,
    state,
    False,
    resume_interpreter,
  ))
  system.Done(#(value, state))
}

fn produced_loop(
  return: evaluation.Evaluation(a, b, source.Location),
  state: State,
  produced: Bool,
  resume_interpreter: fn(Value, Env, Stack) -> Result(b, Debug),
) -> system.Effect(#(a, State, Bool)) {
  case return {
    evaluation.Done(return) -> system.Done(#(return, state, produced))
    evaluation.Conclude(#(reason, meta, env, k), resume) -> {
      use #(outcome, state, produced) <- system.then(case reason {
        break.UnhandledEffect(label, lift) ->
          case computer.cast(label, lift) {
            Ok(effect) -> {
              use value <- system.map(computer.extrinsic(effect, meta.origin))
              #(
                evaluation.then(
                  evaluation.await(resume_interpreter(value, env, k)),
                  resume,
                ),
                state,
                True,
              )
            }

            Error(reason) ->
              system.Done(#(
                resume(Error(#(reason, meta, env, k))),
                state,
                produced,
              ))
          }
        break.UndefinedReference(reference) -> {
          use #(result, state) <- system.map(lookup(
            reference,
            meta.origin,
            state,
          ))
          case result {
            Ok(value) -> #(
              evaluation.then(
                evaluation.await(resume_interpreter(value, env, k)),
                resume,
              ),
              state,
              produced,
            )
            Error(resolution) ->
              case resolution {
                Failed(reason) -> #(
                  resume(Error(#(reason, meta, env, k))),
                  state,
                  produced,
                )
                Inner(debug) -> #(resume(Error(debug)), state, produced)
              }
          }
        }

        _ ->
          system.Done(#(resume(Error(#(reason, meta, env, k))), state, produced))
      })
      produced_loop(outcome, state, produced, resume_interpreter)
    }
  }
}

fn update(state: State) -> system.Effect(State) {
  let #(cache, effects) = cache.flush(state.cache)
  case effects {
    [] -> system.Done(State(..state, cache:))
    _ -> {
      use applicable <- system.then(
        system.traverse(effects, do_effect(_, state)),
      )
      let cache = list.fold(applicable, cache, apply)
      update(State(..state, cache:))
    }
  }
}

fn do_effect(
  action: cache.Action,
  state: State,
) -> system.Effect(cache.ActionCompleted) {
  cache.compute(
    action,
    state.origin,
    fn(request) { system.Fetch(request, _) },
    fn(algorithm, bytes) { system.Hash(algorithm, bytes, _) },
  )(system.Done)
}

/// Send queued cache actions without waiting for all of them to complete.
pub fn flush(
  state: State,
  wrap: fn(cache.ActionCompleted) -> message,
) -> #(State, List(system.Effect(message))) {
  let #(cache, actions) = cache.flush(state.cache)
  let effects =
    list.map(actions, fn(action) { system.map(do_effect(action, state), wrap) })
  #(State(..state, cache:), effects)
}

pub fn apply(
  cache: Cache(source.Location),
  update: cache.ActionCompleted,
) -> Cache(source.Location) {
  case update {
    cache.FetchModuleCompleted(cid, _) -> {
      let #(cache, _done) =
        cache.update(cache, update, fn(_) {
          source.Location(source.Content(cid), source.Json)
        })
      cache
    }
    cache.PullPackagesCompleted(result) -> {
      let #(cache, _done) = cache.pull_packages_completed(cache, result)
      cache
    }
  }
}

/// lookup a reference from the hub. 
/// 
/// This function returns an effect that is complete when all lookups are done.
/// A new state is returned as references can have further dependencies
pub fn lookup(
  reference: ir.Reference,
  origin: source.Origin,
  state: State,
) -> system.Effect(#(Result(Value, Resolution), State)) {
  case reference {
    ir.Content(cid) -> hub_value(lookup_reference(cid, state))
    ir.Package(package) -> hub_value(lookup_package(package, state))
    ir.Version(package, version) ->
      hub_value(lookup_version(package, version, state))
    ir.Pinned(release) -> hub_value(lookup_pinned(release, state))
    ir.Relative(location:) ->
      lookup_relative(location, origin, state, lookup_at)
  }
}

/// A hub lookup fails without a position of its own: its reason becomes a
/// `Failed` resolution for the caller to pair.
fn hub_value(
  in: system.Effect(#(Result(Module, Reason), State)),
) -> system.Effect(#(Result(Value, Resolution), State)) {
  use #(result, state) <- system.map(in)
  #(
    result.map(result, fn(module) { module.value })
      |> result.map_error(Failed),
    state,
  )
}

fn lookup_at(reference, meta: source.Location, state) {
  lookup(reference, meta.origin, state)
}

pub fn take_type(in: system.Effect(#(Result(Module, _), State)), errors) {
  use #(result, state) <- system.map(in)
  #(
    result.map(result, fn(module) { module.type_ }) |> result.replace_error(Nil),
    state,
    errors,
  )
}

pub fn lookup_reference(
  cid: v1.Cid,
  state: State,
) -> system.Effect(#(Result(Module, Reason), State)) {
  // A pulled release does not fetch its module, so ask for the one being read.
  let cache = cache.fetch(state.cache, cid)
  use state <- system.map(update(State(..state, cache:)))
  let result = case cache.module(state.cache, cid) {
    cache.Available(module) -> Ok(module)
    cache.Unavailable(reason) -> Error(reason)
    cache.Unknown -> {
      // The module itself may have been fetched successfully; this branch
      // also fires when one of its dependencies couldn't be resolved. We
      // can't yet say *which* dep is missing, but we can keep the user
      // from chasing the wrong CID.
      abort(
        simple_debug.abort_fetch_prefix
        <> v1.to_string(cid)
        <> " (the module itself or one of its dependencies could not be fetched from "
        <> "$EYG_ORIGIN)",
      )
      |> Error()
    }
  }
  #(result, state)
}

pub fn lookup_package(
  package: String,
  state: State,
) -> system.Effect(#(Result(Module, Reason), State)) {
  let cache = cache.pull(state.cache)
  use state <- system.then(update(State(..state, cache:)))
  case cache.package(state.cache, package) {
    Ok(cache.Entry(module:, ..)) -> lookup_reference(module, state)
    Error(Nil) ->
      system.Done(#(Error(break.UndefinedReference(ir.Package(package))), state))
  }
}

pub fn lookup_version(
  package: String,
  version: Int,
  state: State,
) -> system.Effect(#(Result(Module, Reason), State)) {
  let cache = cache.pull(state.cache)
  use state <- system.then(update(State(..state, cache:)))
  case cache.unbound_release(state.cache, package, version) {
    Ok(module) -> lookup_reference(module, state)
    Error(Nil) ->
      system.Done(#(
        Error(break.UndefinedReference(ir.Version(package, version))),
        state,
      ))
  }
}

pub fn lookup_pinned(
  release: ir.Release,
  state: State,
) -> system.Effect(#(Result(Module, Reason), State)) {
  let cache = cache.pull(state.cache)
  use state <- system.then(update(State(..state, cache:)))

  case cache.release(state.cache, release) {
    cache.Available(resolved) -> lookup_reference(resolved, state)
    cache.Unknown ->
      system.Done(#(
        Error(abort(simple_debug.abort_package_prefix <> release.package)),
        state,
      ))
    cache.Unavailable(Nil) ->
      system.Done(#(Error(break.UndefinedReference(ir.Pinned(release:))), state))
  }
}

// used to handle cases where the runtime aborts the program
fn abort(reason: String) -> break.Reason(m, c) {
  break.UnhandledEffect("Abort", v.String(reason))
}

/// Evaluate a file module, using the supplied lookup for its dependencies.
///
/// A failure inside the module keeps its own position and stack: the module
/// is the source the reader can open, and the report blames the failure,
/// not the import that reached it.
pub fn lookup_relative(
  location: String,
  origin: source.Origin,
  state: State,
  lookup: fn(ir.Reference, source.Location, State) ->
    system.Effect(#(Result(Value, Resolution), State)),
) -> system.Effect(#(Result(Value, Resolution), State)) {
  use resolved <- system.then(source_io.resolve_filepath(origin, location))

  case resolved {
    Ok(path) -> {
      use code <- system.then(system.read_file(path))
      case code {
        Ok(code) ->
          case source.parse(code, source.Host(path:)) {
            Ok(source) -> {
              use #(result, state) <- system.then(pure_loop_with_lookup(
                expression.execute(source, []),
                state,
                lookup,
              ))
              case result {
                Ok(value) -> system.Done(#(Ok(value), state))
                Error(debug) -> system.Done(#(Error(Inner(debug)), state))
              }
            }
            Error(reason) ->
              system.Done(#(
                Error(
                  Failed(abort(
                    simple_debug.abort_parse_prefix
                    <> location
                    <> " "
                    <> string.replace(reason, "\n", " "),
                  )),
                ),
                state,
              ))
          }
        Error(_reason) ->
          system.Done(#(
            Error(Failed(abort(simple_debug.abort_read_prefix <> location))),
            state,
          ))
      }
    }
    Error(_) ->
      system.Done(#(
        Error(Failed(break.UndefinedReference(ir.Relative(location:)))),
        state,
      ))
  }
}

pub fn pure_loop(
  return: Result(Value, Debug),
  state: State,
) -> system.Effect(#(Result(Value, Debug), State)) {
  pure_loop_with_lookup(return, state, lookup_at)
}

fn pure_loop_with_lookup(
  return: Result(Value, Debug),
  state: State,
  lookup: fn(ir.Reference, source.Location, State) ->
    system.Effect(#(Result(Value, Resolution), State)),
) -> system.Effect(#(Result(Value, Debug), State)) {
  case return {
    Ok(return) -> system.Done(#(Ok(return), state))
    Error(#(reason, meta, env, k)) ->
      case reason {
        break.UndefinedReference(reference) -> {
          use value, state <- try_await(
            lookup(reference, meta, state),
            meta,
            env,
            k,
          )
          pure_loop_with_lookup(expression.resume(value, env, k), state, lookup)
        }
        _ -> system.Done(#(Error(#(reason, meta, env, k)), state))
      }
  }
}

/// One frame of the runtime stack trace - the failing expression's
/// meta (with `arg: None`) plus every closure or continuation call recorded by a
/// Trace frame on the continuation stack (with `arg: Some(value)`).
pub type Frame {
  Frame(location: source.Location, arg: Option(Value))
}

/// A runtime failure in the shared shape.
///
/// The failing expression is first, then every `Trace` frame on the
/// continuation stack - innermost first, so a failure inside a published module
/// still lists the user's call that reached it in order. The deepest frame whose
/// origin is a user-code origin (i.e. not `Content` or `Release`) is the primary
/// site: the one the reader can act on. Frames the tool has no text for are
/// marked as such by their mapping, not dropped.
pub fn diagnose(
  reason: Reason,
  location: source.Location,
  stack: Stack,
  cwd: String,
) -> diagnostic.Diagnostic {
  let frames = [Frame(location, None), ..collect_traces(stack, [])]
  let focus = find_focus(frames, 0)
  diagnostic.Diagnostic(
    stage: diagnostic.Run,
    severity: diagnostic.Error,
    message: simple_debug.describe(reason),
    cause: simple_debug.cause(reason),
    hint: Some(simple_debug.hint(reason)),
    sites: list.index_map(frames, fn(frame, index) {
      frame_site(frame, focus == Some(index), cwd)
    }),
  )
}

/// A runtime failure as the text a user sees.
pub fn render_error(
  reason: Reason,
  location: source.Location,
  stack: Stack,
  cwd: String,
) -> String {
  diagnose(reason, location, stack, cwd)
  |> list.wrap
  |> diagnostic.render
}

fn collect_traces(stack: Stack, acc: List(Frame)) -> List(Frame) {
  case stack {
    state.Empty -> list.reverse(acc)
    state.Stack(state.Trace(arg, _), meta, rest) ->
      collect_traces(rest, [Frame(meta, Some(arg)), ..acc])
    state.Stack(_, _, rest) -> collect_traces(rest, acc)
  }
}

/// Index of the deepest frame written by the user (i.e. backed by a
/// file, the REPL, inline code, or stdin).
fn find_focus(frames: List(Frame), i: Int) -> Option(Int) {
  case frames {
    [] -> None
    [Frame(source.Location(origin, _), _), ..rest] ->
      case origin {
        source.Content(_) | source.Release(..) -> find_focus(rest, i + 1)
        _ -> Some(i)
      }
  }
}

fn frame_site(frame: Frame, is_focus: Bool, cwd: String) -> diagnostic.Site {
  let Frame(source.Location(origin, content), arg) = frame
  let role = case is_focus {
    True -> diagnostic.Primary
    False -> diagnostic.Frame
  }
  let detail = case arg {
    Some(value) -> Some(simple_debug.inspect(value))
    None -> None
  }
  case content {
    source.Text(code:, span:) ->
      diagnostic.Site(
        role:,
        label: source.origin_label(origin, cwd),
        code:,
        span:,
        mapping: diagnostic.Text,
        detail:,
      )
    // A frame from published IR names a module; the tool has no text under its
    // span to excerpt.
    source.Json ->
      diagnostic.Site(
        role:,
        label: source.origin_label(origin, cwd),
        code: "",
        span: #(0, 0),
        mapping: diagnostic.NoText,
        detail:,
      )
  }
}
