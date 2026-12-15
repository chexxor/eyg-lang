import * as $json from "../../../gleam_json/gleam/json.mjs";
import * as $dynamic from "../../../gleam_stdlib/gleam/dynamic.mjs";
import * as $decode from "../../../gleam_stdlib/gleam/dynamic/decode.mjs";
import * as $list from "../../../gleam_stdlib/gleam/list.mjs";
import * as $pair from "../../../gleam_stdlib/gleam/pair.mjs";
import * as $result from "../../../gleam_stdlib/gleam/result.mjs";
import * as $string from "../../../gleam_stdlib/gleam/string.mjs";
import {
  Ok,
  Empty as $Empty,
  List$Empty$const as $List$Empty$const,
  prepend as listPrepend,
  CustomType as $CustomType,
} from "../../gleam.mjs";
import * as $lustre from "../../lustre.mjs";
import * as $query from "../../lustre/dev/query.mjs";
import * as $effect from "../../lustre/effect.mjs";
import * as $element from "../../lustre/element.mjs";
import * as $cache from "../../lustre/vdom/cache.mjs";
import * as $path from "../../lustre/vdom/path.mjs";

class Simulation extends $CustomType {
  constructor(update, view, history, html) {
    super();
    this.update = update;
    this.view = view;
    this.history = history;
    this.html = html;
  }
}

class History extends $CustomType {
  constructor(model, prev, future) {
    super();
    this.model = model;
    this.prev = prev;
    this.future = future;
  }
}

export class Dispatch extends $CustomType {
  constructor(message) {
    super();
    this.message = message;
  }
}
export const Event$Dispatch = (message) => new Dispatch(message);
export const Event$isDispatch = (value) => value instanceof Dispatch;
export const Event$Dispatch$message = (value) => value.message;
export const Event$Dispatch$0 = (value) => value.message;

export class Event extends $CustomType {
  constructor(target, name, data) {
    super();
    this.target = target;
    this.name = name;
    this.data = data;
  }
}
export const Event$Event = (target, name, data) =>
  new Event(target, name, data);
export const Event$isEvent = (value) => value instanceof Event;
export const Event$Event$target = (value) => value.target;
export const Event$Event$0 = (value) => value.target;
export const Event$Event$name = (value) => value.name;
export const Event$Event$1 = (value) => value.name;
export const Event$Event$data = (value) => value.data;
export const Event$Event$2 = (value) => value.data;

export class Problem extends $CustomType {
  constructor(name, message) {
    super();
    this.name = name;
    this.message = message;
  }
}
export const Event$Problem = (name, message) => new Problem(name, message);
export const Event$isProblem = (value) => value instanceof Problem;
export const Event$Problem$name = (value) => value.name;
export const Event$Problem$0 = (value) => value.name;
export const Event$Problem$message = (value) => value.message;
export const Event$Problem$1 = (value) => value.message;

/**
 * Construct a simulated simple Lustre application. The simulation can be started
 * with the [`start`](#start) function by providing the initial arguments for
 * your app's `init` function.
 *
 * DOM events and messages dispatched by effects can be simulated using the
 * [`event`](#event) and [`message`](#message) functions.
 */
export function simple(init, update, view) {
  return $lustre.simple(init, update, view);
}

/**
 * Construct a simulated Lustre application. The simulation can be started
 * with the [`start`](#start) function by providing the initial arguments for
 * your app's `init` function.
 *
 * DOM events and messages dispatched by effects can be simulated using the
 * [`event`](#event) and [`message`](#message) functions.
 *
 * > **Note**: simulated apps do not run any effects! You can simulate the result
 * > of an effect by using the [`message`](#message) function, but to test side
 * > effects you should test your application in a real environment.
 */
export function application(init, update, view) {
  return $lustre.application(init, update, view);
}

/**
 * Start a simulated Lustre application. Once a simulation is running you can
 * use the [`message`](#message) and [`event`](#event) functions to simulate
 * events.
 *
 * > **Note**: effects produced by a simulated application are never run.
 */
export function start(app, args) {
  let $ = app.init(args);
  let model$1 = $[0];
  let html = app.view(model$1);
  let history$1 = new History(model$1, $List$Empty$const, $List$Empty$const);
  return new Simulation(app.update, app.view, history$1, html);
}

function push_event(history, model, event) {
  return new History(
    model,
    listPrepend([event, history.model], history.prev),
    $List$Empty$const,
  );
}

