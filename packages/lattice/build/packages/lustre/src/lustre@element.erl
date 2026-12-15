-module(lustre@element).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([element/3, namespaced/4, advanced/6, text/1, none/0, fragment/1, unsafe_raw_html/4, memo/2, ref/1, map/2, to_string/1, to_document_string/1, to_string_tree/1, to_document_string_tree/1, to_readable_string/1]).
-export_type([document_type/0]).
-moduledoc(~" Lustre wouldn't be much use as a frontend library if it didn't provide a
 way to create HTML elements. This module contains the basic functions
 necessary to construct and manipulate different HTML elements.

 It is also possible to use Lustre as a HTML templating library, without
 using its runtime features, by passing elements to functions like
 [`to_string_tree`](#to_string_tree) or [`to_document_string`](#to_document_string). 
").

-type document_type() :: html | head_only | body_only | head_and_body | other.

-spec element(binary(), list(lustre@vdom@vattr:attribute(HXZ)), list(lustre@vdom@vnode:element(HXZ))) -> lustre@vdom@vnode:element(HXZ).
-doc(~" A general function for constructing any kind of element. In most cases you
 will want to use the [`lustre/element/html`](./element/html.html) instead but this
 function is particularly handy when constructing custom elements, either
 from your own Lustre components or from external JavaScript libraries.

 > **Note**: Because Lustre is primarily used to create HTML, this function
 > special-cases the following tags which render as
 > [void elements](https://developer.mozilla.org/en-US/docs/Glossary/Void_element):
 >
 >   - area
 >   - base
 >   - br
 >   - col
 >   - embed
 >   - hr
 >   - img
 >   - input
 >   - link
 >   - meta
 >   - param
 >   - source
 >   - track
 >   - wbr
 >
 > This will only affect the output of `to_string` and `to_string_builder`!
 > If you need to render any of these tags with children, *or* you want to
 > render some other tag as self-closing or void, use [`advanced`](#advanced)
 > to construct the element instead.
").
element(Tag, Attributes, Children) ->
    lustre@vdom@vnode:element(~"", ~"", Tag, Attributes, Children, maps:new(), false, lustre@vdom@vnode:is_void_html_element(Tag, ~"")).

-spec namespaced(binary(), binary(), list(lustre@vdom@vattr:attribute(HYF)), list(lustre@vdom@vnode:element(HYF))) -> lustre@vdom@vnode:element(HYF).
-doc(~" A function for constructing elements in a specific XML namespace. This can
 be used to construct SVG or MathML elements, for example.
").
namespaced(Namespace, Tag, Attributes, Children) ->
    lustre@vdom@vnode:element(~"", Namespace, Tag, Attributes, Children, maps:new(), false, lustre@vdom@vnode:is_void_html_element(Tag, Namespace)).

-spec advanced(binary(), binary(), list(lustre@vdom@vattr:attribute(HYL)), list(lustre@vdom@vnode:element(HYL)), boolean(), boolean()) -> lustre@vdom@vnode:element(HYL).
-doc(~" A function for constructing elements with more control over how the element
 is rendered when converted to a string. This is necessary because some HTML,
 SVG, and MathML elements are self-closing or void elements, and Lustre needs
 to know how to render them correctly!
").
advanced(Namespace, Tag, Attributes, Children, Self_closing, Void) ->
    lustre@vdom@vnode:element(~"", Namespace, Tag, Attributes, Children, maps:new(), Self_closing, Void).

-spec text(binary()) -> lustre@vdom@vnode:element(any()).
-doc(~" A function for turning a Gleam string into a text node. Gleam doesn't have
 union types like some other languages you may be familiar with, like TypeScript.
 Instead, we need a way to take a `String` and turn it into an `Element` somehow:
 this function is exactly that!
").
text(Content) ->
    lustre@vdom@vnode:text(~"", Content).

-spec none() -> lustre@vdom@vnode:element(any()).
-doc(~" A function for rendering nothing. This is mostly useful for conditional
 rendering, where you might want to render something only if a certain
 condition is met.
").
none() ->
    lustre@vdom@vnode:text(~"", ~"").

-spec fragment(list(lustre@vdom@vnode:element(HYV))) -> lustre@vdom@vnode:element(HYV).
-doc(~" A function for constructing a wrapper element with no tag name. This is
 useful for wrapping a list of elements together without adding an extra
 `<div>` or other container element, or returning multiple elements in places
 where only one `Element` is expected.
").
fragment(Children) ->
    lustre@vdom@vnode:fragment(~"", Children, maps:new()).

-spec unsafe_raw_html(binary(), binary(), list(lustre@vdom@vattr:attribute(HYZ)), binary()) -> lustre@vdom@vnode:element(HYZ).
-doc(~" A function for constructing a wrapper element with custom raw HTML as its
 content. Lustre will render the provided HTML verbatim, and will not touch
 its children except when replacing the entire inner html on changes.

 For HTML elements you can use an empty string for the namespace.

 > **Note:** The provided HTML will not be escaped automatically and may expose
 > your applications to XSS attacks! Make sure you absolutely trust the HTML you
 > pass to this function. In particular, never use this to display un-sanitised
 > user HTML!
").
unsafe_raw_html(Namespace, Tag, Attributes, Inner_html) ->
    lustre@vdom@vnode:unsafe_inner_html(~"", Namespace, Tag, Attributes, Inner_html).

-spec memo(list(lustre@internals@ref:ref()), fun(() -> lustre@vdom@vnode:element(HZE))) -> lustre@vdom@vnode:element(HZE).
-doc(~" A function for creating \"memoised\" or \"lazy\" elements. Lustre will use the
 dependencies list to skip calling the provided view function if all of the
 dependencies are _reference equal_ to their previous values.

 `memo` can be used to optimise performance-critical parts of your application,
 for example in cases where many instances of the same element are rendered but
 only one may change at a time, or cases where a part of your view may update
 very frequently but other parts remain largely static. When Lustre can tell
 that the dependencies haven't changed, almost all the work typically done to
 update the DOM can be skipped.

 In many cases `memo` will not be necessary, so think twice before considering
 its use! Lustre is designed to handle rerenders and large vdom trees efficiently,
 so in most cases the naive approach of re-rendering everything will be perfectly
 fine.

 > **Note**: reference equality is not the same as Gleam's normal equality.
 > Two custom types with the same values are not reference equal unless they
 > are the exact same instance in memory! Because of this, it's important to
 > avoid list literals or constructing custom types in the dependencies list.

 > **Note**: memoisation comes with its own trade-offs and can cause performance
 > regressions in two ways. First, every use of `memo` increases your application's
 > memory usage slightly, as Lustre needs to keep dependencies around to compare
 > them on subsequent renders. Second, if dependencies change regularly, the
 > overhead of comparing dependencies and managing memoisation may be more than
 > the naive cost of re-rendering the element each time.
").
memo(Dependencies, View) ->
    lustre@vdom@vnode:memo(~"", Dependencies, View).

-spec ref(any()) -> lustre@internals@ref:ref().
-doc(~" Create a `Ref` dependency value used for [`memo`](#memo) elements.

 Lustre uses reference equality to compare dependencies. On JavaScript, values
 are compared using [same-value-zero](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Equality_comparisons_and_sameness#same-value-zero_equality)
 semantics. This means Lustre will treat `+0` and `-0` as equal, and any errant
 `NaN` values (which are not typically producible in Gleam code) as equal. On
 Erlang, there is no difference between reference equality and value equality,
 so all values are compared using normal equality semantics.
").
ref(Value) ->
    gleam@function:identity(Value).

-spec map(lustre@vdom@vnode:element(HZI), fun((HZI) -> HZK)) -> lustre@vdom@vnode:element(HZK).
-doc(~" The `Element` type is parameterised by the type of messages it can produce
 from events. Sometimes you might end up with a fragment of HTML from another
 library or module that produces a different type of message: this function lets
 you map the messages produced from one type to another.

 Think of it like `list.map` or `result.map` but for HTML events!
").
map(Element, F) ->
    lustre@vdom@vnode:map(Element, F).

-spec to_string(lustre@vdom@vnode:element(any())) -> binary().
-doc(~" Convert a Lustre `Element` to a string. This is _not_ pretty-printed, so
 there are no newlines or indentation. If you need to pretty-print an element,
 consider using [to_readable_string](#to_readable_string) instead.
").
to_string(Element) ->
    lustre@vdom@vnode:to_string(Element).

-spec get_document_type(lustre@vdom@vnode:element(any())) -> document_type().
get_document_type(El) ->
    case El of
        {element, _, _, _, ~"html", _, _, _, _, _} ->
            html;

        {unsafe_inner_html, _, _, _, ~"html", _, _} ->
            html;

        {element, _, _, _, ~"head", _, _, _, _, _} ->
            head_only;

        {unsafe_inner_html, _, _, _, ~"head", _, _} ->
            head_only;

        {element, _, _, _, ~"body", _, _, _, _, _} ->
            body_only;

        {unsafe_inner_html, _, _, _, ~"body", _, _} ->
            body_only;

        {map, _, _, _, Child} ->
            get_document_type(Child);

        {memo, _, _, _, View} ->
            get_document_type(View());

        {fragment, _, _, [Child@1], _} ->
            get_document_type(Child@1);

        {fragment, _, _, [Head, Body], _} ->
            case {get_document_type(Head), get_document_type(Body)} of
                {head_only, body_only} ->
                    head_and_body;

                {_, _} ->
                    other
            end;

        _ ->
            other
    end.

-spec wrap_document(lustre@vdom@vnode:element(HZW)) -> lustre@vdom@vnode:element(HZW).
wrap_document(El) ->
    case get_document_type(El) of
        html ->
            El;

        head_only ->
            element(~"html", [], [El]);

        body_only ->
            element(~"html", [], [El]);

        head_and_body ->
            element(~"html", [], [El]);

        other ->
            element(~"html", [], [element(~"body", [], [El])])
    end.

-spec to_document_string(lustre@vdom@vnode:element(any())) -> binary().
-doc(~" Converts an element to a string like [`to_string`](#to_string), but prepends
 a `<!doctype html>` declaration to the string. This is useful for rendering
 complete HTML documents.

 If the provided element is not an `html` element, it will be wrapped in both
 a `html` and `body` element.
").
to_document_string(El) ->
    <<"<!doctype html>\n"/utf8, (lustre@vdom@vnode:to_string(wrap_document(El)))/binary>>.

-spec to_string_tree(lustre@vdom@vnode:element(any())) -> gleam@string_tree:string_tree().
-doc(~" Convert a Lustre `Element` to a `StringTree`. This is _not_ pretty-printed,
 so there are no newlines or indentation. If you need to pretty-print an element,
 reach out on the [Gleam Discord](https://discord.gg/Fm8Pwmy) or
 [open an issue](https://github.com/lustre-labs/lustre/issues/new) with your
 use case and we'll see what we can do!
").
to_string_tree(Element) ->
    lustre@vdom@vnode:to_string_tree(Element, ~"").

-spec to_document_string_tree(lustre@vdom@vnode:element(any())) -> gleam@string_tree:string_tree().
-doc(~" Converts an element to a `StringTree` like [`to_string_builder`](#to_string_builder),
 but prepends a `<!doctype html>` declaration. This is useful for rendering
 complete HTML documents.

 If the provided element is not an `html` element, it will be wrapped in both
 a `html` and `body` element.
").
to_document_string_tree(El) ->
    _pipe = gleam_stdlib:identity(~"<!doctype html>\n"),
    gleam_stdlib:iodata_append(_pipe, lustre@vdom@vnode:to_string_tree(wrap_document(El), ~"")).

-spec to_readable_string(lustre@vdom@vnode:element(any())) -> binary().
-doc(~" Converts a Lustre `Element` to a human-readable string by inserting new lines
 and indentation where appropriate. This is useful for debugging and testing,
 but for production code you should use [`to_string`](#to_string) or
 [`to_document_string`](#to_document_string) instead.

 💡 This function works great with the snapshot testing library
    [birdie](https://hexdocs.pm/birdie)!

 ## Using `to_string`:

 ```html
 <header><h1>Hello, world!</h1></header>
 ```

 ## Using `to_readable_string`

 ```html
 <header>
   <h1>
     Hello, world!
   </h1>
 </header>
 ```
").
to_readable_string(El) ->
    lustre@vdom@vnode:to_snapshot(El, false).

