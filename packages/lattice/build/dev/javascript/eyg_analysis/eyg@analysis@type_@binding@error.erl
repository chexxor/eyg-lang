-module(eyg@analysis@type_@binding@error).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([resolve/2, missing_references/1]).
-export_type([reason/0]).

-type reason() :: todo | {missing_variable, binary()} | {missing_builtin, binary()} | {missing_reference, eyg@ir@tree:reference_()} | {type_mismatch, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())} | {missing_row, binary()} | recursive | {same_tail, eyg@analysis@type_@isomorphic:type(integer()), eyg@analysis@type_@isomorphic:type(integer())}.

-spec resolve(reason(), gleam@dict:dict(integer(), eyg@analysis@type_@binding:binding())) -> reason().
-doc(~" Resolves the types embedded in a diagnostic using the retained bindings.").
resolve(Reason, Bindings) ->
    case Reason of
        {type_mismatch, Expected, Given} ->
            {type_mismatch, eyg@analysis@type_@binding:resolve(Expected, Bindings), eyg@analysis@type_@binding:resolve(Given, Bindings)};

        {same_tail, Expected@1, Given@1} ->
            {same_tail, eyg@analysis@type_@binding:resolve(Expected@1, Bindings), eyg@analysis@type_@binding:resolve(Given@1, Bindings)};

        _ ->
            Reason
    end.

-spec missing_references(list({any(), reason()})) -> list(eyg@ir@tree:reference_()).
missing_references(Errors) ->
    _pipe = gleam@list:filter_map(Errors, fun(Error) ->
        {_, Reason} = Error,
        case Reason of
            {missing_reference, Ref} ->
                {ok, Ref};

            _ ->
                {error, nil}
        end
    end),
    gleam@list:unique(_pipe).

