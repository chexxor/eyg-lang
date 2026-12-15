-module(eyg@interpreter@state).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([perform/4, deep/6, call/5, apply/5, 'try'/1, eval/3, step/3]).
-export_type([control/1, next/1, env/1, builtin/1, stack/1, kontinue/1]).

-type control(KDF) :: {e, {eyg@ir@tree:expression(KDF), KDF}} | {v, eyg@interpreter@value:value(KDF, {list({kontinue(KDF), KDF}), env(KDF)})}.

-type next(KDG) :: {loop, control(KDG), env(KDG), stack(KDG)} | {break, {ok, eyg@interpreter@value:value(KDG, {list({kontinue(KDG), KDG}), env(KDG)})} | {error, {eyg@interpreter@break:reason(KDG, {list({kontinue(KDG), KDG}), env(KDG)}), KDG, env(KDG), stack(KDG)}}}.

-type env(KDH) :: {env, list({binary(), eyg@interpreter@value:value(KDH, {list({kontinue(KDH), KDH}), env(KDH)})}), gleam@dict:dict(binary(), builtin(KDH))}.

-type builtin(KDI) :: {arity1, fun((eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), KDI, env(KDI), stack(KDI)) -> {ok, {control(KDI), env(KDI), stack(KDI)}} | {error, eyg@interpreter@break:reason(KDI, {list({kontinue(KDI), KDI}), env(KDI)})})} | {arity2, fun((eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), KDI, env(KDI), stack(KDI)) -> {ok, {control(KDI), env(KDI), stack(KDI)}} | {error, eyg@interpreter@break:reason(KDI, {list({kontinue(KDI), KDI}), env(KDI)})})} | {arity3, fun((eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), KDI, env(KDI), stack(KDI)) -> {ok, {control(KDI), env(KDI), stack(KDI)}} | {error, eyg@interpreter@break:reason(KDI, {list({kontinue(KDI), KDI}), env(KDI)})})} | {arity4, fun((eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), eyg@interpreter@value:value(KDI, {list({kontinue(KDI), KDI}), env(KDI)}), KDI, env(KDI), stack(KDI)) -> {ok, {control(KDI), env(KDI), stack(KDI)}} | {error, eyg@interpreter@break:reason(KDI, {list({kontinue(KDI), KDI}), env(KDI)})})}.

-type stack(KDJ) :: {stack, kontinue(KDJ), KDJ, stack(KDJ)} | empty.

-type kontinue(KDK) :: {arg, {eyg@ir@tree:expression(KDK), KDK}, env(KDK)} | {apply, eyg@interpreter@value:value(KDK, {list({kontinue(KDK), KDK}), env(KDK)}), env(KDK)} | {assign, binary(), {eyg@ir@tree:expression(KDK), KDK}, env(KDK)} | {call_with, eyg@interpreter@value:value(KDK, {list({kontinue(KDK), KDK}), env(KDK)}), env(KDK)} | {delimit, binary(), eyg@interpreter@value:value(KDK, {list({kontinue(KDK), KDK}), env(KDK)}), env(KDK), boolean()} | {trace, eyg@interpreter@value:value(KDK, {list({kontinue(KDK), KDK}), env(KDK)}), env(KDK)}.

-spec call_builtin(binary(), list(eyg@interpreter@value:value(KFM, {list({kontinue(KFM), KFM}), env(KFM)})), KFM, env(KFM), stack(KFM)) -> {ok, {control(KFM), env(KFM), stack(KFM)}} | {error, eyg@interpreter@break:reason(KFM, {list({kontinue(KFM), KFM}), env(KFM)})}.
call_builtin(Key, Applied, Meta, Env, Kont) ->
    case gleam_stdlib:map_get(erlang:element(3, Env), Key) of
        {ok, Func} ->
            case {Func, Applied} of
                {{arity1, Impl}, [X]} ->
                    Impl(X, Meta, Env, Kont);

                {{arity2, Impl@1}, [X@1, Y]} ->
                    Impl@1(X@1, Y, Meta, Env, Kont);

                {{arity3, Impl@2}, [X@2, Y@1, Z]} ->
                    Impl@2(X@2, Y@1, Z, Meta, Env, Kont);

                {{arity4, Impl@3}, [X@3, Y@2, Z@1, A]} ->
                    Impl@3(X@3, Y@2, Z@1, A, Meta, Env, Kont);

                {_, _} ->
                    {ok, {{v, {partial, {builtin, Key}, Applied}}, Env, Kont}}
            end;

        {error, nil} ->
            {error, {undefined_builtin, Key}}
    end.