/**
 * Simulate a message sent directly to the runtime. This is often used to mimic
 * the result of some effect you would have run in a real environment. For example,
 * you might simulate a click event on a login button and then simulate the
 * successful response from the server by calling this function with the message
 * you would dispatch from the effect:
 *
 * ```gleam
 * import birdie
 * import lustre/dev/simulate
 * import lustre/dev/query
 * import lustre/element
 *
 * pub fn login_test() {
 *   let app = simulate.application(init:, update:, view:)
 *   let login_button = query.element(matching: query.id("login"))
 *   let user = User(name: "Lucy")
 *
 *   simulate.start(app, Nil)
 *   |> simulate.event(on: login_button, name: "click", data: [])
 *   // Simulate a successful response from the server
 *   |> simulate.message(ApiReturnedUser(Ok(user)))
 *   |> simulate.view
 *   |> element.to_readable_string
 *   |> birdie.snap("Successful login")
 * }
 * ```
 *
 * > **Note**: your app's `view` function will probably be rendering quite a lot
 * > of HTML! To make your snapshots more meaningful, you might want to couple
 * > this with the [`query`](./query.html) module to only snapshot parts of the
 * > page that are relevant to the test.
 */
export function message(simulation, message) {
  let $ = simulation.update(simulation.history.model, message);
  let model$1 = $[0];
  let html = simulation.view(model$1);
  let history$1 = push_event(simulation.history, model$1, new Dispatch(message));
  return new Simulation(simulation.update, simulation.view, history$1, html);
}

/**
 * Log a problem that occurred during the simulation. This function is useful for
 * external packages that want to provide functions to simulate certain effects
 * that may fail in the real world. For example, a routing package may log a
 * problem if a link has an invalid `href` attribute that would cause no message
 * to be dispatched.
 *
 * > **Note**: logging a problem will not stop the simulation from running, just
 * > like a real application!
 */
export function problem(simulation, name, message) {
  let history$1 = push_event(
    simulation.history,
    simulation.history.model,
    new Problem(name, message),
  );
  return new Simulation(
    simulation.update,
    simulation.view,
    history$1,
    simulation.html,
  );
}

/**
 * Simulate a DOM event on the first element that matches the given query. The
 * payload represents a simulated event object, and should be used to pass data
 * you expect your event handlers to decode.
 *
 * If no element matches the query, an [`EventTargetNotFound`](#Event) event is
 * logged in the simulation history. If an element is found, but the application
 * has no handler for the event, the [`EventHandlerNotFound`](#Event) event is
 * logged instead.
 *
 * > **Note**: this is not a perfect simulation of a real DOM event. There is no
 * > capture phase of a simulated event and simulated events will not bubble up
 * > to parent elements.
 */
export function event(simulation, query, event, payload) {
  let result = $result.try$(
    $result.replace_error(
      $query.find_path(simulation.html, query, 0, $path.root),
      problem(
        simulation,
        "EventTargetNotFound",
        "No element matching " + $query.to_readable_string(query),
      ),
    ),
    (_use0) => {
      let path = _use0[1];
      let events = $cache.from_node(simulation.html);
      let data = $json.object(payload);
      return $result.try$(
        $result.replace_error(
          $pair.second(
            $cache.handle(
              events,
              $path.to_string(path),
              event,
              (() => {
                let _pipe = data;
                let _pipe$1 = $json.to_string(_pipe);
                let _pipe$2 = $json.parse(_pipe$1, $decode.dynamic);
                return $result.unwrap(
                  _pipe$2,
                  $dynamic.properties($List$Empty$const),
                );
              })(),
            ),
          ),
          problem(
            simulation,
            "EventHandlerNotFound",
            (("No " + event) + " handler for element matching ") + $query.to_readable_string(
              query,
            ),
          ),
        ),
        (handler) => {
          let $ = simulation.update(simulation.history.model, handler.message);
          let model$1 = $[0];
          let html = simulation.view(model$1);
          let history$1 = push_event(
            simulation.history,
            model$1,
            new Event(query, event, data),
          );
          return new Ok(
            new Simulation(simulation.update, simulation.view, history$1, html),
          );
        },
      );
    },
  );
  if (result instanceof Ok) {
    let simulation$1 = result[0];
    return simulation$1;
  } else {
    let problem$1 = result[0];
    return problem$1;
  }
}

