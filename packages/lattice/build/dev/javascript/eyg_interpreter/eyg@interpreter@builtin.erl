-module(eyg@interpreter@builtin).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([do_equal/5, do_fix/4, do_fixed/5, do_never/4, do_int_compare/5, do_add/5, do_subtract/5, do_multiply/5, do_divide/5, do_absolute/4, do_int_parse/4, do_int_to_string/4, do_string_append/5, do_string_split/5, do_string_split_once/5, do_string_replace/6, do_string_uppercase/4, do_string_lowercase/4, do_string_starts_with/5, do_string_ends_with/5, do_string_length/4, do_string_to_binary/4, do_string_from_binary/4, do_list_pop/4, do_list_fold/6, do_binary_from_integers/4, do_binary_size/4, do_binary_concat/5, do_binary_compare/5, do_binary_fold/6, default/1]).

-spec do_equal(KXP, KXP, any(), KXR, KXS) -> {ok, {eyg@interpreter@state:control(any()), KXR, KXS}} | {error, any()}.
do_equal(Left, Right, _, Env, K) ->
    Value = case Left =:= Right of
        true ->
            eyg@interpreter@value:true();

        false ->
            eyg@interpreter@value:false()
    end,
    {ok, {{v, Value}, Env, K}}.

-spec do_fix(eyg@interpreter@value:value(KXV, {list({eyg@interpreter@state:kontinue(KXV), KXV}), eyg@interpreter@state:env(KXV)}), KXV, eyg@interpreter@state:env(KXV), eyg@interpreter@state:stack(KXV)) -> {ok, {eyg@interpreter@state:control(KXV), eyg@interpreter@state:env(KXV), eyg@interpreter@state:stack(KXV)}} | {error, eyg@interpreter@break:reason(KXV, {list({eyg@interpreter@state:kontinue(KXV), KXV}), eyg@interpreter@state:env(KXV)})}.
do_fix(Builder, Meta, Env, K) ->
    eyg@interpreter@state:call(Builder, {partial, {builtin, ~"fixed"}, [Builder]}, Meta, Env, K).

-spec do_fixed(eyg@interpreter@value:value(KYB, {list({eyg@interpreter@state:kontinue(KYB), KYB}), eyg@interpreter@state:env(KYB)}), eyg@interpreter@value:value(KYB, {list({eyg@interpreter@state:kontinue(KYB), KYB}), eyg@interpreter@state:env(KYB)}), KYB, eyg@interpreter@state:env(KYB), eyg@interpreter@state:stack(KYB)) -> {ok, {eyg@interpreter@state:control(KYB), eyg@interpreter@state:env(KYB), eyg@interpreter@state:stack(KYB)}} | {error, eyg@interpreter@break:reason(KYB, {list({eyg@interpreter@state:kontinue(KYB), KYB}), eyg@interpreter@state:env(KYB)})}.
do_fixed(Builder, Arg, Meta, Env, K) ->
    eyg@interpreter@state:call(Builder, {partial, {builtin, ~"fixed"}, [Builder]}, Meta, Env, {stack, {call_with, Arg, Env}, Meta, K}).

-spec do_never(eyg@interpreter@value:value(LFD, LFE), any(), any(), any()) -> {ok, any()} | {error, eyg@interpreter@break:reason(LFD, LFE)}.
do_never(Arg, _, _, _) ->
    {error, {incorrect_term, ~"Never", Arg}}.

-spec do_int_compare(eyg@interpreter@value:value(LFO, LFP), eyg@interpreter@value:value(LFO, LFP), any(), KYN, KYO) -> {ok, {eyg@interpreter@state:control(any()), KYN, KYO}} | {error, eyg@interpreter@break:reason(LFO, LFP)}.
do_int_compare(Left, Right, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(Left), fun(Left@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_integer(Right), fun(Right@1) ->
            Return = case gleam@int:compare(Left@1, Right@1) of
                lt ->
                    {tagged, ~"Lt", eyg@interpreter@value:unit()};

                eq ->
                    {tagged, ~"Eq", eyg@interpreter@value:unit()};

                gt ->
                    {tagged, ~"Gt", eyg@interpreter@value:unit()}
            end,
            {ok, {{v, Return}, Env, K}}
        end)
    end).

