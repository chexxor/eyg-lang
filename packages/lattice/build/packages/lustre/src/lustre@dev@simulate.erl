-module(lustre@dev@simulate).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([simple/3, application/3, start/2, message/2, problem/3, event/4, click/2, input/3, typing/3, submit/3, change/3, check/3, step_back/1, restart/1, step_forward/1, jump/2, model/1, view/1, history/1, current_history/1]).
-export_type([simulation/2, history/2, event/1]).

-opaque simulation(NYT, NYU) :: {simulation, fun((NYT, NYU) -> {NYT, lustre@effect:effect(NYU)}), fun((NYT) -> lustre@vdom@vnode:element(NYU)), history(NYT, NYU), lustre@vdom@vnode:element(NYU)}.

-type history(NYV, NYW) :: {history, NYV, list({event(NYW), NYV}), list({event(NYW), NYV})}.

-type event(NYX) :: {dispatch, NYX} | {event, lustre@dev@query:'query'(), binary(), gleam@json:json()} | {problem, binary(), binary()}.

-spec simple(fun((NZE) -> NZF), fun((NZF, NZG) -> NZF), fun((NZF) -> lustre@vdom@vnode:element(NZG))) -> lustre@runtime@app:app(NZE, NZF, NZG).
-doc(~" Construct a simulated simple Lustre application. The simulation can be started
 with the [`start`](#start) function by providing the initial arguments for
 your app's `init` function.

 DOM events and messages dispatched by effects can be simulated using the
 [`event`](#event) and [`message`](#message) functions.
").
simple(Init, Update, View) ->
    lustre:simple(Init, Update, View).

-spec application(fun((NZL) -> {NZM, lustre@effect:effect(NZN)}), fun((NZM, NZN) -> {NZM, lustre@effect:effect(NZN)}), fun((NZM) -> lustre@vdom@vnode:element(NZN))) -> lustre@runtime@app:app(NZL, NZM, NZN).
-doc(~" Construct a simulated Lustre application. The simulation can be started
 with the [`start`](#start) function by providing the initial arguments for
 your app's `init` function.

 DOM events and messages dispatched by effects can be simulated using the
 [`event`](#event) and [`message`](#message) functions.

 > **Note**: simulated apps do not run any effects! You can simulate the result
 > of an effect by using the [`message`](#message) function, but to test side
 > effects you should test your application in a real environment.
").
application(Init, Update, View) ->
    lustre:application(Init, Update, View).

-spec start(lustre@runtime@app:app(NZU, NZV, NZW), NZU) -> simulation(NZV, NZW).
-doc(~" Start a simulated Lustre application. Once a simulation is running you can
 use the [`message`](#message) and [`event`](#event) functions to simulate
 events.

 > **Note**: effects produced by a simulated application are never run.
 ").
start(App, Args) ->
    {Model, _} = (erlang:element(3, App))(Args),
    Html = (erlang:element(5, App))(Model),
    History = {history, Model, [], []},
    {simulation, erlang:element(4, App), erlang:element(5, App), History, Html}.

-spec push_event(history(OAC, OAD), OAC, event(OAD)) -> history(OAC, OAD).
push_event(History, Model, Event) ->
    {history, Model, [{Event, erlang:element(2, History)} | erlang:element(3, History)], []}.

-spec message(simulation(OAJ, OAK), OAK) -> simulation(OAJ, OAK).
-doc(~" Simulate a message sent directly to the runtime. This is often used to mimic
 the result of some effect you would have run in a real environment. For example,
 you might simulate a click event on a login button and then simulate the
 successful response from the server by calling this function with the message
 you would dispatch from the effect:

 ```gleam
 import birdie
 import lustre/dev/simulate
 import lustre/dev/query
 import lustre/element

 pub fn login_test() {
   let app = simulate.application(init:, update:, view:)
   let login_button = query.element(matching: query.id(\"login\"))
   let user = User(name: \"Lucy\")

   simulate.start(app, Nil)
   |> simulate.event(on: login_button, name: \"click\", data: [])
   // Simulate a successful response from the server
   |> simulate.message(ApiReturnedUser(Ok(user)))
   |> simulate.view
   |> element.to_readable_string
   |> birdie.snap(\"Successful login\")
 }
 ```

 > **Note**: your app's `view` function will probably be rendering quite a lot
 > of HTML! To make your snapshots more meaningful, you might want to couple
 > this with the [`query`](./query.html) module to only snapshot parts of the
 > page that are relevant to the test.
").
message(Simulation, Message) ->
    {Model, _} = (erlang:element(2, Simulation))(erlang:element(2, erlang:element(4, Simulation)), Message),
    Html = (erlang:element(3, Simulation))(Model),
    History = push_event(erlang:element(4, Simulation), Model, {dispatch, Message}),
    {simulation, erlang:element(2, Simulation), erlang:element(3, Simulation), History, Html}.

-spec problem(simulation(OCH, OCI), binary(), binary()) -> simulation(OCH, OCI).
-doc(~" Log a problem that occurred during the simulation. This function is useful for
 external packages that want to provide functions to simulate certain effects
 that may fail in the real world. For example, a routing package may log a
 problem if a link has an invalid `href` attribute that would cause no message
 to be dispatched.

 > **Note**: logging a problem will not stop the simulation from running, just
 > like a real application!
").
problem(Simulation, Name, Message) ->
    History = push_event(erlang:element(4, Simulation), erlang:element(2, erlang:element(4, Simulation)), {problem, Name, Message}),
    {simulation, erlang:element(2, Simulation), erlang:element(3, Simulation), History, erlang:element(5, Simulation)}.

-spec event(simulation(OAP, OAQ), lustre@dev@query:'query'(), binary(), list({binary(), gleam@json:json()})) -> simulation(OAP, OAQ).
-doc(~" Simulate a DOM event on the first element that matches the given query. The
 payload represents a simulated event object, and should be used to pass data
 you expect your event handlers to decode.

 If no element matches the query, an [`EventTargetNotFound`](#Event) event is
 logged in the simulation history. If an element is found, but the application
 has no handler for the event, the [`EventHandlerNotFound`](#Event) event is
 logged instead.

 > **Note**: this is not a perfect simulation of a real DOM event. There is no
 > capture phase of a simulated event and simulated events will not bubble up
 > to parent elements.
").
event(Simulation, Query, Event, Payload) ->
    Result = begin
        gleam@result:'try'(gleam@result:replace_error(lustre@dev@query:find_path(erlang:element(5, Simulation), Query, 0, root), problem(Simulation, ~"EventTargetNotFound", <<"No element matching "/utf8, (lustre@dev@query:to_readable_string(Query))/binary>>)), fun(_use0) ->
            {_, Path} = _use0,
            Events = lustre@vdom@cache:from_node(erlang:element(5, Simulation)),
            Data = gleam@json:object(Payload),
            gleam@result:'try'(gleam@result:replace_error(gleam@pair:second(lustre@vdom@cache:handle(Events, lustre@vdom@path:to_string(Path), Event, begin
                _pipe = Data,
                _pipe@1 = gleam@json:to_string(_pipe),
                _pipe@2 = gleam@json:parse(_pipe@1, {decoder, fun gleam@dynamic@decode:decode_dynamic/1}),
                gleam@result:unwrap(_pipe@2, gleam@dynamic:properties([]))
            end)), problem(Simulation, ~"EventHandlerNotFound", <<<<<<"No "/utf8, Event/binary>>/binary, " handler for element matching "/utf8>>/binary, (lustre@dev@query:to_readable_string(Query))/binary>>)), fun(Handler) ->
                {Model, _} = (erlang:element(2, Simulation))(erlang:element(2, erlang:element(4, Simulation)), erlang:element(4, Handler)),
                Html = (erlang:element(3, Simulation))(Model),
                History = push_event(erlang:element(4, Simulation), Model, {event, Query, Event, Data}),
                {ok, {simulation, erlang:element(2, Simulation), erlang:element(3, Simulation), History, Html}}
            end)
        end)
    end,
    case Result of
        {ok, Simulation@1} ->
            Simulation@1;

        {error, Problem} ->
            Problem
    end.

-spec click(simulation(OAW, OAX), lustre@dev@query:'query'()) -> simulation(OAW, OAX).
-doc(~" A convenience function that simulates a click event on the first element
 matching the given query. This event will have no payload and is only
 appropriate for event handlers that use Lustre's `on_click` handler or custom
 handlers that do not decode the event payload.
").
click(Simulation, Query) ->
    event(Simulation, Query, ~"click", []).

-spec input(simulation(OBC, OBD), lustre@dev@query:'query'(), binary()) -> simulation(OBC, OBD).
-doc(~" Simulate an input event on the first element matching the given query. This
 helper has an event payload that looks like this:

 ```json
 {
   \"target\": {
     \"value\": value
   }
 }
 ```

 and is appropriate for event handlers that use Lustre's `on_input` handler
 or custom handlers that only decode the event target value.
").
input(Simulation, Query, Value) ->
    event(Simulation, Query, ~"input", [{~"target", gleam@json:object([{~"value", gleam@json:string(Value)}])}]).

-spec typing(simulation(OBI, OBJ), lustre@dev@query:'query'(), binary()) -> simulation(OBI, OBJ).
-doc(~" Simulate multiple input events on the first element matching the given query.
 The provided `text` will be split into graphemes and accumulated into successive
 input events.
 
 ```gleam
 assert typing(simulation, on: query, text: \"hello\") == {
   simulation
   |> input(on: query, value: \"h\")
   |> input(on: query, value: \"he\")
   |> input(on: query, value: \"hel\")
   |> input(on: query, value: \"hell\")
   |> input(on: query, value: \"hello\")
 }
 ``` 
 
 Each input event has an event payload that looks like this:

 ```json
 {
   \"target\": {
     \"value\": value
   }
 }
 ```

 and is appropriate for event handlers that use Lustre's `on_input` handler
 or custom handlers that only decode the event target value.
").
typing(Simulation, Query, Value) ->
    _pipe = gleam@string:to_graphemes(Value),
    _pipe@1 = gleam@list:scan(_pipe, ~"", fun gleam@string:append/2),
    gleam@list:fold(_pipe@1, Simulation, fun(Simulation@1, Value@1) ->
        input(Simulation@1, Query, Value@1)
    end).

-spec submit(simulation(OBO, OBP), lustre@dev@query:'query'(), list({binary(), binary()})) -> simulation(OBO, OBP).
-doc(~" Simulate a submit event on the first element matching the given query. The
 simulated event payload looks like this:

 ```json
 {
   \"detail\": {
     \"formData\": [
       ...
     ]
   }
 }
 ```

 and is appropriate for event handlers that use Lustre's `on_submit` handler
 or custom handlers that only decode the non-standard `detail.formData`
 property.
").
submit(Simulation, Query, Form_data) ->
    event(Simulation, Query, ~"submit", [{~"detail", gleam@json:object([{~"formData", gleam@json:array(Form_data, fun(Entry) ->
        gleam@json:preprocessed_array([gleam@json:string(erlang:element(1, Entry)), gleam@json:string(erlang:element(2, Entry))])
    end)}])}]).

-spec change(simulation(OBV, OBW), lustre@dev@query:'query'(), binary()) -> simulation(OBV, OBW).
-doc(~" Simulate a change event on the first element matching the given query: typically
 an `<input>`, `<select>`, or `<textarea>` element. The simulated event payload
 looks like this:
 
 ```json
 {
   \"target\": {
     \"value\": value
   }
 }
 ```

 and is appropriate for event handlers that use Lustre's `on_change` handler
 or custom handlers that only decode the event target value.

 For checkbox inputs (`<input type=\"checkbox\">`), you can use the [`check`](#check)
 function instead.
 ").
change(Simulation, Query, Value) ->
    event(Simulation, Query, ~"change", [{~"target", gleam@json:object([{~"value", gleam@json:string(Value)}])}]).

-spec check(simulation(OCB, OCC), lustre@dev@query:'query'(), boolean()) -> simulation(OCB, OCC).
-doc(~" Simulate a change event on the first element matching the given query. This
 helper has an event payload that looks like this:

 ```json
 {
   \"target\": {
     \"checked\": value
   }
 }
 ```

 and is appropriate for event handlers that use Lustre's `on_check` handler
 or custom handlers that only decode the event target's `checked` property.
").
check(Simulation, Query, Value) ->
    event(Simulation, Query, ~"change", [{~"target", gleam@json:object([{~"checked", gleam@json:bool(Value)}])}]).

-spec step_back(simulation(OCZ, ODA)) -> simulation(OCZ, ODA).
-doc(~" Step the simulation state backward by one step. If the simulation is already
 at the beginning, this function is a no-op.
 ").
step_back(Simulation) ->
    case erlang:element(4, Simulation) of
        {history, _, [], _} ->
            Simulation;

        {history, Model, [{Event, Previous} | Prev], Future} ->
            History = {history, Previous, Prev, [{Event, Model} | Future]},
            Html = (erlang:element(3, Simulation))(Previous),
            {simulation, erlang:element(2, Simulation), erlang:element(3, Simulation), History, Html}
    end.

-spec restart(simulation(OCN, OCO)) -> simulation(OCN, OCO).
-doc(~" Rewind the simulation state back to the beginning. 
 ").
restart(Simulation) ->
    case step_back(Simulation) of
        {simulation, _, _, {history, _, [], _}, _} = Simulation@1 ->
            Simulation@1;

        Simulation@2 ->
            restart(Simulation@2)
    end.

-spec step_forward(simulation(ODF, ODG)) -> simulation(ODF, ODG).
-doc(~" Step the simulation state forward by one step. If the simulation is already
 at the latest step, this function is a no-op.
 ").
step_forward(Simulation) ->
    case erlang:element(4, Simulation) of
        {history, _, _, []} ->
            Simulation;

        {history, Model, Prev, [{Event, Next} | Future]} ->
            History = {history, Next, [{Event, Model} | Prev], Future},
            Html = (erlang:element(3, Simulation))(Next),
            {simulation, erlang:element(2, Simulation), erlang:element(3, Simulation), History, Html}
    end.

-spec jump(simulation(OCT, OCU), integer()) -> simulation(OCT, OCU).
-doc(~" Jump the simulation state forward or backward by the given number of steps.
 
 ").
jump(Simulation, Steps) ->
    case Steps of
        S when S > 0 ->
            _pipe = step_forward(Simulation),
            jump(_pipe, S - 1);

        S@1 when S@1 < 0 ->
            _pipe@1 = step_back(Simulation),
            jump(_pipe@1, S@1 + 1);

        _ ->
            Simulation
    end.

-spec model(simulation(ODL, any())) -> ODL.
-doc(~" Introspect the current `model` of a running simulation. This can be useful
 to debug why a simulation is not producing the view you expect.
").
model(Simulation) ->
    erlang:element(2, erlang:element(4, Simulation)).

-spec view(simulation(any(), ODQ)) -> lustre@vdom@vnode:element(ODQ).
-doc(~" Introspect the current `view` of a running simulation. Typically you would
 use this with a snapshot testing library like [`birdie`](https://hexdocs.pm/birdie/index.html)
 and/or with the [`query`](./query.html) api to make assertions about the state
 of the page.
").
view(Simulation) ->
    erlang:element(5, Simulation).

-spec do_history(history(any(), OEB)) -> list(event(OEB)).
do_history(History) ->
    _pipe = erlang:element(4, History),
    _pipe@1 = gleam@list:map(_pipe, fun gleam@pair:first/1),
    fun(_capture) ->
        gleam@list:fold(erlang:element(3, History), _capture, fun(Events, Entry) ->
            [erlang:element(1, Entry) | Events]
        end)
    end(_pipe@1).

-spec history(simulation(any(), ODV)) -> list(event(ODV)).
-doc(~" Receive the full [`Event`](#Event) log of a running simulation. You can use
 this to produce more detailed snapshots by also rendering the sequence of
 events that produced the given view.

 In addition to simulated DOM events and message dispatch, the event log will
 also include entries for when the queried event target could not be found in
 the view and cases where an event was fired but not handled by your application.
").
history(Simulation) ->
    do_history(erlang:element(4, Simulation)).

-spec current_history(simulation(any(), OEH)) -> list(event(OEH)).
-doc(~" Recieve the current [`Event`](#Event) log of a running simulation. Compared
 to [`history`](#history), this function is useful if you have used functions
 like [`step_back`](#step_back) or [`jump`](#jump) as it will only report the
 sequence of events that have occurred up to the current point in the simulation.

 You can use this to produce more detailed snapshots by also rendering the
 sequence of events that produced the given view.
  
 In addition to simulated DOM events and message dispatch, the event log will
 also include entries for when the queried event target could not be found in
 the view and cases where an event was fired but not handled by your application.
").
current_history(Simulation) ->
    gleam@list:fold(erlang:element(3, erlang:element(4, Simulation)), [], fun(Events, Entry) ->
        [erlang:element(1, Entry) | Events]
    end).

