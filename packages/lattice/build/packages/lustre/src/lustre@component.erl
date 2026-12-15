-module(lustre@component).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([on_attribute_change/2, on_property_change/2, on_context_change/2, form_associated/0, on_form_autofill/1, on_form_reset/1, on_form_restore/1, on_form_disabled/1, open_shadow_root/1, adopt_styles/1, delegates_focus/1, on_connect/1, on_adopt/1, on_disconnect/1, default_slot/2, named_slot/3, part/1, parts/1, exportparts/1, slot/1, set_form_value/1, clear_form_value/0, set_pseudo_state/1, remove_pseudo_state/1, prerender/4]).
-moduledoc(~" Lustre's component system is built on top of the Custom Elements API and
 the Shadow DOM API. This module helps you configure new components and
 interact with existing ones.

 While it's not required, understanding the spec and how it works will help
 you get the most out of Lustre's component system. The following resources
 are a great place to start:

   - https://developer.mozilla.org/en-US/docs/Web/Web_Components

   - https://css-tricks.com/web-components-demystified/

   - https://github.com/web-padawan/awesome-web-components

 ## Examples

 We have a small number of examples showing how to set up and use components
 that are a great place to see some code:

 - [`Basic setup`](https://github.com/lustre-labs/lustre/tree/main/examples/05-components/01-basic-setup)

 - [`Custom attributes and events`](https://github.com/lustre-labs/lustre/tree/main/examples/05-components/02-attributes-and-events)

 - [`Slots`](https://github.com/lustre-labs/lustre/tree/main/examples/05-components/03-slots)

 This list of examples is likely to grow over time, so be sure to check back
 every now and then to see what's new!

 ## Getting help

 If you're having trouble with Lustre or not sure what the right way to do
 something is, the best place to get help is the [Gleam Discord server](https://discord.gg/Fm8Pwmy).
 You could also open an issue on the [Lustre GitHub repository](https://github.com/lustre-labs/lustre/issues).
").

-spec on_attribute_change(binary(), fun((binary()) -> {ok, MLD} | {error, nil})) -> lustre@runtime@app:option(MLD).
-doc(~" Register a decoder to run whenever the named attribute changes. Attributes
 can be set in Lustre using the [`attribute`](./attribute.html#attribute)
 function, set directly on the component's HTML tag, or in JavaScript using
 the [`setAttribute`](https://developer.mozilla.org/en-US/docs/Web/API/Element/setAttribute)
 method.

 Attributes are always strings, but your decoder is responsible for decoding
 the string into a message that your component can understand.
").
on_attribute_change(Name, Decoder) ->
    {option, fun(Config) ->
        Attributes = [{Name, Decoder} | erlang:element(5, Config)],
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), Attributes, erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_property_change(binary(), gleam@dynamic@decode:decoder(MLH)) -> lustre@runtime@app:option(MLH).
-doc(~" Register decoder to run whenever the given property is set on the component.
 Properties can be set in Lustre using the [`property`](./attribute.html#property)
 function or in JavaScript by setting a property directly on the component
 object.

 Properties can be any JavaScript object. For server components, properties
 will be any _JSON-serialisable_ value.
").
on_property_change(Name, Decoder) ->
    {option, fun(Config) ->
        Properties = [{Name, Decoder} | erlang:element(6, Config)],
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), Properties, erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_context_change(binary(), gleam@dynamic@decode:decoder(MLK)) -> lustre@runtime@app:option(MLK).
-doc(~" Register a decoder to run whenever a parent component or application
 [provides](./effect.html#provide) a new context value for the given `key`.
 Contexts are a powerful feature that allow parents to inject data into
 child components without knowledge of the DOM structurre, making them great
 for advanced use-cases like design systems and flexible component hierarchies.

 Contexts can be any JavaScript object. For server components, contexts will
 be any _JSON-serialisable_ value.
").
on_context_change(Key, Decoder) ->
    {option, fun(Config) ->
        Contexts = [{Key, Decoder} | erlang:element(7, Config)],
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), Contexts, erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec form_associated() -> lustre@runtime@app:option(any()).
-doc(~" Mark a component as \"form-associated\". This lets your component participate
 in form submission and respond to additional form-specific events such as
 the form being reset or the browser autofilling this component's value.

 > **Note**: form-associated components are not supported in server components
 > for both technical and ideological reasons. If you'd like a component that
 > participates in form submission, you should use a client component!
").
form_associated() ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), true, erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_form_autofill(fun((binary()) -> MLP)) -> lustre@runtime@app:option(MLP).
-doc(~" Register a callback that runs when the browser autofills this
 [form-associated](#form_associated) component's `\"value\"` attribute. The
 callback should convert the autofilled value into a message that you handle
 in your `update` function.

 > **Note**: server components cannot participate in form submission and configuring
 > this option will do nothing.
").
on_form_autofill(Handler) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), true, {some, Handler}, erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_form_reset(MLR) -> lustre@runtime@app:option(MLR).
-doc(~" Set a message to be dispatched whenever a form containing this
 [form-associated](#form_associated) component is reset.

 > **Note**: server components cannot participate in form submission and configuring
 > this option will do nothing.
").
on_form_reset(Message) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), true, erlang:element(9, Config), {some, Message}, erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_form_restore(fun((binary()) -> MLT)) -> lustre@runtime@app:option(MLT).
-doc(~" Set a callback that runs when the browser restores this
 [form-associated](#form_associated) component's `\"value\"` attribute. This is
 often triggered when the user navigates back or forward in their history.

 > **Note**: server components cannot participate in form submission and configuring
 > this option will do nothing.
").
on_form_restore(Handler) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), true, erlang:element(9, Config), erlang:element(10, Config), {some, Handler}, erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_form_disabled(fun((boolean()) -> MLV)) -> lustre@runtime@app:option(MLV).
-doc(~" Set a message to be dispatched whenever a form or fieldset containing this
 [form-associated](#form_associated) component changes its disabled state.

 > **Note**: this event is not fired when the `\"disabled\"` attribute or
 > property of the custom element itself changes. You must register the
 > appropriate event handler separately.

 > **Note**: server components cannot participate in form submission and configuring
 > this option will do nothing.
").
on_form_disabled(Handler) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), true, erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), {some, Handler}, erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec open_shadow_root(boolean()) -> lustre@runtime@app:option(any()).
-doc(~" Configure whether a component's [Shadow Root](https://developer.mozilla.org/en-US/docs/Web/API/ShadowRoot)
 is open or closed. A closed shadow root means the elements rendered inside
 the component are not accessible from JavaScript outside the component.

 By default a component's shadow root is **open**. You may want to configure
 this option manually if you intend to build a component for use outside of
 Lustre.
").
open_shadow_root(Open) ->
    {option, fun(Config) ->
        {config, Open, erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec adopt_styles(boolean()) -> lustre@runtime@app:option(any()).
-doc(~" Configure whether a component should attempt to adopt stylesheets from
 its parent document. Components in Lustre use the shadow DOM to unlock native
 web component features like slots, but this means elements rendered inside a
 component are isolated from the document's styles.

 To get around this, Lustre can attempt to adopt all stylesheets from the
 parent document when the component is first created; meaning in many cases
 you can use the same CSS to style your components as you do the rest of your
 application.

 By default, this option is **enabled**. You may want to disable this option
 if you are building a component for use outside of Lustre and do not want
 document styles to interfere with your component's styling
").
adopt_styles(Adopt) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), Adopt, erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec delegates_focus(boolean()) -> lustre@runtime@app:option(any()).
-doc(~" Indicates whether or not this component should delegate focus to its children.
 When set to `True`, a number of focus-related features are enabled:

 - Clicking on any non-interactive part of the component will automatically
   focus the first focusable child element.

 - The component can receive focus through the `.focus()` method or the
   `autofocus` attribute, and it will automatically focus the first
   focusable child element.

 - The component receives the `:focus` CSS pseudo-class when any of its
   focusable children have focus.

 By default this option is **disabled**. You may want to enable this option
 when creating complex interactive widgets.
").
delegates_focus(Delegates) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), Delegates, erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_connect(MMD) -> lustre@runtime@app:option(MMD).
-doc(~" Set a message to be sent when a client component is connected to a document
 or a server component registers a new connection.

 ## Client components

 The provided message will be dispatched when the component is connected to a
 new document. This corresponds to the custom element `connectedCallback` and
 is a good signal to perform effects that interact with the DOM or many browser
 APIs.

 ## Server components

 The provided message will be dispatched when a new connection is registered
 by either [`server_component.register_subject`](./server_component.html#register_subject)
 or [`server_component.register_callback`](./server_component.html#register_callback).
 Importantly, repeated calls to either of these functions will **not** trigger
 the message multiple times.

").
on_connect(Message) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), {some, Message}, erlang:element(14, Config), erlang:element(15, Config)}
    end}.

-spec on_adopt(MMF) -> lustre@runtime@app:option(MMF).
-doc(~" The message provided to this option will be dispatched whenever a client component
 is adopted into a new document.

 > **Note**: this option is only useful for components that will be built and
 > distributed outside of a typical Lustre application.
").
on_adopt(Message) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), {some, Message}, erlang:element(15, Config)}
    end}.

-spec on_disconnect(MMH) -> lustre@runtime@app:option(MMH).
-doc(~" Set a message to be sent when a client component is disconnected from a document
 or a server component deregisters a connection.

 ## Client components

 The provided message will be dispatched when the component is disconnected from
 a document, for example when the element is no longer rendered by your app's
 `view` function. This corresponds to the custom element `disconnectedCallback`
 and should be used to clean up any effects.

 ## Server components

 The provided message will be dispatched when a connection is deregistered by
 either [`server_component.deregister_subject`](./server_component.html#deregister_subject)
 or [`server_component.deregister_callback`](./server_component.html#deregister_callback).
").
on_disconnect(Message) ->
    {option, fun(Config) ->
        {config, erlang:element(2, Config), erlang:element(3, Config), erlang:element(4, Config), erlang:element(5, Config), erlang:element(6, Config), erlang:element(7, Config), erlang:element(8, Config), erlang:element(9, Config), erlang:element(10, Config), erlang:element(11, Config), erlang:element(12, Config), erlang:element(13, Config), erlang:element(14, Config), {some, Message}}
    end}.

-spec default_slot(list(lustre@vdom@vattr:attribute(MMJ)), list(lustre@vdom@vnode:element(MMJ))) -> lustre@vdom@vnode:element(MMJ).
-doc(~" Create a default slot for a component. Any elements rendered as children of
 the component will be placed inside the default slot unless explicitly
 redirected using the [`slot`](#slot) attribute.

 If no children are placed into the slot, the `fallback` elements will be
 rendered instead.

 To learn more about Shadow DOM and slots, see this excellent guide:

   - https://javascript.info/slots-composition
").
default_slot(Attributes, Fallback) ->
    lustre@element@html:slot(Attributes, Fallback).

-spec named_slot(binary(), list(lustre@vdom@vattr:attribute(MMP)), list(lustre@vdom@vnode:element(MMP))) -> lustre@vdom@vnode:element(MMP).
-doc(~" Create a named slot for a component. Any elements rendered as children of
 the component with a [`slot`](#slot) attribute matching the `name` will be
 rendered inside this slot.

 If no children are placed into the slot, the `fallback` elements will be
 rendered instead.

 To learn more about Shadow DOM and slots, see this excellent guide:

   - https://javascript.info/slots-composition
").
named_slot(Name, Attributes, Fallback) ->
    lustre@element@html:slot([lustre@attribute:attribute(~"name", Name) | Attributes], Fallback).

-spec part(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Lustre's component system is built on top the Custom Elements API and the
 Shadow DOM API. A component's `view` function is rendered inside a shadow
 root, which means the component's HTML is isolated from the rest of the
 document.

 This can make it difficult to style components from CSS outside the component.
 To help with this, the `part` attribute lets you expose parts of your component
 by name to be styled by external CSS.

 For example, if the `view` function for a component called `\"my-component`\"
 looks like this:

 ```gleam
 import gleam/int
 import lustre/component
 import lustre/element/html

 fn view(model) {
   html.div([], [
     html.button([], [html.text(\"-\")]),
     html.p([component.part(\"count\")], [html.text(int.to_string(model.count))]),
     html.button([], [html.text(\"+\")]),
   ])
 }
 ```

 Then the following CSS in the **parent** document can be used to style the
 `<p>` element:

 ```css
 my-component::part(count) {
   color: red;
 }
 ```

 To learn more about the CSS Shadow Parts specification, see:

   - https://developer.mozilla.org/en-US/docs/Web/HTML/Global_attributes/part

   - https://developer.mozilla.org/en-US/docs/Web/CSS/::part
").
part(Name) ->
    lustre@attribute:attribute(~"part", Name).

-spec do_parts(list({binary(), boolean()}), binary()) -> binary().
do_parts(Names, Part) ->
    case Names of
        [] ->
            Part;

        [{Name, true} | Rest] ->
            <<<<<<Part/binary, Name/binary>>/binary, " "/utf8>>/binary, (do_parts(Rest, Part))/binary>>;

        [{_, false} | Rest@1] ->
            do_parts(Rest@1, Part)
    end.

-spec parts(list({binary(), boolean()})) -> lustre@vdom@vattr:attribute(any()).
-doc(~" A convenience function that makes it possible to toggle different parts on or
 off in a single call. This is useful for example when you have a menu item
 that may be active and you want to conditionally assign the `\"active\"` part:

 ```gleam
 import lustre/component
 import lustre/element/html

 fn view(item) {
   html.li(
     [
       component.parts([
         #(\"item\", True)
         #(\"active\", item.is_active)
       ]),
     ],
     [html.text(item.label)],
   ])
 }
 ```
").
parts(Names) ->
    part(do_parts(Names, ~"")).

-spec exportparts(list(binary())) -> lustre@vdom@vattr:attribute(any()).
-doc(~" While the [`part`](#part) attribute can be used to expose parts of a component
 to its parent, these parts will not automatically become available to the
 _document_ when components are nested inside each other.

 The `exportparts` attribute lets you forward the parts of a nested component
 to the parent component so they can be styled from the parent document.

 Consider we have two components, `\"my-component\"` and `\"my-nested-component\"`
 with the following `view` functions:

 ```gleam
 import gleam/int
 import lustre/attribute.{property}
 import lustre/component
 import lustre/element.{element}
 import lustre/element/html

 fn my_component_view(model) {
   html.div([], [
     html.button([], [html.text(\"-\")]),
     element(
       \"my-nested-component\",
       [
         property(\"count\", model.count),
         component.exportparts([\"count\"]),
       ],
       []
     )
     html.button([], [html.text(\"+\")]),
   ])
 }

 fn my_nested_component_view(model) {
   html.p([component.part(\"count\")], [html.text(int.to_string(model.count))])
 }
 ```

 The `<my-nested-component />` component has a part called `\"count\"` which the
 `<my-component />` then forwards to the parent document using the `\"exportparts\"`
 attribute. Now the following CSS can be used to style the `<p>` element nested
 deep inside the `<my-component />`:

 ```css
 my-component::part(count) {
   color: red;
 }
 ```

 Notice how the styles are applied to the `<my-component />` element, not the
 `<my-nested-component />` element!

 To learn more about the CSS Shadow Parts specification, see:

   - https://developer.mozilla.org/en-US/docs/Web/HTML/Global_attributes/exportparts

   - https://developer.mozilla.org/en-US/docs/Web/CSS/::part
").
exportparts(Names) ->
    lustre@attribute:attribute(~"exportparts", gleam@string:join(Names, ~", ")).

-spec slot(binary()) -> lustre@vdom@vattr:attribute(any()).
-doc(~" Associate an element with a [named slot](#named_slot) in a component. Multiple
 elements can be associated with the same slot name.

 To learn more about Shadow DOM and slots, see:

   - https://developer.mozilla.org/en-US/docs/Web/HTML/Global_attributes/slot

   - https://javascript.info/slots-composition
").
slot(Name) ->
    lustre@attribute:attribute(~"slot", Name).

-spec do_set_form_value(gleam@dynamic:dynamic_(), binary()) -> nil.
do_set_form_value(_, _) ->
    nil.

-spec set_form_value(binary()) -> lustre@effect:effect(any()).
-doc(~" Set the value of a [form-associated component](#form_associated). If the
 component is rendered inside a `<form>` element, the value will be
 automatically included in the form submission and available in the form's
 `FormData` object.
").
set_form_value(Value) ->
    lustre@effect:before_paint(fun(_, Root) ->
        do_set_form_value(Root, Value)
    end).

-spec do_clear_form_value(gleam@dynamic:dynamic_()) -> nil.
do_clear_form_value(_) ->
    nil.

-spec clear_form_value() -> lustre@effect:effect(any()).
-doc(~" Clear a form value previously set with [`set_form_value`](#set_form_value).
 When the form is submitted, this component's value will not be included in
 the form data.
").
clear_form_value() ->
    lustre@effect:before_paint(fun(_, Root) ->
        do_clear_form_value(Root)
    end).

-spec do_set_pseudo_state(gleam@dynamic:dynamic_(), binary()) -> nil.
do_set_pseudo_state(_, _) ->
    nil.

-spec set_pseudo_state(binary()) -> lustre@effect:effect(any()).
-doc(~" Set a custom state on the component. This state is not reflected in the DOM
 but can be selected in CSS using the `:state` pseudo-class. For example,
 calling `set_pseudo_state(\"checked\")` on a component called `\"my-checkbox\"`
 means the following CSS will apply:

 ```css
 my-checkbox:state(checked) {
   border: solid;
 }
 ```

 If you are styling a component by rendering a `<style>` element _inside_ the
 component, the previous CSS would be rewritten as:

 ```css
 :host(:state(checked)) {
   border: solid;
 }
 ```
").
set_pseudo_state(Value) ->
    lustre@effect:before_paint(fun(_, Root) ->
        do_set_pseudo_state(Root, Value)
    end).

-spec do_remove_pseudo_state(gleam@dynamic:dynamic_(), binary()) -> nil.
do_remove_pseudo_state(_, _) ->
    nil.

-spec remove_pseudo_state(binary()) -> lustre@effect:effect(any()).
-doc(~" Remove a custom state set by [`set_pseudo_state`](#set_pseudo_state).
").
remove_pseudo_state(Value) ->
    lustre@effect:before_paint(fun(_, Root) ->
        do_remove_pseudo_state(Root, Value)
    end).

-spec prerender(lustre@runtime@app:app(nil, any(), MNP), binary(), list(lustre@vdom@vattr:attribute(MNP)), list(lustre@vdom@vnode:element(MNP))) -> lustre@vdom@vnode:element(MNP).
-doc(~" Prerender a component with a declarative shadow DOM. This is different to
 just rendering the component's tag because it also renders the component's
 internal `view`. Calling this when server-rendering a component allows components
 to benefit from hydration by providing an initial HTML structure similar to
 hydration for client applications.

 If the component responds to attribute changes, the attributes passed here
 will be applied before the component is rendered.

 To support both prerendering and client-side rendering, component authors
 can use [`lustre.is_browser`](../lustre.html#is_browser) to detect the
 environment and prerender the component where appropriate:

 ```gleam
 import lustre.{type App}
 import lustre/attribute.{type Attribute}
 import lustre/component
 import lustre/element.{type Element, element}

 pub fn element(
   attributes: List(Attribute(message)),
   children: List(Element(message))
 ) -> Element(message) {
   case lustre.is_browser() {
     True -> element(tag, attributes, children)
     False -> component.prerender(component(), tag, attributes, children)
   }
 }

 const tag = \"my-component\"

 fn component() -> App(Nil, Model, Message) {
   lustre.component(init:, update:, view:, options:)
 }
 ```
").
prerender(Component, Tag, Attributes, Children) ->
    {Model, _} = gleam@list:fold(Attributes, (erlang:element(3, Component))(nil), fun(State, Attribute) ->
        case Attribute of
            {attribute, _, Name, Value} ->
                case gleam@list:key_find(erlang:element(5, erlang:element(6, Component)), Name) of
                    {ok, Handler} ->
                        case Handler(Value) of
                            {ok, Message} ->
                                (erlang:element(4, Component))(erlang:element(1, State), Message);

                            {error, _} ->
                                State
                        end;

                    {error, _} ->
                        State
                end;

            {property, _, _, _} ->
                State;

            {event, _, _, _, _, _, _, _, _} ->
                State
        end
    end),
    Shadowrootmode = lustre@attribute:shadowrootmode(case erlang:element(2, erlang:element(6, Component)) of
        true ->
            ~"open";

        false ->
            ~"closed"
    end),
    Shadowrootdelegatesfocus = lustre@attribute:shadowrootdelegatesfocus(erlang:element(4, erlang:element(6, Component))),
    lustre@element:element(Tag, Attributes, [lustre@element@html:template([Shadowrootmode, Shadowrootdelegatesfocus], [(erlang:element(5, Component))(Model)]) | Children]).