-spec do_add(eyg@interpreter@value:value(LGQ, LGR), eyg@interpreter@value:value(LGQ, LGR), any(), KYT, KYU) -> {ok, {eyg@interpreter@state:control(any()), KYT, KYU}} | {error, eyg@interpreter@break:reason(LGQ, LGR)}.
do_add(Left_value, Right_value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(Left_value), fun(Left) ->
        gleam@result:'try'(eyg@interpreter@cast:as_integer(Right_value), fun(Right) ->
            Return = Left + Right,
            case eyg@ir@integer:is_safe(Return) of
                true ->
                    {ok, {{v, {integer, Return}}, Env, K}};

                false ->
                    {error, {unrepresentable, ~"int_add", [Left_value, Right_value]}}
            end
        end)
    end).

-spec do_subtract(eyg@interpreter@value:value(LHN, LHO), eyg@interpreter@value:value(LHN, LHO), any(), KYZ, KZA) -> {ok, {eyg@interpreter@state:control(any()), KYZ, KZA}} | {error, eyg@interpreter@break:reason(LHN, LHO)}.
do_subtract(Left_value, Right_value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(Left_value), fun(Left) ->
        gleam@result:'try'(eyg@interpreter@cast:as_integer(Right_value), fun(Right) ->
            Return = Left - Right,
            case eyg@ir@integer:is_safe(Return) of
                true ->
                    {ok, {{v, {integer, Return}}, Env, K}};

                false ->
                    {error, {unrepresentable, ~"int_subtract", [Left_value, Right_value]}}
            end
        end)
    end).

-spec do_multiply(eyg@interpreter@value:value(LIK, LIL), eyg@interpreter@value:value(LIK, LIL), any(), KZF, KZG) -> {ok, {eyg@interpreter@state:control(any()), KZF, KZG}} | {error, eyg@interpreter@break:reason(LIK, LIL)}.
do_multiply(Left_value, Right_value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(Left_value), fun(Left) ->
        gleam@result:'try'(eyg@interpreter@cast:as_integer(Right_value), fun(Right) ->
            Return = Left * Right,
            case eyg@ir@integer:is_safe(Return) of
                true ->
                    {ok, {{v, {integer, Return}}, Env, K}};

                false ->
                    {error, {unrepresentable, ~"int_multiply", [Left_value, Right_value]}}
            end
        end)
    end).

-spec do_divide(eyg@interpreter@value:value(LJH, LJI), eyg@interpreter@value:value(LJH, LJI), any(), KZL, KZM) -> {ok, {eyg@interpreter@state:control(any()), KZL, KZM}} | {error, eyg@interpreter@break:reason(LJH, LJI)}.
do_divide(Left, Right, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(Left), fun(Left@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_integer(Right), fun(Right@1) ->
            Value = case Right@1 of
                0 ->
                    eyg@interpreter@value:error(eyg@interpreter@value:unit());

                _ ->
                    eyg@interpreter@value:ok({integer, case Right@1 of
                        0 ->
                            0;

                        _value ->
                            Left@1 div _value
                    end})
            end,
            {ok, {{v, Value}, Env, K}}
        end)
    end).

-spec do_absolute(eyg@interpreter@value:value(LJZ, LKA), any(), KZQ, KZR) -> {ok, {eyg@interpreter@state:control(any()), KZQ, KZR}} | {error, eyg@interpreter@break:reason(LJZ, LKA)}.
do_absolute(X, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(X), fun(X@1) ->
        {ok, {{v, {integer, gleam@int:absolute_value(X@1)}}, Env, K}}
    end).

