-module(eyg@analysis@type_@binding@unify).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([unify_with_bindings/4, unify/4]).

-spec rewrite_effect(binary(), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), eyg@analysis@type_@isomorphic:type(integer())) -> {ok, {{eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())}, eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}} | {error, {eyg@analysis@type_@binding@error:reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}}.
rewrite_effect(Required, Type_, Level, Bindings, Check) ->
    case Type_ of
        empty ->
            {error, {{missing_row, Required}, Bindings}};

        {effect_extend, L, Eff, Rest} when L =:= Required ->
            {ok, {Eff, Rest, Bindings}};

        {effect_extend, L@1, Other_eff, Rest@1} ->
            gleam@result:'try'(rewrite_effect(Required, Rest@1, Level, Bindings, Check), fun(_use0) ->
                {Eff@1, New_tail, Bindings@1} = _use0,
                Rest@2 = {effect_extend, L@1, Other_eff, New_tail},
                {ok, {Eff@1, Rest@2, Bindings@1}}
            end);

        {var, I} ->
            case gleam_stdlib:map_get(Bindings, I) of
                {ok, {bound, Type_@1}} ->
                    rewrite_effect(Required, Type_@1, Level, Bindings, Check);

                _ ->
                    case Check of
                        {var, J} when I =:= J ->
                            gleam_stdlib:println(~"same effect tails"),
                            {error, {{type_mismatch, {var, I}, {var, J}}, Bindings}};

                        _ ->
                            case gleam_stdlib:map_get(Bindings, I) of
                                {ok, Binding} ->
                                    case Binding of
                                        {unbound, Row_level} ->
                                            Level@1 = gleam@int:min(Level, Row_level),
                                            {Lift, Bindings@1} = eyg@analysis@type_@binding:mono(Level@1, Bindings),
                                            {Reply, Bindings@2} = eyg@analysis@type_@binding:mono(Level@1, Bindings@1),
                                            {Rest@2, Bindings@3} = eyg@analysis@type_@binding:mono(Level@1, Bindings@2),
                                            Type_@2 = {effect_extend, Required, {Lift, Reply}, Rest@2},
                                            Bindings@4 = gleam@dict:insert(Bindings@3, I, {bound, Type_@2}),
                                            {ok, {{Lift, Reply}, Rest@2, Bindings@4}};

                                        {bound, Type_@3} ->
                                            rewrite_effect(Required, Type_@3, Level, Bindings, Check)
                                    end;

                                _value ->
                                    erlang:error(#{
                                        gleam_error => let_assert,
                                        message => ~"Pattern match failed, no pattern matched the value.",
                                        file => ~"src/eyg/analysis/type_/binding/unify.gleam",
                                        module => ~"eyg/analysis/type_/binding/unify",
                                        function => ~"rewrite_effect",
                                        line => 229,
                                        value => _value,
                                        start => 8649,
                                        'end' => 8695,
                                        pattern_start => 8660,
                                        pattern_end => 8671
                                    })
                            end
                    end
            end;

        _ ->
            erlang:error(#{
                gleam_error => panic,
                message => ~"bad effect",
                file => ~"src/eyg/analysis/type_/binding/unify.gleam",
                module => ~"eyg/analysis/type_/binding/unify",
                function => ~"rewrite_effect",
                line => 251
            })
    end.

-spec rewrite_row(binary(), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding()), eyg@analysis@type_@isomorphic:type(integer())) -> {ok, {eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}} | {error, {eyg@analysis@type_@binding@error:reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}}.
rewrite_row(Required, Type_, Level, Bindings, Check) ->
    case Type_ of
        empty ->
            {error, {{missing_row, Required}, Bindings}};

        {row_extend, L, Field, Rest} when L =:= Required ->
            {ok, {Field, Rest, Bindings}};

        {row_extend, L@1, Other_field, Rest@1} ->
            gleam@result:'try'(rewrite_row(Required, Rest@1, Level, Bindings, Check), fun(_use0) ->
                {Field@1, New_tail, Bindings@1} = _use0,
                Rest@2 = {row_extend, L@1, Other_field, New_tail},
                {ok, {Field@1, Rest@2, Bindings@1}}
            end);

        {var, I} ->
            case gleam_stdlib:map_get(Bindings, I) of
                {ok, {bound, Type_@1}} ->
                    rewrite_row(Required, Type_@1, Level, Bindings, Check);

                {ok, {unbound, Row_level}} ->
                    case Check of
                        {var, J} when I =:= J ->
                            gleam_stdlib:println(~"same tails"),
                            {error, {{same_tail, {var, I}, {var, J}}, Bindings}};

                        _ ->
                            Level@1 = gleam@int:min(Level, Row_level),
                            {Field@1, Bindings@1} = eyg@analysis@type_@binding:mono(Level@1, Bindings),
                            {Rest@2, Bindings@2} = eyg@analysis@type_@binding:mono(Level@1, Bindings@1),
                            Type_@2 = {row_extend, Required, Field@1, Rest@2},
                            {ok, {Field@1, Rest@2, gleam@dict:insert(Bindings@2, I, {bound, Type_@2})}}
                    end;

                {error, nil} ->
                    erlang:error(#{
                        gleam_error => panic,
                        message => ~"missing row binding",
                        file => ~"src/eyg/analysis/type_/binding/unify.gleam",
                        module => ~"eyg/analysis/type_/binding/unify",
                        function => ~"rewrite_row",
                        line => 194
                    })
            end;

        _ ->
            erlang:error(#{
                gleam_error => panic,
                message => ~"bad row",
                file => ~"src/eyg/analysis/type_/binding/unify.gleam",
                module => ~"eyg/analysis/type_/binding/unify",
                function => ~"rewrite_row",
                line => 197
            })
    end.

