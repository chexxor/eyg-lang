-module(lustre@vdom@vattr).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([attribute/2, property/2, event/7, merge/2, compare/2, prepare/1, to_json/1, to_string_tree/4]).
-export_type([attribute/1, handler/1, event_behaviour/0]).
-moduledoc(false).

-type attribute(FIZ) :: {attribute, integer(), binary(), binary()} | {property, integer(), binary(), gleam@json:json()} | {event, integer(), binary(), gleam@dynamic@decode:decoder(handler(FIZ)), list(binary()), event_behaviour(), event_behaviour(), integer(), integer()}.

-type handler(FJA) :: {handler, boolean(), boolean(), FJA}.

-type event_behaviour() :: {never, integer()} | {possible, integer()} | {always, integer()}.

-spec attribute(binary(), binary()) -> attribute(any()).
-doc(false).
attribute(Name, Value) ->
    {attribute, 0, Name, Value}.

-spec property(binary(), gleam@json:json()) -> attribute(any()).
-doc(false).
property(Name, Value) ->
    {property, 1, Name, Value}.

-spec event(binary(), gleam@dynamic@decode:decoder(handler(FJF)), list(binary()), event_behaviour(), event_behaviour(), integer(), integer()) -> attribute(FJF).
-doc(false).
event(Name, Handler, Include, Prevent_default, Stop_propagation, Debounce, Throttle) ->
    {event, 2, Name, Handler, Include, Prevent_default, Stop_propagation, Debounce, Throttle}.

-spec merge(list(attribute(FJP)), list(attribute(FJP))) -> list(attribute(FJP)).
-doc(false).
merge(Attributes, Merged) ->
    case Attributes of
        [] ->
            Merged;

        [{attribute, _, ~"", _} | Rest] ->
            merge(Rest, Merged);

        [{attribute, _, ~"class", ~""} | Rest] ->
            merge(Rest, Merged);

        [{attribute, _, ~"style", ~""} | Rest] ->
            merge(Rest, Merged);

        [{attribute, Kind, ~"class", Class1}, {attribute, _, ~"class", Class2} | Rest@1] ->
            Value = <<<<Class1/binary, " "/utf8>>/binary, Class2/binary>>,
            Attribute = {attribute, Kind, ~"class", Value},
            merge([Attribute | Rest@1], Merged);

        [{attribute, Kind@1, ~"style", Style1}, {attribute, _, ~"style", Style2} | Rest@2] ->
            Value@1 = <<<<Style1/binary, ";"/utf8>>/binary, Style2/binary>>,
            Attribute@1 = {attribute, Kind@1, ~"style", Value@1},
            merge([Attribute@1 | Rest@2], Merged);

        [Attribute@2 | Rest@3] ->
            merge(Rest@3, [Attribute@2 | Merged])
    end.

-spec compare(attribute(FJW), attribute(FJW)) -> gleam@order:order().
-doc(false).
compare(A, B) ->
    gleam@string:compare(erlang:element(3, A), erlang:element(3, B)).

-spec prepare(list(attribute(FJK))) -> list(attribute(FJK)).
-doc(false).
prepare(Attributes) ->
    case Attributes of
        [] ->
            Attributes;

        [_] ->
            Attributes;

        _ ->
            _pipe = Attributes,
            _pipe@1 = gleam@list:sort(_pipe, fun(A, B) ->
                compare(B, A)
            end),
            merge(_pipe@1, [])
    end.

-spec event_behaviour_to_json_builder(event_behaviour()) -> list({binary(), gleam@json:json()}).
-doc(false).
event_behaviour_to_json_builder(Behaviour) ->
    case Behaviour of
        {never, Kind} ->
            lustre@internals@json_object_builder:tagged(Kind);

        {possible, _} ->
            lustre@internals@json_object_builder:tagged(0);

        {always, Kind@1} ->
            lustre@internals@json_object_builder:tagged(Kind@1)
    end.