/**
 * A convenience function that simulates a click event on the first element
 * matching the given query. This event will have no payload and is only
 * appropriate for event handlers that use Lustre's `on_click` handler or custom
 * handlers that do not decode the event payload.
 */
export function click(simulation, query) {
  return event(simulation, query, "click", $List$Empty$const);
}

/**
 * Simulate an input event on the first element matching the given query. This
 * helper has an event payload that looks like this:
 *
 * ```json
 * {
 *   "target": {
 *     "value": value
 *   }
 * }
 * ```
 *
 * and is appropriate for event handlers that use Lustre's `on_input` handler
 * or custom handlers that only decode the event target value.
 */
export function input(simulation, query, value) {
  return event(
    simulation,
    query,
    "input",
    listPrepend(
      [
        "target",
        $json.object(
          listPrepend(["value", $json.string(value)], $List$Empty$const),
        ),
      ],
      $List$Empty$const,
    ),
  );
}

/**
 * Simulate multiple input events on the first element matching the given query.
 * The provided `text` will be split into graphemes and accumulated into successive
 * input events.
 * 
 * ```gleam
 * assert typing(simulation, on: query, text: "hello") == {
 *   simulation
 *   |> input(on: query, value: "h")
 *   |> input(on: query, value: "he")
 *   |> input(on: query, value: "hel")
 *   |> input(on: query, value: "hell")
 *   |> input(on: query, value: "hello")
 * }
 * ``` 
 * 
 * Each input event has an event payload that looks like this:
 *
 * ```json
 * {
 *   "target": {
 *     "value": value
 *   }
 * }
 * ```
 *
 * and is appropriate for event handlers that use Lustre's `on_input` handler
 * or custom handlers that only decode the event target value.
 */
export function typing(simulation, query, value) {
  let _pipe = $string.to_graphemes(value);
  let _pipe$1 = $list.scan(_pipe, "", $string.append);
  return $list.fold(
    _pipe$1,
    simulation,
    (simulation, value) => { return input(simulation, query, value); },
  );
}

/**
 * Simulate a submit event on the first element matching the given query. The
 * simulated event payload looks like this:
 *
 * ```json
 * {
 *   "detail": {
 *     "formData": [
 *       ...
 *     ]
 *   }
 * }
 * ```
 *
 * and is appropriate for event handlers that use Lustre's `on_submit` handler
 * or custom handlers that only decode the non-standard `detail.formData`
 * property.
 */
export function submit(simulation, query, form_data) {
  return event(
    simulation,
    query,
    "submit",
    listPrepend(
      [
        "detail",
        $json.object(
          listPrepend(
            [
              "formData",
              $json.array(
                form_data,
                (entry) => {
                  return $json.preprocessed_array(
                    listPrepend(
                      $json.string(entry[0]),
                      listPrepend($json.string(entry[1]), $List$Empty$const),
                    ),
                  );
                },
              ),
            ],
            $List$Empty$const,
          ),
        ),
      ],
      $List$Empty$const,
    ),
  );
}

/**
 * Simulate a change event on the first element matching the given query: typically
 * an `<input>`, `<select>`, or `<textarea>` element. The simulated event payload
 * looks like this:
 * 
 * ```json
 * {
 *   "target": {
 *     "value": value
 *   }
 * }
 * ```
 *
 * and is appropriate for event handlers that use Lustre's `on_change` handler
 * or custom handlers that only decode the event target value.
 *
 * For checkbox inputs (`<input type="checkbox">`), you can use the [`check`](#check)
 * function instead.
 */
export function change(simulation, query, value) {
  return event(
    simulation,
    query,
    "change",
    listPrepend(
      [
        "target",
        $json.object(
          listPrepend(["value", $json.string(value)], $List$Empty$const),
        ),
      ],
      $List$Empty$const,
    ),
  );
}

/**
 * Simulate a change event on the first element matching the given query. This
 * helper has an event payload that looks like this:
 *
 * ```json
 * {
 *   "target": {
 *     "checked": value
 *   }
 * }
 * ```
 *
 * and is appropriate for event handlers that use Lustre's `on_check` handler
 * or custom handlers that only decode the event target's `checked` property.
 */
export function check(simulation, query, value) {
  return event(
    simulation,
    query,
    "change",
    listPrepend(
      [
        "target",
        $json.object(
          listPrepend(["checked", $json.bool(value)], $List$Empty$const),
        ),
      ],
      $List$Empty$const,
    ),
  );
}

