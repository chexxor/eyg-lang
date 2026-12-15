-module(lustre@vdom@patch).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([new/4, replace_text/1, replace_inner_html/1, update/2, move/2, remove/1, replace/2, insert/2, is_empty/1, add_parent/2, to_json/2]).
-export_type([patch/1, change/1]).
-moduledoc(false).

-type patch(JHT) :: {patch, integer(), list(integer()), integer(), list(change(JHT)), list(patch(JHT))}.

-type change(JHU) :: {replace_text, integer(), binary()} | {replace_inner_html, integer(), binary()} | {update, integer(), list(lustre@vdom@vattr:attribute(JHU)), list(lustre@vdom@vattr:attribute(JHU))} | {move, integer(), binary(), integer()} | {replace, integer(), integer(), lustre@vdom@vnode:element(JHU)} | {remove, integer(), integer()} | {insert, integer(), list(lustre@vdom@vnode:element(JHU)), integer()}.

-spec new(integer(), integer(), list(change(JHV)), list(patch(JHV))) -> patch(JHV).
-doc(false).
new(Index, Removed, Changes, Children) ->
    {patch, Index, [], Removed, Changes, Children}.

-spec replace_text(binary()) -> change(any()).
-doc(false).
replace_text(Content) ->
    {replace_text, 0, Content}.

-spec replace_inner_html(binary()) -> change(any()).
-doc(false).
replace_inner_html(Inner_html) ->
    {replace_inner_html, 1, Inner_html}.

-spec update(list(lustre@vdom@vattr:attribute(JIF)), list(lustre@vdom@vattr:attribute(JIF))) -> change(JIF).
-doc(false).
update(Added, Removed) ->
    {update, 2, Added, Removed}.

-spec move(binary(), integer()) -> change(any()).
-doc(false).
move(Key, Before) ->
    {move, 3, Key, Before}.

-spec remove(integer()) -> change(any()).
-doc(false).
remove(Index) ->
    {remove, 4, Index}.

-spec replace(integer(), lustre@vdom@vnode:element(JIP)) -> change(JIP).
-doc(false).
replace(Index, With) ->
    {replace, 5, Index, With}.

-spec insert(list(lustre@vdom@vnode:element(JIS)), integer()) -> change(JIS).
-doc(false).
insert(Children, Before) ->
    {insert, 6, Children, Before}.

-spec is_empty(patch(any())) -> boolean().
-doc(false).
is_empty(Patch) ->
    case Patch of
        {patch, _, _, 0, [], []} ->
            true;

        _ ->
            false
    end.

-spec add_parent(patch(JIY), integer()) -> patch(JIY).
-doc(false).
add_parent(Child, Index) ->
    {patch, Index, [erlang:element(2, Child) | erlang:element(3, Child)], erlang:element(4, Child), erlang:element(5, Child), erlang:element(6, Child)}.

-spec insert_to_json(integer(), list(lustre@vdom@vnode:element(JLP)), integer(), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JLP)), lustre@vdom@vnode:element(JLP))) -> gleam@json:json().
-doc(false).
insert_to_json(Kind, Children, Before, Memos) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:int(_pipe, ~"before", Before),
    _pipe@2 = lustre@internals@json_object_builder:list(_pipe@1, ~"children", Children, fun(_capture) ->
        lustre@vdom@vnode:to_json(_capture, Memos)
    end),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec replace_to_json(integer(), integer(), lustre@vdom@vnode:element(JLR), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JLR)), lustre@vdom@vnode:element(JLR))) -> gleam@json:json().
-doc(false).
replace_to_json(Kind, Index, With, Memos) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:int(_pipe, ~"index", Index),
    _pipe@2 = lustre@internals@json_object_builder:json(_pipe@1, ~"with", lustre@vdom@vnode:to_json(With, Memos)),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec remove_to_json(integer(), integer()) -> gleam@json:json().
-doc(false).
remove_to_json(Kind, Index) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:int(_pipe, ~"index", Index),
    lustre@internals@json_object_builder:build(_pipe@1).

-spec move_to_json(integer(), binary(), integer()) -> gleam@json:json().
-doc(false).
move_to_json(Kind, Key, Before) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"key", Key),
    _pipe@2 = lustre@internals@json_object_builder:int(_pipe@1, ~"before", Before),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec update_to_json(integer(), list(lustre@vdom@vattr:attribute(any())), list(lustre@vdom@vattr:attribute(any()))) -> gleam@json:json().
-doc(false).
update_to_json(Kind, Added, Removed) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:list(_pipe, ~"added", Added, fun lustre@vdom@vattr:to_json/1),
    _pipe@2 = lustre@internals@json_object_builder:list(_pipe@1, ~"removed", Removed, fun lustre@vdom@vattr:to_json/1),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec replace_inner_html_to_json(integer(), binary()) -> gleam@json:json().
-doc(false).
replace_inner_html_to_json(Kind, Inner_html) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"inner_html", Inner_html),
    lustre@internals@json_object_builder:build(_pipe@1).

-spec replace_text_to_json(integer(), binary()) -> gleam@json:json().
-doc(false).
replace_text_to_json(Kind, Content) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"content", Content),
    lustre@internals@json_object_builder:build(_pipe@1).

-spec change_to_json(change(JJE), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JJE)), lustre@vdom@vnode:element(JJE))) -> gleam@json:json().
-doc(false).
change_to_json(Change, Memos) ->
    case Change of
        {replace_text, Kind, Content} ->
            replace_text_to_json(Kind, Content);

        {replace_inner_html, Kind@1, Inner_html} ->
            replace_inner_html_to_json(Kind@1, Inner_html);

        {update, Kind@2, Added, Removed} ->
            update_to_json(Kind@2, Added, Removed);

        {move, Kind@3, Key, Before} ->
            move_to_json(Kind@3, Key, Before);

        {remove, Kind@4, Index} ->
            remove_to_json(Kind@4, Index);

        {replace, Kind@5, Index@1, With} ->
            replace_to_json(Kind@5, Index@1, With, Memos);

        {insert, Kind@6, Children, Before@1} ->
            insert_to_json(Kind@6, Children, Before@1, Memos)
    end.

-spec to_json(patch(JJB), lustre@internals@mutable_map:mutable_map(fun(() -> lustre@vdom@vnode:element(JJB)), lustre@vdom@vnode:element(JJB))) -> gleam@json:json().
-doc(false).
to_json(Patch, Memos) ->
    _pipe = lustre@internals@json_object_builder:new(),
    _pipe@1 = lustre@internals@json_object_builder:list(_pipe, ~"path", erlang:element(3, Patch), fun gleam@json:int/1),
    _pipe@2 = lustre@internals@json_object_builder:int(_pipe@1, ~"index", erlang:element(2, Patch)),
    _pipe@3 = lustre@internals@json_object_builder:int(_pipe@2, ~"removed", erlang:element(4, Patch)),
    _pipe@4 = lustre@internals@json_object_builder:list(_pipe@3, ~"changes", erlang:element(5, Patch), fun(Change) ->
        change_to_json(Change, Memos)
    end),
    _pipe@5 = lustre@internals@json_object_builder:list(_pipe@4, ~"children", erlang:element(6, Patch), fun(Child) ->
        to_json(Child, Memos)
    end),
    lustre@internals@json_object_builder:build(_pipe@5).