-spec event_to_json(integer(), binary(), list(binary()), event_behaviour(), event_behaviour(), integer(), integer()) -> gleam@json:json().
-doc(false).
event_to_json(Kind, Name, Include, Prevent_default, Stop_propagation, Debounce, Throttle) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"name", Name),
    _pipe@2 = lustre@internals@json_object_builder:list(_pipe@1, ~"include", Include, fun gleam@json:string/1),
    _pipe@3 = lustre@internals@json_object_builder:object(_pipe@2, ~"prevent_default", event_behaviour_to_json_builder(Prevent_default)),
    _pipe@4 = lustre@internals@json_object_builder:object(_pipe@3, ~"stop_propagation", event_behaviour_to_json_builder(Stop_propagation)),
    _pipe@5 = lustre@internals@json_object_builder:int(_pipe@4, ~"debounce", Debounce),
    _pipe@6 = lustre@internals@json_object_builder:int(_pipe@5, ~"throttle", Throttle),
    lustre@internals@json_object_builder:build(_pipe@6).

-spec property_to_json(integer(), binary(), gleam@json:json()) -> gleam@json:json().
-doc(false).
property_to_json(Kind, Name, Value) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"name", Name),
    _pipe@2 = lustre@internals@json_object_builder:json(_pipe@1, ~"value", Value),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec attribute_to_json(integer(), binary(), binary()) -> gleam@json:json().
-doc(false).
attribute_to_json(Kind, Name, Value) ->
    _pipe = lustre@internals@json_object_builder:tagged(Kind),
    _pipe@1 = lustre@internals@json_object_builder:string(_pipe, ~"name", Name),
    _pipe@2 = lustre@internals@json_object_builder:string(_pipe@1, ~"value", Value),
    lustre@internals@json_object_builder:build(_pipe@2).

-spec to_json(attribute(any())) -> gleam@json:json().
-doc(false).
to_json(Attribute) ->
    case Attribute of
        {attribute, Kind, Name, Value} ->
            attribute_to_json(Kind, Name, Value);

        {property, Kind@1, Name@1, Value@1} ->
            property_to_json(Kind@1, Name@1, Value@1);

        {event, Kind@2, Name@2, _, Include, Prevent_default, Stop_propagation, Debounce, Throttle} ->
            event_to_json(Kind@2, Name@2, Include, Prevent_default, Stop_propagation, Debounce, Throttle)
    end.

-spec to_string_tree(binary(), binary(), binary(), list(attribute(any()))) -> gleam@string_tree:string_tree().
-doc(false).
to_string_tree(Key, Namespace, Parent_namespace, Attributes) ->
    Attributes@1 = case Key /= ~"" of
        true ->
            [attribute(~"data-lustre-key", Key) | Attributes];

        false ->
            Attributes
    end,
    Attributes@2 = case Namespace /= Parent_namespace of
        true when Namespace =:= ~"" ->
            [attribute(~"xmlns", ~"http://www.w3.org/1999/xhtml") | Attributes@1];

        true ->
            [attribute(~"xmlns", Namespace) | Attributes@1];

        false ->
            Attributes@1
    end,
    gleam@list:fold(Attributes@2, gleam@string_tree:new(), fun(Html, Attr) ->
        case Attr of
            {attribute, _, ~"virtual:defaultValue", Value} ->
                gleam@string_tree:append(Html, <<<<" value=\""/utf8, (houdini:escape(Value))/binary>>/binary, "\""/utf8>>);

            {attribute, _, ~"virtual:defaultChecked", _} ->
                gleam@string_tree:append(Html, ~" checked");

            {attribute, _, ~"virtual:defaultSelected", _} ->
                gleam@string_tree:append(Html, ~" selected");

            {attribute, _, ~"", _} ->
                Html;

            {attribute, _, Name, ~""} ->
                gleam@string_tree:append(Html, <<" "/utf8, Name/binary>>);

            {attribute, _, Name@1, Value@1} ->
                gleam@string_tree:append(Html, <<<<<<<<" "/utf8, Name@1/binary>>/binary, "=\""/utf8>>/binary, (houdini:escape(Value@1))/binary>>/binary, "\""/utf8>>);

            _ ->
                Html
        end
    end).