-spec move(list({kontinue(KJP), KJP}), stack(KJP)) -> stack(KJP).
move(Delimited, Acc) ->
    case Delimited of
        [] ->
            Acc;

        [{Step, Meta} | Rest] ->
            move(Rest, {stack, Step, Meta, Acc})
    end.

-spec trace(eyg@interpreter@value:value(KFR, {list({kontinue(KFR), KFR}), env(KFR)}), KFR, env(KFR), stack(KFR)) -> stack(KFR).
trace(Arg, Meta, Env, K) ->
    case K of
        {stack, {trace, _, Caller}, _, Rest} ->
            {stack, {trace, Arg, Caller}, Meta, Rest};

        _ ->
            {stack, {trace, Arg, Env}, Meta, K}
    end.

-spec do_perform(binary(), eyg@interpreter@value:value(KKR, {list({kontinue(KKR), KKR}), env(KKR)}), env(KKR), stack(KKR), list({kontinue(KKR), KKR})) -> {ok, {control(KKR), env(KKR), stack(KKR)}} | {error, eyg@interpreter@break:reason(KKR, {list({kontinue(KKR), KKR}), env(KKR)})}.
do_perform(Label, Arg, I_env, K, Acc) ->
    case K of
        {stack, {delimit, L, H, E, Shallow}, Meta, Rest} when L =:= Label ->
            Acc@1 = case Shallow of
                true ->
                    Acc;

                false ->
                    [{{delimit, Label, H, E, false}, Meta} | Acc]
            end,
            Resume = {partial, {resume, {Acc@1, I_env}}, []},
            K@1 = {stack, {call_with, Arg, E}, Meta, {stack, {call_with, Resume, E}, Meta, Rest}},
            {ok, {{v, H}, E, K@1}};

        {stack, Kontinue, Meta@1, Rest@1} ->
            do_perform(Label, Arg, I_env, Rest@1, [{Kontinue, Meta@1} | Acc]);

        empty ->
            {error, {unhandled_effect, Label, Arg}}
    end.

-spec perform(binary(), eyg@interpreter@value:value(KGH, {list({kontinue(KGH), KGH}), env(KGH)}), env(KGH), stack(KGH)) -> {ok, {control(KGH), env(KGH), stack(KGH)}} | {error, eyg@interpreter@break:reason(KGH, {list({kontinue(KGH), KGH}), env(KGH)})}.
perform(Label, Arg, I_env, K) ->
    do_perform(Label, Arg, I_env, K, []).

-spec deep(binary(), eyg@interpreter@value:value(KFF, {list({kontinue(KFF), KFF}), env(KFF)}), eyg@interpreter@value:value(KFF, {list({kontinue(KFF), KFF}), env(KFF)}), KFF, env(KFF), stack(KFF)) -> {ok, {control(KFF), env(KFF), stack(KFF)}} | {error, eyg@interpreter@break:reason(KFF, {list({kontinue(KFF), KFF}), env(KFF)})}.
deep(Label, Handle, Exec, Meta, Env, K) ->
    K@1 = {stack, {delimit, Label, Handle, Env, false}, Meta, K},
    call(Exec, eyg@interpreter@value:unit(), Meta, Env, K@1).

