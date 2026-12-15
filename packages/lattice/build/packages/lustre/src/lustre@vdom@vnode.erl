-module(lustre@vdom@vnode).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([fragment/3, element/8, is_void_html_element/2, text/2, unsafe_inner_html/5, map/2, memo/3, to_keyed/2, to_json/2, to_string_tree/2, to_string/1, to_snapshot/2]).
-export_type([element/1]).
-moduledoc(false).

-type element(HNQ) :: {fragment, integer(), binary(), list(element(HNQ)), lustre@internals@mutable_map:mutable_map(binary(), element(HNQ))} | {element, integer(), binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(HNQ)), list(element(HNQ)), lustre@internals@mutable_map:mutable_map(binary(), element(HNQ)), boolean(), boolean()} | {text, integer(), binary(), binary()} | {unsafe_inner_html, integer(), binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(HNQ)), binary()} | {map, integer(), binary(), fun((gleam@dynamic:dynamic_()) -> gleam@dynamic:dynamic_()), element(HNQ)} | {memo, integer(), binary(), list(lustre@internals@ref:ref()), fun(() -> element(HNQ))}.

-spec fragment(binary(), list(element(HNY)), lustre@internals@mutable_map:mutable_map(binary(), element(HNY))) -> element(HNY).
-doc(false).
fragment(Key, Children, Keyed_children) ->
    {fragment, 0, Key, Children, Keyed_children}.

-spec element(binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(HOF)), list(element(HOF)), lustre@internals@mutable_map:mutable_map(binary(), element(HOF)), boolean(), boolean()) -> element(HOF).
-doc(false).
element(Key, Namespace, Tag, Attributes, Children, Keyed_children, Self_closing, Void) ->
    {element, 1, Key, Namespace, Tag, lustre@vdom@vattr:prepare(Attributes), Children, Keyed_children, Self_closing, Void}.

-spec is_void_html_element(binary(), binary()) -> boolean().
-doc(false).
is_void_html_element(Tag, Namespace) ->
    case Namespace of
        ~"" ->
            case Tag of
                ~"area" ->
                    true;

                ~"base" ->
                    true;

                ~"br" ->
                    true;

                ~"col" ->
                    true;

                ~"embed" ->
                    true;

                ~"hr" ->
                    true;

                ~"img" ->
                    true;

                ~"input" ->
                    true;

                ~"link" ->
                    true;

                ~"meta" ->
                    true;

                ~"param" ->
                    true;

                ~"source" ->
                    true;

                ~"track" ->
                    true;

                ~"wbr" ->
                    true;

                _ ->
                    false
            end;

        _ ->
            false
    end.

-spec text(binary(), binary()) -> element(any()).
-doc(false).
text(Key, Content) ->
    {text, 2, Key, Content}.

-spec unsafe_inner_html(binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(HOQ)), binary()) -> element(HOQ).
-doc(false).
unsafe_inner_html(Key, Namespace, Tag, Attributes, Inner_html) ->
    {unsafe_inner_html, 3, Key, Namespace, Tag, lustre@vdom@vattr:prepare(Attributes), Inner_html}.

-spec map(element(HOU), fun((HOU) -> HOW)) -> element(HOW).
-doc(false).
map(Element, Mapper) ->
    case Element of
        {map, _, _, Child_mapper, _} ->
            {map, 4, erlang:element(3, Element), fun(Handler) ->
                (gleam@function:identity(Mapper))(Child_mapper(Handler))
            end, gleam@function:identity(erlang:element(5, Element))};

        _ ->
            {map, 4, erlang:element(3, Element), gleam@function:identity(Mapper), gleam@function:identity(Element)}
    end.

-spec memo(binary(), list(lustre@internals@ref:ref()), fun(() -> element(HOZ))) -> element(HOZ).
-doc(false).
memo(Key, Dependencies, View) ->
    {memo, 5, Key, Dependencies, View}.

