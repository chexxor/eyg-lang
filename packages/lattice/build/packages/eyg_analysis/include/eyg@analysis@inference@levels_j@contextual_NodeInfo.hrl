-record(node_info, {
    status :: {ok, nil} | {error, eyg@analysis@type_@binding@error:reason()},
    type_ :: eyg@analysis@type_@isomorphic:type(integer()),
    effect :: eyg@analysis@type_@isomorphic:type(integer()),
    scope :: list({binary(), eyg@analysis@type_@isomorphic:type({boolean(), integer()})})
}).