-spec call(eyg@interpreter@value:value(KFF, {list({kontinue(KFF), KFF}), env(KFF)}), eyg@interpreter@value:value(KFF, {list({kontinue(KFF), KFF}), env(KFF)}), KFF, env(KFF), stack(KFF)) -> {ok, {control(KFF), env(KFF), stack(KFF)}} | {error, eyg@interpreter@break:reason(KFF, {list({kontinue(KFF), KFF}), env(KFF)})}.
call(F, Arg, Meta, Env, K) ->
    case F of
        {closure, Param, Body, Captured} ->
            K@1 = trace(Arg, Meta, Env, K),
            Env@1 = {env, [{Param, Arg} | Captured], erlang:element(3, Env)},
            {ok, {{e, Body}, Env@1, K@1}};

        {partial, Switch, Applied} ->
            case {Switch, Applied} of
                {cons, [Item]} ->
                    gleam@result:'try'(eyg@interpreter@cast:as_list(Arg), fun(Elements) ->
                        {ok, {{v, {linked_list, [Item | Elements]}}, Env, K}}
                    end);

                {{extend, Label}, [Value]} ->
                    gleam@result:'try'(eyg@interpreter@cast:as_record(Arg), fun(Fields) ->
                        Fields@1 = gleam@dict:insert(Fields, Label, Value),
                        {ok, {{v, {record, Fields@1}}, Env, K}}
                    end);

                {{overwrite, Label@1}, [Value@1]} ->
                    gleam@result:'try'(eyg@interpreter@cast:as_record(Arg), fun(Fields) ->
                        gleam@result:'try'(begin
                            _pipe = gleam_stdlib:map_get(Fields, Label@1),
                            gleam@result:replace_error(_pipe, {missing_field, Label@1})
                        end, fun(_) ->
                            Fields@1 = gleam@dict:insert(Fields, Label@1, Value@1),
                            {ok, {{v, {record, Fields@1}}, Env, K}}
                        end)
                    end);

                {{select, Label@2}, []} ->
                    gleam@result:'try'(eyg@interpreter@cast:as_record(Arg), fun(Fields) ->
                        gleam@result:'try'(begin
                            _pipe = gleam_stdlib:map_get(Fields, Label@2),
                            gleam@result:replace_error(_pipe, {missing_field, Label@2})
                        end, fun(Value@2) ->
                            {ok, {{v, Value@2}, Env, K}}
                        end)
                    end);

                {{tag, Label@3}, []} ->
                    {ok, {{v, {tagged, Label@3, Arg}}, Env, K}};

                {{match, Label@4}, [Branch, Otherwise]} ->
                    gleam@result:'try'(eyg@interpreter@cast:as_tagged(Arg), fun(_use0) ->
                        {L, Inner} = _use0,
                        case L =:= Label@4 of
                            true ->
                                call(Branch, Inner, Meta, Env, K);

                            false ->
                                call(Otherwise, Arg, Meta, Env, K)
                        end
                    end);

                {no_cases, []} ->
                    {error, {no_match, Arg}};

                {{perform, Label@5}, []} ->
                    perform(Label@5, Arg, Env, K);

                {{handle, Label@6}, [Handler]} ->
                    deep(Label@6, Handler, Arg, Meta, Env, K);

                {{resume, {Popped, Captured@1}}, []} ->
                    K@2 = trace(Arg, Meta, Env, K),
                    {ok, {{v, Arg}, Captured@1, move(Popped, K@2)}};

                {{builtin, Key}, Applied@1} ->
                    call_builtin(Key, lists:append(Applied@1, [Arg]), Meta, Env, K);

                {Switch@1, _} ->
                    Applied@2 = lists:append(Applied, [Arg]),
                    {ok, {{v, {partial, Switch@1, Applied@2}}, Env, K}}
            end;

        Term ->
            {error, {not_a_function, Term}}
    end.

-spec apply(eyg@interpreter@value:value(KRB, {list({kontinue(KRB), KRB}), env(KRB)}), KEX, kontinue(KRB), KRB, stack(KRB)) -> {ok, {control(KRB), env(KRB), stack(KRB)}} | {error, {eyg@interpreter@break:reason(KRB, {list({kontinue(KRB), KRB}), env(KRB)}), KRB, KEX, stack(KRB)}}.
apply(Value, Env, K, Meta, Rest) ->
    _pipe = case K of
        {assign, Label, Then, Env@1} ->
            Env@2 = {env, [{Label, Value} | erlang:element(2, Env@1)], erlang:element(3, Env@1)},
            {ok, {{e, Then}, Env@2, Rest}};

        {arg, Arg, Env@3} ->
            {ok, {{e, Arg}, Env@3, {stack, {apply, Value, Env@3}, Meta, Rest}}};

        {apply, F, Env@4} ->
            call(F, Value, Meta, Env@4, Rest);

        {call_with, Arg@1, Env@5} ->
            call(Value, Arg@1, Meta, Env@5, Rest);

        {delimit, _, _, Env@6, _} ->
            {ok, {{v, Value}, Env@6, Rest}};

        {trace, _, Env@7} ->
            {ok, {{v, Value}, Env@7, Rest}}
    end,
    gleam@result:map_error(_pipe, fun(Reason) ->
        {Reason, Meta, Env, Rest}
    end).