-spec to_keyed(binary(), element(HPE)) -> element(HPE).
-doc(false).
to_keyed(Key, Node) ->
    case Node of
        {element, _, _, _, _, _, _, _, _, _} ->
            {element, erlang:element(2, Node), Key, erlang:element(4, Node), erlang:element(5, Node), erlang:element(6, Node), erlang:element(7, Node), erlang:element(8, Node), erlang:element(9, Node), erlang:element(10, Node)};

        {text, _, _, _} ->
            {text, erlang:element(2, Node), Key, erlang:element(4, Node)};

        {unsafe_inner_html, _, _, _, _, _, _} ->
            {unsafe_inner_html, erlang:element(2, Node), Key, erlang:element(4, Node), erlang:element(5, Node), erlang:element(6, Node), erlang:element(7, Node)};

        {fragment, _, _, _, _} ->
            {fragment, erlang:element(2, Node), Key, erlang:element(4, Node), erlang:element(5, Node)};

        {memo, _, _, _, View} ->
            {memo, erlang:element(2, Node), Key, erlang:element(4, Node), fun() ->
                to_keyed(Key, View())
            end};

        {map, _, _, _, Child} ->
            {map, erlang:element(2, Node), Key, erlang:element(4, Node), to_keyed(Key, Child)}
    end.

-spec unsafe_inner_html_to_json(integer(), binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(any())), binary()) -> gleam@json:json().
-doc(false).
unsafe_inner_html_to_json(Kind, Key, Namespace, Tag, Attributes, Inner_html) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:string(_pipe@1, ~"namespace", Namespace),
    _pipe@3 = lustre@internals@json_object_builder:string(_pipe@2, ~"tag", Tag),
    _pipe@4 = lustre@internals@json_object_builder:list(_pipe@3, ~"attributes", Attributes, fun lustre@vdom@vattr:to_json/1),
    _pipe@5 = lustre@internals@json_object_builder:string(_pipe@4, ~"inner_html", Inner_html),
    lustre@internals@json_object_builder:build(_pipe@5).

-spec text_to_json(integer(), binary(), binary()) -> gleam@json:json().
-doc(false).
text_to_json(Kind, Key, Content) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:string(_pipe@1, ~"content", Content),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec memo_to_json(fun(() -> element(HPH)), lustre@internals@mutable_map:mutable_map(fun(() -> element(HPH)), element(HPH))) -> gleam@json:json().
-doc(false).
memo_to_json(View, Memos) ->
    Child = lustre@internals@mutable_map:get_or_compute(Memos, View, View),
    to_json(Child, Memos).

-spec map_to_json(integer(), binary(), element(HPH), lustre@internals@mutable_map:mutable_map(fun(() -> element(HPH)), element(HPH))) -> gleam@json:json().
-doc(false).
map_to_json(Kind, Key, Child, Memos) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:json(_pipe@1, ~"child", to_json(Child, Memos)),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec element_to_json(integer(), binary(), binary(), binary(), list(lustre@vdom@vattr:attribute(HPH)), list(element(HPH)), lustre@internals@mutable_map:mutable_map(fun(() -> element(HPH)), element(HPH))) -> gleam@json:json().
-doc(false).
element_to_json(Kind, Key, Namespace, Tag, Attributes, Children, Memos) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:string(_pipe@1, ~"namespace", Namespace),
    _pipe@3 = lustre@internals@json_object_builder:string(_pipe@2, ~"tag", Tag),
    _pipe@4 = lustre@internals@json_object_builder:list(_pipe@3, ~"attributes", Attributes, fun lustre@vdom@vattr:to_json/1),
    _pipe@5 = lustre@internals@json_object_builder:list(_pipe@4, ~"children", Children, fun(_capture) ->
        to_json(_capture, Memos)
    end),
    lustre@internals@json_object_builder:build(_pipe@5).

