-module(eyg@analysis@type_@binding).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([mono/2, resolve/2, poly/2, gen/3, instantiate/3]).
-export_type([binding/0]).

-type binding() :: {bound, eyg@analysis@type_@isomorphic:type(integer())} | {unbound, integer()}.

-spec new(integer(), gleam@dict:dict(integer(), binding())) -> {integer(), gleam@dict:dict(integer(), binding())}.
new(Level, Bindings) ->
    I = maps:size(Bindings),
    Bindings@1 = gleam@dict:insert(Bindings, I, {unbound, Level}),
    {I, Bindings@1}.

-spec mono(integer(), gleam@dict:dict(integer(), binding())) -> {eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), binding())}.
mono(Level, Bindings) ->
    {I, Bindings@1} = new(Level, Bindings),
    {{var, I}, Bindings@1}.

-spec resolve(eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), binding())) -> eyg@analysis@type_@isomorphic:type(integer()).
resolve(Type_, Bindings) ->
    case Type_ of
        {var, I} ->
            case gleam_stdlib:map_get(Bindings, I) of
                {ok, Binding} ->
                    case Binding of
                        {bound, Type_@1} ->
                            resolve(Type_@1, Bindings);

                        _ ->
                            Type_
                    end;

                _value ->
                    erlang:error(#{
                        gleam_error => let_assert,
                        message => ~"Pattern match failed, no pattern matched the value.",
                        file => ~"src/eyg/analysis/type_/binding.gleam",
                        module => ~"eyg/analysis/type_/binding",
                        function => ~"resolve",
                        line => 30,
                        value => _value,
                        start => 537,
                        'end' => 583,
                        pattern_start => 548,
                        pattern_end => 559
                    })
            end;

        {'fun', Arg, Eff, Ret} ->
            {'fun', resolve(Arg, Bindings), resolve(Eff, Bindings), resolve(Ret, Bindings)};

        integer ->
            integer;

        binary ->
            binary;

        string ->
            string;

        empty ->
            empty;

        {list, El} ->
            {list, resolve(El, Bindings)};

        {record, Rows} ->
            {record, resolve(Rows, Bindings)};

        {union, Rows@1} ->
            {union, resolve(Rows@1, Bindings)};

        {row_extend, Label, Field, Rest} ->
            {row_extend, Label, resolve(Field, Bindings), resolve(Rest, Bindings)};

        {effect_extend, Label@1, {Lift, Reply}, Rest@1} ->
            {effect_extend, Label@1, {resolve(Lift, Bindings), resolve(Reply, Bindings)}, resolve(Rest@1, Bindings)};

        never ->
            never;

        {promise, Inner} ->
            {promise, resolve(Inner, Bindings)}
    end.

-spec poly(integer(), gleam@dict:dict(integer(), binding())) -> {eyg@analysis@type_@isomorphic:type({boolean(), integer()}), gleam@dict:dict(integer(), binding())}.
poly(Level, Bindings) ->
    {I, Bindings@1} = new(Level, Bindings),
    {{var, {false, I}}, Bindings@1}.

-spec gen(eyg@analysis@type_@isomorphic:type(integer()), integer(), gleam@dict:dict(integer(), binding())) -> eyg@analysis@type_@isomorphic:type({boolean(), integer()}).
gen(Type_, Level, Bindings) ->
    case Type_ of
        {var, I} ->
            case gleam_stdlib:map_get(Bindings, I) of
                {ok, Binding} ->
                    case Binding of
                        {unbound, L} ->
                            case L > Level of
                                true ->
                                    {var, {true, I}};

                                false ->
                                    {var, {false, I}}
                            end;

                        {bound, T} ->
                            gen(T, Level, Bindings)
                    end;

                _value ->
                    erlang:error(#{
                        gleam_error => let_assert,
                        message => ~"Pattern match failed, no pattern matched the value.",
                        file => ~"src/eyg/analysis/type_/binding.gleam",
                        module => ~"eyg/analysis/type_/binding",
                        function => ~"gen",
                        line => 70,
                        value => _value,
                        start => 1674,
                        'end' => 1720,
                        pattern_start => 1685,
                        pattern_end => 1696
                    })
            end;

        {'fun', Arg, Eff, Ret} ->
            Arg@1 = gen(Arg, Level, Bindings),
            Eff@1 = gen(Eff, Level, Bindings),
            Ret@1 = gen(Ret, Level, Bindings),
            {'fun', Arg@1, Eff@1, Ret@1};

        integer ->
            integer;

        binary ->
            binary;

        string ->
            string;

        empty ->
            empty;

        {list, El} ->
            {list, gen(El, Level, Bindings)};

        {record, Rows} ->
            {record, gen(Rows, Level, Bindings)};

        {union, Rows@1} ->
            {union, gen(Rows@1, Level, Bindings)};

        {row_extend, Label, Field, Rest} ->
            Field@1 = gen(Field, Level, Bindings),
            Rest@1 = gen(Rest, Level, Bindings),
            {row_extend, Label, Field@1, Rest@1};

        {effect_extend, Label@1, {Lift, Reply}, Rest@2} ->
            Lift@1 = gen(Lift, Level, Bindings),
            Reply@1 = gen(Reply, Level, Bindings),
            Rest@3 = gen(Rest@2, Level, Bindings),
            {effect_extend, Label@1, {Lift@1, Reply@1}, Rest@3};

        never ->
            never;

        {promise, Inner} ->
            {promise, gen(Inner, Level, Bindings)}
    end.

