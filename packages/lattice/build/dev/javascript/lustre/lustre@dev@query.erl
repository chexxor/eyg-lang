-module(lustre@dev@query).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([element/1, child/2, descendant/2, 'and'/2, tag/1, namespaced/2, attribute/2, class/1, style/2, id/1, data/2, test_id/1, aria/2, text/1, matches/2, find_path/4, find/2, find_all/2, has/2, to_readable_string/1]).
-export_type(['query'/0, selector/0]).

-opaque 'query'() :: {find_element, selector()} | {find_child, 'query'(), selector()} | {find_descendant, 'query'(), selector()}.

-opaque selector() :: {all, list(selector())} | {type, binary(), binary()} | {has_attribute, binary(), binary()} | {has_class, binary()} | {has_style, binary(), binary()} | {has_text, binary()}.

-spec element(selector()) -> 'query'().
-doc(~" Find any elements in a view that match the given [`Selector`](#Selector).
").
element(Selector) ->
    {find_element, Selector}.

-spec child('query'(), selector()) -> 'query'().
-doc(~" Given a `Query` that finds an element, find any of that element's _direct_
 children that match the given [`Selector`](#Selector). This is similar to the
 CSS `>` combinator.
").
child(Parent, Selector) ->
    {find_child, Parent, Selector}.

-spec descendant('query'(), selector()) -> 'query'().
-doc(~" Given a `Query` that finds an element, find any of that element's _descendants_
 that match the given [`Selector`](#Selector). This will walk the entire tree
 from the matching parent.
").
descendant(Parent, Selector) ->
    {find_descendant, Parent, Selector}.

-spec 'and'(selector(), selector()) -> selector().
-doc(~" Combine two selectors into one that must match both. For example, if you have
 a selector for div elements and a selector for elements with the class \"wibble\"
 then they can be combined into a selector that matches only div elements with
 the class \"wibble\".

 ```gleam
 import lustre/dev/query

 pub fn example() {
   let div = query.tag(\"div\")
   let wibble = query.class(\"wibble\")

   query.element(matching: div |> query.and(wibble))
 }
 ```

 You can chain multiple `and` calls together to combine many selectors into
 something more specific.

 ```gleam
 import lustre/dev/query

 pub fn example() {
   query.tag(\"div\")
   |> query.and(query.class(\"wibble\"))
   |> query.and(query.data(\"open\", \"true\"))
 }
 ```

 > **Note**: if you find yourself crafting complex selectors, consider using
 > a test id on the element(s) you want to find instead.
").
'and'(First, Second) ->
    case First of
        {all, []} ->
            {all, [Second]};

        {all, Others} ->
            {all, [Second | Others]};

        _ ->
            {all, [First, Second]}
    end.

-spec tag(binary()) -> selector().
-doc(~" Select elements based on their tag name, like `\"div\"`, `\"span\"`, or `\"a\"`.
 To select elements with an XML namespace - such as SVG elements - use the
 [`namespaced`](#namespaced) selector instead.
").
tag(Value) ->
    {type, ~"", Value}.

-spec namespaced(binary(), binary()) -> selector().
-doc(~" Select elements based on their tag name and XML namespace. This is useful
 for selecting SVG elements or other XML elements that have a namespace.
 For example, to select an SVG circle element, you would use:

 ```gleam
 import lustre/dev/query

 pub fn example() {
   let svg = \"http://www.w3.org/2000/svg\"

   query.element(matching: query.namespaced(svg, \"circle\"))
 }
 ```
").
namespaced(Namespace, Tag) ->
    {type, Namespace, Tag}.

-spec attribute(binary(), binary()) -> selector().
-doc(~" Select elements that have the specified attribute with the given value. If
 the value is left blank, this selector will match any element that has the
 attribute, _regardless of its value_.

 For example, to select a form input with the name \"username\", you would
 use:

 ```gleam
 import lustre/dev/query

 pub fn example() {
   query.element(matching: query.attribute(\"name\", \"username\"))
 }
 ```

 Or to select elements with the `disabled` attribute:

 ```gleam
 import lustre/dev/query

 pub fn example() {
   query.element(matching: query.attribute(\"disabled\", \"\"))
 }
 ```
").
attribute(Name, Value) ->
    {has_attribute, Name, Value}.

-spec class(binary()) -> selector().
-doc(~" Select elements that include the given space-separated class name(s). For
 example given the element `<div class=\"foo bar baz\">`, the following selectors
 would match:

 - `query.class(\"foo\")`

 - `query.class(\"bar baz\")`

 If you need to match the class attribute exactly, you can use the [`attribute`](#attribute)
 selector instead.
").
class(Name) ->
    {has_class, Name}.

-spec style(binary(), binary()) -> selector().
-doc(~" Select elements that have the specified inline style with the given value.
 If the value is left blank, this selector will match any element that has
 the given style, _regardless of its value_.
").
style(Name, Value) ->
    {has_style, Name, Value}.

-spec id(binary()) -> selector().
-doc(~" Select an element based on its `id` attribute. Well-formed HTML means that
 only one element should have a given id.
").
id(Name) ->
    {has_attribute, ~"id", Name}.

-spec data(binary(), binary()) -> selector().
-doc(~" Select elements that have the given `data-*` attribute. For example you can
 select a custom disclosure element that is currently open with:

 ```gleam
 import lustre/dev/query

 pub fn example() {
   query.element(matching: query.data(\"open\", \"true\"))
 }
 ```
").
data(Name, Value) ->
    {has_attribute, <<"data-"/utf8, Name/binary>>, Value}.

-spec test_id(binary()) -> selector().
-doc(~" It is a common convention to use the `data-test-id` attribute to mark elements
 for easy selection in tests. This function is a shorthand for writing
 `query.data(\"test-id\", value)`
").
test_id(Value) ->
    data(~"test-id", Value).

-spec aria(binary(), binary()) -> selector().
-doc(~" Select elements that have the given `aria-*` attribute. For example you can
 select the trigger of a dropdown menu with:

 ```gleam
 import lustre/dev/query

 pub fn example() {
   query.element(matching: query.aria(\"expanded\", \"true\"))
 }
 ```
").
aria(Name, Value) ->
    {has_attribute, <<"aria-"/utf8, Name/binary>>, Value}.

-spec text(binary()) -> selector().
-doc(~" Select elements whose text content matches the given string exactly. This
 includes text from **inline** children, but not from **block** children. For
 example, given the following HTML:

 ```html
 <p>Hello, <span class=\"font-bold\">Joe</span>!</p>
 ```

 The selector `query.text(\"Hello, Joe!\")` would match the `<p>` element because
 the text content of the inline `<span>` element is included in the paragraph's
 text content.

 Whitespace must match exactly, so the selector `query.text(\"Hello, Joe!\")`
 would not match an element like:

 ```gleam
 html.p([], [html.text(\"Hello,     Joe!\")])
 ```

 > **Note**: while this selector makes a best-effort attempt to include the
 > text content of inline children, this cannot account for block elements that
 > are styled as inline by CSS stylesheets.

 > **Note**: often it is better to use more precise selectors such as
 > [`id`](#id), [`class`](#class), or [`test_id`](#test_id). You should reach
 > for this selector only when you want to assert that an element contains
 > some specific text, such as in a hero banner or a copyright notice.
").
text(Content) ->
    {has_text, Content}.

-spec text_content(lustre@vdom@vnode:element(any()), boolean(), binary()) -> binary().
text_content(Element, Inline, Content) ->
    case Element of
        {fragment, _, _, _, _} ->
            gleam@list:fold(erlang:element(4, Element), Content, fun(Content@1, Child) ->
                text_content(Child, true, Content@1)
            end);

        {map, _, _, _, Child} ->
            text_content(Child, Inline, Content);

        {memo, _, _, _, View} ->
            text_content(View(), Inline, Content);

        {element, _, _, _, ~"area", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"base", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"col", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"embed", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"hr", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"img", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"input", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"link", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"meta", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"param", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"script", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"source", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"style", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"track", _, _, _, _, _} ->
            Content;

        {element, _, _, _, ~"wbr", _, _, _, _, _} ->
            Content;

        {element, _, _, _, _, _, _, _, _, _} when not Inline orelse (erlang:element(4, Element) =/= ~"") ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"br", _, _, _, _, _} ->
            <<Content/binary, "\n"/utf8>>;

        {element, _, _, _, ~"a", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"abbr", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"acronym", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"b", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"bdo", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"big", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"button", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"cite", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"code", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"dfn", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"em", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"i", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"kbd", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"label", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"map", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"object", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"output", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"q", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"samp", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"small", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"span", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"strong", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"sub", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"sup", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"time", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"tt", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, ~"var", _, _, _, _, _} ->
            gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                text_content(Child@1, true, Content@1)
            end);

        {element, _, _, _, _, _, _, _, _, _} ->
            Rule = ~"display:inline",
            Is_inline = gleam@list:any(erlang:element(6, Element), fun(Attribute) ->
                case Attribute of
                    {attribute, _, ~"style", Value} ->
                        gleam_stdlib:contains_string(Value, Rule);

                    _ ->
                        false
                end
            end),
            case Is_inline of
                true ->
                    gleam@list:fold(erlang:element(7, Element), Content, fun(Content@1, Child@1) ->
                        text_content(Child@1, true, Content@1)
                    end);

                false ->
                    Content
            end;

        {text, _, _, _} ->
            <<Content/binary, (erlang:element(4, Element))/binary>>;

        {unsafe_inner_html, _, _, _, _, _, _} ->
            Content
    end.

-spec matches(lustre@vdom@vnode:element(any()), selector()) -> boolean().
-doc(~" Check if the given target element matches the given [`Selector`](#Selector).
").
matches(Element, Selector) ->
    case {Element, Selector} of
        {_, {all, Selectors}} ->
            gleam@list:all(Selectors, fun(_capture) ->
                matches(Element, _capture)
            end);

        {{element, _, _, Namespace, Tag, _, _, _, _, _}, {type, _, _}} ->
            (Namespace =:= erlang:element(2, Selector)) andalso (Tag =:= erlang:element(3, Selector));

        {{unsafe_inner_html, _, _, Namespace, Tag, _, _}, {type, _, _}} ->
            (Namespace =:= erlang:element(2, Selector)) andalso (Tag =:= erlang:element(3, Selector));

        {{element, _, _, _, _, Attributes, _, _, _, _}, {has_attribute, Name, ~""}} ->
            gleam@list:any(Attributes, fun(Attribute) ->
                case Attribute of
                    {attribute, _, _, _} ->
                        erlang:element(3, Attribute) =:= Name;

                    _ ->
                        false
                end
            end);

        {{unsafe_inner_html, _, _, _, _, Attributes, _}, {has_attribute, Name, ~""}} ->
            gleam@list:any(Attributes, fun(Attribute) ->
                case Attribute of
                    {attribute, _, _, _} ->
                        erlang:element(3, Attribute) =:= Name;

                    _ ->
                        false
                end
            end);

        {{element, _, _, _, _, Attributes@1, _, _, _, _}, {has_attribute, Name@1, Value}} ->
            gleam@list:contains(Attributes@1, lustre@attribute:attribute(Name@1, Value));

        {{unsafe_inner_html, _, _, _, _, Attributes@1, _}, {has_attribute, Name@1, Value}} ->
            gleam@list:contains(Attributes@1, lustre@attribute:attribute(Name@1, Value));

        {{element, _, _, _, _, Attributes@2, _, _, _, _}, {has_class, Name@2}} ->
            gleam@list:fold_until(gleam@string:split(Name@2, ~" "), true, fun(_, Class) ->
                Name@3 = gleam@string:trim_end(Class),
                Matches = gleam@list:any(Attributes@2, fun(Attribute) ->
                    case Attribute of
                        {attribute, _, ~"class", Value@1} ->
                            (((Value@1 =:= Name@3) orelse gleam_stdlib:string_starts_with(Value@1, <<Name@3/binary, " "/utf8>>)) orelse gleam_stdlib:string_ends_with(Value@1, <<" "/utf8, Name@3/binary>>)) orelse gleam_stdlib:contains_string(Value@1, <<<<" "/utf8, Name@3/binary>>/binary, " "/utf8>>);

                        _ ->
                            false
                    end
                end),
                case Matches of
                    true ->
                        {continue, true};

                    false ->
                        {stop, false}
                end
            end);

        {{unsafe_inner_html, _, _, _, _, Attributes@2, _}, {has_class, Name@2}} ->
            gleam@list:fold_until(gleam@string:split(Name@2, ~" "), true, fun(_, Class) ->
                Name@3 = gleam@string:trim_end(Class),
                Matches = gleam@list:any(Attributes@2, fun(Attribute) ->
                    case Attribute of
                        {attribute, _, ~"class", Value@1} ->
                            (((Value@1 =:= Name@3) orelse gleam_stdlib:string_starts_with(Value@1, <<Name@3/binary, " "/utf8>>)) orelse gleam_stdlib:string_ends_with(Value@1, <<" "/utf8, Name@3/binary>>)) orelse gleam_stdlib:contains_string(Value@1, <<<<" "/utf8, Name@3/binary>>/binary, " "/utf8>>);

                        _ ->
                            false
                    end
                end),
                case Matches of
                    true ->
                        {continue, true};

                    false ->
                        {stop, false}
                end
            end);

        {{element, _, _, _, _, Attributes@3, _, _, _, _}, {has_style, Name@3, Value@1}} ->
            Rule = <<<<<<Name@3/binary, ":"/utf8>>/binary, Value@1/binary>>/binary, ";"/utf8>>,
            gleam@list:any(Attributes@3, fun(Attribute) ->
                case Attribute of
                    {attribute, _, ~"style", Value@2} ->
                        gleam_stdlib:contains_string(Value@2, Rule);

                    _ ->
                        false
                end
            end);

        {{unsafe_inner_html, _, _, _, _, Attributes@3, _}, {has_style, Name@3, Value@1}} ->
            Rule = <<<<<<Name@3/binary, ":"/utf8>>/binary, Value@1/binary>>/binary, ";"/utf8>>,
            gleam@list:any(Attributes@3, fun(Attribute) ->
                case Attribute of
                    {attribute, _, ~"style", Value@2} ->
                        gleam_stdlib:contains_string(Value@2, Rule);

                    _ ->
                        false
                end
            end);

        {{element, _, _, _, _, _, _, _, _, _}, {has_text, Content}} ->
            text_content(Element, false, ~"") =:= Content;

        {_, _} ->
            false
    end.

-spec find_matching_in_list(list(lustre@vdom@vnode:element(NKU)), selector(), lustre@vdom@path:path(), integer()) -> {ok, {lustre@vdom@vnode:element(NKU), lustre@vdom@path:path()}} | {error, nil}.
find_matching_in_list(Elements, Selector, Path, Index) ->
    case Elements of
        [] ->
            {error, nil};

        [{fragment, _, _, _, _} = First | Rest] ->
            find_matching_in_list(lists:append(erlang:element(4, First), Rest), Selector, lustre@vdom@path:add(Path, Index, erlang:element(3, First)), 0);

        [First@1 | Rest@1] ->
            case matches(First@1, Selector) of
                true ->
                    {ok, {First@1, lustre@vdom@path:add(Path, Index, erlang:element(3, First@1))}};

                false ->
                    find_matching_in_list(Rest@1, Selector, Path, Index + 1)
            end
    end.

-spec find_direct_child(lustre@vdom@vnode:element(NKP), selector(), lustre@vdom@path:path()) -> {ok, {lustre@vdom@vnode:element(NKP), lustre@vdom@path:path()}} | {error, nil}.
find_direct_child(Parent, Selector, Path) ->
    case Parent of
        {element, _, _, _, _, _, Children, _, _, _} ->
            find_matching_in_list(Children, Selector, Path, 0);

        {fragment, _, _, Children, _} ->
            find_matching_in_list(Children, Selector, Path, 0);

        {map, _, _, _, Child} ->
            find_direct_child(Child, Selector, Path);

        {memo, _, _, _, View} ->
            find_direct_child(View(), Selector, Path);

        {unsafe_inner_html, _, _, _, _, _, _} ->
            {error, nil};

        {text, _, _, _} ->
            {error, nil}
    end.

-spec find_descendant_in_list(list(lustre@vdom@vnode:element(NLF)), selector(), lustre@vdom@path:path(), integer()) -> {ok, {lustre@vdom@vnode:element(NLF), lustre@vdom@path:path()}} | {error, nil}.
find_descendant_in_list(Elements, Selector, Path, Index) ->
    case Elements of
        [] ->
            {error, nil};

        [First | Rest] ->
            case matches(First, Selector) of
                true ->
                    {ok, {First, lustre@vdom@path:add(Path, Index, erlang:element(3, First))}};

                false ->
                    Child = lustre@vdom@path:add(Path, Index, erlang:element(3, First)),
                    case find_descendant(First, Selector, Child) of
                        {ok, Element} ->
                            {ok, Element};

                        {error, _} ->
                            find_descendant_in_list(Rest, Selector, Path, Index + 1)
                    end
            end
    end.

-spec find_descendant(lustre@vdom@vnode:element(NLA), selector(), lustre@vdom@path:path()) -> {ok, {lustre@vdom@vnode:element(NLA), lustre@vdom@path:path()}} | {error, nil}.
find_descendant(Parent, Selector, Path) ->
    case find_direct_child(Parent, Selector, Path) of
        {ok, Element} ->
            {ok, Element};

        {error, _} ->
            case Parent of
                {element, _, _, _, _, _, Children, _, _, _} ->
                    find_descendant_in_list(Children, Selector, Path, 0);

                {fragment, _, _, Children, _} ->
                    find_descendant_in_list(Children, Selector, Path, 0);

                {map, _, _, _, Child} ->
                    find_descendant(Child, Selector, Path);

                {memo, _, _, _, View} ->
                    find_descendant(View(), Selector, Path);

                {unsafe_inner_html, _, _, _, _, _, _} ->
                    {error, nil};

                {text, _, _, _} ->
                    {error, nil}
            end
    end.

-spec find_in_list(list(lustre@vdom@vnode:element(NKJ)), 'query'(), lustre@vdom@path:path(), integer()) -> {ok, {lustre@vdom@vnode:element(NKJ), lustre@vdom@path:path()}} | {error, nil}.
find_in_list(Elements, Query, Path, Index) ->
    case Elements of
        [] ->
            {error, nil};

        [First | Rest] ->
            case find_path(First, Query, Index, Path) of
                {ok, Element} ->
                    {ok, Element};

                {error, _} ->
                    find_in_list(Rest, Query, Path, Index + 1)
            end
    end.

-spec find_in_children(lustre@vdom@vnode:element(NKE), 'query'(), integer(), lustre@vdom@path:path()) -> {ok, {lustre@vdom@vnode:element(NKE), lustre@vdom@path:path()}} | {error, nil}.
find_in_children(Element, Query, Index, Path) ->
    case Element of
        {element, _, Key, _, _, _, Children, _, _, _} ->
            find_in_list(Children, Query, begin
                _pipe = Path,
                lustre@vdom@path:add(_pipe, Index, Key)
            end, 0);

        {fragment, _, Key, Children, _} ->
            find_in_list(Children, Query, begin
                _pipe = Path,
                lustre@vdom@path:add(_pipe, Index, Key)
            end, 0);

        {map, _, Key@1, _, Child} ->
            find_path(Child, Query, 0, lustre@vdom@path:subtree(begin
                _pipe@1 = Path,
                lustre@vdom@path:add(_pipe@1, Index, Key@1)
            end));

        {memo, _, _, _, View} ->
            find_path(View(), Query, Index, Path);

        {unsafe_inner_html, _, _, _, _, _, _} ->
            {error, nil};

        {text, _, _, _} ->
            {error, nil}
    end.

-spec find_path(lustre@vdom@vnode:element(NJZ), 'query'(), integer(), lustre@vdom@path:path()) -> {ok, {lustre@vdom@vnode:element(NJZ), lustre@vdom@path:path()}} | {error, nil}.
-doc(false).
find_path(Root, Query, Index, Path) ->
    case Query of
        {find_element, Selector} ->
            case matches(Root, Selector) of
                true ->
                    {ok, {Root, begin
                        _pipe = Path,
                        lustre@vdom@path:add(_pipe, Index, erlang:element(3, Root))
                    end}};

                false ->
                    find_in_children(Root, Query, Index, Path)
            end;

        {find_child, Parent, Selector@1} ->
            case find_path(Root, Parent, Index, Path) of
                {ok, {Element, Path@1}} ->
                    find_direct_child(Element, Selector@1, Path@1);

                {error, _} ->
                    {error, nil}
            end;

        {find_descendant, Parent@1, Selector@2} ->
            case find_path(Root, Parent@1, Index, Path) of
                {ok, {Element@1, Path@2}} ->
                    find_descendant(Element@1, Selector@2, Path@2);

                {error, _} ->
                    {error, nil}
            end
    end.

-spec find(lustre@vdom@vnode:element(NJU), 'query'()) -> {ok, lustre@vdom@vnode:element(NJU)} | {error, nil}.
-doc(~" Find the first element in a view that matches the given [`Query`](#Query).
 This is useful for tests when combined with [`element.to_readable_string`](../element.html#to_readable_string),
 allowing you to render large views but take more precise snapshots.
").
find(Root, Query) ->
    case find_path(Root, Query, 0, root) of
        {ok, {Element, _}} ->
            {ok, Element};

        {error, _} ->
            {error, nil}
    end.

-spec find_all_matching_in_list(list(lustre@vdom@vnode:element(NMC)), selector()) -> list(lustre@vdom@vnode:element(NMC)).
find_all_matching_in_list(Elements, Selector) ->
    case Elements of
        [] ->
            [];

        [First | Rest] ->
            case matches(First, Selector) of
                true ->
                    [First | find_all_matching_in_list(Rest, Selector)];

                false ->
                    find_all_matching_in_list(Rest, Selector)
            end
    end.

-spec find_all_direct_children(lustre@vdom@vnode:element(NLY), selector()) -> list(lustre@vdom@vnode:element(NLY)).
find_all_direct_children(Parent, Selector) ->
    case Parent of
        {element, _, _, _, _, _, Children, _, _, _} ->
            find_all_matching_in_list(Children, Selector);

        {fragment, _, _, Children, _} ->
            find_all_matching_in_list(Children, Selector);

        {map, _, _, _, Child} ->
            find_all_direct_children(Child, Selector);

        {memo, _, _, _, View} ->
            find_all_direct_children(View(), Selector);

        {unsafe_inner_html, _, _, _, _, _, _} ->
            [];

        {text, _, _, _} ->
            []
    end.

-spec find_all_descendants_in_list(list(lustre@vdom@vnode:element(NML)), selector()) -> list(lustre@vdom@vnode:element(NML)).
find_all_descendants_in_list(Elements, Selector) ->
    case Elements of
        [] ->
            [];

        [First | Rest] ->
            First_matches = find_all_descendants(First, Selector),
            Rest_matches = find_all_descendants_in_list(Rest, Selector),
            lists:append(First_matches, Rest_matches)
    end.

-spec find_all_descendants(lustre@vdom@vnode:element(NMH), selector()) -> list(lustre@vdom@vnode:element(NMH)).
find_all_descendants(Parent, Selector) ->
    Direct_matches = find_all_direct_children(Parent, Selector),
    Descendant_matches = case Parent of
        {element, _, _, _, _, _, Children, _, _, _} ->
            find_all_descendants_in_list(Children, Selector);

        {fragment, _, _, Children, _} ->
            find_all_descendants_in_list(Children, Selector);

        {map, _, _, _, Child} ->
            find_all_descendants(Child, Selector);

        {memo, _, _, _, View} ->
            find_all_descendants(View(), Selector);

        {unsafe_inner_html, _, _, _, _, _, _} ->
            [];

        {text, _, _, _} ->
            []
    end,
    lists:append(Direct_matches, Descendant_matches).

-spec find_all_in_list(list(lustre@vdom@vnode:element(NLT)), 'query'()) -> list(lustre@vdom@vnode:element(NLT)).
find_all_in_list(Elements, Query) ->
    case Elements of
        [] ->
            [];

        [First | Rest] ->
            First_matches = find_all(First, Query),
            Rest_matches = find_all_in_list(Rest, Query),
            lists:append(First_matches, Rest_matches)
    end.

-spec find_all_in_children(lustre@vdom@vnode:element(NLP), 'query'()) -> list(lustre@vdom@vnode:element(NLP)).
find_all_in_children(Element, Query) ->
    case Element of
        {element, _, _, _, _, _, Children, _, _, _} ->
            find_all_in_list(Children, Query);

        {fragment, _, _, Children, _} ->
            find_all_in_list(Children, Query);

        {map, _, _, _, Child} ->
            find_all_in_children(Child, Query);

        {memo, _, _, _, View} ->
            find_all_in_children(View(), Query);

        {unsafe_inner_html, _, _, _, _, _, _} ->
            [];

        {text, _, _, _} ->
            []
    end.

-spec find_all(lustre@vdom@vnode:element(NLL), 'query'()) -> list(lustre@vdom@vnode:element(NLL)).
-doc(~" Like [`find`](#find) but returns every element in the view that matches the
 given query.
").
find_all(Root, Query) ->
    case Query of
        {find_element, Selector} ->
            case matches(Root, Selector) of
                true ->
                    [Root | find_all_in_children(Root, Query)];

                false ->
                    find_all_in_children(Root, Query)
            end;

        {find_child, Parent, Selector@1} ->
            _pipe = Root,
            _pipe@1 = find_all(_pipe, Parent),
            gleam@list:flat_map(_pipe@1, fun(_capture) ->
                find_all_direct_children(_capture, Selector@1)
            end);

        {find_descendant, Parent@1, Selector@2} ->
            _pipe@2 = Root,
            _pipe@3 = find_all(_pipe@2, Parent@1),
            gleam@list:flat_map(_pipe@3, fun(_capture) ->
                find_all_descendants(_capture, Selector@2)
            end)
    end.

-spec has(lustre@vdom@vnode:element(any()), selector()) -> boolean().
-doc(~" Check if an element or any of its descendants match the given
 [`Selector`](#Selector).
").
has(Element, Selector) ->
    case find(Element, {find_element, Selector}) of
        {ok, _} ->
            true;

        {error, _} ->
            false
    end.

-spec sort_selectors(list(selector())) -> list(selector()).
sort_selectors(Selectors) ->
    gleam@list:sort(begin
        gleam@list:flat_map(Selectors, fun(Selector) ->
            case Selector of
                {all, Selectors@1} ->
                    Selectors@1;

                _ ->
                    [Selector]
            end
        end)
    end, fun(A, B) ->
        case {A, B} of
            {{all, _}, _} ->
                erlang:error(#{
                    gleam_error => panic,
                    message => ~"`All` selectors should be flattened",
                    file => ~"src/lustre/dev/query.gleam",
                    module => ~"lustre/dev/query",
                    function => ~"sort_selectors",
                    line => 817
                });

            {_, {all, _}} ->
                erlang:error(#{
                    gleam_error => panic,
                    message => ~"`All` selectors should be flattened",
                    file => ~"src/lustre/dev/query.gleam",
                    module => ~"lustre/dev/query",
                    function => ~"sort_selectors",
                    line => 817
                });

            {{type, _, _}, {type, _, _}} ->
                case gleam@string:compare(erlang:element(2, A), erlang:element(2, B)) of
                    eq ->
                        gleam@string:compare(erlang:element(3, A), erlang:element(3, B));

                    Order ->
                        Order
                end;

            {{type, _, _}, _} ->
                lt;

            {_, {type, _, _}} ->
                gt;

            {{has_attribute, ~"id", _}, {has_attribute, ~"id", _}} ->
                gleam@string:compare(erlang:element(3, A), erlang:element(3, B));

            {{has_attribute, ~"id", _}, _} ->
                lt;

            {_, {has_attribute, ~"id", _}} ->
                gt;

            {{has_attribute, _, _}, {has_attribute, _, _}} ->
                case gleam@string:compare(erlang:element(2, A), erlang:element(2, B)) of
                    eq ->
                        gleam@string:compare(erlang:element(3, A), erlang:element(3, B));

                    Order@1 ->
                        Order@1
                end;

            {{has_attribute, _, _}, _} ->
                lt;

            {_, {has_attribute, _, _}} ->
                gt;

            {{has_style, _, _}, {has_style, _, _}} ->
                gleam@string:compare(erlang:element(2, A), erlang:element(2, B));

            {{has_style, _, _}, _} ->
                lt;

            {_, {has_style, _, _}} ->
                gt;

            {{has_class, _}, {has_class, _}} ->
                gleam@string:compare(erlang:element(2, A), erlang:element(2, B));

            {{has_class, _}, _} ->
                lt;

            {_, {has_class, _}} ->
                gt;

            {{has_text, _}, {has_text, _}} ->
                gleam@string:compare(erlang:element(2, A), erlang:element(2, B))
        end
    end).

-spec selector_to_readable_string(selector()) -> binary().
selector_to_readable_string(Selector) ->
    case Selector of
        {all, []} ->
            ~"";

        {type, ~"", ~""} ->
            ~"";

        {has_attribute, ~"", _} ->
            ~"";

        {has_class, ~""} ->
            ~"";

        {has_style, ~"", _} ->
            ~"";

        {has_style, _, ~""} ->
            ~"";

        {has_text, ~""} ->
            ~"";

        {all, Selectors} ->
            _pipe = Selectors,
            _pipe@1 = sort_selectors(_pipe),
            _pipe@2 = gleam@list:map(_pipe@1, fun selector_to_readable_string/1),
            erlang:list_to_binary(_pipe@2);

        {type, ~"", Tag} ->
            Tag;

        {type, Namespace, Tag@1} ->
            <<<<Namespace/binary, ":"/utf8>>/binary, Tag@1/binary>>;

        {has_attribute, ~"id", Value} ->
            <<"#"/utf8, Value/binary>>;

        {has_attribute, Name, ~""} ->
            <<<<"["/utf8, Name/binary>>/binary, "]"/utf8>>;

        {has_attribute, Name@1, Value@1} ->
            <<<<<<<<"["/utf8, Name@1/binary>>/binary, "=\""/utf8>>/binary, Value@1/binary>>/binary, "\"]"/utf8>>;

        {has_class, Name@2} ->
            <<"."/utf8, Name@2/binary>>;

        {has_style, Name@3, Value@2} ->
            <<<<<<<<"[style*=\""/utf8, Name@3/binary>>/binary, ":"/utf8>>/binary, Value@2/binary>>/binary, "\"]"/utf8>>;

        {has_text, Content} ->
            <<<<":contains(\""/utf8, (gleam@string:replace(Content, ~"\n", ~"\\n"))/binary>>/binary, "\")"/utf8>>
    end.

-spec to_readable_string('query'()) -> binary().
-doc(~" Print a `Query` as a human-readable string similar to a CSS selector. This
 function is primarily intended for debugging and testing purposes: for example,
 you might use this to include the selector in a snapshot test for easier
 review.

 > **Note**: while similar, this function is not guaranteed to produce a valid
 > CSS selector. Specifically, queries that use the [`text`](#text) selector
 > will not be valid CSS selectors as they use the `:contains` pseudo-class,
 > which is not part of the CSS spec!
").
to_readable_string(Query) ->
    case Query of
        {find_element, Selector} ->
            selector_to_readable_string(Selector);

        {find_child, Parent, Selector@1} ->
            <<<<(to_readable_string(Parent))/binary, " > "/utf8>>/binary, (selector_to_readable_string(Selector@1))/binary>>;

        {find_descendant, Parent@1, Selector@2} ->
            <<<<(to_readable_string(Parent@1))/binary, " "/utf8>>/binary, (selector_to_readable_string(Selector@2))/binary>>
    end.

