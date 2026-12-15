-module(lustre@effect).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([none/0, from/1, before_paint/1, after_paint/1, event/2, select/1, provide/2, subscribe/2, unsubscribe/1, batch/1, map/2, perform/8]).
-export_type([effect/1, actions/1]).
-moduledoc(~" In many frontend frameworks it's common for components to perform side effects
 whenever the need them. An event handler might make an HTTP request, or a
 component might reach into the DOM to focus an input.

 In Lustre we try to keep side effects separate from our main program loop.
 This comes with a whole bunch of benefits like making it easier to test and
 reason about our code, making it possible to implement time-travel debugging,
 or even to run our app on the server using Lustre's server components. This
 is great but we still need to perform side effects at some point, so how do
 we do that?

 The answer is through the `Effect` type that treats side effects as *data*.
 This approach is known as having **managed effects**: you pass data that
 describes a side effect to Lustre's runtime and it takes care of performing
 that effect and potentially sending messages back to your program for you.
 By going through this abstraction we discourage side effects from being
 performed in the middle of our program.

 ## Related packages

 While Lustre doesn't include many built-in effects, there are a number of
 community packages define useful common effects for your applications.

 - [`rsvp`](https://hexdocs.pm/rsvp) – Send HTTP requests from Lustre
   applications and server components.

 - [`modem`](https://hexdocs.pm/modem) – A friendly Lustre package to help
   you build a router, handle links, and manage URLs.

  - [`plinth`](https://hexdocs.pm/plinth) – Bindings to Node.js and browser
    platform APIs. (This package does not include any effects directly, but
    it does provide bindings to many APIs that you can use to create your
    own.)

 ## Examples

 For folks coming from other languages (or other Gleam code!) where side
 effects are often performed in-place, this can feel a bit strange. We have
 a category of example apps dedicated to showing various effects in action:

 - [HTTP requests](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/01-http-requests)

 - [Generating random values](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/02-random)

 - [Setting up timers](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/03-timers)

 - [Working with LocalStorage](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/04-local-storage)

 - [Reading from the DOM](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/05-dom-effects)

 - [Optimistic state updates](https://github.com/lustre-labs/lustre/tree/main/examples/03-effects/06-optimistic-requests)

 This list of examples is likely to grow over time, so be sure to check back
 every now and then to see what's new!

 ## Getting help

 If you're having trouble with Lustre or not sure what the right way to do
 something is, the best place to get help is the [Gleam Discord server](https://discord.gg/Fm8Pwmy).
 You could also open an issue on the [Lustre GitHub repository](https://github.com/lustre-labs/lustre/issues).
").

-opaque effect(HCW) :: {effect, list(fun((actions(HCW)) -> nil)), list(fun((actions(HCW)) -> nil)), list(fun((actions(HCW)) -> nil))}.

-type actions(HCX) :: {actions, fun((HCX) -> nil), fun((binary(), gleam@json:json()) -> nil), fun((gleam@erlang@process:selector(HCX)) -> nil), fun(() -> gleam@dynamic:dynamic_()), fun((binary(), gleam@json:json()) -> nil), fun((binary(), gleam@dynamic@decode:decoder(HCX)) -> nil), fun((binary()) -> nil)}.

-spec none() -> effect(any()).
-doc(~" Most Lustre applications need to return a tuple of `#(model, Effect(message))`
 from their `init` and `update` functions. If you don't want to perform any
 side effects, you can use `none` to tell the runtime there's no work to do.
").
none() ->
    {effect, [], [], []}.

-spec from(fun((fun((HDA) -> nil)) -> nil)) -> effect(HDA).
-doc(~" Construct your own reusable effect from a custom callback. This callback is
 called with a `dispatch` function you can use to send messages back to your
 application's `update` function.

 Example using the `window` module from the `plinth` library to dispatch a
 message on the browser window object's `\"visibilitychange\"` event.

 ```gleam
 import lustre/effect.{type Effect}
 import plinth/browser/window

 type Model {
   Model(Int)
 }

 type message {
   FetchState
 }

 fn init(_flags) -> #(Model, Effect(message)) {
   #(
     Model(0),
     effect.from(fn(dispatch) {
       window.add_event_listener(\"visibilitychange\", fn(_event) {
         dispatch(FetchState)
       })
     }),
   )
 }
 ```
").
from(Effect) ->
    Task = fun(Actions) ->
        Dispatch = erlang:element(2, Actions),
        Effect(Dispatch)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec before_paint(fun((fun((HDC) -> nil), gleam@dynamic:dynamic_()) -> nil)) -> effect(HDC).
-doc(~" Schedule a side effect that is guaranteed to run after your `view` function
 is called and the DOM has been updated, but **before** the browser has
 painted the screen. This effect is useful when you need to read from the DOM
 or perform other operations that might affect the layout of your application.

 In addition to the `dispatch` function, your callback will also be provided
 with root element of your app or component. This is especially useful inside
 of components, giving you a reference to the [Shadow Root](https://developer.mozilla.org/en-US/docs/Web/API/ShadowRoot).

 Messages dispatched immediately in this effect will trigger a second re-render
 of your application before the browser paints the screen. This let's you read
 the state of the DOM, update your model, and then render a second time with
 the additional information.

 > **Note**: dispatching messages synchronously in this effect can lead to
 > degraded performance if not used correctly. In the worst case you can lock
 > up the browser and prevent it from painting the screen _at all_.

 > **Note**: There is no concept of a \"paint\" for server components. These
 > effects will be ignored in those contexts and never run.
").
before_paint(Effect) ->
    Task = fun(Actions) ->
        Root = (erlang:element(5, Actions))(),
        Dispatch = erlang:element(2, Actions),
        Effect(Dispatch, Root)
    end,
    {effect, erlang:element(2, {effect, [], [], []}), lustre@internals@constants:singleton_list(Task), erlang:element(4, {effect, [], [], []})}.

-spec after_paint(fun((fun((HDE) -> nil), gleam@dynamic:dynamic_()) -> nil)) -> effect(HDE).
-doc(~" Schedule a side effect that is guaranteed to run after the browser has painted
 the screen.

 In addition to the `dispatch` function, your callback will also be provided
 with root element of your app or component. This is especially useful inside
 of components, giving you a reference to the [Shadow Root](https://developer.mozilla.org/en-US/docs/Web/API/ShadowRoot).

 > **Note**: There is no concept of a \"paint\" for server components. These
 > effects will be ignored in those contexts and never run.
").
after_paint(Effect) ->
    Task = fun(Actions) ->
        Root = (erlang:element(5, Actions))(),
        Dispatch = erlang:element(2, Actions),
        Effect(Dispatch, Root)
    end,
    {effect, erlang:element(2, {effect, [], [], []}), erlang:element(3, {effect, [], [], []}), lustre@internals@constants:singleton_list(Task)}.

-spec event(binary(), gleam@json:json()) -> effect(any()).
-doc(false).
event(Name, Data) ->
    Task = fun(Actions) ->
        (erlang:element(3, Actions))(Name, Data)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec select(fun((fun((HDI) -> nil), gleam@erlang@process:subject(any())) -> gleam@erlang@process:selector(HDI))) -> effect(HDI).
-doc(false).
select(Sel) ->
    Task = fun(Actions) ->
        Self = gleam@erlang@process:new_subject(),
        Selector = Sel(erlang:element(2, Actions), Self),
        (erlang:element(4, Actions))(Selector)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec provide(binary(), gleam@json:json()) -> effect(any()).
-doc(~" Provide a context value to child components in the DOM that this Lustre app
 didn't render. This occurs in components with that render one or more `<slot>`
 elements in their `view` function.
 
 Once a value for the given key has been provided, children can [`subscribe`](#subscribe)
 to changes and receive updates any subsequent times `provide` is called with
 the same key. This facilitates parent-child communication even in cases where
 the parent doesn't own the child element directly. 
 
 **Note**: This is one half of the WCCG [Context Protocol](https://github.com/webcomponents-cg/community-protocols/blob/main/proposals/context.md)
 and will work in tandem with not just Lustre components but any third-party
 Web Component that implements the [`context-request` event](https://github.com/webcomponents-cg/community-protocols/blob/main/proposals/context.md#the-context-request-event).
 ").
provide(Key, Value) ->
    Task = fun(Actions) ->
        (erlang:element(6, Actions))(Key, Value)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec subscribe(binary(), gleam@dynamic@decode:decoder(HDP)) -> effect(HDP).
-doc(~" Subscribe to changes for a context value provided by a parent element in the
 DOM. This effect will decode the context value from the first parent element
 that has _already provided_ a context for this key at least once. Once a
 subscription is set up, any changes to the context value will trigger additional
 messages to be dispatched with the new decoded value.
 
 If no parent elements have provided a context for the given key at the time
 this effect is run, no subscription is set up even if a parent later provides
 a context for this key.
 
 **Note**: Pay attention to timing and lifecycle differences between applications
 and components. Components that need to subscribe to a context should make sure
 this effect is called _after_ the component has [connected](./component.html#on_connect).
 
 **Note**: This is one half of the WCCG [Context Protocol](https://github.com/webcomponents-cg/community-protocols/blob/main/proposals/context.md)
 and will work in tandem with not just Lustre components and applications, but
 any third-party Web Component that acts as a [context provider](https://github.com/webcomponents-cg/community-protocols/blob/main/proposals/context.md#context-providers).
 ").
subscribe(Key, Decoder) ->
    Task = fun(Actions) ->
        (erlang:element(7, Actions))(Key, Decoder)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec unsubscribe(binary()) -> effect(any()).
-doc(~" Unsubscribe from a context [`subscription`](#subscribe) that was previously
 set up for this key.
 ").
unsubscribe(Key) ->
    Task = fun(Actions) ->
        (erlang:element(8, Actions))(Key)
    end,
    {effect, lustre@internals@constants:singleton_list(Task), erlang:element(3, {effect, [], [], []}), erlang:element(4, {effect, [], [], []})}.

-spec batch(list(effect(HDU))) -> effect(HDU).
-doc(~" Batch multiple effects to be performed at the same time.

 > **Note**: The runtime makes no guarantees about the order on which effects
 > are performed! If you need to chain or sequence effects together, you have
 > two broad options:
 >
 > 1. Create variants of your `message` type to represent each step in the sequence
 >    and fire off the next effect in response to the previous one.
 >
 > 2. If you're defining effects yourself, consider whether or not you can handle
 >    the sequencing inside the effect itself.
").
batch(Effects) ->
    gleam@list:fold(Effects, {effect, [], [], []}, fun(Acc, Eff) ->
        {effect, gleam@list:fold(erlang:element(2, Eff), erlang:element(2, Acc), fun gleam@list:prepend/2), gleam@list:fold(erlang:element(3, Eff), erlang:element(3, Acc), fun gleam@list:prepend/2), gleam@list:fold(erlang:element(4, Eff), erlang:element(4, Acc), fun gleam@list:prepend/2)}
    end).

-spec do_comap_select(actions(HEM), gleam@erlang@process:selector(HEO), fun((HEO) -> HEM)) -> nil.
do_comap_select(Actions, Selector, F) ->
    (erlang:element(4, Actions))(gleam_erlang_ffi:map_selector(Selector, F)).

-spec do_comap_actions(actions(HEI), fun((HEK) -> HEI)) -> actions(HEK).
do_comap_actions(Actions, F) ->
    {actions, fun(Message) ->
        (erlang:element(2, Actions))(F(Message))
    end, erlang:element(3, Actions), fun(Selector) ->
        do_comap_select(Actions, Selector, F)
    end, erlang:element(5, Actions), erlang:element(6, Actions), fun(Name, Decoder) ->
        (erlang:element(7, Actions))(Name, gleam@dynamic@decode:map(Decoder, F))
    end, erlang:element(8, Actions)}.

-spec do_map(list(fun((actions(HEC)) -> nil)), fun((HEC) -> HEF)) -> list(fun((actions(HEF)) -> nil)).
do_map(Effects, F) ->
    gleam@list:map(Effects, fun(Effect) ->
        fun(Actions) ->
            Effect(do_comap_actions(Actions, F))
        end
    end).

-spec map(effect(HDY), fun((HDY) -> HEA)) -> effect(HEA).
-doc(~" Transform the result of an effect. This is useful for mapping over effects
 produced by other libraries or modules.

 > **Note**: Remember that effects are not _required_ to dispatch any messages.
 > Your mapping function may never be called!
").
map(Effect, F) ->
    {effect, do_map(erlang:element(2, Effect), F), do_map(erlang:element(3, Effect), F), do_map(erlang:element(4, Effect), F)}.

-spec perform(effect(HEQ), fun((HEQ) -> nil), fun((binary(), gleam@json:json()) -> nil), fun((gleam@erlang@process:selector(HEQ)) -> nil), fun(() -> gleam@dynamic:dynamic_()), fun((binary(), gleam@json:json()) -> nil), fun((binary(), gleam@dynamic@decode:decoder(HEQ)) -> nil), fun((binary()) -> nil)) -> nil.
-doc(false).
perform(Effect, Dispatch, Emit, Select, Root, Provide, Subscribe, Unsubscribe) ->
    Actions = {actions, Dispatch, Emit, Select, Root, Provide, Subscribe, Unsubscribe},
    gleam@list:each(erlang:element(2, Effect), fun(Run) ->
        Run(Actions)
    end).