-spec do_occurs_and_levels(integer(), integer(), list(eyg@analysis@type_@isomorphic:type(integer())), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {ok, gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())} | {error, {eyg@analysis@type_@binding@error:reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}}.
do_occurs_and_levels(I, Level, Types, Bindings) ->
    case Types of
        [] ->
            {ok, Bindings};

        [Type_ | Types@1] ->
            case Type_ of
                {var, J} when I =:= J ->
                    {error, {recursive, Bindings}};

                {var, J@1} ->
                    case gleam_stdlib:map_get(Bindings, J@1) of
                        {ok, Binding} ->
                            case Binding of
                                {unbound, L} ->
                                    L@1 = gleam@int:min(L, Level),
                                    Bindings@1 = gleam@dict:insert(Bindings, J@1, {unbound, L@1}),
                                    do_occurs_and_levels(I, Level, Types@1, Bindings@1);

                                {bound, Type_@1} ->
                                    do_occurs_and_levels(I, Level, [Type_@1 | Types@1], Bindings)
                            end;

                        _value ->
                            erlang:error(#{
                                gleam_error => let_assert,
                                message => ~"Pattern match failed, no pattern matched the value.",
                                file => ~"src/eyg/analysis/type_/binding/unify.gleam",
                                module => ~"eyg/analysis/type_/binding/unify",
                                function => ~"do_occurs_and_levels",
                                line => 119,
                                value => _value,
                                start => 4518,
                                'end' => 4564,
                                pattern_start => 4529,
                                pattern_end => 4540
                            })
                    end;

                {'fun', Arg, Eff, Ret} ->
                    Types@2 = [Arg, Eff, Ret | Types@1],
                    do_occurs_and_levels(I, Level, Types@2, Bindings);

                integer ->
                    do_occurs_and_levels(I, Level, Types@1, Bindings);

                binary ->
                    do_occurs_and_levels(I, Level, Types@1, Bindings);

                string ->
                    do_occurs_and_levels(I, Level, Types@1, Bindings);

                {list, El} ->
                    do_occurs_and_levels(I, Level, [El | Types@1], Bindings);

                {record, Row} ->
                    do_occurs_and_levels(I, Level, [Row | Types@1], Bindings);

                {union, Row@1} ->
                    do_occurs_and_levels(I, Level, [Row@1 | Types@1], Bindings);

                empty ->
                    do_occurs_and_levels(I, Level, Types@1, Bindings);

                {row_extend, _, Field, Rest} ->
                    Types@3 = [Field, Rest | Types@1],
                    do_occurs_and_levels(I, Level, Types@3, Bindings);

                {effect_extend, _, {Lift, Reply}, Rest@1} ->
                    Types@4 = [Lift, Reply, Rest@1 | Types@1],
                    do_occurs_and_levels(I, Level, Types@4, Bindings);

                never ->
                    do_occurs_and_levels(I, Level, Types@1, Bindings);

                {promise, Inner} ->
                    do_occurs_and_levels(I, Level, [Inner | Types@1], Bindings)
            end
    end.

-spec find(eyg@analysis@type_@isomorphic:type(KJI), gleam@dict:dict(KJI, KJM)) -> {ok, KJM} | {error, nil}.
find(Type_, Bindings) ->
    case Type_ of
        {var, I} ->
            gleam_stdlib:map_get(Bindings, I);

        _ ->
            {error, nil}
    end.

