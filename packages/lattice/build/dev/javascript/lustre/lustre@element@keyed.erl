-module(lustre@element@keyed).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([element/3, namespaced/4, fragment/1, ul/2, ol/2, 'div'/2, tbody/2, dl/2]).
-moduledoc(~" Lustre uses something called a _virtual DOM_ to work out what has changed
 between renders and update the DOM accordingly. That means when you render
 items in a list, Lustre will walk through the list of items and compare them
 in order to see if they have changed.

 This is often fine but it can be cause problems in cases where we'd like
 Lustre to reuse existing DOM nodes more efficiently. Consider the example
 in the [quickstart guide](../../guide/01-quickstart.html): each time the
 counter is incremented, we insert a new image at the _start_ of the list.

 Let's see how the virtual DOM handles this:

 ```
 Increment ->                 Increment ->
              <img src=\"a\">   -- update ->  <img src=\"b\">
                              -- insert ->  <img src=\"a\">
 ```

 Because the virtual DOM compares elements in order, it sees that the first
 element has its `src` attribute changed from `\"a\"` to `\"b\"` and then sees
 that a new element has been added to the _end_ of the list.

 Intuitively, we know that what _really_ happened is that an element was
 inserted at the _front_ of the list and ideally the first `<img />` should
 be left untouched.

 The solution is to assign a unique _key_ to each child element. This gives
 Lustre enough information to reuse existing DOM nodes and avoid unnecessary
 updates.

 Keyed elements in Lustre work exactly like regular elements, but their child
 list is a tuple of a unique key and the child itself:

 ```gleam
 keyed.div([], list.map(model.cats, fn(cat) {
   #(cat.id, html.img([attribute.src(cat.url)]))
 }))
 ```

 Let's see how the virtual DOM now handles this:

 ```
 Increment ->                 Increment ->
                              -- insert ->  <img src=\"b\">
              <img href=\"a\">  --        ->  <img src=\"a\">
 ```

 We can see that Lustre has correctly recognised that the only change is a
 new image being inserted at the front of the list. The first image is left
 untouched!
").

-spec do_extract_keyed_children(list({binary(), lustre@vdom@vnode:element(OQN)}), lustre@internals@mutable_map:mutable_map(binary(), lustre@vdom@vnode:element(OQN)), list(lustre@vdom@vnode:element(OQN))) -> {lustre@internals@mutable_map:mutable_map(binary(), lustre@vdom@vnode:element(OQN)), list(lustre@vdom@vnode:element(OQN))}.
do_extract_keyed_children(Key_children_pairs, Keyed_children, Children) ->
    case Key_children_pairs of
        [] ->
            {Keyed_children, lists:reverse(Children)};

        [{Key, Element} | Rest] ->
            Keyed_element = lustre@vdom@vnode:to_keyed(Key, Element),
            Keyed_children@1 = case Key of
                ~"" ->
                    Keyed_children;

                _ ->
                    lustre@internals@mutable_map:insert(Keyed_children, Key, Keyed_element)
            end,
            Children@1 = [Keyed_element | Children],
            do_extract_keyed_children(Rest, Keyed_children@1, Children@1)
    end.

-spec extract_keyed_children(list({binary(), lustre@vdom@vnode:element(OQF)})) -> {lustre@internals@mutable_map:mutable_map(binary(), lustre@vdom@vnode:element(OQF)), list(lustre@vdom@vnode:element(OQF))}.
extract_keyed_children(Children) ->
    do_extract_keyed_children(Children, maps:new(), []).

-spec element(binary(), list(lustre@vdom@vattr:attribute(OOL)), list({binary(), lustre@vdom@vnode:element(OOL)})) -> lustre@vdom@vnode:element(OOL).
-doc(~" Render a _keyed_ element with the given tag. Each child is assigned a unique
 key, which Lustre uses to identify the element in the DOM. This is useful when
 a single child can be moved around such as in a to-do list, or when elements
 are frequently added or removed.

 > **Note**: the key for each child must be unique within the list of children,
 > but it doesn't have to be unique across the whole application. It's fine to
 > use the same key in different lists.
").
element(Tag, Attributes, Children) ->
    {Keyed_children, Children@1} = extract_keyed_children(Children),
    lustre@vdom@vnode:element(~"", ~"", Tag, Attributes, Children@1, Keyed_children, false, lustre@vdom@vnode:is_void_html_element(Tag, ~"")).

-spec namespaced(binary(), binary(), list(lustre@vdom@vattr:attribute(OOR)), list({binary(), lustre@vdom@vnode:element(OOR)})) -> lustre@vdom@vnode:element(OOR).
-doc(~" Render a _keyed_ element with the given namespace and tag. Each child is
 assigned a unique key, which Lustre uses to identify the element in the DOM.
 This is useful when a single child can be moved around such as in a to-do
 list, or when elements are frequently added or removed.

 > **Note**: the key for each child must be unique within the list of children,
 > but it doesn't have to be unique across the whole application. It's fine to
 > use the same key in different lists.
").
namespaced(Namespace, Tag, Attributes, Children) ->
    {Keyed_children, Children@1} = extract_keyed_children(Children),
    lustre@vdom@vnode:element(~"", Namespace, Tag, Attributes, Children@1, Keyed_children, false, lustre@vdom@vnode:is_void_html_element(Tag, Namespace)).

-spec fragment(list({binary(), lustre@vdom@vnode:element(OOX)})) -> lustre@vdom@vnode:element(OOX).
-doc(~" Render a _keyed_ fragment. Each child is assigned a unique key, which Lustre
 uses to identify the element in the DOM. This is useful when a single child
 can be moved around such as in a to-do list, or when elements are frequently
 added or removed.

 > **Note**: the key for each child must be unique within the list of children,
 > but it doesn't have to be unique across the whole application. It's fine to
 > use the same key in different lists.
").
fragment(Children) ->
    {Keyed_children, Children@1} = extract_keyed_children(Children),
    lustre@vdom@vnode:fragment(~"", Children@1, Keyed_children).

-spec ul(list(lustre@vdom@vattr:attribute(OPB)), list({binary(), lustre@vdom@vnode:element(OPB)})) -> lustre@vdom@vnode:element(OPB).
ul(Attributes, Children) ->
    element(~"ul", Attributes, Children).

-spec ol(list(lustre@vdom@vattr:attribute(OPH)), list({binary(), lustre@vdom@vnode:element(OPH)})) -> lustre@vdom@vnode:element(OPH).
ol(Attributes, Children) ->
    element(~"ol", Attributes, Children).

-spec 'div'(list(lustre@vdom@vattr:attribute(OPN)), list({binary(), lustre@vdom@vnode:element(OPN)})) -> lustre@vdom@vnode:element(OPN).
'div'(Attributes, Children) ->
    element(~"div", Attributes, Children).

-spec tbody(list(lustre@vdom@vattr:attribute(OPT)), list({binary(), lustre@vdom@vnode:element(OPT)})) -> lustre@vdom@vnode:element(OPT).
tbody(Attributes, Children) ->
    element(~"tbody", Attributes, Children).

-spec dl(list(lustre@vdom@vattr:attribute(OPZ)), list({binary(), lustre@vdom@vnode:element(OPZ)})) -> lustre@vdom@vnode:element(OPZ).
dl(Attributes, Children) ->
    element(~"dl", Attributes, Children).

