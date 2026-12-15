-module(eyg@interpreter@simple_debug).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([render/2, inspect/1, describe/1, hint/1]).
-moduledoc(~" Pretty-printed representation of EYG values.

 Output is laid out by `glam` so that small structures collapse onto a
 single line and only larger structures break across multiple lines. The
 returned string is intended for human consumption — applications that
 need machine-readable output should serialise the value themselves.").

-spec wrap(binary(), glam@doc:document(), binary()) -> glam@doc:document().
-doc(~" Wrap a single document between an opening and closing string. Used when
 the contents have already been laid out (eg. nested Tagged values).").
wrap(Open, Inner, Close) ->
    _pipe = glam@doc:concat([glam@doc:from_string(Open), begin
        _pipe@1 = {break, ~"", ~""},
        _pipe@2 = glam@doc:append(_pipe@1, Inner),
        glam@doc:nest(_pipe@2, 2)
    end, {break, ~"", ~""}, glam@doc:from_string(Close)]),
    glam@doc:group(_pipe).

-spec separated(list(glam@doc:document()), binary(), binary()) -> glam@doc:document().
-doc(~" Lay out a list of items between delimiters. When the contents fit on the
 current line they appear on one line separated by \", \"; otherwise each
 item appears on its own indented line with a trailing comma.").
separated(Items, Open, Close) ->
    Separator = glam@doc:break(~", ", ~","),
    Body = glam@doc:join(Items, Separator),
    Inner = begin
        _pipe = {break, ~"", ~""},
        _pipe@1 = glam@doc:append(_pipe, Body),
        glam@doc:nest(_pipe@1, 2)
    end,
    _pipe@2 = glam@doc:concat([glam@doc:from_string(Open), Inner, glam@doc:break(~"", ~","), glam@doc:from_string(Close)]),
    glam@doc:group(_pipe@2).

-spec binary_doc(bitstring()) -> glam@doc:document().
binary_doc(B) ->
    Size = erlang:byte_size(B),
    Encoded = gleam_stdlib:base64_encode(B, true),
    glam@doc:from_string(<<<<<<"Binary("/utf8, (erlang:integer_to_binary(Size))/binary>>/binary, " bytes): "/utf8>>/binary, Encoded/binary>>).

-spec escape_string(binary()) -> binary().
escape_string(S) ->
    _pipe = S,
    _pipe@1 = gleam@string:replace(_pipe, ~"\\", ~"\\\\"),
    _pipe@2 = gleam@string:replace(_pipe@1, ~"\"", ~"\\\""),
    _pipe@3 = gleam@string:replace(_pipe@2, ~"\n", ~"\\n"),
    _pipe@4 = gleam@string:replace(_pipe@3, ~"\r", ~"\\r"),
    gleam@string:replace(_pipe@4, ~"\t", ~"\\t").

-spec partial_doc(eyg@interpreter@value:switch(NBF), list(eyg@interpreter@value:value(any(), NBF)), integer()) -> glam@doc:document().
partial_doc(Func, Args, Depth) ->
    Head = glam@doc:from_string(gleam@string:inspect(Func)),
    case {Func, Args} of
        {{tag, Label}, []} ->
            glam@doc:from_string(Label);

        {_, []} ->
            wrap(~"Partial(", Head, ~")");

        {_, _} ->
            Parts = [Head | gleam@list:map(Args, fun(Arg) ->
                to_doc(Arg, Depth + 1)
            end)],
            Inner = begin
                _pipe = Parts,
                glam@doc:join(_pipe, glam@doc:concat([glam@doc:from_string(~","), {break, ~" ", ~""}]))
            end,
            wrap(~"Partial(", Inner, ~")")
    end.

-spec list_doc(list(eyg@interpreter@value:value(any(), any())), integer()) -> glam@doc:document().
list_doc(Items, Depth) ->
    case Items of
        [] ->
            glam@doc:from_string(~"[]");

        _ ->
            separated(gleam@list:map(Items, fun(Item) ->
                to_doc(Item, Depth + 1)
            end), ~"[", ~"]")
    end.

-spec record_doc(gleam@dict:dict(binary(), eyg@interpreter@value:value(any(), any())), integer()) -> glam@doc:document().
record_doc(Fields, Depth) ->
    case gleam@dict:is_empty(Fields) of
        true ->
            glam@doc:from_string(~"{}");

        false ->
            Entries = begin
                _pipe = maps:to_list(Fields),
                _pipe@1 = gleam@list:sort(_pipe, fun(A, B) ->
                    gleam@string:compare(erlang:element(1, A), erlang:element(1, B))
                end),
                gleam@list:map(_pipe@1, fun(Pair) ->
                    {Key, Value} = Pair,
                    _pipe@2 = glam@doc:from_string(<<Key/binary, ": "/utf8>>),
                    glam@doc:append(_pipe@2, to_doc(Value, Depth + 1))
                end)
            end,
            separated(Entries, ~"{", ~"}")
    end.

-spec to_doc(eyg@interpreter@value:value(any(), any()), integer()) -> glam@doc:document().
to_doc(Value, Depth) ->
    case Depth >= 8 of
        true ->
            glam@doc:from_string(~"…");

        false ->
            case Value of
                {string, S} ->
                    glam@doc:from_string(<<<<"\""/utf8, (escape_string(S))/binary>>/binary, "\""/utf8>>);

                {integer, I} ->
                    glam@doc:from_string(erlang:integer_to_binary(I));

                {binary, B} ->
                    binary_doc(B);

                {tagged, Label, Inner} ->
                    _pipe = glam@doc:from_string(Label),
                    glam@doc:append(_pipe, wrap(~"(", to_doc(Inner, Depth + 1), ~")"));

                {record, Fields} ->
                    record_doc(Fields, Depth);

                {linked_list, Items} ->
                    list_doc(Items, Depth);

                {closure, Param, _, _} ->
                    glam@doc:from_string(<<<<"fn("/utf8, Param/binary>>/binary, ") { ... }"/utf8>>);

                {partial, Func, Args} ->
                    partial_doc(Func, Args, Depth)
            end
    end.

-spec render(eyg@interpreter@value:value(any(), any()), integer()) -> binary().
-doc(~" Render a value with an explicit line-width budget. A larger width keeps
 more on one line; a smaller width causes earlier breaking.").
render(Value, Width) ->
    _pipe = Value,
    _pipe@1 = to_doc(_pipe, 0),
    glam@doc:to_string(_pipe@1, Width).

-spec inspect(eyg@interpreter@value:value(any(), any())) -> binary().
-doc(~" Inspect a value at the default width.").
inspect(Value) ->
    render(Value, 80).

-spec describe(eyg@interpreter@break:reason(any(), any())) -> binary().
-doc(~" Describe a reason to stop execution.").
describe(Reason) ->
    case Reason of
        {undefined_variable, Var} ->
            <<"variable undefined: "/utf8, Var/binary>>;

        {undefined_builtin, Var@1} ->
            <<"builtin undefined: !"/utf8, Var@1/binary>>;

        {undefined_reference, {content, Id}} ->
            <<"reference undefined: #"/utf8, (multiformats@cid@v1:to_string(Id))/binary>>;

        {undefined_reference, {package, Package}} ->
            <<"package undefined: @"/utf8, Package/binary>>;

        {undefined_reference, {version, Package@1, Version}} ->
            <<<<<<"version undefined: @"/utf8, Package@1/binary>>/binary, ":"/utf8>>/binary, (erlang:integer_to_binary(Version))/binary>>;

        {undefined_reference, {pinned, {release, Package@2, Version@1, _}}} ->
            <<<<<<"release undefined: @"/utf8, Package@2/binary>>/binary, ":"/utf8>>/binary, (erlang:integer_to_binary(Version@1))/binary>>;

        {undefined_reference, {relative, Location}} ->
            <<"relative location undefined: "/utf8, Location/binary>>;

        {incorrect_term, Expected, Got} ->
            <<<<<<"unexpected term, expected: "/utf8, Expected/binary>>/binary, " got: "/utf8>>/binary, (inspect(Got))/binary>>;

        {missing_field, Field} ->
            <<"missing record field: "/utf8, Field/binary>>;

        {no_match, Term} ->
            <<"no cases matched for: "/utf8, (inspect(Term))/binary>>;

        {not_a_function, Term@1} ->
            <<"function expected got: "/utf8, (inspect(Term@1))/binary>>;

        {unhandled_effect, ~"Abort", Reason@1} ->
            <<"Aborted with reason: "/utf8, (inspect(Reason@1))/binary>>;

        {unhandled_effect, Effect, Lift} ->
            <<<<<<<<"unhandled effect "/utf8, Effect/binary>>/binary, "("/utf8>>/binary, (inspect(Lift))/binary>>/binary, ")"/utf8>>;

        vacant ->
            ~"tried to run a todo";

        {unrepresentable, _, _} ->
            ~"integer out of range"
    end.

-spec hint(eyg@interpreter@break:reason(any(), any())) -> binary().
-doc(~" Suggest a possible fix for an execution error.").
hint(Reason) ->
    case Reason of
        {undefined_variable, _} ->
            ~"check the variable name or add a `let` binding before it is used";

        {undefined_builtin, _} ->
            ~"check the builtin name against the builtins reference";

        {undefined_reference, {content, _}} ->
            ~"make sure the referenced module is available in the configured package hub";

        {undefined_reference, {package, _}} ->
            ~"publish the release or pin the reference to an available module";

        {undefined_reference, {version, _, _}} ->
            ~"publish the release or pin the reference to an available module";

        {undefined_reference, {pinned, _}} ->
            ~"publish the release or pin the reference to an available module";

        {undefined_reference, {relative, _}} ->
            ~"run the program from the directory that contains the relative module";

        {incorrect_term, _, _} ->
            ~"check the value passed to this operation has the expected shape";

        {missing_field, _} ->
            ~"check the record contains this field before selecting or overwriting it";

        {no_match, _} ->
            ~"add a matching case branch or an otherwise branch for this tag";

        {not_a_function, _} ->
            ~"only functions, builtins, and partially applied operations can be called";

        {unhandled_effect, ~"Abort", _} ->
            ~"handle the abort effect or avoid performing it in this runtime";

        {unhandled_effect, _, _} ->
            ~"handle this effect or run the program in a runtime that supports it";

        vacant ->
            ~"replace the todo with an expression before running the program";

        {unrepresentable, _, _} ->
            ~"on the JavaScript target integers must be within the safe range (-(2^53-1) to 2^53-1)"
    end.