-spec do_int_parse(eyg@interpreter@value:value(LKK, LKL), any(), KZV, KZW) -> {ok, {eyg@interpreter@state:control(any()), KZV, KZW}} | {error, eyg@interpreter@break:reason(LKK, LKL)}.
do_int_parse(Raw_value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Raw_value), fun(Raw) ->
        case gleam_stdlib:parse_int(Raw) of
            {error, nil} ->
                {ok, {{v, eyg@interpreter@value:error(eyg@interpreter@value:unit())}, Env, K}};

            {ok, I} ->
                case eyg@ir@integer:is_safe(I) of
                    true ->
                        {ok, {{v, eyg@interpreter@value:ok({integer, I})}, Env, K}};

                    false ->
                        {error, {unrepresentable, ~"int_parse", [Raw_value]}}
                end
        end
    end).

-spec do_int_to_string(eyg@interpreter@value:value(LLP, LLQ), any(), LAA, LAB) -> {ok, {eyg@interpreter@state:control(any()), LAA, LAB}} | {error, eyg@interpreter@break:reason(LLP, LLQ)}.
do_int_to_string(X, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_integer(X), fun(X@1) ->
        {ok, {{v, {string, erlang:integer_to_binary(X@1)}}, Env, K}}
    end).

-spec do_string_append(eyg@interpreter@value:value(LMG, LMH), eyg@interpreter@value:value(LMG, LMH), any(), LAG, LAH) -> {ok, {eyg@interpreter@state:control(any()), LAG, LAH}} | {error, eyg@interpreter@break:reason(LMG, LMH)}.
do_string_append(Left, Right, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Left), fun(Left@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(Right), fun(Right@1) ->
            {ok, {{v, {string, gleam@string:append(Left@1, Right@1)}}, Env, K}}
        end)
    end).

-spec do_string_split(eyg@interpreter@value:value(LMX, LMY), eyg@interpreter@value:value(LMX, LMY), any(), LAM, LAN) -> {ok, {eyg@interpreter@state:control(any()), LAM, LAN}} | {error, eyg@interpreter@break:reason(LMX, LMY)}.
do_string_split(S, Pattern, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(S), fun(S@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(Pattern), fun(Pattern@1) ->
            {First, Parts} = case gleam@string:split(S@1, Pattern@1) of
                [] ->
                    {~"", []};

                [First@1 | Parts@1] ->
                    {First@1, Parts@1}
            end,
            Parts@2 = {linked_list, gleam@list:map(Parts, fun(_value) ->
                {string, _value}
            end)},
            Value = {record, maps:from_list([{~"head", {string, First}}, {~"tail", Parts@2}])},
            {ok, {{v, Value}, Env, K}}
        end)
    end).

-spec do_string_split_once(eyg@interpreter@value:value(LOB, LOC), eyg@interpreter@value:value(LOB, LOC), any(), LAS, LAT) -> {ok, {eyg@interpreter@state:control(any()), LAS, LAT}} | {error, eyg@interpreter@break:reason(LOB, LOC)}.
do_string_split_once(S, Pattern, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(S), fun(S@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(Pattern), fun(Pattern@1) ->
            Split = case Pattern@1 of
                ~"" ->
                    {ok, {~"", S@1}};

                _ ->
                    gleam@string:split_once(S@1, Pattern@1)
            end,
            Value = case Split of
                {ok, {Pre, Post}} ->
                    Record = {record, maps:from_list([{~"pre", {string, Pre}}, {~"post", {string, Post}}])},
                    eyg@interpreter@value:ok(Record);

                {error, nil} ->
                    eyg@interpreter@value:error(eyg@interpreter@value:unit())
            end,
            {ok, {{v, Value}, Env, K}}
        end)
    end).

