-module(eyg@interpreter@capture).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([capture/2]).

-spec vars_used({eyg@ir@tree:expression(MNT), MNT}, list(binary())) -> list(binary()).
vars_used(Exp, Env) ->
    eyg@ir@tree:free_variables(Exp, Env).

-spec capture_defunc(eyg@interpreter@value:switch(MSM), list(eyg@interpreter@value:value(MSN, MSM)), list({binary(), {eyg@ir@tree:expression(MSN), MSN}}), MSN) -> {{eyg@ir@tree:expression(MSN), MSN}, list({binary(), {eyg@ir@tree:expression(MSN), MSN}})}.
capture_defunc(Switch, Args, Env, Meta) ->
    Exp = case Switch of
        cons ->
            cons;

        {extend, Label} ->
            {extend, Label};

        {overwrite, Label@1} ->
            {overwrite, Label@1};

        {select, Label@2} ->
            {select, Label@2};

        {tag, Label@3} ->
            {tag, Label@3};

        {match, Label@4} ->
            {'case', Label@4};

        no_cases ->
            no_cases;

        {perform, Label@5} ->
            {perform, Label@5};

        {handle, Label@6} ->
            {handle, Label@6};

        {resume, _} ->
            erlang:error(#{
                gleam_error => panic,
                message => ~"not idea how to capture the func here, is it even possible",
                file => ~"src/eyg/interpreter/capture.gleam",
                module => ~"eyg/interpreter/capture",
                function => ~"capture_defunc",
                line => 125
            });

        {builtin, Identifier} ->
            {builtin, Identifier}
    end,
    Exp@1 = {Exp, Meta},
    gleam@list:fold(Args, {Exp@1, Env}, fun(State, Arg) ->
        {Exp@2, Env@1} = State,
        {Arg@1, Env@2} = do_capture(Arg, Env@1, Meta),
        Exp@3 = {{apply, Exp@2, Arg@1}, Meta},
        {Exp@3, Env@2}
    end).

-spec do_capture(eyg@interpreter@value:value(MSN, any()), list({binary(), {eyg@ir@tree:expression(MSN), MSN}}), MSN) -> {{eyg@ir@tree:expression(MSN), MSN}, list({binary(), {eyg@ir@tree:expression(MSN), MSN}})}.
do_capture(Term, Env, Meta) ->
    case Term of
        {binary, Value} ->
            {{{binary, Value}, Meta}, Env};

        {integer, Value@1} ->
            {{{integer, Value@1}, Meta}, Env};

        {string, Value@2} ->
            {{{string, Value@2}, Meta}, Env};

        {linked_list, Items} ->
            gleam@list:fold_right(Items, {{tail, Meta}, Env}, fun(State, Item) ->
                {Tail, Env@1} = State,
                {Item@1, Env@2} = do_capture(Item, Env@1, Meta),
                Exp = {{apply, {{apply, {cons, Meta}, Item@1}, Meta}, Tail}, Meta},
                {Exp, Env@2}
            end);

        {record, Fields} ->
            gleam@list:fold_right(maps:to_list(Fields), {{empty, Meta}, Env}, fun(State, Pair) ->
                {Label, Item} = Pair,
                {Record, Env@1} = State,
                {Item@1, Env@2} = do_capture(Item, Env@1, Meta),
                Exp = {{apply, {{apply, {{extend, Label}, Meta}, Item@1}, Meta}, Record}, Meta},
                {Exp, Env@2}
            end);

        {tagged, Label, Value@3} ->
            {Value@4, Env@1} = do_capture(Value@3, Env, Meta),
            Exp = {{apply, {{tag, Label}, Meta}, Value@4}, Meta},
            {Exp, Env@1};

        {closure, Arg, Body, Captured} ->
            Captured@1 = gleam@list:filter_map(vars_used(Body, [Arg]), fun(Var) ->
                gleam@result:'try'(gleam@list:key_find(Captured, Var), fun(Term@1) ->
                    {ok, {Var, Term@1}}
                end)
            end),
            {Env@2, Wrapped} = gleam@list:fold(Captured@1, {Env, []}, fun(State, New) ->
                {Env@3, Wrapped@1} = State,
                {Var, Term@1} = New,
                {Exp@1, Env@4} = case Var of
                    _ ->
                        do_capture(Term@1, Env@3, Meta)
                end,
                case gleam@list:key_find(Env@4, Var) of
                    {ok, Old} when Old =:= Exp@1 ->
                        {Env@4, Wrapped@1};

                    {ok, _} ->
                        Pre = gleam@list:filter(Env@4, fun(E) ->
                            gleam_stdlib:string_starts_with(erlang:element(1, E), gleam@string:append(Var, ~"#")) andalso (erlang:element(2, E) =:= Exp@1)
                        end),
                        case Pre of
                            [] ->
                                Scoped_var = erlang:list_to_binary([Var, ~"#", erlang:integer_to_binary(erlang:length(Env@4))]),
                                case gleam@list:key_find(Env@4, Scoped_var) of
                                    {error, nil} ->
                                        Wrapped@2 = [{Scoped_var, Var} | Wrapped@1],
                                        Env@5 = [{Scoped_var, Exp@1} | Env@4],
                                        {Env@5, Wrapped@2};

                                    _value ->
                                        erlang:error(#{
                                            gleam_error => let_assert,
                                            message => ~"Pattern match failed, no pattern matched the value.",
                                            file => ~"src/eyg/interpreter/capture.gleam",
                                            module => ~"eyg/interpreter/capture",
                                            function => ~"do_capture",
                                            line => 87,
                                            value => _value,
                                            start => 3267,
                                            'end' => 3321,
                                            pattern_start => 3278,
                                            pattern_end => 3288
                                        })
                                end;

                            [{Scoped_var@1, _}] ->
                                {Env@4, [{Scoped_var@1, Var} | Wrapped@1]};

                            _ ->
                                erlang:error(#{
                                    gleam_error => panic,
                                    message => ~"assume only one existing",
                                    file => ~"src/eyg/interpreter/capture.gleam",
                                    module => ~"eyg/interpreter/capture",
                                    function => ~"do_capture",
                                    line => 93
                                })
                        end;

                    {error, nil} ->
                        {[{Var, Exp@1} | Env@4], Wrapped@1}
                end
            end),
            Exp@1 = {{lambda, Arg, Body}, Meta},
            Exp@2 = gleam@list:fold(Wrapped, Exp@1, fun(Exp@3, Pair) ->
                {Scoped_var, Var} = Pair,
                {{'let', Var, {{variable, Scoped_var}, Meta}, Exp@3}, Meta}
            end),
            {Exp@2, Env@2};

        {partial, Switch, Applied} ->
            capture_defunc(Switch, Applied, Env, Meta)
    end.

-spec capture(eyg@interpreter@value:value(MNI, any()), MNI) -> {eyg@ir@tree:expression(MNI), MNI}.
capture(Term, Meta) ->
    {Exp, Env} = do_capture(Term, [], Meta),
    gleam@list:fold(Env, Exp, fun(Then, Definition) ->
        {Var, Value} = Definition,
        {{'let', Var, Value, Then}, Meta}
    end).

