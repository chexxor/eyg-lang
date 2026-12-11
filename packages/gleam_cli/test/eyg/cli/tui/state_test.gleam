import etui/backend
import eyg/analysis/type_/isomorphic as t
import eyg/cli/tui/helpers as h
import eyg/cli/tui/state
import eyg/interpreter/value
import gleam/option.{None, Some}
import loam/system
import morph/buffer
import morph/repl/history

pub fn exit_in_program_stops_run_test() {
  let #(state, effects) =
    state.init([], h.execute_state())
    |> h.with_code("let x = perform Sleep(200) let x = perform Exit(9) 10")
    |> state.update(state.Input(backend.KeyPress("enter")))
  let assert [system.Wait(200, _resume)] = effects
  let message = state.Task(state.EffectHandled(state.counter - 1, value.unit()))
  let #(state, effects) = state.update(state, message)
  assert [] == effects
  let assert [history.Entry(outcome, effects:, buffer: _)] = state.history
  assert [#("Sleep", #(value.Integer(200), value.unit()))] == effects
  assert history.Aborted("Exited with status 9") == outcome
}

pub fn cancel_program_test() {
  let #(state, effects) =
    state.init([], h.execute_state())
    |> h.with_code("let x = perform Sleep(200) 10")
    |> state.update(state.Input(backend.KeyPress("enter")))
  let assert [system.Wait(200, _resume)] = effects
  let message = state.Input(backend.KeyPress("esc"))
  let #(state, effects) = state.update(state, message)
  assert [] == effects
  let assert [history.Entry(outcome, effects:, buffer: _)] = state.history
  assert [] == effects
  assert history.Aborted("Cancelled") == outcome
}

pub fn cancel_standard_in_returns_error_to_program_test() {
  let #(state, effects) =
    state.init([], h.execute_state())
    |> h.with_code(
      "match perform StandardIn({}) {
        Ok(_) -> { \"unexpected input\" }
        Error(reason) -> { reason }
      }",
    )
    |> state.update(state.Input(backend.KeyPress("enter")))
  assert [] == effects
  let assert state.FreeInput(_, state.ReplyStandardIn(..)) = state.mode

  let #(state, effects) =
    state.update(state, state.Input(backend.KeyPress("esc")))
  assert [] == effects
  assert state.Navigating == state.mode
  let assert [history.Entry(outcome:, effects:, ..)] = state.history
  assert history.Success(Some(value.String("Cancelled"))) == outcome
  assert [
      #("StandardIn", #(value.unit(), value.error(value.String("Cancelled")))),
    ]
    == effects
}

pub fn edits_are_checked_before_returning_to_the_view_test() {
  let initial = state.init([], h.execute_state())
  let assert #(edited, []) =
    state.update(initial, state.Input(backend.Paste("42")))
  assert Ok(t.Integer) == buffer.target_type(edited.buffer)
  let assert #(undone, []) = h.key(edited, "z")
  let assert Some(_) = undone.buffer.analysis
  assert buffer.source(initial.buffer) == buffer.source(undone.buffer)
  let assert #(redone, []) = h.key(undone, "Z")
  assert Ok(t.Integer) == buffer.target_type(redone.buffer)
}

pub fn hole_suggestions_for_integer_hole_test() {
  let #(state, _) =
    state.init([], h.execute_state())
    |> h.with_code("!int_add(2, todo)")
    |> state.update(state.Input(backend.KeyPress(" ")))
  assert ["0", "1"] == state.hole_suggestions(state)
}

pub fn hole_suggestions_include_matching_scope_variables_test() {
  let #(state, _) =
    state.init([], h.execute_state())
    |> h.with_code("let n = 42 !int_add(n, todo)")
    |> state.update(state.Input(backend.KeyPress(" ")))
  assert ["n", "0", "1"] == state.hole_suggestions(state)
}

pub fn tab_opens_suggestions_and_chosen_value_fills_the_hole_test() {
  let #(state, _) =
    state.init([], h.execute_state())
    |> h.with_code("!int_add(2, todo)")
    |> state.update(state.Input(backend.KeyPress(" ")))
  let #(picked, _) = state.update(state, state.Input(backend.KeyPress("tab")))
  let assert state.PickSingle(_, _) = picked.mode
  let #(selected, _) = h.key(picked, "down")
  let #(filled, _) = h.key(selected, "enter")
  assert state.Navigating == filled.mode
  assert None == filled.message
  assert Ok(t.Integer) == buffer.target_type(filled.buffer)
}

pub fn tab_outside_a_hole_reports_no_suggestion_test() {
  let initial = h.with_code(state.init([], h.execute_state()), "42")
  let #(edited, _) = h.key(initial, "tab")
  assert Some("No suggestion for this hole") == edited.message
}

pub fn mouse_wheel_scrolls_the_window_and_keys_return_it_test() {
  let initial = h.with_code(state.init([], h.execute_state()), "let x = 1")
  assert 0 == initial.scroll
  let #(scrolled, _) =
    state.update(
      initial,
      state.Input(backend.MouseScroll(x: 0, y: 0, up: True)),
    )
  let #(scrolled, _) =
    state.update(
      scrolled,
      state.Input(backend.MouseScroll(x: 0, y: 0, up: True)),
    )
  assert 2 == scrolled.scroll
  let #(back, _) =
    state.update(
      scrolled,
      state.Input(backend.MouseScroll(x: 0, y: 0, up: False)),
    )
  assert 1 == back.scroll
  // Scrolling down past the pinned end clamps at 0.
  let #(bottom, _) =
    state.update(back, state.Input(backend.MouseScroll(x: 0, y: 0, up: False)))
  assert 0 == bottom.scroll
  // Any key press returns the view to the live end.
  let #(scrolled, _) =
    state.update(bottom, state.Input(backend.MouseScroll(x: 0, y: 0, up: True)))
  let #(returned, _) =
    state.update(scrolled, state.Input(backend.KeyPress("esc")))
  assert 0 == returned.scroll
}

pub fn mouse_wheel_is_ignored_outside_navigating_test() {
  let initial = h.with_code(state.init([], h.execute_state()), "42")
  let #(editing, _) = h.key(initial, "n")
  let assert state.FreeInput(_, _) = editing.mode
  let #(edited, _) =
    state.update(
      editing,
      state.Input(backend.MouseScroll(x: 0, y: 0, up: True)),
    )
  assert 0 == edited.scroll
}
