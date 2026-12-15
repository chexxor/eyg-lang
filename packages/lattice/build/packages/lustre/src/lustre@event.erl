-module(lustre@event).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([emit/2, on/2, advanced/2, handler/3, prevent_default/1, stop_propagation/1, debounce/2, throttle/2, on_click/1, on_double_click/1, on_mouse_down/1, on_mouse_up/1, on_mouse_enter/1, on_mouse_leave/1, on_mouse_over/1, on_mouse_out/1, on_keypress/1, on_keydown/1, on_keyup/1, on_input/1, on_change/1, on_check/1, on_submit/1, on_focus/1, on_blur/1]).

-spec emit(binary(), gleam@json:json()) -> lustre@effect:effect(any()).
-doc(~" Dispatches a custom message from a Lustre component. This lets components
 communicate with their parents the same way native DOM elements do.

 Any JSON-serialisable payload can be attached as additional data for any
 event listeners to decode. This data will be on the event's `detail` property.
").
emit(Event, Data) ->
    lustre@effect:event(Event, Data).

-spec on(binary(), gleam@dynamic@decode:decoder(PPM)) -> lustre@vdom@vattr:attribute(PPM).
-doc(~" Listens for the given event and then runs the given decoder on the event
 object. If the decoder succeeds, the decoded event is dispatched to your
 application's `update` function. If it fails, the event is silently ignored.

 The event name is typically an all-lowercase string such as \"click\" or \"mousemove\".
 If you're listening for non-standard events (like those emitted by a custom
 element) their event names might be slightly different.

 > **Note**: if you are developing a server component, it is important to also
 > use [`server_component.include`](./server_component.html#include) to state
 > which properties of the event you need to be sent to the server.
").
on(Name, Handler) ->
    lustre@vdom@vattr:event(Name, gleam@dynamic@decode:map(Handler, fun(Message) ->
        {handler, false, false, Message}
    end), [], {never, 0}, {never, 0}, 0, 0).

-spec advanced(binary(), gleam@dynamic@decode:decoder(lustre@vdom@vattr:handler(PPP))) -> lustre@vdom@vattr:attribute(PPP).
-doc(~" Listens for the given event and then runs the given decoder on the event
 object. This decoder is capable of _conditionally_ stopping propagation or
 preventing the default behaviour of the event by returning a `Handler` record
 with the appropriate flags set. This makes it possible to write event handlers
 for more-advanced scenarios such as handling specific key presses.

 > **Note**: it is not possible to conditionally stop propagation or prevent
 > the default behaviour of an event when using _server components_. Your event
 > handler runs on the server, far away from the browser!

 > **Note**: if you are developing a server component, it is important to also
 > use [`server_component.include`](./server_component.html#include) to state
 > which properties of the event you need to be sent to the server.
").
advanced(Name, Handler) ->
    lustre@vdom@vattr:event(Name, Handler, [], {possible, 1}, {possible, 1}, 0, 0).

-spec handler(PPT, boolean(), boolean()) -> lustre@vdom@vattr:handler(PPT).
-doc(~" Construct a [`Handler`](#Handler) that can be used with [`advanced`](#advanced)
 to conditionally stop propagation or prevent the default behaviour of an event.
").
handler(Message, Prevent_default, Stop_propagation) ->
    {handler, Prevent_default, Stop_propagation, Message}.

-spec prevent_default(lustre@vdom@vattr:attribute(PPV)) -> lustre@vdom@vattr:attribute(PPV).
-doc(~" Indicate that the event should have its default behaviour cancelled. This is
 equivalent to calling `event.preventDefault()` in JavaScript.

 > **Note**: this will override the conditional behaviour of an event handler
 > created with [`advanced`](#advanced).
").
prevent_default(Event) ->
    case Event of
        {event, _, _, _, _, _, _, _, _} ->
            {event, erlang:element(2, Event), erlang:element(3, Event), erlang:element(4, Event), erlang:element(5, Event), {always, 2}, erlang:element(7, Event), erlang:element(8, Event), erlang:element(9, Event)};

        _ ->
            Event
    end.

-spec stop_propagation(lustre@vdom@vattr:attribute(PPY)) -> lustre@vdom@vattr:attribute(PPY).
-doc(~" Indicate that the event should not propagate to parent elements. This is
 equivalent to calling `event.stopPropagation()` in JavaScript.

 > **Note**: this will override the conditional behaviour of an event handler
 > created with [`advanced`](#advanced).
").
stop_propagation(Event) ->
    case Event of
        {event, _, _, _, _, _, _, _, _} ->
            {event, erlang:element(2, Event), erlang:element(3, Event), erlang:element(4, Event), erlang:element(5, Event), erlang:element(6, Event), {always, 2}, erlang:element(8, Event), erlang:element(9, Event)};

        _ ->
            Event
    end.

-spec debounce(lustre@vdom@vattr:attribute(PQB), integer()) -> lustre@vdom@vattr:attribute(PQB).
-doc(~" Use Lustre's built-in event debouncing to wait a delay after a burst of
 events before dispatching the most recent one. You can visualise debounced
 events like so:

 ```
  original : --a-b-cd--e----------f--------
 debounced : ---------------e----------f---
 ```

 This is particularly useful for server components where many events in quick
 succession can introduce problems because of network latency.

 The unit of `delay` is millisecond, same as JavaScript's `setTimeout`.

 ### Example:

 ```gleam
 type Message {
     UserInputText(String)
 }

 html.input([event.debounce(event.on_input(fn(v) { UserInputText(v) }), 200)])
 ```

 > **Note**: debounced events inherently introduce latency. Try to consider
 > typical interaction patterns and experiment with different delays to balance
 > responsiveness and update frequency.
").
debounce(Event, Delay) ->
    case Event of
        {event, _, _, _, _, _, _, _, _} ->
            {event, erlang:element(2, Event), erlang:element(3, Event), erlang:element(4, Event), erlang:element(5, Event), erlang:element(6, Event), erlang:element(7, Event), gleam@int:max(0, Delay), erlang:element(9, Event)};

        _ ->
            Event
    end.

-spec throttle(lustre@vdom@vattr:attribute(PQE), integer()) -> lustre@vdom@vattr:attribute(PQE).
-doc(~" Use Lustre's built-in event throttling to restrict the number of events
 that can be dispatched in a given time period. You can visualise throttled
 events like so:

 ```
 original : --a-b-cd--e----------f--------
 throttled : -a------ e----------f--------
 ```

 This is particularly useful for server components where many events in quick
 succession can introduce problems because of network latency.

 The unit of `delay` is millisecond, same as JavaScript's `setTimeout`.

 > **Note**: throttled events inherently reduce precision. Try to consider
 > typical interaction patterns and experiment with different delays to balance
 > responsiveness and update frequency.
").
throttle(Event, Delay) ->
    case Event of
        {event, _, _, _, _, _, _, _, _} ->
            {event, erlang:element(2, Event), erlang:element(3, Event), erlang:element(4, Event), erlang:element(5, Event), erlang:element(6, Event), erlang:element(7, Event), erlang:element(8, Event), gleam@int:max(0, Delay)};

        _ ->
            Event
    end.

-spec on_click(PQH) -> lustre@vdom@vattr:attribute(PQH).
on_click(Message) ->
    on(~"click", gleam@dynamic@decode:success(Message)).

-spec on_double_click(PQJ) -> lustre@vdom@vattr:attribute(PQJ).
-doc(~"
 ").
on_double_click(Message) ->
    on(~"dblclick", gleam@dynamic@decode:success(Message)).

-spec on_mouse_down(PQL) -> lustre@vdom@vattr:attribute(PQL).
on_mouse_down(Message) ->
    on(~"mousedown", gleam@dynamic@decode:success(Message)).

-spec on_mouse_up(PQN) -> lustre@vdom@vattr:attribute(PQN).
on_mouse_up(Message) ->
    on(~"mouseup", gleam@dynamic@decode:success(Message)).

-spec on_mouse_enter(PQP) -> lustre@vdom@vattr:attribute(PQP).
on_mouse_enter(Message) ->
    on(~"mouseenter", gleam@dynamic@decode:success(Message)).

-spec on_mouse_leave(PQR) -> lustre@vdom@vattr:attribute(PQR).
on_mouse_leave(Message) ->
    on(~"mouseleave", gleam@dynamic@decode:success(Message)).

-spec on_mouse_over(PQT) -> lustre@vdom@vattr:attribute(PQT).
on_mouse_over(Message) ->
    on(~"mouseover", gleam@dynamic@decode:success(Message)).

-spec on_mouse_out(PQV) -> lustre@vdom@vattr:attribute(PQV).
on_mouse_out(Message) ->
    on(~"mouseout", gleam@dynamic@decode:success(Message)).

-spec on_keypress(fun((binary()) -> PQX)) -> lustre@vdom@vattr:attribute(PQX).
-doc(~" Listens for key presses on an element, and dispatches a message with the
 current key being pressed.
").
on_keypress(Message) ->
    on(~"keypress", begin
        gleam@dynamic@decode:field(~"key", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Key) ->
            _pipe = Key,
            _pipe@1 = Message(_pipe),
            gleam@dynamic@decode:success(_pipe@1)
        end)
    end).

-spec on_keydown(fun((binary()) -> PQZ)) -> lustre@vdom@vattr:attribute(PQZ).
-doc(~" Listens for key down events on an element, and dispatches a message with the
 current key being pressed.
").
on_keydown(Message) ->
    on(~"keydown", begin
        gleam@dynamic@decode:field(~"key", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Key) ->
            _pipe = Key,
            _pipe@1 = Message(_pipe),
            gleam@dynamic@decode:success(_pipe@1)
        end)
    end).

-spec on_keyup(fun((binary()) -> PRB)) -> lustre@vdom@vattr:attribute(PRB).
-doc(~" Listens for key up events on an element, and dispatches a message with the
 current key being released.
").
on_keyup(Message) ->
    on(~"keyup", begin
        gleam@dynamic@decode:field(~"key", {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Key) ->
            _pipe = Key,
            _pipe@1 = Message(_pipe),
            gleam@dynamic@decode:success(_pipe@1)
        end)
    end).

-spec on_input(fun((binary()) -> PRD)) -> lustre@vdom@vattr:attribute(PRD).
-doc(~" Listens for input events on elements such as `<input>`, `<textarea>` and
 `<select>`. This handler automatically decodes the string value of the input
 and passes it to the given message function. This is commonly used to
 implement [controlled inputs](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
").
on_input(Message) ->
    on(~"input", begin
        gleam@dynamic@decode:subfield([~"target", ~"value"], {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Value) ->
            gleam@dynamic@decode:success(Message(Value))
        end)
    end).

-spec on_change(fun((binary()) -> PRF)) -> lustre@vdom@vattr:attribute(PRF).
-doc(~" Listens for change events on elements such as `<input>`, `<textarea>` and
 `<select>`. This handler automatically decodes the string value of the input
 and passes it to the given message function. This is commonly used to
 implement [controlled inputs](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
").
on_change(Message) ->
    on(~"change", begin
        gleam@dynamic@decode:subfield([~"target", ~"value"], {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Value) ->
            gleam@dynamic@decode:success(Message(Value))
        end)
    end).

-spec on_check(fun((boolean()) -> PRH)) -> lustre@vdom@vattr:attribute(PRH).
-doc(~" Listens for change events on `<input type=\"checkbox\">` elements. This handler
 automatically decodes the boolean value of the checkbox and passes it to
 the given message function. This is commonly used to implement
 [controlled inputs](https://github.com/lustre-labs/lustre/blob/main/pages/hints/controlled-vs-uncontrolled-inputs.md).
").
on_check(Message) ->
    on(~"change", begin
        gleam@dynamic@decode:subfield([~"target", ~"checked"], {decoder, fun gleam@dynamic@decode:decode_bool/1}, fun(Checked) ->
            gleam@dynamic@decode:success(Message(Checked))
        end)
    end).

-spec formdata_decoder() -> gleam@dynamic@decode:decoder(list({binary(), binary()})).
formdata_decoder() ->
    String_value_decoder = begin
        gleam@dynamic@decode:field(0, {decoder, fun gleam@dynamic@decode:decode_string/1}, fun(Key) ->
            gleam@dynamic@decode:field(1, gleam@dynamic@decode:one_of(gleam@dynamic@decode:map({decoder, fun gleam@dynamic@decode:decode_string/1}, fun(_value) ->
                {ok, _value}
            end), [gleam@dynamic@decode:success({error, nil})]), fun(Value) ->
                _pipe = Value,
                _pipe@1 = gleam@result:map(_pipe, fun(_capture) ->
                    gleam@pair:new(Key, _capture)
                end),
                gleam@dynamic@decode:success(_pipe@1)
            end)
        end)
    end,
    _pipe = String_value_decoder,
    _pipe@1 = gleam@dynamic@decode:list(_pipe),
    gleam@dynamic@decode:map(_pipe@1, fun gleam@result:values/1).

-spec on_submit(fun((list({binary(), binary()})) -> PRK)) -> lustre@vdom@vattr:attribute(PRK).
-doc(~" Listens for submit events on a `<form>` element and receives a list of
 name/value pairs for each field in the form. Files are not included in this
 list: if you need them, you can write your own handler for the `\"submit\"`
 event and decode the non-standard `detail.formData` property manually.

 This handler is best paired with the [`formal`](https://hexdocs.pm/formal/)
 package which lets you process form submissions in a type-safe way.

 This will automatically call [`prevent_default`](#prevent_default) to stop
 the browser's native form submission. In a Lustre app you'll want to handle
 that yourself as an [`Effect`](./effect.html#Effect).
").
on_submit(Message) ->
    _pipe = on(~"submit", begin
        gleam@dynamic@decode:subfield([~"detail", ~"formData"], formdata_decoder(), fun(Formdata) ->
            _pipe@1 = Formdata,
            _pipe@2 = Message(_pipe@1),
            gleam@dynamic@decode:success(_pipe@2)
        end)
    end),
    prevent_default(_pipe).

-spec on_focus(PRO) -> lustre@vdom@vattr:attribute(PRO).
on_focus(Message) ->
    on(~"focus", gleam@dynamic@decode:success(Message)).

-spec on_blur(PRQ) -> lustre@vdom@vattr:attribute(PRQ).
on_blur(Message) ->
    on(~"blur", gleam@dynamic@decode:success(Message)).