-spec 'try'({ok, {control(KRS), env(KRS), stack(KRS)}} | {error, {eyg@interpreter@break:reason(KRS, {list({kontinue(KRS), KRS}), env(KRS)}), KRS, env(KRS), stack(KRS)}}) -> next(KRS).
'try'(Return) ->
    case Return of
        {ok, {C, E, K}} ->
            {loop, C, E, K};

        {error, Info} ->
            {break, {error, Info}}
    end.

-spec eval({eyg@ir@tree:expression(KES), KES}, env(KES), stack(KES)) -> {ok, {control(KES), env(KES), stack(KES)}} | {error, {eyg@interpreter@break:reason(any(), any()), KES, env(KES), stack(KES)}}.
eval(Exp, Env, K) ->
    {Exp@1, Meta} = Exp,
    Value = fun(Value@1) ->
        {ok, {{v, Value@1}, Env, K}}
    end,
    _pipe = case Exp@1 of
        {lambda, Param, Body} ->
            {ok, {{v, {closure, Param, Body, erlang:element(2, Env)}}, Env, K}};

        {apply, F, Arg} ->
            {ok, {{e, F}, Env, {stack, {arg, Arg, Env}, Meta, K}}};

        {variable, X} ->
            case gleam@list:key_find(erlang:element(2, Env), X) of
                {ok, Term} ->
                    {ok, {{v, Term}, Env, K}};

                {error, nil} ->
                    {error, {undefined_variable, X}}
            end;

        {'let', Var, Value@1, Then} ->
            {ok, {{e, Value@1}, Env, {stack, {assign, Var, Then, Env}, Meta, K}}};

        {binary, Data} ->
            Value({binary, Data});

        {integer, Data@1} ->
            Value({integer, Data@1});

        {string, Data@2} ->
            Value({string, Data@2});

        tail ->
            Value({linked_list, []});

        cons ->
            Value({partial, cons, []});

        vacant ->
            {error, vacant};

        {select, Label} ->
            Value({partial, {select, Label}, []});

        {tag, Label@1} ->
            Value({partial, {tag, Label@1}, []});

        {perform, Label@2} ->
            Value({partial, {perform, Label@2}, []});

        empty ->
            Value(eyg@interpreter@value:unit());

        {extend, Label@3} ->
            Value({partial, {extend, Label@3}, []});

        {overwrite, Label@4} ->
            Value({partial, {overwrite, Label@4}, []});

        {'case', Label@5} ->
            Value({partial, {match, Label@5}, []});

        no_cases ->
            Value({partial, no_cases, []});

        {handle, Label@6} ->
            Value({partial, {handle, Label@6}, []});

        {builtin, Identifier} ->
            case gleam_stdlib:map_get(erlang:element(3, Env), Identifier) of
                {ok, _} ->
                    Value({partial, {builtin, Identifier}, []});

                _ ->
                    {error, {undefined_builtin, Identifier}}
            end;

        {reference, Reference} ->
            {error, {undefined_reference, Reference}}
    end,
    gleam@result:map_error(_pipe, fun(Reason) ->
        {Reason, Meta, Env, K}
    end).

-spec step(control(KXJ), env(KXJ), stack(KXJ)) -> next(KXJ).
step(C, Env, K) ->
    case {C, K} of
        {{e, Exp}, K@1} ->
            'try'(eval(Exp, Env, K@1));

        {{v, Value}, empty} ->
            {break, {ok, Value}};

        {{v, Value@1}, {stack, K@2, Meta, Rest}} ->
            'try'(apply(Value@1, Env, K@2, Meta, Rest))
    end.

