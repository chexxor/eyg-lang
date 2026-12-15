-module(eyg@interpreter@expression).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([resume/3, execute/2, call/2, call_field/4]).

-spec loop(eyg@interpreter@state:next(MXL)) -> {ok, eyg@interpreter@value:value(MXL, {list({eyg@interpreter@state:kontinue(MXL), MXL}), eyg@interpreter@state:env(MXL)})} | {error, {eyg@interpreter@break:reason(MXL, {list({eyg@interpreter@state:kontinue(MXL), MXL}), eyg@interpreter@state:env(MXL)}), MXL, eyg@interpreter@state:env(MXL), eyg@interpreter@state:stack(MXL)}}.
loop(Next) ->
    case Next of
        {loop, C, E, K} ->
            loop(eyg@interpreter@state:step(C, E, K));

        {break, Result} ->
            Result
    end.

-spec resume(eyg@interpreter@value:value(MWB, {list({eyg@interpreter@state:kontinue(MWB), MWB}), eyg@interpreter@state:env(MWB)}), eyg@interpreter@state:env(MWB), eyg@interpreter@state:stack(MWB)) -> {ok, eyg@interpreter@value:value(MWB, {list({eyg@interpreter@state:kontinue(MWB), MWB}), eyg@interpreter@state:env(MWB)})} | {error, {eyg@interpreter@break:reason(MWB, {list({eyg@interpreter@state:kontinue(MWB), MWB}), eyg@interpreter@state:env(MWB)}), MWB, eyg@interpreter@state:env(MWB), eyg@interpreter@state:stack(MWB)}}.
-doc(~" Resume the interpretation loop with a value from a previous break position.
 This can be used to resume after any break but is normally used to implement
 effects and reference lookup").
resume(Value, Env, K) ->
    loop(eyg@interpreter@state:step({v, Value}, Env, K)).

-spec execute({eyg@ir@tree:expression(MWL), MWL}, list({binary(), eyg@interpreter@value:value(MWL, {list({eyg@interpreter@state:kontinue(MWL), MWL}), eyg@interpreter@state:env(MWL)})})) -> {ok, eyg@interpreter@value:value(MWL, {list({eyg@interpreter@state:kontinue(MWL), MWL}), eyg@interpreter@state:env(MWL)})} | {error, {eyg@interpreter@break:reason(MWL, {list({eyg@interpreter@state:kontinue(MWL), MWL}), eyg@interpreter@state:env(MWL)}), MWL, eyg@interpreter@state:env(MWL), eyg@interpreter@state:stack(MWL)}}.
-doc(~" Execute an expression within a scope").
execute(Exp, Scope) ->
    loop(eyg@interpreter@state:step({e, Exp}, eyg@interpreter@builtin:default(Scope), empty)).

-spec call(eyg@interpreter@value:value(MWS, {list({eyg@interpreter@state:kontinue(MWS), MWS}), eyg@interpreter@state:env(MWS)}), list({eyg@interpreter@value:value(MWS, {list({eyg@interpreter@state:kontinue(MWS), MWS}), eyg@interpreter@state:env(MWS)}), MWS})) -> {ok, eyg@interpreter@value:value(MWS, {list({eyg@interpreter@state:kontinue(MWS), MWS}), eyg@interpreter@state:env(MWS)})} | {error, {eyg@interpreter@break:reason(MWS, {list({eyg@interpreter@state:kontinue(MWS), MWS}), eyg@interpreter@state:env(MWS)}), MWS, eyg@interpreter@state:env(MWS), eyg@interpreter@state:stack(MWS)}}.
-doc(~" Call an evaluated function with a list of args").
call(F, Args) ->
    Env = eyg@interpreter@builtin:default([]),
    K = gleam@list:fold_right(Args, empty, fun(K@1, Arg) ->
        {Value, Meta} = Arg,
        {stack, {call_with, Value, Env}, Meta, K@1}
    end),
    loop(eyg@interpreter@state:step({v, F}, Env, K)).

-spec call_field(eyg@interpreter@value:value(MXA, {list({eyg@interpreter@state:kontinue(MXA), MXA}), eyg@interpreter@state:env(MXA)}), binary(), MXA, list({eyg@interpreter@value:value(MXA, {list({eyg@interpreter@state:kontinue(MXA), MXA}), eyg@interpreter@state:env(MXA)}), MXA})) -> {ok, eyg@interpreter@value:value(MXA, {list({eyg@interpreter@state:kontinue(MXA), MXA}), eyg@interpreter@state:env(MXA)})} | {error, {eyg@interpreter@break:reason(MXA, {list({eyg@interpreter@state:kontinue(MXA), MXA}), eyg@interpreter@state:env(MXA)}), MXA, eyg@interpreter@state:env(MXA), eyg@interpreter@state:stack(MXA)}}.
call_field(Record, Field, Meta, Args) ->
    Select = {partial, {select, Field}, []},
    call(Select, [{Record, Meta} | Args]).