-spec do_inst(eyg@analysis@type_@isomorphic:type({boolean(), integer()}), integer(), gleam@dict:dict(integer(), binding()), gleam@dict:dict(integer(), eyg@analysis@type_@isomorphic:type(integer()))) -> {eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), binding()), gleam@dict:dict(integer(), eyg@analysis@type_@isomorphic:type(integer()))}.
do_inst(Poly, Level, Bindings, Subs) ->
    case Poly of
        {var, {true, I}} ->
            case gleam_stdlib:map_get(Subs, I) of
                {ok, Tv} ->
                    {Tv, Bindings, Subs};

                {error, nil} ->
                    {Tv@1, Bindings@1} = mono(Level, Bindings),
                    Subs@1 = gleam@dict:insert(Subs, I, Tv@1),
                    {Tv@1, Bindings@1, Subs@1}
            end;

        {var, {false, I@1}} ->
            {{var, I@1}, Bindings, Subs};

        {'fun', Arg, Eff, Ret} ->
            {Arg@1, Bindings@2, Subs@2} = do_inst(Arg, Level, Bindings, Subs),
            {Eff@1, Bindings@3, Subs@3} = do_inst(Eff, Level, Bindings@2, Subs@2),
            {Ret@1, Bindings@4, Subs@4} = do_inst(Ret, Level, Bindings@3, Subs@3),
            {{'fun', Arg@1, Eff@1, Ret@1}, Bindings@4, Subs@4};

        integer ->
            {integer, Bindings, Subs};

        binary ->
            {binary, Bindings, Subs};

        string ->
            {string, Bindings, Subs};

        empty ->
            {empty, Bindings, Subs};

        {list, El} ->
            {El@1, Bindings@5, Subs@5} = do_inst(El, Level, Bindings, Subs),
            {{list, El@1}, Bindings@5, Subs@5};

        {record, Rows} ->
            {Rows@1, Bindings@6, Subs@6} = do_inst(Rows, Level, Bindings, Subs),
            {{record, Rows@1}, Bindings@6, Subs@6};

        {union, Rows@2} ->
            {Rows@3, Bindings@7, Subs@7} = do_inst(Rows@2, Level, Bindings, Subs),
            {{union, Rows@3}, Bindings@7, Subs@7};

        {row_extend, Label, Field, Rest} ->
            {Field@1, Bindings@8, Subs@8} = do_inst(Field, Level, Bindings, Subs),
            {Rest@1, Bindings@9, Subs@9} = do_inst(Rest, Level, Bindings@8, Subs@8),
            {{row_extend, Label, Field@1, Rest@1}, Bindings@9, Subs@9};

        {effect_extend, Label@1, {Lift, Reply}, Rest@2} ->
            {Lift@1, Bindings@10, Subs@10} = do_inst(Lift, Level, Bindings, Subs),
            {Reply@1, Bindings@11, Subs@11} = do_inst(Reply, Level, Bindings@10, Subs@10),
            {Rest@3, Bindings@12, Subs@12} = do_inst(Rest@2, Level, Bindings@11, Subs@11),
            {{effect_extend, Label@1, {Lift@1, Reply@1}, Rest@3}, Bindings@12, Subs@12};

        never ->
            {never, Bindings, Subs};

        {promise, Inner} ->
            {Inner@1, Bindings@13, Subs@13} = do_inst(Inner, Level, Bindings, Subs),
            {{promise, Inner@1}, Bindings@13, Subs@13}
    end.

-spec instantiate(eyg@analysis@type_@isomorphic:type({boolean(), integer()}), integer(), gleam@dict:dict(integer(), binding())) -> {eyg@analysis@type_@isomorphic:type(integer()), gleam@dict:dict(integer(), binding())}.
instantiate(Poly, Level, Bindings) ->
    {Mono, Bindings@1, _} = do_inst(Poly, Level, Bindings, maps:new()),
    {Mono, Bindings@1}.