-spec fragment_to_json(integer(), binary(), list(element(HPH)), lustre@internals@mutable_map:mutable_map(fun(() -> element(HPH)), element(HPH))) -> gleam@json:json().
-doc(false).
fragment_to_json(Kind, Key, Children, Memos) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:list(_pipe@1, ~"children", Children, fun(_capture) ->
        to_json(_capture, Memos)
    end),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec to_json(element(HPH), lustre@internals@mutable_map:mutable_map(fun(() -> element(HPH)), element(HPH))) -> gleam@json:json().
-doc(false).
to_json(Node, Memos) ->
    case Node of
        {fragment, Kind, Key, Children, _} ->
            fragment_to_json(Kind, Key, Children, Memos);

        {element, Kind@1, Key@1, Namespace, Tag, Attributes, Children@1, _, _, _} ->
            element_to_json(Kind@1, Key@1, Namespace, Tag, Attributes, Children@1, Memos);

        {text, Kind@2, Key@2, Content} ->
            text_to_json(Kind@2, Key@2, Content);

        {unsafe_inner_html, Kind@3, Key@3, Namespace@1, Tag@1, Attributes@1, Inner_html} ->
            unsafe_inner_html_to_json(Kind@3, Key@3, Namespace@1, Tag@1, Attributes@1, Inner_html);

        {map, Kind@4, Key@4, _, Child} ->
            map_to_json(Kind@4, Key@4, Child, Memos);

        {memo, _, _, _, View} ->
            memo_to_json(View, Memos)
    end.

-spec marker_comment(binary(), binary()) -> gleam@string_tree:string_tree().
-doc(false).
marker_comment(Label, Key) ->
    case Key of
        ~"" ->
            gleam_stdlib:identity(<<<<"<!-- "/utf8, Label/binary>>/binary, " -->"/utf8>>);

        _ ->
            _pipe = gleam_stdlib:identity(<<<<"<!-- "/utf8, Label/binary>>/binary, " key=\""/utf8>>),
            _pipe@1 = gleam@string_tree:append(_pipe, houdini:escape(Key)),
            gleam@string_tree:append(_pipe@1, ~"\" -->")
    end.

-spec children_to_string_tree(gleam@string_tree:string_tree(), list(element(any())), binary()) -> gleam@string_tree:string_tree().
-doc(false).
children_to_string_tree(Html, Children, Namespace) ->
    gleam@list:fold(Children, Html, fun(Html@1, Child) ->
        gleam_stdlib:iodata_append(Html@1, to_string_tree(Child, Namespace))
    end).