-spec do_string_replace(eyg@interpreter@value:value(LPT, LPU), eyg@interpreter@value:value(LPT, LPU), eyg@interpreter@value:value(LPT, LPU), any(), LAZ, LBA) -> {ok, {eyg@interpreter@state:control(any()), LAZ, LBA}} | {error, eyg@interpreter@break:reason(LPT, LPU)}.
do_string_replace(In, From, To, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(In), fun(In@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(From), fun(From@1) ->
            gleam@result:'try'(eyg@interpreter@cast:as_string(To), fun(To@1) ->
                Replaced = case {From@1, In@1} of
                    {~"", ~""} ->
                        To@1;

                    {~"", _} ->
                        <<<<To@1/binary, (gleam@string:join(gleam@string:to_graphemes(In@1), To@1))/binary>>/binary, To@1/binary>>;

                    {_, _} ->
                        gleam@string:replace(In@1, From@1, To@1)
                end,
                {ok, {{v, {string, Replaced}}, Env, K}}
            end)
        end)
    end).

-spec do_string_uppercase(eyg@interpreter@value:value(LQF, LQG), any(), LBE, LBF) -> {ok, {eyg@interpreter@state:control(any()), LBE, LBF}} | {error, eyg@interpreter@break:reason(LQF, LQG)}.
do_string_uppercase(Value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Value), fun(Value@1) ->
        {ok, {{v, {string, string:uppercase(Value@1)}}, Env, K}}
    end).

-spec do_string_lowercase(eyg@interpreter@value:value(LQQ, LQR), any(), LBJ, LBK) -> {ok, {eyg@interpreter@state:control(any()), LBJ, LBK}} | {error, eyg@interpreter@break:reason(LQQ, LQR)}.
do_string_lowercase(Value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Value), fun(Value@1) ->
        {ok, {{v, {string, string:lowercase(Value@1)}}, Env, K}}
    end).

-spec bool(boolean()) -> eyg@interpreter@value:value(any(), any()).
bool(Value) ->
    case Value of
        true ->
            eyg@interpreter@value:true();

        false ->
            eyg@interpreter@value:false()
    end.

-spec do_string_starts_with(eyg@interpreter@value:value(LRM, LRN), eyg@interpreter@value:value(LRM, LRN), any(), LBP, LBQ) -> {ok, {eyg@interpreter@state:control(any()), LBP, LBQ}} | {error, eyg@interpreter@break:reason(LRM, LRN)}.
do_string_starts_with(Value, T, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Value), fun(Value@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(T), fun(T@1) ->
            {ok, {{v, bool(gleam_stdlib:string_starts_with(Value@1, T@1))}, Env, K}}
        end)
    end).

-spec do_string_ends_with(eyg@interpreter@value:value(LSD, LSE), eyg@interpreter@value:value(LSD, LSE), any(), LBV, LBW) -> {ok, {eyg@interpreter@state:control(any()), LBV, LBW}} | {error, eyg@interpreter@break:reason(LSD, LSE)}.
do_string_ends_with(Value, T, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Value), fun(Value@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_string(T), fun(T@1) ->
            {ok, {{v, bool(gleam_stdlib:string_ends_with(Value@1, T@1))}, Env, K}}
        end)
    end).

-spec do_string_length(eyg@interpreter@value:value(LSO, LSP), any(), LCC, LCD) -> {ok, {eyg@interpreter@state:control(any()), LCC, LCD}} | {error, eyg@interpreter@break:reason(LSO, LSP)}.
do_string_length(Value, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(Value), fun(Value@1) ->
        {ok, {{v, {integer, string:length(Value@1)}}, Env, K}}
    end).

-spec do_string_to_binary(eyg@interpreter@value:value(LSZ, LTA), any(), LCH, LCI) -> {ok, {eyg@interpreter@state:control(any()), LCH, LCI}} | {error, eyg@interpreter@break:reason(LSZ, LTA)}.
do_string_to_binary(In, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_string(In), fun(In@1) ->
        {ok, {{v, {binary, gleam_stdlib:identity(In@1)}}, Env, K}}
    end).

-spec do_string_from_binary(eyg@interpreter@value:value(LTK, LTL), any(), LCM, LCN) -> {ok, {eyg@interpreter@state:control(any()), LCM, LCN}} | {error, eyg@interpreter@break:reason(LTK, LTL)}.
do_string_from_binary(In, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_binary(In), fun(In@1) ->
        Value = case gleam@bit_array:to_string(In@1) of
            {ok, Bytes} ->
                eyg@interpreter@value:ok({string, Bytes});

            {error, nil} ->
                eyg@interpreter@value:error(eyg@interpreter@value:unit())
        end,
        {ok, {{v, Value}, Env, K}}
    end).