-spec do_unify(list({eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())}), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {ok, gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())} | {error, {eyg@analysis@type_@binding@error:reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}}.
do_unify(Ts, Level, Bindings) ->
    case Ts of
        [] ->
            {ok, Bindings};

        [{T1, T2} | Ts@1] ->
            case {T1, find(T1, Bindings), T2, find(T2, Bindings)} of
                {{var, I}, _, {var, J}, _} when I =:= J ->
                    do_unify(Ts@1, Level, Bindings);

                {_, {ok, {bound, T1@1}}, _, _} ->
                    do_unify([{T1@1, T2} | Ts@1], Level, Bindings);

                {_, _, _, {ok, {bound, T2@1}}} ->
                    do_unify([{T1, T2@1} | Ts@1], Level, Bindings);

                {{var, I@1}, {ok, {unbound, Level@1}}, Other, _} ->
                    case do_occurs_and_levels(I@1, Level@1, [Other], Bindings) of
                        {ok, Bindings@1} ->
                            Bindings@2 = gleam@dict:insert(Bindings@1, I@1, {bound, Other}),
                            do_unify(Ts@1, Level@1, Bindings@2);

                        {error, Reason} ->
                            {error, Reason}
                    end;

                {Other, _, {var, I@1}, {ok, {unbound, Level@1}}} ->
                    case do_occurs_and_levels(I@1, Level@1, [Other], Bindings) of
                        {ok, Bindings@1} ->
                            Bindings@2 = gleam@dict:insert(Bindings@1, I@1, {bound, Other}),
                            do_unify(Ts@1, Level@1, Bindings@2);

                        {error, Reason} ->
                            {error, Reason}
                    end;

                {{'fun', Arg1, Eff1, Ret1}, _, {'fun', Arg2, Eff2, Ret2}, _} ->
                    Ts@2 = [{Arg1, Arg2}, {Eff1, Eff2}, {Ret1, Ret2} | Ts@1],
                    do_unify(Ts@2, Level, Bindings);

                {integer, _, integer, _} ->
                    do_unify(Ts@1, Level, Bindings);

                {binary, _, binary, _} ->
                    do_unify(Ts@1, Level, Bindings);

                {string, _, string, _} ->
                    do_unify(Ts@1, Level, Bindings);

                {{list, El1}, _, {list, El2}, _} ->
                    do_unify([{El1, El2} | Ts@1], Level, Bindings);

                {empty, _, empty, _} ->
                    do_unify(Ts@1, Level, Bindings);

                {{record, Rows1}, _, {record, Rows2}, _} ->
                    do_unify([{Rows1, Rows2} | Ts@1], Level, Bindings);

                {{union, Rows1@1}, _, {union, Rows2@1}, _} ->
                    do_unify([{Rows1@1, Rows2@1} | Ts@1], Level, Bindings);

                {{row_extend, L1, Field1, Rest1}, _, Other@1, _} ->
                    case rewrite_row(L1, Other@1, Level, Bindings, Rest1) of
                        {ok, {Field2, Rest2, Bindings@3}} ->
                            Ts@3 = [{Field1, Field2}, {Rest1, Rest2} | Ts@1],
                            do_unify(Ts@3, Level, Bindings@3);

                        {error, Reason@1} ->
                            {error, Reason@1}
                    end;

                {Other@1, _, {row_extend, L1, Field1, Rest1}, _} ->
                    case rewrite_row(L1, Other@1, Level, Bindings, Rest1) of
                        {ok, {Field2, Rest2, Bindings@3}} ->
                            Ts@3 = [{Field1, Field2}, {Rest1, Rest2} | Ts@1],
                            do_unify(Ts@3, Level, Bindings@3);

                        {error, Reason@1} ->
                            {error, Reason@1}
                    end;

                {{effect_extend, L1@1, {Lift1, Reply1}, R1}, _, Other@2, _} ->
                    case rewrite_effect(L1@1, Other@2, Level, Bindings, R1) of
                        {ok, {{Lift2, Reply2}, R2, Bindings@4}} ->
                            Ts@4 = [{Lift1, Lift2}, {Reply1, Reply2}, {R1, R2} | Ts@1],
                            do_unify(Ts@4, Level, Bindings@4);

                        {error, Reason@2} ->
                            {error, Reason@2}
                    end;

                {Other@2, _, {effect_extend, L1@1, {Lift1, Reply1}, R1}, _} ->
                    case rewrite_effect(L1@1, Other@2, Level, Bindings, R1) of
                        {ok, {{Lift2, Reply2}, R2, Bindings@4}} ->
                            Ts@4 = [{Lift1, Lift2}, {Reply1, Reply2}, {R1, R2} | Ts@1],
                            do_unify(Ts@4, Level, Bindings@4);

                        {error, Reason@2} ->
                            {error, Reason@2}
                    end;

                {never, _, never, _} ->
                    do_unify(Ts@1, Level, Bindings);

                {{promise, T1@2}, _, {promise, T2@2}, _} ->
                    do_unify([{T1@2, T2@2} | Ts@1], Level, Bindings);

                {_, _, _, _} ->
                    {error, {{type_mismatch, T1, T2}, Bindings}}
            end
    end.

-spec unify_with_bindings(eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {ok, gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())} | {error, {eyg@analysis@type_@binding@error:reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())}}.
unify_with_bindings(T1, T2, Level, Bindings) ->
    case do_unify([{T1, T2}], Level, Bindings) of
        {error, {{type_mismatch, {var, _}, {var, _}}, Bindings@1}} ->
            {error, {{type_mismatch, eyg@analysis@type_@binding:resolve(T1, Bindings@1), eyg@analysis@type_@binding:resolve(T2, Bindings@1)}, Bindings@1}};

        Result ->
            Result
    end.

-spec unify(eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> {ok, gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())} | {error, eyg@analysis@type_@binding@error:reason()}.
unify(T1, T2, Level, Bindings) ->
    _pipe = unify_with_bindings(T1, T2, Level, Bindings),
    gleam@result:map_error(_pipe, fun(Failure) ->
        erlang:element(1, Failure)
    end).