-spec to_string_tree(element(any()), binary()) -> gleam@string_tree:string_tree().
-doc(false).
to_string_tree(Node, Parent_namespace) ->
    case Node of
        {text, _, _, ~""} ->
            gleam@string_tree:new();

        {text, _, _, Content} ->
            gleam_stdlib:identity(houdini:escape(Content));

        {element, _, Key, Namespace, Tag, Attributes, _, _, Self_closing, _} when Self_closing ->
            Html = gleam_stdlib:identity(<<"<"/utf8, Tag/binary>>),
            Attributes@1 = lustre@vdom@vattr:to_string_tree(Key, Namespace, Parent_namespace, Attributes),
            _pipe = Html,
            _pipe@1 = gleam_stdlib:iodata_append(_pipe, Attributes@1),
            gleam@string_tree:append(_pipe@1, ~"/>");

        {element, _, Key@1, Namespace@1, Tag@1, Attributes@2, _, _, _, Void} when Void ->
            Html@1 = gleam_stdlib:identity(<<"<"/utf8, Tag@1/binary>>),
            Attributes@3 = lustre@vdom@vattr:to_string_tree(Key@1, Namespace@1, Parent_namespace, Attributes@2),
            _pipe@2 = Html@1,
            _pipe@3 = gleam_stdlib:iodata_append(_pipe@2, Attributes@3),
            gleam@string_tree:append(_pipe@3, ~">");

        {element, _, Key@2, Namespace@2, Tag@2, Attributes@4, Children, _, _, _} ->
            Html@2 = gleam_stdlib:identity(<<"<"/utf8, Tag@2/binary>>),
            Attributes@5 = lustre@vdom@vattr:to_string_tree(Key@2, Namespace@2, Parent_namespace, Attributes@4),
            _pipe@4 = Html@2,
            _pipe@5 = gleam_stdlib:iodata_append(_pipe@4, Attributes@5),
            _pipe@6 = gleam@string_tree:append(_pipe@5, ~">"),
            _pipe@7 = children_to_string_tree(_pipe@6, Children, Namespace@2),
            gleam@string_tree:append(_pipe@7, <<<<"</"/utf8, Tag@2/binary>>/binary, ">"/utf8>>);

        {unsafe_inner_html, _, Key@3, Namespace@3, Tag@3, Attributes@6, Inner_html} ->
            Html@3 = gleam_stdlib:identity(<<"<"/utf8, Tag@3/binary>>),
            Attributes@7 = lustre@vdom@vattr:to_string_tree(Key@3, Namespace@3, Parent_namespace, Attributes@6),
            _pipe@8 = Html@3,
            _pipe@9 = gleam_stdlib:iodata_append(_pipe@8, Attributes@7),
            _pipe@10 = gleam@string_tree:append(_pipe@9, ~">"),
            _pipe@11 = gleam@string_tree:append(_pipe@10, Inner_html),
            gleam@string_tree:append(_pipe@11, <<<<"</"/utf8, Tag@3/binary>>/binary, ">"/utf8>>);

        {fragment, _, Key@4, Children@1, _} ->
            _pipe@12 = marker_comment(~"lustre:fragment", Key@4),
            _pipe@13 = children_to_string_tree(_pipe@12, Children@1, Parent_namespace),
            gleam_stdlib:iodata_append(_pipe@13, marker_comment(~"/lustre:fragment", ~""));

        {map, _, Key@5, _, Child} ->
            _pipe@14 = marker_comment(~"lustre:map", Key@5),
            gleam_stdlib:iodata_append(_pipe@14, to_string_tree(Child, Parent_namespace));

        {memo, _, Key@6, _, View} ->
            _pipe@15 = marker_comment(~"lustre:memo", Key@6),
            gleam_stdlib:iodata_append(_pipe@15, to_string_tree(View(), Parent_namespace))
    end.

-spec to_string(element(any())) -> binary().
-doc(false).
to_string(Node) ->
    _pipe = Node,
    _pipe@1 = to_string_tree(_pipe, ~""),
    unicode:characters_to_binary(_pipe@1).

-spec children_to_snapshot_builder(gleam@string_tree:string_tree(), list(element(any())), boolean(), boolean(), binary(), integer()) -> gleam@string_tree:string_tree().
-doc(false).
children_to_snapshot_builder(Html, Children, Raw, Debug, Namespace, Indent) ->
    case Children of
        [{text, _, _, A}, {text, _, _, B} | Rest] ->
            children_to_snapshot_builder(Html, [{text, 2, ~"", <<A/binary, B/binary>>} | Rest], Raw, Debug, Namespace, Indent);

        [Child | Rest@1] ->
            _pipe = Child,
            _pipe@1 = do_to_snapshot_builder(_pipe, Raw, Debug, Namespace, Indent),
            _pipe@2 = gleam@string_tree:append(_pipe@1, case Raw of
                true ->
                    ~"";

                false ->
                    ~"\n"
            end),
            _pipe@3 = gleam@string_tree:prepend_tree(_pipe@2, Html),
            children_to_snapshot_builder(_pipe@3, Rest@1, Raw, Debug, Namespace, Indent);

        [] ->
            Html
    end.

