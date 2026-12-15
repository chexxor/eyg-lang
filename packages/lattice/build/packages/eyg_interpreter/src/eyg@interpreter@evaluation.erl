-module(eyg@interpreter@evaluation).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([await/1, then/2, map/2]).
-export_type([evaluation/3]).
-moduledoc(~" Compose evaluation deferring effect handling and reference resolution to the caller.").

-type evaluation(MSX, MSY, MSZ) :: {done, MSX} | {conclude, {eyg@interpreter@break:reason(MSZ, {list({eyg@interpreter@state:kontinue(MSZ), MSZ}), eyg@interpreter@state:env(MSZ)}), MSZ, eyg@interpreter@state:env(MSZ), eyg@interpreter@state:stack(MSZ)}, fun(({ok, MSY} | {error, {eyg@interpreter@break:reason(MSZ, {list({eyg@interpreter@state:kontinue(MSZ), MSZ}), eyg@interpreter@state:env(MSZ)}), MSZ, eyg@interpreter@state:env(MSZ), eyg@interpreter@state:stack(MSZ)}}) -> evaluation(MSX, MSY, MSZ))}.

-spec await({ok, MTF} | {error, {eyg@interpreter@break:reason(MTG, {list({eyg@interpreter@state:kontinue(MTG), MTG}), eyg@interpreter@state:env(MTG)}), MTG, eyg@interpreter@state:env(MTG), eyg@interpreter@state:stack(MTG)}}) -> evaluation({ok, MTF} | {error, {eyg@interpreter@break:reason(MTG, {list({eyg@interpreter@state:kontinue(MTG), MTG}), eyg@interpreter@state:env(MTG)}), MTG, eyg@interpreter@state:env(MTG), eyg@interpreter@state:stack(MTG)}}, MTF, MTG).
-doc(~" Ask the host to finish an expression or block evaluation.").
await(Returned) ->
    case Returned of
        {ok, Value} ->
            {done, {ok, Value}};

        {error, Debug} ->
            {conclude, Debug, fun(_value) ->
                {done, _value}
            end}
    end.

-spec then(evaluation(MTO, MTP, MTQ), fun((MTO) -> evaluation(MTU, MTP, MTQ))) -> evaluation(MTU, MTP, MTQ).
then(Evaluation, Next) ->
    case Evaluation of
        {done, Value} ->
            Next(Value);

        {conclude, Returned, Resume} ->
            {conclude, Returned, fun(Outcome) ->
                then(Resume(Outcome), Next)
            end}
    end.

-spec map(evaluation(MUB, MUC, MUD), fun((MUB) -> MUH)) -> evaluation(MUH, MUC, MUD).
map(Evaluation, Transform) ->
    then(Evaluation, fun(Value) ->
        {done, Transform(Value)}
    end).

