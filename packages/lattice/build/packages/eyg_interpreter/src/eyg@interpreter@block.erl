-module(eyg@interpreter@block).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([execute/2, call/3, resume/3]).

-spec loop(eyg@interpreter@state:control(MKR), eyg@interpreter@state:env(MKR), eyg@interpreter@state:stack(MKR)) -> {ok, {gleam@option:option(eyg@interpreter@value:value(MKR, {list({eyg@interpreter@state:kontinue(MKR), MKR}), eyg@interpreter@state:env(MKR)})), list({binary(), eyg@interpreter@value:value(MKR, {list({eyg@interpreter@state:kontinue(MKR), MKR}), eyg@interpreter@state:env(MKR)})})}} | {error, {eyg@interpreter@break:reason(MKR, {list({eyg@interpreter@state:kontinue(MKR), MKR}), eyg@interpreter@state:env(MKR)}), MKR, eyg@interpreter@state:env(MKR), eyg@interpreter@state:stack(MKR)}}.
loop(C, Env, K) ->
    case {C, K} of
        {{e, {vacant, _}}, empty} ->
            {ok, {none, erlang:element(2, Env)}};

        {_, _} ->
            case eyg@interpreter@state:step(C, Env, K) of
                {loop, C@1, Env@1, K@1} ->
                    loop(C@1, Env@1, K@1);

                {break, {ok, Value}} ->
                    {ok, {{some, Value}, erlang:element(2, Env)}};

                {break, {error, Reason}} ->
                    {error, Reason}
            end
    end.

-spec execute({eyg@ir@tree:expression(MKV), MKV}, list({binary(), eyg@interpreter@value:value(MKV, {list({eyg@interpreter@state:kontinue(MKV), MKV}), eyg@interpreter@state:env(MKV)})})) -> {ok, {gleam@option:option(eyg@interpreter@value:value(MKV, {list({eyg@interpreter@state:kontinue(MKV), MKV}), eyg@interpreter@state:env(MKV)})), list({binary(), eyg@interpreter@value:value(MKV, {list({eyg@interpreter@state:kontinue(MKV), MKV}), eyg@interpreter@state:env(MKV)})})}} | {error, {eyg@interpreter@break:reason(MKV, {list({eyg@interpreter@state:kontinue(MKV), MKV}), eyg@interpreter@state:env(MKV)}), MKV, eyg@interpreter@state:env(MKV), eyg@interpreter@state:stack(MKV)}}.
-doc(~" Execute a block of code.
 If there is no final expression no value is returned.
 
 On success the block's scope is returned for use in REPLs.").
execute(Exp, Scope) ->
    loop({e, Exp}, eyg@interpreter@builtin:default(Scope), empty).

-spec call(eyg@interpreter@value:value(MMV, {list({eyg@interpreter@state:kontinue(MMV), MMV}), eyg@interpreter@state:env(MMV)}), list({eyg@interpreter@value:value(MMV, {list({eyg@interpreter@state:kontinue(MMV), MMV}), eyg@interpreter@state:env(MMV)}), MMV}), eyg@interpreter@state:env(MMV)) -> {ok, {gleam@option:option(eyg@interpreter@value:value(MMV, {list({eyg@interpreter@state:kontinue(MMV), MMV}), eyg@interpreter@state:env(MMV)})), list({binary(), eyg@interpreter@value:value(MMV, {list({eyg@interpreter@state:kontinue(MMV), MMV}), eyg@interpreter@state:env(MMV)})})}} | {error, {eyg@interpreter@break:reason(MMV, {list({eyg@interpreter@state:kontinue(MMV), MMV}), eyg@interpreter@state:env(MMV)}), MMV, eyg@interpreter@state:env(MMV), eyg@interpreter@state:stack(MMV)}}.
-doc(~" Call an evaluated function with arguments ").
call(F, Args, Env) ->
    K = gleam@list:fold_right(Args, empty, fun(K@1, Arg) ->
        {Value, Meta} = Arg,
        {stack, {call_with, Value, Env}, Meta, K@1}
    end),
    loop({v, F}, Env, K).

-spec resume(eyg@interpreter@value:value(MLI, {list({eyg@interpreter@state:kontinue(MLI), MLI}), eyg@interpreter@state:env(MLI)}), eyg@interpreter@state:env(MLI), eyg@interpreter@state:stack(MLI)) -> {ok, {gleam@option:option(eyg@interpreter@value:value(MLI, {list({eyg@interpreter@state:kontinue(MLI), MLI}), eyg@interpreter@state:env(MLI)})), list({binary(), eyg@interpreter@value:value(MLI, {list({eyg@interpreter@state:kontinue(MLI), MLI}), eyg@interpreter@state:env(MLI)})})}} | {error, {eyg@interpreter@break:reason(MLI, {list({eyg@interpreter@state:kontinue(MLI), MLI}), eyg@interpreter@state:env(MLI)}), MLI, eyg@interpreter@state:env(MLI), eyg@interpreter@state:stack(MLI)}}.
-doc(~" Resume the interpretation loop with a value from a previous break position.
 This can be used to resume after any break but is normally used to implement
 effects and reference lookup").
resume(Value, Env, K) ->
    loop({v, Value}, Env, K).