-spec do_to_snapshot_builder(element(any()), boolean(), boolean(), binary(), integer()) -> gleam@string_tree:string_tree().
-doc(false).
do_to_snapshot_builder(Node, Raw, Debug, Parent_namespace, Indent) ->
    Spaces = case Raw of
        true ->
            ~"";

        false ->
            gleam@string:repeat(~"  ", Indent)
    end,
    Newline = case Raw of
        true ->
            ~"";

        false ->
            ~"\n"
    end,
    case Node of
        {text, _, _, ~""} ->
            gleam@string_tree:new();

        {text, _, _, Content} ->
            gleam_stdlib:identity([Spaces, houdini:escape(Content)]);

        {element, _, Key, Namespace, Tag, Attributes, _, _, true, _} ->
            Html = gleam_stdlib:identity(<<"<"/utf8, Tag/binary>>),
            Attributes@1 = lustre@vdom@vattr:to_string_tree(Key, Namespace, Parent_namespace, Attributes),
            _pipe = Html,
            _pipe@1 = gleam@string_tree:prepend(_pipe, Spaces),
            _pipe@2 = gleam_stdlib:iodata_append(_pipe@1, Attributes@1),
            gleam@string_tree:append(_pipe@2, ~"/>");

        {element, _, Key@1, Namespace@1, Tag@1, Attributes@2, _, _, _, true} ->
            Html@1 = gleam_stdlib:identity(<<"<"/utf8, Tag@1/binary>>),
            Attributes@3 = lustre@vdom@vattr:to_string_tree(Key@1, Namespace@1, Parent_namespace, Attributes@2),
            _pipe@3 = Html@1,
            _pipe@4 = gleam@string_tree:prepend(_pipe@3, Spaces),
            _pipe@5 = gleam_stdlib:iodata_append(_pipe@4, Attributes@3),
            gleam@string_tree:append(_pipe@5, ~">");

        {element, _, Key@2, Namespace@2, Tag@2, Attributes@4, [], _, _, _} ->
            Html@2 = gleam_stdlib:identity(<<"<"/utf8, Tag@2/binary>>),
            Attributes@5 = lustre@vdom@vattr:to_string_tree(Key@2, Namespace@2, Parent_namespace, Attributes@4),
            _pipe@6 = Html@2,
            _pipe@7 = gleam@string_tree:prepend(_pipe@6, Spaces),
            _pipe@8 = gleam_stdlib:iodata_append(_pipe@7, Attributes@5),
            _pipe@9 = gleam@string_tree:append(_pipe@8, ~">"),
            gleam@string_tree:append(_pipe@9, <<<<"</"/utf8, Tag@2/binary>>/binary, ">"/utf8>>);

        {element, _, Key@3, Namespace@3, Tag@3, Attributes@6, Children, _, _, _} when (Tag@3 =:= ~"pre") orelse (Tag@3 =:= ~"textarea") ->
            Html@3 = gleam_stdlib:identity(<<"<"/utf8, Tag@3/binary>>),
            Attributes@7 = lustre@vdom@vattr:to_string_tree(Key@3, Namespace@3, Parent_namespace, Attributes@6),
            _pipe@10 = Html@3,
            _pipe@11 = gleam@string_tree:prepend(_pipe@10, Spaces),
            _pipe@12 = gleam_stdlib:iodata_append(_pipe@11, Attributes@7),
            _pipe@13 = gleam@string_tree:append(_pipe@12, ~">"),
            _pipe@14 = children_to_snapshot_builder(_pipe@13, Children, true, Debug, Namespace@3, Indent + 1),
            gleam@string_tree:append(_pipe@14, <<<<"</"/utf8, Tag@3/binary>>/binary, ">"/utf8>>);

        {element, _, Key@4, Namespace@4, Tag@4, Attributes@8, Children@1, _, _, _} ->
            Html@4 = gleam_stdlib:identity(<<"<"/utf8, Tag@4/binary>>),
            Attributes@9 = lustre@vdom@vattr:to_string_tree(Key@4, Namespace@4, Parent_namespace, Attributes@8),
            _pipe@15 = Html@4,
            _pipe@16 = gleam@string_tree:prepend(_pipe@15, Spaces),
            _pipe@17 = gleam_stdlib:iodata_append(_pipe@16, Attributes@9),
            _pipe@18 = gleam@string_tree:append(_pipe@17, <<">"/utf8, Newline/binary>>),
            _pipe@19 = children_to_snapshot_builder(_pipe@18, Children@1, Raw, Debug, Namespace@4, Indent + 1),
            _pipe@20 = gleam@string_tree:append(_pipe@19, Spaces),
            gleam@string_tree:append(_pipe@20, <<<<"</"/utf8, Tag@4/binary>>/binary, ">"/utf8>>);

        {unsafe_inner_html, _, Key@5, Namespace@5, Tag@5, Attributes@10, Inner_html} ->
            Html@5 = gleam_stdlib:identity(<<"<"/utf8, Tag@5/binary>>),
            Attributes@11 = lustre@vdom@vattr:to_string_tree(Key@5, Namespace@5, Parent_namespace, Attributes@10),
            _pipe@21 = Html@5,
            _pipe@22 = gleam@string_tree:prepend(_pipe@21, Spaces),
            _pipe@23 = gleam_stdlib:iodata_append(_pipe@22, Attributes@11),
            _pipe@24 = gleam@string_tree:append(_pipe@23, ~">"),
            _pipe@25 = gleam@string_tree:append(_pipe@24, Inner_html),
            gleam@string_tree:append(_pipe@25, <<<<"</"/utf8, Tag@5/binary>>/binary, ">"/utf8>>);

        {fragment, _, Key@6, Children@2, _} when Debug ->
            _pipe@26 = marker_comment(~"lustre:fragment", Key@6),
            _pipe@27 = gleam@string_tree:append(_pipe@26, Newline),
            _pipe@28 = gleam@string_tree:prepend(_pipe@27, Spaces),
            _pipe@29 = children_to_snapshot_builder(_pipe@28, Children@2, Raw, Debug, Parent_namespace, Indent + 1),
            _pipe@30 = gleam@string_tree:append(_pipe@29, Spaces),
            gleam_stdlib:iodata_append(_pipe@30, marker_comment(~"/lustre:fragment", ~""));

        {fragment, _, _, Children@3, _} ->
            children_to_snapshot_builder(gleam@string_tree:new(), Children@3, Raw, Debug, Parent_namespace, Indent);

        {map, _, Key@7, _, Child} when Debug ->
            _pipe@31 = marker_comment(~"lustre:map", Key@7),
            _pipe@32 = gleam@string_tree:append(_pipe@31, Newline),
            _pipe@33 = gleam@string_tree:prepend(_pipe@32, Spaces),
            gleam_stdlib:iodata_append(_pipe@33, do_to_snapshot_builder(Child, Raw, Debug, Parent_namespace, Indent + 1));

        {map, _, _, _, Child@1} ->
            do_to_snapshot_builder(Child@1, Raw, Debug, Parent_namespace, Indent);

        {memo, _, Key@8, _, View} when Debug ->
            _pipe@34 = marker_comment(~"lustre:memo", Key@8),
            _pipe@35 = gleam@string_tree:append(_pipe@34, Newline),
            _pipe@36 = gleam@string_tree:prepend(_pipe@35, Spaces),
            gleam_stdlib:iodata_append(_pipe@36, do_to_snapshot_builder(View(), Raw, Debug, Parent_namespace, Indent + 1));

        {memo, _, _, _, View@1} ->
            do_to_snapshot_builder(View@1(), Raw, Debug, Parent_namespace, Indent)
    end.

-spec to_snapshot(element(any()), boolean()) -> binary().
-doc(false).
to_snapshot(Node, Debug) ->
    _pipe = do_to_snapshot_builder(Node, false, Debug, ~"", 0),
    unicode:characters_to_binary(_pipe).