-spec do_list_pop(eyg@interpreter@value:value(LUG, {list({eyg@interpreter@state:kontinue(LUG), LUG}), eyg@interpreter@state:env(LUG)}), any(), LCR, LCS) -> {ok, {eyg@interpreter@state:control(LUG), LCR, LCS}} | {error, eyg@interpreter@break:reason(LUG, {list({eyg@interpreter@state:kontinue(LUG), LUG}), eyg@interpreter@state:env(LUG)})}.
do_list_pop(Term, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_list(Term), fun(Elements) ->
        Return = case Elements of
            [] ->
                eyg@interpreter@value:error(eyg@interpreter@value:unit());

            [Head | Tail] ->
                eyg@interpreter@value:ok({record, maps:from_list([{~"head", Head}, {~"tail", {linked_list, Tail}}])})
        end,
        {ok, {{v, Return}, Env, K}}
    end).

-spec do_list_fold(eyg@interpreter@value:value(LCX, {list({eyg@interpreter@state:kontinue(LCX), LCX}), eyg@interpreter@state:env(LCX)}), eyg@interpreter@value:value(LCX, {list({eyg@interpreter@state:kontinue(LCX), LCX}), eyg@interpreter@state:env(LCX)}), eyg@interpreter@value:value(LCX, {list({eyg@interpreter@state:kontinue(LCX), LCX}), eyg@interpreter@state:env(LCX)}), LCX, eyg@interpreter@state:env(LCX), eyg@interpreter@state:stack(LCX)) -> {ok, {eyg@interpreter@state:control(LCX), eyg@interpreter@state:env(LCX), eyg@interpreter@state:stack(LCX)}} | {error, eyg@interpreter@break:reason(LCX, {list({eyg@interpreter@state:kontinue(LCX), LCX}), eyg@interpreter@state:env(LCX)})}.
do_list_fold(List, State, Func, Meta, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_list(List), fun(Elements) ->
        case Elements of
            [] ->
                {ok, {{v, State}, Env, K}};

            [Element | Rest] ->
                eyg@interpreter@state:call(Func, Element, Meta, Env, {stack, {call_with, State, Env}, Meta, {stack, {apply, {partial, {builtin, ~"list_fold"}, [{linked_list, Rest}]}, Env}, Meta, {stack, {call_with, Func, Env}, Meta, K}}})
        end
    end).

-spec do_binary_from_integers(eyg@interpreter@value:value(LWI, LWJ), any(), LDD, LDE) -> {ok, {eyg@interpreter@state:control(any()), LDD, LDE}} | {error, eyg@interpreter@break:reason(LWI, LWJ)}.
do_binary_from_integers(Term, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_list(Term), fun(Parts) ->
        Content = gleam@list:fold(lists:reverse(Parts), <<>>, fun(Acc, El) ->
            case El of
                {integer, I} ->
                    <<I, Acc/bitstring>>;

                _value ->
                    erlang:error(#{
                        gleam_error => let_assert,
                        message => ~"Pattern match failed, no pattern matched the value.",
                        file => ~"src/eyg/interpreter/builtin.gleam",
                        module => ~"eyg/interpreter/builtin",
                        function => ~"do_binary_from_integers",
                        line => 328,
                        value => _value,
                        start => 9377,
                        'end' => 9405,
                        pattern_start => 9388,
                        pattern_end => 9400
                    })
            end
        end),
        {ok, {{v, {binary, Content}}, Env, K}}
    end).

-spec do_binary_size(eyg@interpreter@value:value(LWS, LWT), any(), LDI, LDJ) -> {ok, {eyg@interpreter@state:control(any()), LDI, LDJ}} | {error, eyg@interpreter@break:reason(LWS, LWT)}.
do_binary_size(Term, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_binary(Term), fun(Bytes) ->
        {ok, {{v, {integer, erlang:byte_size(Bytes)}}, Env, K}}
    end).

