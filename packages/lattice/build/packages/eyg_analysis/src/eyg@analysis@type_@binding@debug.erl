-module(eyg@analysis@type_@binding@debug).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([render/2, render_type/1, mono/1, render_reason/1, reason/1, render_effects/1, effect/1, pretty_reason/1, hint/1, render_effect/3]).

-spec wrap(binary(), glam@doc:document(), binary()) -> glam@doc:document().
wrap(Open, Inner, Close) ->
    _pipe = glam@doc:concat([glam@doc:from_string(Open), begin
        _pipe@1 = {break, ~"", ~""},
        _pipe@2 = glam@doc:append(_pipe@1, Inner),
        glam@doc:nest(_pipe@2, 2)
    end, {break, ~"", ~""}, glam@doc:from_string(Close)]),
    glam@doc:group(_pipe).

-spec separated(list(glam@doc:document()), binary(), binary()) -> glam@doc:document().
separated(Items, Open, Close) ->
    case Items of
        [] ->
            glam@doc:from_string(<<Open/binary, Close/binary>>);

        _ ->
            Separator = glam@doc:break(~", ", ~","),
            Body = glam@doc:join(Items, Separator),
            Inner = begin
                _pipe = {break, ~"", ~""},
                _pipe@1 = glam@doc:append(_pipe, Body),
                glam@doc:nest(_pipe@1, 2)
            end,
            _pipe@2 = glam@doc:concat([glam@doc:from_string(Open), Inner, glam@doc:break(~"", ~","), glam@doc:from_string(Close)]),
            glam@doc:group(_pipe@2)
    end.

-spec row_docs(eyg@analysis@type_@isomorphic:type(integer())) -> list(glam@doc:document()).
row_docs(R) ->
    case R of
        empty ->
            [];

        {var, I} ->
            [glam@doc:from_string(gleam@string:append(~"..", erlang:integer_to_binary(I)))];

        {row_extend, Label, Value, Tail} ->
            Field = begin
                _pipe = glam@doc:from_string(<<Label/binary, ": "/utf8>>),
                glam@doc:append(_pipe, to_doc(Value))
            end,
            [Field | row_docs(Tail)];

        _ ->
            [glam@doc:from_string(~"not a valid row"), glam@doc:from_string(gleam@string:inspect(R))]
    end.

-spec effect_doc(binary(), eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())) -> glam@doc:document().
effect_doc(Label, Lift, Resume) ->
    glam@doc:concat([glam@doc:from_string(<<Label/binary, "(↑"/utf8>>), to_doc(Lift), glam@doc:from_string(~" ↓"), to_doc(Resume), glam@doc:from_string(~")")]).

-spec collect_effect(eyg@analysis@type_@isomorphic:type(integer()), list(glam@doc:document())) -> list(glam@doc:document()).
collect_effect(Eff, Acc) ->
    case Eff of
        {effect_extend, Label, {Lift, Resume}, Tail} ->
            collect_effect(Tail, [effect_doc(Label, Lift, Resume) | Acc]);

        {var, I} ->
            [glam@doc:from_string(gleam@string:append(~"..", erlang:integer_to_binary(I))) | Acc];

        empty ->
            Acc;

        _ ->
            gleam_stdlib:println(~"unexpected effect"),
            Acc
    end.

-spec effects_doc(eyg@analysis@type_@isomorphic:type(integer())) -> glam@doc:document().
effects_doc(Effects) ->
    case Effects of
        {var, I} ->
            glam@doc:from_string(<<".."/utf8, (erlang:integer_to_binary(I))/binary>>);

        empty ->
            glam@doc:from_string(~"");

        {effect_extend, Label, {Lift, Resume}, Tail} ->
            _pipe = collect_effect(Tail, [effect_doc(Label, Lift, Resume)]),
            _pipe@1 = lists:reverse(_pipe),
            glam@doc:join(_pipe@1, glam@doc:break(~", ", ~","));

        _ ->
            glam@doc:from_string(~"not a valid effect")
    end.

-spec argument_doc({eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())}) -> glam@doc:document().
argument_doc(Arg) ->
    {Arg@1, Eff} = Arg,
    case Eff of
        empty ->
            to_doc(Arg@1);

        _ ->
            _pipe = to_doc(Arg@1),
            _pipe@1 = glam@doc:append(_pipe, {break, ~" ", ~""}),
            glam@doc:append(_pipe@1, wrap(~"<", effects_doc(Eff), ~">"))
    end.

-spec function_doc(eyg@analysis@type_@isomorphic:type(integer()), list({eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())})) -> glam@doc:document().
function_doc(To, Acc) ->
    case To of
        {'fun', From, Eff, To@1} ->
            function_doc(To@1, [{From, Eff} | Acc]);

        _ ->
            Args = lists:reverse(Acc),
            Rendered = gleam@list:map(Args, fun argument_doc/1),
            _pipe = separated(Rendered, ~"(", ~")"),
            _pipe@1 = glam@doc:append(_pipe, glam@doc:from_string(~" -> ")),
            glam@doc:append(_pipe@1, to_doc(To))
    end.