/**
 * Step the simulation state backward by one step. If the simulation is already
 * at the beginning, this function is a no-op.
 */
export function step_back(simulation) {
  let $ = simulation.history;
  let $1 = $.prev;
  if ($1 instanceof $Empty) {
    return simulation;
  } else {
    let model$1 = $.model;
    let future = $.future;
    let prev = $1.tail;
    let event$1 = $1.head[0];
    let previous = $1.head[1];
    let history$1 = new History(
      previous,
      prev,
      listPrepend([event$1, model$1], future),
    );
    let html = simulation.view(previous);
    return new Simulation(simulation.update, simulation.view, history$1, html);
  }
}

/**
 * Rewind the simulation state back to the beginning.
 */
export function restart(loop$simulation) {
  while (true) {
    let simulation = loop$simulation;
    let $ = step_back(simulation);
    if ($.history.prev instanceof $Empty) {
      return $;
    } else {
      let simulation$1 = $;
      loop$simulation = simulation$1;
    }
  }
}

/**
 * Step the simulation state forward by one step. If the simulation is already
 * at the latest step, this function is a no-op.
 */
export function step_forward(simulation) {
  let $ = simulation.history;
  let $1 = $.future;
  if ($1 instanceof $Empty) {
    return simulation;
  } else {
    let model$1 = $.model;
    let prev = $.prev;
    let future = $1.tail;
    let event$1 = $1.head[0];
    let next = $1.head[1];
    let history$1 = new History(
      next,
      listPrepend([event$1, model$1], prev),
      future,
    );
    let html = simulation.view(next);
    return new Simulation(simulation.update, simulation.view, history$1, html);
  }
}

/**
 * Jump the simulation state forward or backward by the given number of steps.
 */
export function jump(loop$simulation, loop$steps) {
  while (true) {
    let simulation = loop$simulation;
    let steps = loop$steps;
    let s = steps;
    if (s > 0) {
      let _pipe = step_forward(simulation);
      loop$simulation = _pipe;
      loop$steps = s - 1;
    } else {
      let s$1 = steps;
      if (s$1 < 0) {
        let _pipe$1 = step_back(simulation);
        loop$simulation = _pipe$1;
        loop$steps = s$1 + 1;
      } else {
        return simulation;
      }
    }
  }
}

/**
 * Introspect the current `model` of a running simulation. This can be useful
 * to debug why a simulation is not producing the view you expect.
 */
export function model(simulation) {
  return simulation.history.model;
}

/**
 * Introspect the current `view` of a running simulation. Typically you would
 * use this with a snapshot testing library like [`birdie`](https://hexdocs.pm/birdie/index.html)
 * and/or with the [`query`](./query.html) api to make assertions about the state
 * of the page.
 */
export function view(simulation) {
  return simulation.html;
}

function do_history(history) {
  let _pipe = history.future;
  let _pipe$1 = $list.map(_pipe, $pair.first);
  return ((_capture) => {
    return $list.fold(
      history.prev,
      _capture,
      (events, entry) => { return listPrepend(entry[0], events); },
    );
  })(_pipe$1);
}

/**
 * Receive the full [`Event`](#Event) log of a running simulation. You can use
 * this to produce more detailed snapshots by also rendering the sequence of
 * events that produced the given view.
 *
 * In addition to simulated DOM events and message dispatch, the event log will
 * also include entries for when the queried event target could not be found in
 * the view and cases where an event was fired but not handled by your application.
 */
export function history(simulation) {
  return do_history(simulation.history);
}

/**
 * Recieve the current [`Event`](#Event) log of a running simulation. Compared
 * to [`history`](#history), this function is useful if you have used functions
 * like [`step_back`](#step_back) or [`jump`](#jump) as it will only report the
 * sequence of events that have occurred up to the current point in the simulation.
 *
 * You can use this to produce more detailed snapshots by also rendering the
 * sequence of events that produced the given view.
 *  
 * In addition to simulated DOM events and message dispatch, the event log will
 * also include entries for when the queried event target could not be found in
 * the view and cases where an event was fired but not handled by your application.
 */
export function current_history(simulation) {
  return $list.fold(
    simulation.history.prev,
    $List$Empty$const,
    (events, entry) => { return listPrepend(entry[0], events); },
  );
}