-spec do_binary_concat(eyg@interpreter@value:value(LXJ, LXK), eyg@interpreter@value:value(LXJ, LXK), any(), LDO, LDP) -> {ok, {eyg@interpreter@state:control(any()), LDO, LDP}} | {error, eyg@interpreter@break:reason(LXJ, LXK)}.
do_binary_concat(Left, Right, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_binary(Left), fun(Left@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_binary(Right), fun(Right@1) ->
            {ok, {{v, {binary, gleam@bit_array:append(Left@1, Right@1)}}, Env, K}}
        end)
    end).

-spec do_binary_compare(eyg@interpreter@value:value(LYA, LYB), eyg@interpreter@value:value(LYA, LYB), any(), LDU, LDV) -> {ok, {eyg@interpreter@state:control(any()), LDU, LDV}} | {error, eyg@interpreter@break:reason(LYA, LYB)}.
do_binary_compare(Left, Right, _, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_binary(Left), fun(Left@1) ->
        gleam@result:'try'(eyg@interpreter@cast:as_binary(Right), fun(Right@1) ->
            Return = case gleam@bit_array:compare(Left@1, Right@1) of
                lt ->
                    {tagged, ~"Lt", eyg@interpreter@value:unit()};

                eq ->
                    {tagged, ~"Eq", eyg@interpreter@value:unit()};

                gt ->
                    {tagged, ~"Gt", eyg@interpreter@value:unit()}
            end,
            {ok, {{v, Return}, Env, K}}
        end)
    end).

-spec do_binary_fold(eyg@interpreter@value:value(LEA, {list({eyg@interpreter@state:kontinue(LEA), LEA}), eyg@interpreter@state:env(LEA)}), eyg@interpreter@value:value(LEA, {list({eyg@interpreter@state:kontinue(LEA), LEA}), eyg@interpreter@state:env(LEA)}), eyg@interpreter@value:value(LEA, {list({eyg@interpreter@state:kontinue(LEA), LEA}), eyg@interpreter@state:env(LEA)}), LEA, eyg@interpreter@state:env(LEA), eyg@interpreter@state:stack(LEA)) -> {ok, {eyg@interpreter@state:control(LEA), eyg@interpreter@state:env(LEA), eyg@interpreter@state:stack(LEA)}} | {error, eyg@interpreter@break:reason(LEA, {list({eyg@interpreter@state:kontinue(LEA), LEA}), eyg@interpreter@state:env(LEA)})}.
do_binary_fold(Bytes, State, Func, Meta, Env, K) ->
    gleam@result:'try'(eyg@interpreter@cast:as_binary(Bytes), fun(Bytes@1) ->
        case Bytes@1 of
            <<>> ->
                {ok, {{v, State}, Env, K}};

            <<Byte, Rest/binary>> ->
                eyg@interpreter@state:call(Func, {integer, Byte}, Meta, Env, {stack, {call_with, State, Env}, Meta, {stack, {apply, {partial, {builtin, ~"binary_fold"}, [{binary, Rest}]}, Env}, Meta, {stack, {call_with, Func, Env}, Meta, K}}});

            _ ->
                erlang:error(#{
                    gleam_error => panic,
                    message => ~"assume full bytes",
                    file => ~"src/eyg/interpreter/builtin.gleam",
                    module => ~"eyg/interpreter/builtin",
                    function => ~"do_binary_fold",
                    line => 388
                })
        end
    end).