-spec to_doc(eyg@analysis@type_@isomorphic:type(integer())) -> glam@doc:document().
to_doc(Typ) ->
    case Typ of
        {var, I} ->
            glam@doc:from_string(erlang:integer_to_binary(I));

        integer ->
            glam@doc:from_string(~"Integer");

        binary ->
            glam@doc:from_string(~"Binary");

        string ->
            glam@doc:from_string(~"String");

        never ->
            glam@doc:from_string(~"Never");

        {list, El} ->
            wrap(~"List(", to_doc(El), ~")");

        {'fun', From, Eff, To} ->
            function_doc(To, [{From, Eff}]);

        {union, Row} ->
            wrap(~"[", begin
                _pipe = row_docs(Row),
                glam@doc:join(_pipe, glam@doc:break(~" | ", ~" |"))
            end, ~"]");

        {record, Row@1} ->
            separated(row_docs(Row@1), ~"{", ~"}");

        {effect_extend, _, _, _} ->
            wrap(~"<", effects_doc(Typ), ~">");

        {promise, Inner} ->
            wrap(~"Promise(", to_doc(Inner), ~")");

        Row@2 ->
            wrap(~"{", begin
                _pipe@1 = row_docs(Row@2),
                glam@doc:join(_pipe@1, glam@doc:from_string(~""))
            end, ~"}")
    end.

-spec render(eyg@analysis@type_@isomorphic:type(integer()), integer()) -> binary().
render(Typ, Width) ->
    _pipe = Typ,
    _pipe@1 = to_doc(_pipe),
    glam@doc:to_string(_pipe@1, Width).

-spec render_type(eyg@analysis@type_@isomorphic:type(integer())) -> binary().
render_type(Typ) ->
    render(Typ, 80).

-spec mono(eyg@analysis@type_@isomorphic:type(integer())) -> binary().
mono(Type_) ->
    render_type(Type_).

-spec render_reference(eyg@ir@tree:reference_()) -> binary().
render_reference(Reference) ->
    case Reference of
        {content, Cid} ->
            <<"#"/utf8, (multiformats@cid@v1:to_string(Cid))/binary>>;

        {package, Package} ->
            <<"@"/utf8, Package/binary>>;

        {version, Package@1, Version} ->
            <<<<<<"@"/utf8, Package@1/binary>>/binary, ":"/utf8>>/binary, (erlang:integer_to_binary(Version))/binary>>;

        {pinned, {release, Package@2, Version@1, Module}} ->
            <<<<<<<<<<"@"/utf8, Package@2/binary>>/binary, ":"/utf8>>/binary, (erlang:integer_to_binary(Version@1))/binary>>/binary, ":"/utf8>>/binary, (multiformats@cid@v1:to_string(Module))/binary>>;

        {relative, Location} ->
            Location
    end.

-spec render_reason(eyg@analysis@type_@binding@error:reason()) -> binary().
render_reason(Reason) ->
    case Reason of
        todo ->
            ~"code incomplete";

        {missing_variable, Label} ->
            <<<<"missing variable '"/utf8, Label/binary>>/binary, "'"/utf8>>;

        {missing_builtin, Label@1} ->
            <<<<"missing variable '!"/utf8, Label@1/binary>>/binary, "'"/utf8>>;

        {missing_reference, Reference} ->
            <<"missing reference "/utf8, (render_reference(Reference))/binary>>;

        {missing_row, Label@2} ->
            <<<<"missing row '"/utf8, Label@2/binary>>/binary, "'"/utf8>>;

        {type_mismatch, Expected, Given} ->
            <<<<<<"type mismatch given: "/utf8, (render_type(Given))/binary>>/binary, " expected: "/utf8>>/binary, (render_type(Expected))/binary>>;

        recursive ->
            ~"Recursive";

        {same_tail, Expected@1, Given@1} ->
            <<<<<<"same tail given: "/utf8, (render_type(Given@1))/binary>>/binary, " expected: "/utf8>>/binary, (render_type(Expected@1))/binary>>
    end.

-spec reason(eyg@analysis@type_@binding@error:reason()) -> binary().
reason(R) ->
    render_reason(R).

-spec render_effects(eyg@analysis@type_@isomorphic:type(integer())) -> binary().
render_effects(Effects) ->
    _pipe = effects_doc(Effects),
    glam@doc:to_string(_pipe, 80).

-spec effect(eyg@analysis@type_@isomorphic:type(integer())) -> binary().
effect(E) ->
    render_effects(E).

-spec pretty_reason(eyg@analysis@type_@binding@error:reason()) -> binary().
pretty_reason(Reason) ->
    render_reason(Reason).

-spec hint(eyg@analysis@type_@binding@error:reason()) -> binary().
hint(Reason) ->
    case Reason of
        todo ->
            ~"this expression is not yet implemented";

        {missing_variable, Label} ->
            <<<<"check '"/utf8, Label/binary>>/binary, "' is defined"/utf8>>;

        {missing_builtin, Label@1} ->
            <<<<"check the builtin '!"/utf8, Label@1/binary>>/binary, "' exists"/utf8>>;

        {missing_reference, _} ->
            ~"the referenced module is not available";

        {missing_row, Label@2} ->
            <<<<"the record or union is missing '"/utf8, Label@2/binary>>/binary, "'"/utf8>>;

        {type_mismatch, _, _} ->
            ~"check the expression matches the expected type";

        recursive ->
            ~"this expression has a recursive type which is not supported";

        {same_tail, _, _} ->
            ~"the row tails must be different"
    end.

-spec render_effect(binary(), eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())) -> binary().
render_effect(Label, Lift, Resume) ->
    _pipe = effect_doc(Label, Lift, Resume),
    glam@doc:to_string(_pipe, 80).

