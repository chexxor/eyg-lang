-module(eyg@interpreter@cast).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([map/2, any/1, as_integer/1, as_string/1, as_binary/1, as_list/1, as_list_of/2, as_record/1, as_unit/2, field/3, as_tagged/1, as_variant/2, as_option/2]).

-spec map(fun((JXQ) -> {ok, JXR} | {error, JXS}), fun((JXR) -> JXT)) -> fun((JXQ) -> {ok, JXT} | {error, JXS}).
map(F, Then) ->
    fun(Raw) ->
        gleam@result:map(F(Raw), Then)
    end.

-spec any(JWM) -> {ok, JWM} | {error, any()}.
any(Term) ->
    {ok, Term}.

-spec as_integer(eyg@interpreter@value:value(JXZ, JYA)) -> {ok, integer()} | {error, eyg@interpreter@break:reason(JXZ, JYA)}.
as_integer(Value) ->
    case Value of
        {integer, Value@1} ->
            {ok, Value@1};

        _ ->
            {error, {incorrect_term, ~"Integer", Value}}
    end.

-spec as_string(eyg@interpreter@value:value(JYI, JYJ)) -> {ok, binary()} | {error, eyg@interpreter@break:reason(JYI, JYJ)}.
as_string(Value) ->
    case Value of
        {string, Value@1} ->
            {ok, Value@1};

        _ ->
            {error, {incorrect_term, ~"String", Value}}
    end.

-spec as_binary(eyg@interpreter@value:value(JYR, JYS)) -> {ok, bitstring()} | {error, eyg@interpreter@break:reason(JYR, JYS)}.
as_binary(Value) ->
    case Value of
        {binary, Value@1} ->
            {ok, Value@1};

        _ ->
            {error, {incorrect_term, ~"Binary", Value}}
    end.

-spec as_list(eyg@interpreter@value:value(JZA, JZB)) -> {ok, list(eyg@interpreter@value:value(JZA, JZB))} | {error, eyg@interpreter@break:reason(JZA, JZB)}.
as_list(Value) ->
    case Value of
        {linked_list, Elements} ->
            {ok, Elements};

        _ ->
            {error, {incorrect_term, ~"List", Value}}
    end.

-spec as_list_of(eyg@interpreter@value:value(JZJ, JZK), fun((eyg@interpreter@value:value(JZJ, JZK)) -> {ok, JZM} | {error, eyg@interpreter@break:reason(JZJ, JZK)})) -> {ok, list(JZM)} | {error, eyg@interpreter@break:reason(JZJ, JZK)}.
as_list_of(Value, Decoder) ->
    case Value of
        {linked_list, Elements} ->
            gleam@list:try_map(Elements, Decoder);

        _ ->
            {error, {incorrect_term, ~"List", Value}}
    end.

-spec as_record(eyg@interpreter@value:value(JZT, JZU)) -> {ok, gleam@dict:dict(binary(), eyg@interpreter@value:value(JZT, JZU))} | {error, eyg@interpreter@break:reason(JZT, JZU)}.
as_record(Value) ->
    case Value of
        {record, Fields} ->
            {ok, Fields};

        _ ->
            {error, {incorrect_term, ~"Record", Value}}
    end.

-spec as_unit(eyg@interpreter@value:value(KAO, KAP), KAN) -> {ok, KAN} | {error, eyg@interpreter@break:reason(KAO, KAP)}.
as_unit(Value, Is) ->
    gleam@result:'try'(as_record(Value), fun(Fields) ->
        case maps:size(Fields) of
            0 ->
                {ok, Is};

            _ ->
                {error, {missing_field, ~"actually to many fields"}}
        end
    end).

-spec field(binary(), fun((eyg@interpreter@value:value(KBH, KBI)) -> {ok, KBG} | {error, eyg@interpreter@break:reason(KBH, KBI)}), eyg@interpreter@value:value(KBH, KBI)) -> {ok, KBG} | {error, eyg@interpreter@break:reason(KBH, KBI)}.
field(Key, Inner, Value) ->
    gleam@result:'try'(as_record(Value), fun(Fields) ->
        case gleam_stdlib:map_get(Fields, Key) of
            {ok, Value@1} ->
                Inner(Value@1);

            {error, nil} ->
                {error, {missing_field, Key}}
        end
    end).

-spec as_tagged(eyg@interpreter@value:value(KBK, KBL)) -> {ok, {binary(), eyg@interpreter@value:value(KBK, KBL)}} | {error, eyg@interpreter@break:reason(KBK, KBL)}.
as_tagged(Value) ->
    case Value of
        {tagged, Label, Inner} ->
            {ok, {Label, Inner}};

        _ ->
            {error, {incorrect_term, ~"Tagged", Value}}
    end.

-spec as_variant(eyg@interpreter@value:value(KBV, KBW), list({binary(), fun((eyg@interpreter@value:value(KBV, KBW)) -> {ok, KCI} | {error, eyg@interpreter@break:reason(KBV, KBW)})})) -> {ok, KCI} | {error, eyg@interpreter@break:reason(KBV, KBW)}.
as_variant(Value, Decoders) ->
    gleam@result:'try'(as_tagged(Value), fun(_use0) ->
        {Tag, Inner} = _use0,
        case gleam@list:key_find(Decoders, Tag) of
            {ok, Decoder} ->
                Decoder(Inner);

            {error, nil} ->
                {error, {incorrect_term, ~"Variant better error needed", Value}}
        end
    end).

-spec as_option(eyg@interpreter@value:value(KDA, KDB), fun((eyg@interpreter@value:value(KDA, KDB)) -> {ok, KDD} | {error, eyg@interpreter@break:reason(KDA, KDB)})) -> {ok, gleam@option:option(KDD)} | {error, eyg@interpreter@break:reason(KDA, KDB)}.
as_option(Value, Decoder) ->
    as_variant(Value, [{~"Some", fun(Inner) ->
        gleam@result:'try'(Decoder(Inner), fun(Inner@1) ->
            {ok, {some, Inner@1}}
        end)
    end}, {~"None", fun(_capture) ->
        as_unit(_capture, none)
    end}]).