-spec all() -> gleam@dict:dict(binary(), eyg@interpreter@state:builtin(any())).
all() ->
    _pipe = maps:new(),
    _pipe@1 = gleam@dict:insert(_pipe, ~"equal", {arity2, fun do_equal/5}),
    _pipe@2 = gleam@dict:insert(_pipe@1, ~"fix", {arity1, fun do_fix/4}),
    _pipe@3 = gleam@dict:insert(_pipe@2, ~"fixed", {arity2, fun do_fixed/5}),
    _pipe@4 = gleam@dict:insert(_pipe@3, ~"never", {arity1, fun do_never/4}),
    _pipe@5 = gleam@dict:insert(_pipe@4, ~"int_compare", {arity2, fun do_int_compare/5}),
    _pipe@6 = gleam@dict:insert(_pipe@5, ~"int_add", {arity2, fun do_add/5}),
    _pipe@7 = gleam@dict:insert(_pipe@6, ~"int_subtract", {arity2, fun do_subtract/5}),
    _pipe@8 = gleam@dict:insert(_pipe@7, ~"int_multiply", {arity2, fun do_multiply/5}),
    _pipe@9 = gleam@dict:insert(_pipe@8, ~"int_divide", {arity2, fun do_divide/5}),
    _pipe@10 = gleam@dict:insert(_pipe@9, ~"int_absolute", {arity1, fun do_absolute/4}),
    _pipe@11 = gleam@dict:insert(_pipe@10, ~"int_parse", {arity1, fun do_int_parse/4}),
    _pipe@12 = gleam@dict:insert(_pipe@11, ~"int_to_string", {arity1, fun do_int_to_string/4}),
    _pipe@13 = gleam@dict:insert(_pipe@12, ~"string_append", {arity2, fun do_string_append/5}),
    _pipe@14 = gleam@dict:insert(_pipe@13, ~"string_split", {arity2, fun do_string_split/5}),
    _pipe@15 = gleam@dict:insert(_pipe@14, ~"string_split_once", {arity2, fun do_string_split_once/5}),
    _pipe@16 = gleam@dict:insert(_pipe@15, ~"string_replace", {arity3, fun do_string_replace/6}),
    _pipe@17 = gleam@dict:insert(_pipe@16, ~"string_uppercase", {arity1, fun do_string_uppercase/4}),
    _pipe@18 = gleam@dict:insert(_pipe@17, ~"string_lowercase", {arity1, fun do_string_lowercase/4}),
    _pipe@19 = gleam@dict:insert(_pipe@18, ~"string_starts_with", {arity2, fun do_string_starts_with/5}),
    _pipe@20 = gleam@dict:insert(_pipe@19, ~"string_ends_with", {arity2, fun do_string_ends_with/5}),
    _pipe@21 = gleam@dict:insert(_pipe@20, ~"string_length", {arity1, fun do_string_length/4}),
    _pipe@22 = gleam@dict:insert(_pipe@21, ~"string_to_binary", {arity1, fun do_string_to_binary/4}),
    _pipe@23 = gleam@dict:insert(_pipe@22, ~"string_from_binary", {arity1, fun do_string_from_binary/4}),
    _pipe@24 = gleam@dict:insert(_pipe@23, ~"binary_from_integers", {arity1, fun do_binary_from_integers/4}),
    _pipe@25 = gleam@dict:insert(_pipe@24, ~"binary_size", {arity1, fun do_binary_size/4}),
    _pipe@26 = gleam@dict:insert(_pipe@25, ~"binary_concat", {arity2, fun do_binary_concat/5}),
    _pipe@27 = gleam@dict:insert(_pipe@26, ~"binary_compare", {arity2, fun do_binary_compare/5}),
    _pipe@28 = gleam@dict:insert(_pipe@27, ~"binary_fold", {arity3, fun do_binary_fold/6}),
    _pipe@29 = gleam@dict:insert(_pipe@28, ~"list_pop", {arity1, fun do_list_pop/4}),
    gleam@dict:insert(_pipe@29, ~"list_fold", {arity3, fun do_list_fold/6}).

-spec default(list({binary(), eyg@interpreter@value:value(MKO, {list({eyg@interpreter@state:kontinue(MKO), MKO}), eyg@interpreter@state:env(MKO)})})) -> eyg@interpreter@state:env(MKO).
default(Scope) ->
    {env, Scope, all()}.

